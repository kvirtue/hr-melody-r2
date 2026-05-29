@JsonAccess(serializable='always' deserializable='always')
global class RoomCarouselDTO {

    @AuraEnabled
    global String roomsJSON;

    global RoomCarouselDTO(String roomsJSON) {
        this.roomsJSON = roomsJSON;
    }

    global RoomCarouselDTO() {
        this.roomsJSON = '';
    }
}
