@IsTest
private class MockUnityLookup_Test {

    private static MockUnityLookup.Response lookup(String email) {
        MockUnityLookup.Request req = new MockUnityLookup.Request();
        req.email = email;
        return MockUnityLookup.lookupMember(new List<MockUnityLookup.Request>{ req })[0];
    }

    @IsTest
    static void testGoldPrefix() {
        Test.startTest();
        MockUnityLookup.Response res = lookup('gold.member@example.com');
        Test.stopTest();

        System.assertEquals('Gold',     res.tier,        'gold prefix → Gold tier');
        System.assertEquals('Platinum', res.nextTier,    'gold next tier is Platinum');
        System.assertEquals(15000,      res.totalPoints, 'gold total points');
        System.assertEquals(8000,       res.tierCredits, 'gold tier credits');
        System.assertEquals('MOCK-GOLD-001', res.memberId);
    }

    @IsTest
    static void testPlatPrefix() {
        Test.startTest();
        MockUnityLookup.Response res = lookup('platinum.vip@example.com');
        Test.stopTest();

        System.assertEquals('Platinum', res.tier,        'plat prefix → Platinum tier');
        System.assertEquals('Diamond',  res.nextTier,    'plat next tier is Diamond');
        System.assertEquals(55000,      res.totalPoints, 'plat total points');
        System.assertEquals(22000,      res.tierCredits, 'plat tier credits');
        System.assertEquals('MOCK-PLAT-001', res.memberId);
    }

    @IsTest
    static void testDiamondPrefix() {
        Test.startTest();
        MockUnityLookup.Response res = lookup('diamond.elite@example.com');
        Test.stopTest();

        System.assertEquals('Diamond', res.tier,        'diamond prefix → Diamond tier');
        System.assertEquals('Diamond', res.nextTier,    'diamond stays at Diamond');
        System.assertEquals(120000,    res.totalPoints, 'diamond total points');
        System.assertEquals(65000,     res.tierCredits, 'diamond tier credits');
        System.assertEquals('MOCK-DIAM-001', res.memberId);
    }

    @IsTest
    static void testVipPrefix() {
        Test.startTest();
        MockUnityLookup.Response res = lookup('vip.user@example.com');
        Test.stopTest();

        System.assertEquals('Diamond', res.tier, 'vip prefix → Diamond tier');
        System.assertEquals('MOCK-DIAM-001', res.memberId);
    }

    @IsTest
    static void testUnknownPrefix_defaultsToGold() {
        Test.startTest();
        MockUnityLookup.Response res = lookup('unknown.guest@example.com');
        Test.stopTest();

        System.assertEquals('Gold',     res.tier,        'unknown prefix defaults to Gold');
        System.assertEquals('Platinum', res.nextTier,    'default next tier is Platinum');
        System.assertEquals(10000,      res.totalPoints, 'default total points');
        System.assertEquals(5000,       res.tierCredits, 'default tier credits');
        System.assertEquals('MOCK-DEFAULT-001', res.memberId);
    }

    @IsTest
    static void testBulk_multipleRequests() {
        List<MockUnityLookup.Request> reqs = new List<MockUnityLookup.Request>();
        for (String email : new List<String>{
            'gold@a.com', 'platinum@b.com', 'diamond@c.com', 'other@d.com'
        }) {
            MockUnityLookup.Request r = new MockUnityLookup.Request();
            r.email = email;
            reqs.add(r);
        }

        Test.startTest();
        List<MockUnityLookup.Response> results = MockUnityLookup.lookupMember(reqs);
        Test.stopTest();

        System.assertEquals(4, results.size(), 'Bulk: 4 in → 4 out');
        System.assertEquals('Gold',     results[0].tier);
        System.assertEquals('Platinum', results[1].tier);
        System.assertEquals('Diamond',  results[2].tier);
        System.assertEquals('Gold',     results[3].tier);
    }
}
