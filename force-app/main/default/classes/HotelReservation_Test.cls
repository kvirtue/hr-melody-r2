@IsTest
private class HotelReservation_Test {

    private static HR_Property__c makeProperty(String name, String code, Integer sortRank, Boolean inScope) {
        HR_Property__c prop = new HR_Property__c(
            Name                         = name,
            HR_Canonical_Tag__c          = 'tst-' + code.toLowerCase(),
            HR_Property_Code__c          = code,
            HR_City__c                   = 'Hollywood, FL',
            HR_State_Province__c         = 'FL',
            HR_Country__c                = 'US',
            HR_In_Scope_R2__c            = inScope,
            HR_Unity_Participating__c    = true,
            HR_Active__c                 = true,
            HR_Sort_Rank__c              = sortRank,
            HR_Max_Occupants_Per_Room__c = 4,
            HR_IBE_Base_URL__c           = 'https://example.com/ibe'
        );
        insert prop;
        return prop;
    }

    @TestSetup
    static void setup() {
        makeProperty('Test Property Alpha', 'TSTA', 1, true);
        makeProperty('Test Property Beta',  'TSTB', 2, true);
    }

    @IsTest
    static void testFindHotels_returnsCarouselDTOWithInScopeProperties() {
        HotelRequest req = new HotelRequest(
            Date.today().addDays(10),
            Date.today().addDays(13),
            'Hollywood'
        );

        Test.startTest();
        List<HotelReservation.Response> resp = HotelReservation.findHotels(
            new List<HotelRequest>{ req }
        );
        Test.stopTest();

        System.assertEquals(1, resp.size(), 'Invocable should return one Response');
        HotelReservation.Response r = resp[0];
        System.assertEquals(true, r.success, 'success should be true');
        System.assertNotEquals(null, r.hotels, 'hotels DTO must be present');
        System.assert(String.isNotBlank(r.hotels.hotelsJSON), 'hotelsJSON payload must be populated');

        Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(r.hotels.hotelsJSON);
        List<Object> hotels = (List<Object>) parsed.get('hotels');
        System.assert(hotels.size() >= 2, 'Expected at least 2 in-scope hotels in payload');

        Set<String> names = new Set<String>();
        for (Object h : hotels) {
            Map<String, Object> hotel = (Map<String, Object>) h;
            names.add((String) hotel.get('name'));
        }
        System.assert(names.contains('Test Property Alpha'), 'Alpha missing from carousel payload');
        System.assert(names.contains('Test Property Beta'),  'Beta missing from carousel payload');
    }

    @IsTest
    static void testFindHotels_excludesOutOfScopeProperty() {
        HR_Property__c outOfScope = new HR_Property__c(
            Name                         = 'TST Out Of Scope Hotel',
            HR_Canonical_Tag__c          = 'tst-oos',
            HR_Property_Code__c          = 'TOOS',
            HR_City__c                   = 'Nowhere',
            HR_State_Province__c         = 'FL',
            HR_Country__c                = 'US',
            HR_In_Scope_R2__c            = false,
            HR_Unity_Participating__c    = true,
            HR_Active__c                 = true,
            HR_Sort_Rank__c              = 99,
            HR_Max_Occupants_Per_Room__c = 2,
            HR_IBE_Base_URL__c           = 'https://example.com/ibe'
        );
        insert outOfScope;

        HotelRequest req = new HotelRequest(Date.today(), Date.today().addDays(1), 'Nowhere');

        Test.startTest();
        List<HotelReservation.Response> resp = HotelReservation.findHotels(
            new List<HotelRequest>{ req }
        );
        Test.stopTest();

        Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(resp[0].hotels.hotelsJSON);
        List<Object> hotels = (List<Object>) parsed.get('hotels');
        for (Object h : hotels) {
            Map<String, Object> hotel = (Map<String, Object>) h;
            System.assertNotEquals('TST Out Of Scope Hotel', (String) hotel.get('name'), 'Out-of-scope property must not appear');
        }
    }

    @IsTest
    static void testFindHotels_hotelShapeIsCorrect() {
        HotelRequest req = new HotelRequest(Date.today(), Date.today().addDays(2), 'Hollywood');

        Test.startTest();
        List<HotelReservation.Response> resp = HotelReservation.findHotels(
            new List<HotelRequest>{ req }
        );
        Test.stopTest();

        Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(resp[0].hotels.hotelsJSON);
        List<Object> hotels = (List<Object>) parsed.get('hotels');
        System.assert(!hotels.isEmpty(), 'Hotel list must not be empty');
        for (Object h : hotels) {
            Map<String, Object> hotel = (Map<String, Object>) h;
            Map<String, Object> category = (Map<String, Object>) hotel.get('hotelCategory');
            System.assertEquals('casino', (String) category.get('star'), 'Badge should be casino');
            List<Object> rooms = (List<Object>) hotel.get('rooms');
            System.assertNotEquals(null, rooms, 'Rooms list must not be null');
            System.assertEquals(0, rooms.size(), 'Rooms list must be empty');
        }
    }
}
