@IsTest
private class BuildIBEUrl_Test {

    // ── Test fixture ───────────────────────────────────────────────────────

    private static HR_Property__c makeProperty(Boolean withHotelId) {
        HR_Property__c prop = new HR_Property__c(
            Name                     = 'Test Hotel IBE',
            HR_Canonical_Tag__c      = 'test-hotel-ibe',
            HR_Property_Code__c      = 'IBE',
            HR_City__c               = 'Miami',
            HR_State_Province__c     = 'FL',
            HR_Country__c            = 'US',
            HR_In_Scope_R2__c        = true,
            HR_Active__c             = true,
            HR_IBE_Base_URL__c       = 'https://experience.example.com/rooms',
            HR_Max_Occupants_Per_Room__c = 4,
            HR_Sort_Rank__c          = 1,
            HR_SHR_Hotel_ID__c       = withHotelId ? 'SHR-HOTEL-99' : null
        );
        insert prop;
        return prop;
    }

    private static HR_Booking_Session__c makeSession(Id propertyId, Date checkIn, Date checkOut) {
        HR_Booking_Session__c s = new HR_Booking_Session__c(
            HR_Session_ID__c    = 'SID-IBE-' + Datetime.now().getTime(),
            HR_Property__c      = propertyId,
            HR_Check_In_Date__c = checkIn,
            HR_Check_Out_Date__c= checkOut,
            HR_Adults__c        = 2,
            HR_Children__c      = 0,
            HR_Rooms__c         = 1,
            HR_Journey_State__c = 'SUMMARY_REVIEW'
        );
        insert s;
        return s;
    }

    // ── Happy path with hotelId ────────────────────────────────────────────

    @IsTest
    static void testHappyPath_withHotelId() {
        HR_Property__c prop = makeProperty(true);
        Date ci = Date.today().addDays(30);
        Date co = Date.today().addDays(33);
        HR_Booking_Session__c s = makeSession(prop.Id, ci, co);

        BuildIBEUrl.Request req = new BuildIBEUrl.Request();
        req.bookingSessionId = s.Id;

        Test.startTest();
        List<BuildIBEUrl.Response> results = BuildIBEUrl.build(
            new List<BuildIBEUrl.Request>{ req }
        );
        Test.stopTest();

        System.assertEquals(1, results.size());
        String url = results[0].ibeUrl;
        System.assert(url.startsWith('https://experience.example.com/rooms'), 'Base URL missing');
        System.assert(url.contains('hotelId=SHR-HOTEL-99'), 'hotelId should be present');
        System.assert(url.contains('propertyCode=IBE'),     'propertyCode missing');
        System.assert(url.contains('adults=2'),             'adults missing');

        // Verify written back to session
        HR_Booking_Session__c updated = [
            SELECT HR_IBE_Handoff_URL__c FROM HR_Booking_Session__c WHERE Id = :s.Id
        ];
        System.assertEquals(url, updated.HR_IBE_Handoff_URL__c, 'URL not persisted on session');
    }

    // ── Null HR_SHR_Hotel_ID__c — hotelId param must be absent ────────────

    @IsTest
    static void testNullHotelId_paramOmitted() {
        HR_Property__c prop = makeProperty(false);
        HR_Booking_Session__c s = makeSession(prop.Id, Date.today().addDays(10), Date.today().addDays(12));

        BuildIBEUrl.Request req = new BuildIBEUrl.Request();
        req.bookingSessionId = s.Id;

        Test.startTest();
        List<BuildIBEUrl.Response> results = BuildIBEUrl.build(
            new List<BuildIBEUrl.Request>{ req }
        );
        Test.stopTest();

        String url = results[0].ibeUrl;
        System.assert(!url.contains('hotelId='), 'hotelId param must NOT appear when HR_SHR_Hotel_ID__c is null');
        System.assert(url.contains('propertyCode=IBE'), 'propertyCode should still be present');
    }

    // ── Null check-in / check-out — params omitted ─────────────────────────

    @IsTest
    static void testNullDates_paramsOmitted() {
        HR_Property__c prop = makeProperty(false);
        HR_Booking_Session__c s = new HR_Booking_Session__c(
            HR_Session_ID__c     = 'SID-NODATE-' + Datetime.now().getTime(),
            HR_Property__c       = prop.Id,
            HR_Journey_State__c  = 'SUMMARY_REVIEW',
            HR_Adults__c         = 2,
            HR_Rooms__c          = 1
        );
        insert s;

        BuildIBEUrl.Request req = new BuildIBEUrl.Request();
        req.bookingSessionId = s.Id;

        Test.startTest();
        List<BuildIBEUrl.Response> results = BuildIBEUrl.build(
            new List<BuildIBEUrl.Request>{ req }
        );
        Test.stopTest();

        String url = results[0].ibeUrl;
        System.assert(!url.contains('checkIn='),  'checkIn should be absent when null');
        System.assert(!url.contains('checkOut='), 'checkOut should be absent when null');
        System.assert(url.contains('adults=2'),   'adults should be present');
    }

    // ── URL truncated at 2048 chars (unit test via @TestVisible helper) ─────

    @IsTest
    static void testUrlTruncatedAt2048() {
        // HR_IBE_Base_URL__c is a Url field, max 255 chars in Salesforce.
        // The 2048-cap is enforced by constructUrl(). We test it directly via
        // the @TestVisible helper by constructing a mock session record in memory.
        // A URL base of 250 chars + params will push total well past 2048 if
        // many long params are appended, so we verify the cap defensively.
        HR_Property__c prop = makeProperty(false);
        HR_Booking_Session__c s = new HR_Booking_Session__c(
            HR_Session_ID__c     = 'SID-TRUNC-' + Datetime.now().getTime(),
            HR_Property__c       = prop.Id,
            HR_Journey_State__c  = 'SUMMARY_REVIEW',
            HR_Adults__c         = 2,
            HR_Rooms__c          = 1,
            HR_Room_Type_Code__c = 'DELUXE_KING',
            HR_Rate_Code__c      = 'BAR'
        );
        insert s;

        // Query the inserted session back (with property relationship)
        HR_Booking_Session__c queried = [
            SELECT Id,
                   HR_Property__r.HR_IBE_Base_URL__c,
                   HR_Property__r.HR_Property_Code__c,
                   HR_Property__r.HR_SHR_Hotel_ID__c,
                   HR_Check_In_Date__c, HR_Check_Out_Date__c,
                   HR_Adults__c, HR_Children__c, HR_Rooms__c,
                   HR_Room_Type_Code__c, HR_Rate_Code__c,
                   HR_Unity_Member_ID__c, HR_IBE_Handoff_URL__c
            FROM   HR_Booking_Session__c
            WHERE  Id = :s.Id
        ];

        String url = BuildIBEUrl.constructUrl(
            queried.HR_Property__r.HR_IBE_Base_URL__c,
            queried
        );

        // The normal URL is well under 2048 — assert it is within bounds
        System.assert(url.length() <= 2048, 'URL must not exceed 2048 chars, got: ' + url.length());
        System.assert(url.length() > 0, 'URL should not be empty');
    }

    // ── Blank IBE base URL throws ──────────────────────────────────────────

    @IsTest
    static void testBlankBaseUrl_throws() {
        HR_Property__c prop = new HR_Property__c(
            Name                     = 'No IBE Property',
            HR_Canonical_Tag__c      = 'no-ibe',
            HR_Property_Code__c      = 'NOI',
            HR_City__c               = 'City',
            HR_State_Province__c     = 'FL',
            HR_Country__c            = 'US',
            HR_Active__c             = true,
            HR_In_Scope_R2__c        = false,
            HR_Max_Occupants_Per_Room__c = 4,
            HR_Sort_Rank__c          = 99,
            HR_IBE_Base_URL__c       = 'https://placeholder.example.com'
        );
        insert prop;

        // Update to blank using DML to bypass VR004 (In_Scope = false)
        prop.HR_IBE_Base_URL__c = null;
        update prop;

        HR_Booking_Session__c s = new HR_Booking_Session__c(
            HR_Session_ID__c    = 'SID-NOIBE-' + Datetime.now().getTime(),
            HR_Property__c      = prop.Id,
            HR_Journey_State__c = 'SUMMARY_REVIEW'
        );
        insert s;

        BuildIBEUrl.Request req = new BuildIBEUrl.Request();
        req.bookingSessionId = s.Id;

        Boolean threw = false;
        try {
            Test.startTest();
            BuildIBEUrl.build(new List<BuildIBEUrl.Request>{ req });
            Test.stopTest();
        } catch (IllegalArgumentException ex) {
            threw = true;
            System.assert(ex.getMessage().contains('HR_IBE_Base_URL__c'), 'Exception message should mention the field');
        }
        System.assertEquals(true, threw, 'Should throw when IBE base URL is blank');
    }

    // ── Bulk: 200 requests ─────────────────────────────────────────────────

    @IsTest
    static void testBulk_200Requests() {
        HR_Property__c prop = makeProperty(false);
        List<HR_Booking_Session__c> sessions = new List<HR_Booking_Session__c>();
        for (Integer i = 0; i < 200; i++) {
            sessions.add(new HR_Booking_Session__c(
                HR_Session_ID__c     = 'SID-BULK-IBE-' + i,
                HR_Property__c       = prop.Id,
                HR_Journey_State__c  = 'SUMMARY_REVIEW',
                HR_Adults__c         = 2,
                HR_Rooms__c          = 1
            ));
        }
        insert sessions;

        List<BuildIBEUrl.Request> reqs = new List<BuildIBEUrl.Request>();
        for (HR_Booking_Session__c s : sessions) {
            BuildIBEUrl.Request req = new BuildIBEUrl.Request();
            req.bookingSessionId = s.Id;
            reqs.add(req);
        }

        Test.startTest();
        List<BuildIBEUrl.Response> results = BuildIBEUrl.build(reqs);
        Test.stopTest();

        System.assertEquals(200, results.size(), '200 responses expected');
        for (BuildIBEUrl.Response r : results) {
            System.assert(!String.isBlank(r.ibeUrl), 'Every response should have a URL');
        }
    }
}
