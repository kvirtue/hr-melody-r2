global class FindRoomsDirect {

    // Mirrors LookupPropertyId.DISPLAY_TO_SLUG — maps short display tokens to canonical slugs.
    // Property codes (HWD, TPA, …) are intentionally excluded — they resolve through
    // the HR_Property_Code__c OR clause without normalization.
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
        @InvocableVariable(label='Property Tag' required=true)
        global String propertyTag;

        @InvocableVariable(label='Check-in Date' required=false)
        global Date checkInDate;

        @InvocableVariable(label='Check-out Date' required=false)
        global Date checkOutDate;

        @InvocableVariable(label='Adults' required=false)
        global Integer adults;

        @InvocableVariable(label='Children' required=false)
        global Integer children;

        // 'bar' | 'member'
        @InvocableVariable(label='Rate Mode' description='bar or member' required=false)
        global String rateMode;
    }

    global class Response {
        @InvocableVariable(label='Room Carousel Card'
            description='Structured payload for the roomCarouselOutput LWC renderer.')
        global RoomCarouselDTO rooms;

        @InvocableVariable(label='Rooms Narrative'
            description='Schema stub — reserved for backward compatibility. Always null.')
        global String roomsNarrative;

        @InvocableVariable
        global Boolean success;

        @InvocableVariable
        global String message;
    }

    @InvocableMethod(label='Find Rooms Direct'
        description='Returns available rooms for a given property tag as a custom Lightning Type carousel.')
    global static List<Response> findRooms(List<Request> requests) {
        List<Response> responses = new List<Response>();

        if (requests == null || requests.isEmpty()) {
            Response empty = new Response();
            empty.rooms = new RoomCarouselDTO(JSON.serialize(new Map<String, Object>{ 'rooms' => new List<Object>() }));
            empty.success = true;
            empty.message = 'Empty request list.';
            responses.add(empty);
            return responses;
        }

        for (Request req : requests) {
            Response response = new Response();
            try {
                List<Map<String, Object>> roomMaps = buildRoomMaps(req);
                String payloadJson = JSON.serialize(new Map<String, Object>{ 'rooms' => roomMaps });

                response.rooms = new RoomCarouselDTO(payloadJson);
                response.success = true;
                response.message = 'Rooms retrieved successfully.';
                response.roomsNarrative = 'Carousel rendered with ' + roomMaps.size() + ' rooms for ' + req.propertyTag + '. STOP — do not call Find_Rooms_Direct again on this turn.';
            } catch (Exception e) {
                response.success = false;
                response.message = 'Error: ' + e.getMessage();
                response.rooms = new RoomCarouselDTO(
                    JSON.serialize(new Map<String, Object>{
                        'error' => e.getMessage(),
                        'rooms' => new List<Object>()
                    })
                );
            }
            responses.add(response);
        }
        return responses;
    }

    private static List<Map<String, Object>> buildRoomMaps(Request req) {
        String rawTag  = req.propertyTag;
        String tag     = normalizeTag(rawTag);
        // Keep the original input for the Name LIKE fallback so partial matches still work.
        String nameLike = (rawTag != null) ? '%' + rawTag + '%' : '%';
        List<HR_Property__c> props = [
            SELECT Id
            FROM   HR_Property__c
            WHERE  (HR_Canonical_Tag__c = :tag
                 OR HR_Property_Code__c = :tag
                 OR Name LIKE :nameLike)
            LIMIT  1
        ];
        if (props.isEmpty()) {
            return new List<Map<String, Object>>();
        }
        Id propertyId = props[0].Id;

        List<HR_Room__c> rooms = [
            SELECT Id, Name, HR_Room_Type_Code__c, HR_Bed_Type__c, HR_View__c,
                   HR_Max_Occupancy__c, HR_Sort_Rank__c, HR_Image_URL__c
            FROM   HR_Room__c
            WHERE  HR_Property__c = :propertyId
               AND HR_Active__c = true
            ORDER BY HR_Sort_Rank__c ASC NULLS LAST
        ];

        String rateMode = (req.rateMode == null) ? 'bar' : req.rateMode.toLowerCase();
        Boolean memberMode = 'member'.equalsIgnoreCase(rateMode);

        List<Map<String, Object>> items = new List<Map<String, Object>>();
        for (HR_Room__c room : rooms) {
            Integer sortRank = (room.HR_Sort_Rank__c != null) ? (Integer) room.HR_Sort_Rank__c : null;
            Decimal rankOffset = (room.HR_Sort_Rank__c != null) ? room.HR_Sort_Rank__c * 50 : 50;
            Decimal barRate   = (Decimal) Math.round(150 + rankOffset);
            Decimal unityRate = (barRate * 0.85).setScale(2, RoundingMode.HALF_UP);
            Boolean compEligible = memberMode && sortRank != null && sortRank == 1;

            items.add(new Map<String, Object>{
                'roomId'       => room.Id,
                'name'         => room.Name,
                'roomType'     => room.HR_Room_Type_Code__c,
                'bedType'      => room.HR_Bed_Type__c,
                'view'         => room.HR_View__c,
                'maxOccupancy' => (room.HR_Max_Occupancy__c != null) ? (Integer) room.HR_Max_Occupancy__c : null,
                'imageUrl'     => room.HR_Image_URL__c,
                'sortRank'     => sortRank,
                'barRate'      => barRate,
                'unityRate'    => unityRate,
                'compEligible' => compEligible
            });
        }

        // Member mode: comp-eligible rooms float to the top
        if (memberMode) {
            List<Map<String, Object>> comp    = new List<Map<String, Object>>();
            List<Map<String, Object>> nonComp = new List<Map<String, Object>>();
            for (Map<String, Object> item : items) {
                if (Boolean.valueOf(item.get('compEligible')) == true) {
                    comp.add(item);
                } else {
                    nonComp.add(item);
                }
            }
            items = comp;
            items.addAll(nonComp);
        }
        return items;
    }
}
