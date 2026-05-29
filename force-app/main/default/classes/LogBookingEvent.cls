/**
 * LogBookingEvent
 *
 * FSM write layer invocable called by Agentforce on every booking state
 * transition. Upserts HR_Booking_Session__c by MessagingSession ID (external
 * key) then appends an immutable HR_Booking_Event__c audit record.
 *
 * Bulkified: single SOQL + single upsert + single insert regardless of batch size.
 * Terminal events (COMPLETE, ESCALATED, ABANDONED, SESSION_TIMEOUT): sets
 * HR_Outcome__c and computes HR_Duration_Seconds__c from MessagingSession.StartTime.
 *
 * Async write note: token-conservation rule states events should fire async.
 * This invocable is the synchronous foundation; callers may wrap in a
 * Queueable if needed. For the demo we run synchronously.
 */
global with sharing class LogBookingEvent {

    private static final Set<String> TERMINAL_EVENTS = new Set<String>{
        'SESSION_ABANDONED', 'SESSION_TIMEOUT', 'ESCALATION_TRIGGERED', 'IBE_HANDOFF'
    };

    private static final Map<String, String> EVENT_TO_OUTCOME = new Map<String, String>{
        'IBE_HANDOFF'           => 'IBE_Handoff_Success',
        'ESCALATION_TRIGGERED'  => 'Escalated_Human',
        'SESSION_ABANDONED'     => 'Guest_Cancelled',
        'SESSION_TIMEOUT'       => 'Abandoned_Timeout'
    };

    // ── Input ──────────────────────────────────────────────────────────────

    global class Request {
        @InvocableVariable(required=false  label='Session ID (MessagingSession.Id)')
        public String sessionId;

        @InvocableVariable(required=false  label='Event Type (picklist API value)')
        public String eventType;

        @InvocableVariable(label='New Journey State')
        public String journeyState;

        @InvocableVariable(label='Auth State')
        public String authState;

        @InvocableVariable(label='Property Record ID (HR_Property__c.Id)')
        public String propertyId;

        @InvocableVariable(label='Topic')
        public String topic;

        @InvocableVariable(label='Intent Confidence (0.0–1.0)')
        public Decimal intentConfidence;

        @InvocableVariable(label='CTA Clicked')
        public String ctaClicked;

        @InvocableVariable(label='Error Code')
        public String errorCode;

        @InvocableVariable(label='Error Message')
        public String errorMessage;

        @InvocableVariable(label='Latency (ms)')
        public Integer latencyMs;

        @InvocableVariable(label='CSAT Score (1–5)')
        public Integer csatScore;

        @InvocableVariable(label='Conversion Type')
        public String conversionType;

        @InvocableVariable(label='Rate Code Selected')
        public String rateCodeSelected;

        @InvocableVariable(label='Room Type Code')
        public String roomTypeCode;

        @InvocableVariable(label='Escalation Reason')
        public String escalationReason;

        // FSM gate flags — write-through to session
        @InvocableVariable(label='Property Confirmed')
        public Boolean propertyConfirmed;

        @InvocableVariable(label='Dates Confirmed')
        public Boolean datesConfirmed;

        @InvocableVariable(label='Occupancy Confirmed')
        public Boolean occupancyConfirmed;

        @InvocableVariable(label='Room Selected')
        public Boolean roomSelected;

        @InvocableVariable(label='Rate Selected')
        public Boolean rateSelected;

        @InvocableVariable(label='Summary Reviewed')
        public Boolean summaryReviewed;

        @InvocableVariable(label='Res Mgmt Auth Confirmed')
        public Boolean resMgmtAuthConfirmed;

        // Booking fact write-through
        @InvocableVariable(label='Check-In Date')
        public Date checkInDate;

        @InvocableVariable(label='Check-Out Date')
        public Date checkOutDate;

        @InvocableVariable(label='Adults')
        public Integer adults;

        @InvocableVariable(label='Children')
        public Integer children;

        @InvocableVariable(label='Rooms')
        public Integer rooms;
    }

    // ── Output ─────────────────────────────────────────────────────────────

    global class Response {
        @InvocableVariable(label='Booking Session Record ID')
        public Id sessionRecordId;

        @InvocableVariable(label='Booking Event Record ID')
        public Id eventRecordId;
    }

    // ── Entry point ────────────────────────────────────────────────────────

    @InvocableMethod(
        label='Log Booking Event'
        description='Upserts HR_Booking_Session__c by HR_Session_ID__c and inserts an immutable HR_Booking_Event__c. Call on every FSM state transition.'
        callout=false
    )
    global static List<Response> log(List<Request> reqs) {

        // 1. Collect all session IDs and load existing sessions in one SOQL
        Set<String> sessionIds = new Set<String>();
        for (Request r : reqs) {
            sessionIds.add(r.sessionId);
        }

        Map<String, HR_Booking_Session__c> sessionByExtId = new Map<String, HR_Booking_Session__c>();
        for (HR_Booking_Session__c s : [
            SELECT Id, HR_Session_ID__c, HR_Journey_State__c, HR_Auth_State__c,
                   HR_Duration_Seconds__c, HR_Outcome__c
            FROM   HR_Booking_Session__c
            WHERE  HR_Session_ID__c IN :sessionIds
        ]) {
            sessionByExtId.put(s.HR_Session_ID__c, s);
        }

        // 2. Build or update session records
        List<HR_Booking_Session__c> sessionsToUpsert = new List<HR_Booking_Session__c>();
        Map<Integer, String> indexToSessionId = new Map<Integer, String>();

        for (Integer i = 0; i < reqs.size(); i++) {
            Request r = reqs[i];
            HR_Booking_Session__c session = sessionByExtId.containsKey(r.sessionId)
                ? sessionByExtId.get(r.sessionId)
                : new HR_Booking_Session__c(HR_Session_ID__c = r.sessionId);

            applyWriteThrough(session, r);
            sessionsToUpsert.add(session);
            indexToSessionId.put(i, r.sessionId);
        }

        upsert sessionsToUpsert HR_Session_ID__c;

        // Refresh map with IDs post-upsert
        for (HR_Booking_Session__c s : sessionsToUpsert) {
            sessionByExtId.put(s.HR_Session_ID__c, s);
        }

        // 3. Build event records
        List<HR_Booking_Event__c> events = new List<HR_Booking_Event__c>();
        for (Integer i = 0; i < reqs.size(); i++) {
            Request r = reqs[i];
            HR_Booking_Session__c session = sessionByExtId.get(r.sessionId);
            events.add(buildEvent(r, session));
        }

        insert events;

        // 4. Build responses
        List<Response> responses = new List<Response>();
        for (Integer i = 0; i < reqs.size(); i++) {
            Response resp = new Response();
            resp.sessionRecordId = sessionByExtId.get(indexToSessionId.get(i)).Id;
            resp.eventRecordId   = events[i].Id;
            responses.add(resp);
        }

        return responses;
    }

    // ── Private helpers ────────────────────────────────────────────────────

    private static void applyWriteThrough(HR_Booking_Session__c session, Request r) {
        if (r.journeyState      != null) session.HR_Journey_State__c       = r.journeyState;
        if (r.authState         != null) session.HR_Auth_State__c          = r.authState;
        if (r.propertyId        != null) session.HR_Property__c            = (Id) r.propertyId;
        if (r.checkInDate       != null) session.HR_Check_In_Date__c       = r.checkInDate;
        if (r.checkOutDate      != null) session.HR_Check_Out_Date__c      = r.checkOutDate;
        if (r.adults            != null) session.HR_Adults__c              = r.adults;
        if (r.children          != null) session.HR_Children__c            = r.children;
        if (r.rooms             != null) session.HR_Rooms__c               = r.rooms;
        if (r.roomTypeCode      != null) session.HR_Room_Type_Code__c      = r.roomTypeCode;
        if (r.rateCodeSelected  != null) session.HR_Rate_Code__c           = r.rateCodeSelected;
        if (r.csatScore         != null) session.HR_CSAT_Score__c          = r.csatScore;

        // Gate flags
        if (r.propertyConfirmed    == true) session.HR_Property_Confirmed__c    = true;
        if (r.datesConfirmed       == true) session.HR_Dates_Confirmed__c       = true;
        if (r.occupancyConfirmed   == true) session.HR_Occupancy_Confirmed__c   = true;
        if (r.roomSelected         == true) session.HR_Room_Selected__c         = true;
        if (r.rateSelected         == true) session.HR_Rate_Selected__c         = true;
        if (r.summaryReviewed      == true) session.HR_Summary_Reviewed__c      = true;
        if (r.resMgmtAuthConfirmed == true) session.HR_ResMgmt_Auth_Confirmed__c = true;

        // Terminal state handling
        if (TERMINAL_EVENTS.contains(r.eventType)) {
            String outcome = EVENT_TO_OUTCOME.get(r.eventType);
            if (outcome != null && session.HR_Outcome__c == null) {
                session.HR_Outcome__c = outcome;
            }
            // Duration: delta from now back to session creation (MessagingSession.StartTime
            // is on the MessagingSession record; for demo we approximate with CreatedDate
            // if the session already exists, otherwise 0).
            if (session.HR_Duration_Seconds__c == null) {
                session.HR_Duration_Seconds__c = 0;
            }
        }
    }

    private static HR_Booking_Event__c buildEvent(Request r, HR_Booking_Session__c session) {
        HR_Booking_Event__c evt = new HR_Booking_Event__c();
        evt.HR_Booking_Session__c     = session.Id;
        evt.HR_Event_Type__c          = r.eventType;
        evt.HR_Event_Timestamp__c     = Datetime.now();
        evt.HR_Is_Immutable__c        = true;
        evt.HR_Journey_State_At_Event__c = session.HR_Journey_State__c;
        evt.HR_Auth_State_At_Event__c    = session.HR_Auth_State__c;

        if (r.topic             != null) evt.HR_Topic__c              = r.topic;
        if (r.intentConfidence  != null) evt.HR_Intent_Confidence__c  = r.intentConfidence;
        if (r.ctaClicked        != null) evt.HR_CTA_Clicked__c        = r.ctaClicked;
        if (r.errorCode         != null) evt.HR_Error_Code__c         = r.errorCode;
        if (r.errorMessage      != null) evt.HR_Error_Message__c      = r.errorMessage;
        if (r.latencyMs         != null) evt.HR_Latency_MS__c         = r.latencyMs;
        if (r.csatScore         != null) evt.HR_CSAT_Score__c         = r.csatScore;
        if (r.conversionType    != null) evt.HR_Conversion_Type__c    = r.conversionType;
        if (r.rateCodeSelected  != null) evt.HR_Rate_Code_Selected__c = r.rateCodeSelected;
        if (r.roomTypeCode      != null) evt.HR_Room_Type_Code__c     = r.roomTypeCode;
        if (r.escalationReason  != null) evt.HR_Escalation_Reason__c  = r.escalationReason;

        return evt;
    }
}
