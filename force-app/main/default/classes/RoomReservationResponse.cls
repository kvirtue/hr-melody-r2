@JsonAccess(serializable='always' deserializable='always')
global class RoomReservationResponse {
    @InvocableVariable
    global List<RoomReservationItem> rooms;

    global RoomReservationResponse(List<RoomReservationItem> rooms) {
        this.rooms = rooms;
    }
}
