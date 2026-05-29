import { LightningElement, api, track } from 'lwc';

const APEX_FIELD = 'hotelsJSON';
const NESTED_CONTAINER = 'hotels';

const BUILDER_FALLBACK = JSON.stringify({
    hotels: [
        {
            id: 'preview-1',
            name: 'Hard Rock Hotel Hollywood',
            city: 'Hollywood',
            address: 'Hollywood, FL',
            propertyCode: 'Hollywood',
            allowsChildren: true,
            unityParticipating: true,
            imageUrl: '',
            hotelCategory: { star: 'casino' },
            rooms: []
        }
    ]
});

function peelValueWrapper(obj) {
    if (obj && typeof obj === 'object' && !Array.isArray(obj)) {
        const keys = Object.keys(obj);
        if (keys.length === 1 && keys[0] === 'value' && obj.value && typeof obj.value === 'object') {
            return obj.value;
        }
    }
    return obj;
}

function parseAndNormalize(str) {
    if (typeof str !== 'string' || !str.trim()) return null;
    try {
        const parsed = JSON.parse(str);
        return peelValueWrapper(parsed);
    } catch {
        return null;
    }
}

function unwrapEnvelope(raw) {
    if (raw == null) return null;

    if (typeof raw === 'string') {
        return parseAndNormalize(raw);
    }

    if (typeof raw !== 'object') return null;

    const peeled = peelValueWrapper(raw);

    // Shape A: { hotelsJSON: "..." }
    if (peeled && APEX_FIELD in peeled) {
        return parseAndNormalize(peeled[APEX_FIELD]);
    }

    // Shape B: { hotels: { hotelsJSON: "..." } }
    const nested = peeled && peeled[NESTED_CONTAINER];
    if (nested && typeof nested === 'object' && APEX_FIELD in nested) {
        return parseAndNormalize(nested[APEX_FIELD]);
    }

    // Shape C: already a normalized payload object { hotels: [...] }
    return peeled;
}

export default class HotelCarouselOutput extends LightningElement {
    @track _data = null;
    @track errorMessage = '';

    _rawValue;

    @api
    get value() {
        return this._rawValue;
    }
    set value(v) {
        this._rawValue = v;
        this._applyValue(v);
        if (this.isConnected) {
            try { this.connectedCallback(); } catch (err) { /* guard re-hydrate */ }
        }
    }

    connectedCallback() {
        if (this._data == null && this._rawValue == null) {
            this._applyFallback();
        }
    }

    _applyValue(v) {
        try {
            const unwrapped = unwrapEnvelope(v);
            if (unwrapped == null) {
                this._applyFallback();
                return;
            }
            if (unwrapped.error) {
                this.errorMessage = unwrapped.error;
                this._data = null;
                return;
            }
            this._data = unwrapped;
            this.errorMessage = '';
        } catch (e) {
            console.error('HotelCarouselOutput _applyValue error:', e);
            this.errorMessage = 'Error loading hotel carousel';
            this._data = null;
        }
    }

    _applyFallback() {
        try {
            this._data = JSON.parse(BUILDER_FALLBACK);
            this.errorMessage = '';
        } catch {
            this._data = null;
        }
    }

    get hotels() {
        const list = (this._data && Array.isArray(this._data.hotels)) ? this._data.hotels : [];
        return list.map((hotel, index) => ({
            ...hotel,
            id: hotel.id ?? hotel.Id ?? `hotel-${index}`,
            name: hotel.name ?? hotel.Name ?? hotel.hotelName ?? 'Unnamed Hotel',
            address: hotel.address ?? hotel.Address ?? hotel.city ?? hotel.City,
            hotelCategory: hotel.hotelCategory ?? hotel.HotelCategory ?? { star: hotel.star ?? hotel.Star },
            rooms: Array.isArray(hotel.rooms) ? hotel.rooms : (Array.isArray(hotel.Rooms) ? hotel.Rooms : []),
            imageUrl: hotel.imageUrl ?? hotel.ImageUrl ?? hotel.image ?? hotel.Image ?? ''
        }));
    }

    get hasHotels() {
        return this.hotels.length > 0;
    }

    get hasError() {
        return !!this.errorMessage;
    }

    handleBook(event) {
        this.dispatchEvent(new CustomEvent('book', { detail: event?.detail }));
    }

    handleViewAll(event) {
        this.dispatchEvent(new CustomEvent('viewAll', { detail: event?.detail }));
    }
}
