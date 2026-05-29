@JsonAccess(serializable='always' deserializable='always')
global class HotelReservation {

    global class Response {
        @InvocableVariable(label='Hotel Carousel'
            description='Structured payload for the hotelCarouselOutput LWC renderer.')
        global HotelCarouselDTO hotels;

        @InvocableVariable(label='Hotels Narrative'
            description='Schema stub — reserved for backward compatibility. Always null.')
        global String hotelsNarrative;

        @InvocableVariable
        global Boolean success;

        @InvocableVariable
        global String message;
    }

    @InvocableMethod(label='Find Hotels' description='Returns active Hard Rock properties as a hotel carousel CLT.')
    global static List<Response> findHotels(List<HotelRequest> requests) {
        List<Response> responses = new List<Response>();

        try {
            List<Map<String, Object>> hotelMaps = buildHotelMaps();
            String payloadJson = JSON.serialize(new Map<String, Object>{ 'hotels' => hotelMaps });

            Response response = new Response();
            response.hotels = new HotelCarouselDTO(payloadJson);
            response.success = true;
            response.message = 'Hotels retrieved successfully.';
            response.hotelsNarrative = 'Carousel rendered with ' + hotelMaps.size() + ' Hard Rock properties. STOP — do not call Find_Hotels again on this turn.';
            responses.add(response);
        } catch (Exception e) {
            Response response = new Response();
            response.hotels = new HotelCarouselDTO(
                JSON.serialize(new Map<String, Object>{
                    'error' => e.getMessage(),
                    'hotels' => new List<Object>()
                })
            );
            response.success = false;
            response.message = 'Error: ' + e.getMessage();
            responses.add(response);
        }

        return responses;
    }

    private static List<Map<String, Object>> buildHotelMaps() {
        List<HR_Property__c> properties = [
            SELECT Id, Name, HR_Property_Code__c, HR_City__c,
                   HR_Allows_Children__c, HR_Unity_Participating__c, HR_Image_URL__c
            FROM   HR_Property__c
            WHERE  HR_In_Scope_R2__c = true
               AND HR_Active__c = true
            ORDER BY HR_Sort_Rank__c ASC NULLS LAST
        ];

        List<Map<String, Object>> items = new List<Map<String, Object>>();
        for (HR_Property__c prop : properties) {
            items.add(new Map<String, Object>{
                'id'                 => prop.Id,
                'name'               => prop.Name,
                'propertyCode'       => prop.HR_Property_Code__c,
                'city'               => prop.HR_City__c,
                'address'            => prop.HR_City__c,
                'allowsChildren'     => prop.HR_Allows_Children__c,
                'unityParticipating' => prop.HR_Unity_Participating__c,
                'imageUrl'           => prop.HR_Image_URL__c,
                'hotelCategory'      => new Map<String, Object>{ 'star' => 'casino' },
                'rooms'              => new List<Object>()
            });
        }
        return items;
    }
}
