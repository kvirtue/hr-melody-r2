/**
 * LookupPropertyId
 * Invocable action for Harmony agent BookingOrchestrator.
 * Resolves a canonical property tag (HR_Canonical_Tag__c or HR_Property_Code__c)
 * to the HR_Property__c record Id so the agent never asks the LLM to produce an
 * 18-character Salesforce Id through slot-filling.
 *
 * Target in .agent file: apex://LookupPropertyId
 */
global class LookupPropertyId {

    // Maps display tokens the agent uses (short names, codes) to canonical slug values
    // stored in HR_Canonical_Tag__c. Required because some property Names don't contain
    // the display token (e.g. Immokalee → "Seminole Casino Coconut Creek").
    // Maps display-name tokens (what the agent says) to canonical slugs stored in
    // HR_Canonical_Tag__c. Property codes (HWD, TPA, …) are intentionally excluded —
    // they resolve through the HR_Property_Code__c OR clause without normalization.
    private static final Map<String,String> DISPLAY_TO_SLUG = new Map<String,String>{
        'hollywood'     => 'hard-rock-hollywood',
        'tampa'         => 'hard-rock-tampa',
        'immokalee'     => 'hard-rock-immokalee',
        'brighton bay'  => 'hard-rock-brighton-bay',
        'brighton'      => 'hard-rock-brighton-bay',
        'bristol'       => 'hard-rock-bristol',
        'ottawa'        => 'hard-rock-ottawa',
        'atlantic city' => 'hard-rock-atlantic-city',
        'atlantic'      => 'hard-rock-atlantic-city'
    };

    private static String normalizeTag(String tag) {
        if (tag == null) return null;
        String resolved = DISPLAY_TO_SLUG.get(tag.toLowerCase().trim());
        return resolved != null ? resolved : tag;
    }

    global class Request {
        @InvocableVariable(label='Property Tag' description='Canonical tag or property code, e.g. Hollywood or HWD.' required=true)
        global String propertyTag;
    }

    global class Response {
        @InvocableVariable(label='Property Id' description='HR_Property__c record Id, or empty string when not found.')
        global String propertyId;
    }

    @InvocableMethod(
        label='Lookup Property ID'
        description='Returns the HR_Property__c record Id for a given canonical property tag or property code.'
        callout=false
    )
    global static List<Response> lookup(List<Request> requests) {
        List<Response> results = new List<Response>();

        if (requests == null || requests.isEmpty()) {
            results.add(new Response());
            return results;
        }

        String tag = normalizeTag(requests[0].propertyTag);
        if (String.isBlank(tag)) {
            results.add(new Response());
            return results;
        }

        // Match on canonical tag first (deterministic after normalization), then property
        // code, then a partial Name match as a final fallback.
        String nameLike = '%' + requests[0].propertyTag + '%';
        List<HR_Property__c> props = [
            SELECT Id
            FROM   HR_Property__c
            WHERE  (HR_Canonical_Tag__c = :tag
                 OR HR_Property_Code__c = :tag
                 OR Name LIKE :nameLike)
               AND HR_Active__c = true
            LIMIT  1
        ];

        Response res = new Response();
        res.propertyId = props.isEmpty() ? '' : props[0].Id;
        results.add(res);
        return results;
    }
}
