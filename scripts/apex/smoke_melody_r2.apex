// ============================================================
// Melody R2 — End-to-End Smoke Test
// Exercises: LogBookingEvent (create session, transitions)
//            BuildIBEUrl (construct IBE URL, omit hotelId)
// Run as Anonymous Apex after seed and Apex deploy.
// ============================================================

String smokeSessionId = 'SMOKE-' + Datetime.now().getTime();

// -- Step 1: SESSION_STARTED --
LogBookingEvent.Request r1 = new LogBookingEvent.Request();
r1.sessionId    = smokeSessionId;
r1.eventType    = 'SESSION_STARTED';
r1.journeyState = 'IDLE';

List<LogBookingEvent.Response> resp1 = LogBookingEvent.log(
    new List<LogBookingEvent.Request>{ r1 }
);
System.assertEquals(1, resp1.size(), 'Step 1: expected 1 response');
System.assertNotEquals(null, resp1[0].sessionRecordId, 'Step 1: session record ID must be set');
Id sessionId = resp1[0].sessionRecordId;
System.debug('Smoke step 1 PASSED — session created: ' + sessionId);

// -- Step 2: PROPERTY_CONFIRMED (use HWD property) --
HR_Property__c hwd = [SELECT Id FROM HR_Property__c WHERE HR_Property_Code__c = 'HWD' LIMIT 1];

LogBookingEvent.Request r2 = new LogBookingEvent.Request();
r2.sessionId          = smokeSessionId;
r2.eventType          = 'PROPERTY_CONFIRMED';
r2.journeyState       = 'PROPERTY_CONFIRMED';
r2.propertyId         = hwd.Id;
r2.propertyConfirmed  = true;

LogBookingEvent.log(new List<LogBookingEvent.Request>{ r2 });
System.debug('Smoke step 2 PASSED — PROPERTY_CONFIRMED logged');

// -- Step 3: DATE_CONFIRMED --
LogBookingEvent.Request r3 = new LogBookingEvent.Request();
r3.sessionId       = smokeSessionId;
r3.eventType       = 'DATE_CONFIRMED';
r3.journeyState    = 'DATE_CONFIRMED';
r3.checkInDate     = Date.today().addDays(30);
r3.checkOutDate    = Date.today().addDays(33);
r3.datesConfirmed  = true;

LogBookingEvent.log(new List<LogBookingEvent.Request>{ r3 });
System.debug('Smoke step 3 PASSED — DATE_CONFIRMED logged');

// -- Step 4: SUMMARY_REVIEWED --
LogBookingEvent.Request r4 = new LogBookingEvent.Request();
r4.sessionId        = smokeSessionId;
r4.eventType        = 'SUMMARY_REVIEWED';
r4.journeyState     = 'SUMMARY_REVIEW';
r4.adults           = 2;
r4.children         = 0;
r4.rooms            = 1;
r4.roomTypeCode     = 'DELUXE_KING';
r4.summaryReviewed  = true;

LogBookingEvent.log(new List<LogBookingEvent.Request>{ r4 });
System.debug('Smoke step 4 PASSED — SUMMARY_REVIEWED logged');

// -- Step 5: BuildIBEUrl (hotelId is null in seed — should be absent) --
BuildIBEUrl.Request ibeReq = new BuildIBEUrl.Request();
ibeReq.bookingSessionId = sessionId;

List<BuildIBEUrl.Response> ibeResp = BuildIBEUrl.build(
    new List<BuildIBEUrl.Request>{ ibeReq }
);
System.assertEquals(1, ibeResp.size(), 'Step 5: expected 1 IBE response');
String ibeUrl = ibeResp[0].ibeUrl;
System.assert(!String.isBlank(ibeUrl), 'Step 5: IBE URL must not be blank');
System.assert(!ibeUrl.contains('hotelId='),
    'Step 5 CRITICAL: hotelId param must be absent when HR_SHR_Hotel_ID__c is null. URL: ' + ibeUrl);
System.assert(ibeUrl.contains('propertyCode=HWD'),
    'Step 5: propertyCode=HWD must be in URL. URL: ' + ibeUrl);
System.debug('Smoke step 5 PASSED — IBE URL: ' + ibeUrl);

// -- Step 6: Verify session record state --
HR_Booking_Session__c session = [
    SELECT HR_Journey_State__c, HR_Property_Confirmed__c, HR_Dates_Confirmed__c,
           HR_Summary_Reviewed__c, HR_IBE_Handoff_URL__c, HR_Check_In_Date__c,
           HR_Property__r.HR_Property_Code__c
    FROM   HR_Booking_Session__c
    WHERE  Id = :sessionId
];
System.assertEquals('SUMMARY_REVIEW',  session.HR_Journey_State__c,     'Step 6: journey state mismatch');
System.assertEquals(true,              session.HR_Property_Confirmed__c, 'Step 6: property gate not set');
System.assertEquals(true,             session.HR_Dates_Confirmed__c,    'Step 6: dates gate not set');
System.assertEquals(true,             session.HR_Summary_Reviewed__c,   'Step 6: summary gate not set');
System.assertEquals('HWD',            session.HR_Property__r.HR_Property_Code__c, 'Step 6: property code mismatch');
System.assertNotEquals(null,          session.HR_IBE_Handoff_URL__c,    'Step 6: IBE URL not persisted');
System.debug('Smoke step 6 PASSED — session state verified');

// -- Step 7: Count events --
Integer eventCount = [
    SELECT COUNT() FROM HR_Booking_Event__c WHERE HR_Booking_Session__c = :sessionId
];
System.assertEquals(4, eventCount, 'Step 7: expected 4 events (started, prop, date, summary)');
System.debug('Smoke step 7 PASSED — ' + eventCount + ' events recorded');

// -- Cleanup smoke session --
delete [SELECT Id FROM HR_Booking_Event__c WHERE HR_Booking_Session__c = :sessionId];
delete [SELECT Id FROM HR_Booking_Session__c WHERE Id = :sessionId];
System.debug('Smoke cleanup DONE');

System.debug('ALL SMOKE TESTS PASSED');
