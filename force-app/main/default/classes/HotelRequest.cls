global class HotelRequest {

    @InvocableVariable(label='Check-in Date' description='The date when the guest will check in' required=false)
    global Date checkInDate;

    @InvocableVariable(label='Check-out Date' description='The date when the guest will check out' required=false)
    global Date checkOutDate;

    @InvocableVariable(label='City' description='The city where you want to find hotels' required=false)
    global String city;

    @InvocableVariable(label='Number of Guests' description='The number of guests (optional, defaults to 2)' required=false)
    global Integer numberOfGuests;

    @InvocableVariable(label='Room Type Preference' description='Preferred room type (Standard, Deluxe, Suite) - optional' required=false)
    global String roomTypePreference;

    @InvocableVariable(label='Max Price Per Night' description='Maximum price per night in USD (optional)' required=false)
    global Decimal maxPricePerNight;

    @InvocableVariable(label='Minimum Star Rating' description='Minimum hotel star rating (1-5) - optional' required=false)
    global Integer minStarRating;

    global HotelRequest() {}

    global HotelRequest(Date checkIn, Date checkOut, String cityName) {
        this.checkInDate = checkIn;
        this.checkOutDate = checkOut;
        this.city = cityName;
        this.numberOfGuests = 2;
    }

    global Boolean isValid() {
        return checkInDate != null
            && checkOutDate != null
            && String.isNotBlank(city)
            && checkOutDate > checkInDate;
    }

    global override String toString() {
        return JSON.serializePretty(this);
    }
}
