global class MockUnityLookup {

    global class Request {
        @InvocableVariable(label='Email' required=false)
        global String email;

        @InvocableVariable(label='First Name' required=false)
        global String firstName;

        @InvocableVariable(label='Last Name' required=false)
        global String lastName;
    }

    global class Response {
        @InvocableVariable global String memberId;
        @InvocableVariable global String tier;
        @InvocableVariable global String nextTier;
        @InvocableVariable global Integer totalPoints;
        @InvocableVariable global Integer tierCredits;
    }

    @InvocableMethod(label='Mock Unity Lookup' description='Returns canned Unity loyalty data by email prefix')
    global static List<Response> lookupMember(List<Request> requests) {
        List<Response> results = new List<Response>();
        for (Request req : requests) {
            results.add(buildResponse(req.email));
        }
        return results;
    }

    private static Response buildResponse(String email) {
        Response res = new Response();
        String prefix = (String.isNotBlank(email) && email.contains('@'))
            ? email.substringBefore('@').toLowerCase()
            : '';

        if (prefix.startsWith('diamond') || prefix.startsWith('vip')) {
            res.memberId    = 'MOCK-DIAM-001';
            res.tier        = 'Diamond';
            res.nextTier    = 'Diamond';
            res.totalPoints = 120000;
            res.tierCredits = 65000;
        } else if (prefix.startsWith('plat')) {
            res.memberId    = 'MOCK-PLAT-001';
            res.tier        = 'Platinum';
            res.nextTier    = 'Diamond';
            res.totalPoints = 55000;
            res.tierCredits = 22000;
        } else if (prefix.startsWith('gold')) {
            res.memberId    = 'MOCK-GOLD-001';
            res.tier        = 'Gold';
            res.nextTier    = 'Platinum';
            res.totalPoints = 15000;
            res.tierCredits = 8000;
        } else {
            res.memberId    = 'MOCK-DEFAULT-001';
            res.tier        = 'Gold';
            res.nextTier    = 'Platinum';
            res.totalPoints = 10000;
            res.tierCredits = 5000;
        }
        return res;
    }
}
