/**
 * BuildIBEUrl
 *
 * Invocable called at SUMMARY_REVIEW. Constructs the SHR IBE deep-link from
 * the HR_Booking_Session__c context, writes it back to HR_IBE_Handoff_URL__c,
 * and returns it for use in the Agentforce handoff card.
 *
 * Demo note: HR_SHR_Hotel_ID__c is null in seed data — the hotelId param is
 * omitted from the URL when blank. All other optional params are similarly
 * conditional. Url field type enforces 2048-char maximum natively; we truncate
 * defensively before the update DML.
 *
 * Bulkified: single SOQL + single update regardless of batch size.
 */
global with sharing class BuildIBEUrl {

    private static final Integer MAX_URL_LENGTH = 2048;

    // ── Input / Output ─────────────────────────────────────────────────────

    global class Request {
        @InvocableVariable(required=false label='Booking Session Record ID')
        public Id bookingSessionId;
    }

    global class Response {
        @InvocableVariable(label='IBE Handoff URL')
        public String ibeUrl;
    }

    // ── Entry point ────────────────────────────────────────────────────────

    @InvocableMethod(
        label='Build IBE URL'
        description='Constructs the SHR IBE deep-link from HR_Booking_Session__c at SUMMARY_REVIEW and writes it to HR_IBE_Handoff_URL__c. Omits hotelId when HR_SHR_Hotel_ID__c is null.'
        callout=false
    )
    global static List<Response> build(List<Request> reqs) {

        // 1. Collect session IDs
        Set<Id> sessionIds = new Set<Id>();
        for (Request r : reqs) {
            sessionIds.add(r.bookingSessionId);
        }

        // 2. Query sessions with property relationship
        Map<Id, HR_Booking_Session__c> sessions = new Map<Id, HR_Booking_Session__c>([
            SELECT Id,
                   HR_Property__r.HR_IBE_Base_URL__c,
                   HR_Property__r.HR_Property_Code__c,
                   HR_Property__r.HR_SHR_Hotel_ID__c,
                   HR_Check_In_Date__c,
                   HR_Check_Out_Date__c,
                   HR_Adults__c,
                   HR_Children__c,
                   HR_Rooms__c,
                   HR_Room_Type_Code__c,
                   HR_Rate_Code__c,
                   HR_Unity_Member_ID__c,
                   HR_IBE_Handoff_URL__c
            FROM   HR_Booking_Session__c
            WHERE  Id IN :sessionIds
        ]);

        // 3. Build URLs
        List<HR_Booking_Session__c> toUpdate = new List<HR_Booking_Session__c>();
        List<Response> responses = new List<Response>();

        for (Request r : reqs) {
            HR_Booking_Session__c session = sessions.get(r.bookingSessionId);
            if (session == null) {
                responses.add(emptyResponse());
                continue;
            }

            String base = session.HR_Property__r != null
                ? session.HR_Property__r.HR_IBE_Base_URL__c
                : null;

            if (String.isBlank(base)) {
                throw new IllegalArgumentException(
                    'HR_IBE_Base_URL__c is blank on the property linked to session ' + r.bookingSessionId +
                    '. Update the property record with the Experience Cloud site URL before calling BuildIBEUrl.'
                );
            }

            String url = constructUrl(base, session);

            session.HR_IBE_Handoff_URL__c = url;
            toUpdate.add(session);

            Response resp = new Response();
            resp.ibeUrl   = url;
            responses.add(resp);
        }

        if (!toUpdate.isEmpty()) {
            update toUpdate;
        }

        return responses;
    }

    // ── URL construction ───────────────────────────────────────────────────

    @TestVisible
    private static String constructUrl(String base, HR_Booking_Session__c session) {
        List<String> params = new List<String>();

        String propertyCode = session.HR_Property__r != null
            ? session.HR_Property__r.HR_Property_Code__c
            : null;
        if (!String.isBlank(propertyCode)) {
            params.add('propertyCode=' + encode(propertyCode));
        }

        // hotelId only when non-blank — demo gracefully omits when null
        String hotelId = session.HR_Property__r != null
            ? session.HR_Property__r.HR_SHR_Hotel_ID__c
            : null;
        if (!String.isBlank(hotelId)) {
            params.add('hotelId=' + encode(hotelId));
        }

        if (session.HR_Check_In_Date__c != null) {
            params.add('checkIn=' + encode(String.valueOf(session.HR_Check_In_Date__c)));
        }
        if (session.HR_Check_Out_Date__c != null) {
            params.add('checkOut=' + encode(String.valueOf(session.HR_Check_Out_Date__c)));
        }
        if (session.HR_Adults__c != null) {
            params.add('adults=' + encode(String.valueOf(session.HR_Adults__c.intValue())));
        }
        if (session.HR_Children__c != null) {
            params.add('children=' + encode(String.valueOf(session.HR_Children__c.intValue())));
        }
        if (session.HR_Rooms__c != null) {
            params.add('rooms=' + encode(String.valueOf(session.HR_Rooms__c.intValue())));
        }
        if (!String.isBlank(session.HR_Room_Type_Code__c)) {
            params.add('roomType=' + encode(session.HR_Room_Type_Code__c));
        }
        if (!String.isBlank(session.HR_Rate_Code__c)) {
            params.add('rateCode=' + encode(session.HR_Rate_Code__c));
        }
        if (!String.isBlank(session.HR_Unity_Member_ID__c)) {
            params.add('memberId=' + encode(session.HR_Unity_Member_ID__c));
        }

        String url = base + (params.isEmpty() ? '' : '?' + String.join(params, '&'));

        // Truncate defensively; Url field enforces 2048 natively but we guard early
        if (url.length() > MAX_URL_LENGTH) {
            url = url.substring(0, MAX_URL_LENGTH);
        }

        return url;
    }

    private static String encode(String value) {
        return EncodingUtil.urlEncode(value, 'UTF-8');
    }

    private static Response emptyResponse() {
        Response r = new Response();
        r.ibeUrl = '';
        return r;
    }
}
