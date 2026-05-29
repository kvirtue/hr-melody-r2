@IsTest
private class LookupPropertyId_Test {

    @TestSetup
    static void makeData() {
        HR_Property__c prop = new HR_Property__c(
            Name                         = 'Hard Rock Hollywood',
            HR_Canonical_Tag__c          = 'Hollywood',
            HR_Property_Code__c          = 'HWD',
            HR_City__c                   = 'Hollywood, FL',
            HR_State_Province__c         = 'FL',
            HR_Country__c                = 'US',
            HR_Active__c                 = true,
            HR_In_Scope_R2__c            = true,
            HR_Unity_Participating__c    = true,
            HR_Sort_Rank__c              = 1,
            HR_Max_Occupants_Per_Room__c = 4,
            HR_IBE_Base_URL__c           = 'https://example.com/ibe'
        );
        insert prop;
    }

    @IsTest
    static void testLookupByCanonicalTag() {
        LookupPropertyId.Request req = new LookupPropertyId.Request();
        req.propertyTag = 'Hollywood';

        Test.startTest();
        List<LookupPropertyId.Response> results = LookupPropertyId.lookup(
            new List<LookupPropertyId.Request>{ req }
        );
        Test.stopTest();

        System.assertEquals(1, results.size(), 'Should return exactly one response');
        System.assertNotEquals('', results[0].propertyId, 'propertyId should be populated for canonical tag');
    }

    @IsTest
    static void testLookupByPropertyCode() {
        LookupPropertyId.Request req = new LookupPropertyId.Request();
        req.propertyTag = 'HWD';

        Test.startTest();
        List<LookupPropertyId.Response> results = LookupPropertyId.lookup(
            new List<LookupPropertyId.Request>{ req }
        );
        Test.stopTest();

        System.assertEquals(1, results.size(), 'Should return exactly one response');
        System.assertNotEquals('', results[0].propertyId, 'propertyId should be populated for property code');
    }

    @IsTest
    static void testLookupNotFound() {
        LookupPropertyId.Request req = new LookupPropertyId.Request();
        req.propertyTag = 'Nonexistent';

        Test.startTest();
        List<LookupPropertyId.Response> results = LookupPropertyId.lookup(
            new List<LookupPropertyId.Request>{ req }
        );
        Test.stopTest();

        System.assertEquals(1, results.size(), 'Should return exactly one response');
        System.assertEquals('', results[0].propertyId, 'propertyId should be empty when not found');
    }

    @IsTest
    static void testLookupBlankTag() {
        LookupPropertyId.Request req = new LookupPropertyId.Request();
        req.propertyTag = '';

        Test.startTest();
        List<LookupPropertyId.Response> results = LookupPropertyId.lookup(
            new List<LookupPropertyId.Request>{ req }
        );
        Test.stopTest();

        System.assertEquals(1, results.size(), 'Should return exactly one response for blank input');
        System.assert(String.isBlank(results[0].propertyId), 'propertyId should be null or empty for blank tag');
    }

    @IsTest
    static void testLookupEmptyList() {
        Test.startTest();
        List<LookupPropertyId.Response> results = LookupPropertyId.lookup(
            new List<LookupPropertyId.Request>()
        );
        Test.stopTest();

        System.assertEquals(1, results.size(), 'Should return exactly one response for empty list');
        System.assertNotEquals(null, results[0], 'Response object should not be null');
    }

    @IsTest
    static void testLookupNullList() {
        Test.startTest();
        List<LookupPropertyId.Response> results = LookupPropertyId.lookup(null);
        Test.stopTest();

        System.assertEquals(1, results.size(), 'Should return exactly one response for null input');
    }
}
