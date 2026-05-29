@IsTest
private class LogBookingEvent_Test {

    // --- Shared helpers ---

    private static HR_Property__c makeProperty() {
        HR_Property__c prop = new HR_Property__c(
            Name                         = 'Test Hotel',
            HR_Canonical_Tag__c          = 'test-hotel',
            HR_Property_Code__c          = 'TST',
            HR_City__c                   = 'Orlando',
            HR_State_Province__c         = 'FL',
            HR_Country__c                = 'US',
            HR_In_Scope_R2__c            = true,
            HR_Active__c                 = true,
            HR_IBE_Base_URL__c           = 'https://example.com/rooms',
            HR_Max_Occupants_Per_Room__c = 4,
            HR_Sort_Rank__c              = 1
        );
        insert prop;
        return prop;
    }

    private static LogBookingEvent.Request baseRequest(String sessionId) {
        LogBookingEvent.Request r = new LogBookingEvent.Request();
        r.sessionId    = sessionId;
        r.eventType    = 'SESSION_STARTED';
        r.journeyState = 'IDLE';
        return r;
    }

    // --- New session creates session and event ---

    @IsTest
    static void testNewSession_createsSessionAndEvent() {
        String sid = 'MSID-001-NEW';

        Test.startTest();
        List<LogBookingEvent.Response> results =
            LogBookingEvent.log(new List<LogBookingEvent.Request>{ baseRequest(sid) });
        Test.stopTest();

        System.assertEquals(1, results.size(), 'Expected 1 response');
        System.assertNotEquals(null, results[0].sessionRecordId, 'Session ID should be set');
        System.assertNotEquals(null, results[0].eventRecordId,   'Event ID should be set');

        HR_Booking_Session__c s = [
            SELECT HR_Session_ID__c, HR_Journey_State__c
            FROM   HR_Booking_Session__c
            WHERE  Id = :results[0].sessionRecordId
        ];
        System.assertEquals(sid,    s.HR_Session_ID__c,    'Session external ID mismatch');
        System.assertEquals('IDLE', s.HR_Journey_State__c, 'Journey state mismatch');

        HR_Booking_Event__c e = [
            SELECT HR_Event_Type__c, HR_Is_Immutable__c, HR_Event_Timestamp__c
            FROM   HR_Booking_Event__c
            WHERE  Id = :results[0].eventRecordId
        ];
        System.assertEquals('SESSION_STARTED', e.HR_Event_Type__c,    'Event type mismatch');
        System.assertEquals(true,              e.HR_Is_Immutable__c,  'Event must be immutable');
        System.assertNotEquals(null,           e.HR_Event_Timestamp__c, 'Timestamp must be set');
    }

    // --- Existing session is updated ---

    @IsTest
    static void testExistingSession_updatesSession() {
        String sid = 'MSID-002-EXIST';

        insert new HR_Booking_Session__c(
            HR_Session_ID__c    = sid,
            HR_Journey_State__c = 'IDLE'
        );

        HR_Property__c prop = makeProperty();

        LogBookingEvent.Request r = baseRequest(sid);
        r.eventType         = 'PROPERTY_CONFIRMED';
        r.journeyState      = 'PROPERTY_CONFIRMED';
        r.propertyConfirmed = true;
        r.propertyId        = prop.Id;

        Test.startTest();
        List<LogBookingEvent.Response> results =
            LogBookingEvent.log(new List<LogBookingEvent.Request>{ r });
        Test.stopTest();

        HR_Booking_Session__c s = [
            SELECT HR_Journey_State__c, HR_Property_Confirmed__c, HR_Property__c
            FROM   HR_Booking_Session__c
            WHERE  Id = :results[0].sessionRecordId
        ];
        System.assertEquals('PROPERTY_CONFIRMED', s.HR_Journey_State__c,    'Journey state not updated');
        System.assertEquals(true,                 s.HR_Property_Confirmed__c, 'Gate flag not set');
        System.assertEquals(prop.Id,              s.HR_Property__c,           'Property lookup not set');

        Integer eventCount = [
            SELECT COUNT() FROM HR_Booking_Event__c WHERE HR_Booking_Session__c = :s.Id
        ];
        System.assertEquals(1, eventCount, 'One event should be inserted');
    }

    // --- Terminal event sets IBE Handoff outcome ---

    @IsTest
    static void testTerminalEvent_setsOutcome() {
        String sid = 'MSID-003-TERMINAL';

        LogBookingEvent.Request r = baseRequest(sid);
        r.eventType    = 'IBE_HANDOFF';
        r.journeyState = 'IBE_HANDOFF';

        Test.startTest();
        List<LogBookingEvent.Response> results =
            LogBookingEvent.log(new List<LogBookingEvent.Request>{ r });
        Test.stopTest();

        HR_Booking_Session__c s = [
            SELECT HR_Outcome__c, HR_Duration_Seconds__c
            FROM   HR_Booking_Session__c
            WHERE  Id = :results[0].sessionRecordId
        ];
        System.assertEquals('IBE_Handoff_Success', s.HR_Outcome__c,          'Outcome should be set');
        System.assertNotEquals(null,               s.HR_Duration_Seconds__c, 'Duration should be set');
    }

    // --- Escalation sets Escalated_Human outcome ---

    @IsTest
    static void testEscalationEvent_setsEscalatedOutcome() {
        String sid = 'MSID-004-ESC';

        LogBookingEvent.Request r = baseRequest(sid);
        r.eventType       = 'ESCALATION_TRIGGERED';
        r.escalationReason = 'Guest requested agent';

        Test.startTest();
        List<LogBookingEvent.Response> results =
            LogBookingEvent.log(new List<LogBookingEvent.Request>{ r });
        Test.stopTest();

        HR_Booking_Session__c s = [
            SELECT HR_Outcome__c FROM HR_Booking_Session__c WHERE Id = :results[0].sessionRecordId
        ];
        System.assertEquals('Escalated_Human', s.HR_Outcome__c, 'Escalation outcome mismatch');
    }

    // --- Booking fact write-through ---

    @IsTest
    static void testBookingFacts_writeThrough() {
        String sid = 'MSID-005-FACTS';

        LogBookingEvent.Request r = baseRequest(sid);
        r.eventType          = 'OCC_CONFIRMED';
        r.journeyState       = 'OCC_CONFIRMED';
        r.checkInDate        = Date.today().addDays(10);
        r.checkOutDate       = Date.today().addDays(13);
        r.adults             = 2;
        r.children           = 1;
        r.rooms              = 1;
        r.occupancyConfirmed = true;

        Test.startTest();
        LogBookingEvent.log(new List<LogBookingEvent.Request>{ r });
        Test.stopTest();

        HR_Booking_Session__c s = [
            SELECT HR_Check_In_Date__c, HR_Check_Out_Date__c,
                   HR_Adults__c, HR_Children__c, HR_Rooms__c,
                   HR_Occupancy_Confirmed__c
            FROM   HR_Booking_Session__c
            WHERE  HR_Session_ID__c = :sid
        ];
        System.assertEquals(r.checkInDate,   s.HR_Check_In_Date__c,      'Check-in mismatch');
        System.assertEquals(r.checkOutDate,  s.HR_Check_Out_Date__c,      'Check-out mismatch');
        System.assertEquals(2,               s.HR_Adults__c.intValue(),   'Adults mismatch');
        System.assertEquals(1,               s.HR_Children__c.intValue(), 'Children mismatch');
        System.assertEquals(1,               s.HR_Rooms__c.intValue(),    'Rooms mismatch');
        System.assertEquals(true,            s.HR_Occupancy_Confirmed__c, 'Gate flag mismatch');
    }

    // --- Bulk: 200 requests ---

    @IsTest
    static void testBulk_200Requests() {
        // Build 200 requests via the helper and log them all in one call
        Test.startTest();
        LogBookingEvent.log(buildBulkRequests(200, 'BULK-SID-'));
        Test.stopTest();

        System.assertEquals(200, [
            SELECT COUNT() FROM HR_Booking_Session__c WHERE HR_Session_ID__c LIKE 'BULK-SID-%'
        ], 'Expected 200 sessions');
        System.assertEquals(200, [
            SELECT COUNT() FROM HR_Booking_Event__c
            WHERE  HR_Booking_Session__r.HR_Session_ID__c LIKE 'BULK-SID-%'
        ], 'Expected 200 events');
    }

    private static List<LogBookingEvent.Request> buildBulkRequests(Integer count, String prefix) {
        List<LogBookingEvent.Request> reqs = new List<LogBookingEvent.Request>();
        for (Integer i = 0; i < count; i++) {
            reqs.add(baseRequest(prefix + i));
        }
        return reqs;
    }

    // --- VR001 immutability: update on event is blocked ---

    @IsTest
    static void testEventImmutability_updateBlocked() {
        String sid = 'MSID-006-VR001';
        LogBookingEvent.log(new List<LogBookingEvent.Request>{ baseRequest(sid) });

        HR_Booking_Event__c evt = [
            SELECT Id, HR_Event_Type__c
            FROM   HR_Booking_Event__c
            WHERE  HR_Booking_Session__r.HR_Session_ID__c = :sid
            LIMIT  1
        ];

        Boolean exceptionThrown = false;
        try {
            evt.HR_Event_Type__c = 'ERROR';
            update evt;
        } catch (DmlException ex) {
            exceptionThrown = true;
        }
        System.assertEquals(true, exceptionThrown, 'VR001 should block update of immutable event');
    }

    // --- CSAT snapshot written to session and event ---

    @IsTest
    static void testCsatScore_writtenToSessionAndEvent() {
        String sid = 'MSID-007-CSAT';

        LogBookingEvent.Request r = baseRequest(sid);
        r.eventType = 'CSAT_SUBMITTED';
        r.csatScore = 5;

        Test.startTest();
        List<LogBookingEvent.Response> results =
            LogBookingEvent.log(new List<LogBookingEvent.Request>{ r });
        Test.stopTest();

        HR_Booking_Session__c s = [
            SELECT HR_CSAT_Score__c FROM HR_Booking_Session__c WHERE Id = :results[0].sessionRecordId
        ];
        HR_Booking_Event__c e = [
            SELECT HR_CSAT_Score__c FROM HR_Booking_Event__c WHERE Id = :results[0].eventRecordId
        ];
        System.assertEquals(5, s.HR_CSAT_Score__c.intValue(), 'CSAT not written to session');
        System.assertEquals(5, e.HR_CSAT_Score__c.intValue(), 'CSAT not written to event');
    }
}
