@JsonAccess(serializable='always' deserializable='always')
global class RoomReservationRequest {
    @InvocableVariable(label='Property Tag' required=false)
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
