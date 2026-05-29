@JsonAccess(serializable='always' deserializable='always')
global class RoomReservationItem {
    @InvocableVariable global String roomId;
    @InvocableVariable global String name;
    @InvocableVariable global String roomType;
    @InvocableVariable global String bedType;
    @InvocableVariable global String view;
    @InvocableVariable global Integer maxOccupancy;
    @InvocableVariable global String imageUrl;
    @InvocableVariable global Decimal barRate;
    @InvocableVariable global Decimal unityRate;
    @InvocableVariable global Boolean compEligible;
    @InvocableVariable global Integer sortRank;
}
