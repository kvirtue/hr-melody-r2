@IsTest
private class FindRoomsDirect_Test {

    // ── Fixture ────────────────────────────────────────────────────────────────

    private static HR_Property__c makeProperty() {
        HR_Property__c prop = new HR_Property__c(
            Name                         = 'Test Property Rooms',
            HR_Canonical_Tag__c          = 'test-property-rooms',
            HR_Property_Code__c          = 'TPR',
            HR_City__c                   = 'Miami, FL',
            HR_State_Province__c         = 'FL',
            HR_Country__c                = 'US',
            HR_In_Scope_R2__c            = true,
            HR_Unity_Participating__c    = true,
            HR_Active__c                 = true,
            HR_Sort_Rank__c              = 1,
            HR_Max_Occupants_Per_Room__c = 4,
            HR_IBE_Base_URL__c           = 'https://example.com/ibe'
        );
        insert prop;
        return prop;
    }

    private static HR_Room__c makeRoom(Id propId, String name, Integer sortRank) {
        HR_Room__c room = new HR_Room__c(
            Name                  = name,
            HR_Property__c        = propId,
            HR_Active__c          = true,
            HR_Room_Type_Code__c  = 'STANDARD',
            HR_Bed_Type__c        = 'King',
            HR_View__c            = 'Ocean',
            HR_Max_Occupancy__c   = 2,
            HR_Sort_Rank__c       = sortRank,
            HR_Image_URL__c       = 'https://example.com/room' + sortRank + '.jpg'
        );
        insert room;
        return room;
    }

    @TestSetup
    static void setup() {
        HR_Property__c prop = makeProperty();
        makeRoom(prop.Id, 'Standard King', 1);
        makeRoom(prop.Id, 'Deluxe Double', 2);
        makeRoom(prop.Id, 'Suite Ocean',   3);
    }

    @SuppressWarnings('PMD.ApexUnitTestClassShouldHaveAsserts')
    private static List<Object> roomsFromResponse(FindRoomsDirect.Response resp) {
        System.assertNotEquals(null, resp.rooms, 'Response.rooms (DTO) should be populated');
        System.assertNotEquals(null, resp.rooms.roomsJSON, 'DTO.roomsJSON should not be null');
        Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(resp.rooms.roomsJSON);
        return (List<Object>) parsed.get('rooms');
    }

    // ── Bar mode: 3 rooms returned, none comp-eligible ─────────────────────────

    @IsTest
    static void testFindRooms_barMode_returnsAllRooms() {
        FindRoomsDirect.Request req = new FindRoomsDirect.Request();
        req.propertyTag = 'test-property-rooms';
        req.rateMode    = 'bar';

        Test.startTest();
        List<FindRoomsDirect.Response> resp = FindRoomsDirect.findRooms(
            new List<FindRoomsDirect.Request>{ req }
        );
        Test.stopTest();

        System.assertEquals(1, resp.size(), 'Invocable should return one Response wrapper');
        System.assertEquals(true, resp[0].success, 'success flag should be true');
        List<Object> results = roomsFromResponse(resp[0]);
        System.assertEquals(3, results.size(), 'Expected 3 rooms');

        for (Object o : results) {
            Map<String, Object> item = (Map<String, Object>) o;
            System.assertEquals(false, item.get('compEligible'), 'Bar mode: no comp-eligible rooms');
            System.assert(((Decimal) item.get('barRate')) > 0,   'barRate should be positive');
            System.assert(((Decimal) item.get('unityRate')) > 0, 'unityRate should be positive');
            System.assert(
                ((Decimal) item.get('unityRate')) < ((Decimal) item.get('barRate')),
                'Unity rate should be lower than bar rate'
            );
        }
    }

    // ── Member mode: sort-rank-1 room is comp-eligible and first ──────────────

    @IsTest
    static void testFindRooms_memberMode_compRoomFirst() {
        FindRoomsDirect.Request req = new FindRoomsDirect.Request();
        req.propertyTag = 'TPR'; // property code lookup
        req.rateMode    = 'member';

        Test.startTest();
        List<FindRoomsDirect.Response> resp = FindRoomsDirect.findRooms(
            new List<FindRoomsDirect.Request>{ req }
        );
        Test.stopTest();

        List<Object> results = roomsFromResponse(resp[0]);
        System.assertEquals(3, results.size(), 'Expected 3 rooms');

        Map<String, Object> first = (Map<String, Object>) results[0];
        System.assertEquals(true, first.get('compEligible'), 'Sort-rank-1 room must be comp-eligible in member mode');
        System.assertEquals(1,    first.get('sortRank'),     'Comp-eligible room must sort first');

        for (Integer i = 1; i < results.size(); i++) {
            Map<String, Object> r = (Map<String, Object>) results[i];
            System.assertEquals(false, r.get('compEligible'), 'Only rank-1 room is comp-eligible');
        }
    }

    // ── Unknown property tag: empty list, no exception ────────────────────────

    @IsTest
    static void testFindRooms_unknownPropertyTag_returnsEmpty() {
        FindRoomsDirect.Request req = new FindRoomsDirect.Request();
        req.propertyTag = 'DOES-NOT-EXIST';
        req.rateMode    = 'bar';

        Test.startTest();
        List<FindRoomsDirect.Response> resp = FindRoomsDirect.findRooms(
            new List<FindRoomsDirect.Request>{ req }
        );
        Test.stopTest();

        List<Object> results = roomsFromResponse(resp[0]);
        System.assertEquals(0, results.size(), 'Unknown property → empty rooms list');
    }

    // ── Empty request list: safe empty response ───────────────────────────────

    @IsTest
    static void testFindRooms_emptyInput_returnsEmpty() {
        Test.startTest();
        List<FindRoomsDirect.Response> resp = FindRoomsDirect.findRooms(
            new List<FindRoomsDirect.Request>()
        );
        Test.stopTest();

        System.assertEquals(1, resp.size(), 'Empty input should still return one safe Response');
        List<Object> results = roomsFromResponse(resp[0]);
        System.assertEquals(0, results.size(), 'Empty input → empty rooms list');
    }
}
