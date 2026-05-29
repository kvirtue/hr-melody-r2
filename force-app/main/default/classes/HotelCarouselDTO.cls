@JsonAccess(serializable='always' deserializable='always')
global class HotelCarouselDTO {

    @AuraEnabled
    global String hotelsJSON;

    global HotelCarouselDTO(String hotelsJSON) {
        this.hotelsJSON = hotelsJSON;
    }

    global HotelCarouselDTO() {
        this.hotelsJSON = '';
    }
}
