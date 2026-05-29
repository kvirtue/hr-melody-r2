import { LightningElement, api, track } from 'lwc';

const APEX_FIELD = 'roomsJSON';
const NESTED_CONTAINER = 'rooms';

const BUILDER_FALLBACK = JSON.stringify({
    rooms: [
        {
            roomId: 'preview-1',
            name: 'Deluxe King Room',
            roomType: 'DELUXE_KING',
            bedType: 'King',
            view: 'Pool View',
            maxOccupancy: 2,
            imageUrl: '',
            barRate: 299,
            unityRate: 254.15,
            compEligible: false,
            sortRank: 1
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

    // Shape A: { roomsJSON: "..." }
    if (peeled && APEX_FIELD in peeled) {
        return parseAndNormalize(peeled[APEX_FIELD]);
    }

    // Shape B: { rooms: { roomsJSON: "..." } }
    const nested = peeled && peeled[NESTED_CONTAINER];
    if (nested && typeof nested === 'object' && APEX_FIELD in nested) {
        return parseAndNormalize(nested[APEX_FIELD]);
    }

    // Shape C: already a normalized payload object { rooms: [...] }
    return peeled;
}

export default class RoomCarouselOutput extends LightningElement {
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
            console.error('RoomCarouselOutput _applyValue error:', e);
            this.errorMessage = 'Error loading room carousel';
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

    get rooms() {
        const list = (this._data && Array.isArray(this._data.rooms)) ? this._data.rooms : [];
        return list.map((room, index) => ({
            ...room,
            id: room.roomId ?? room.id ?? `room-${index}`
        }));
    }

    get hasRooms() {
        return this.rooms.length > 0;
    }

    get hasError() {
        return !!this.errorMessage;
    }

    handleBook(event) {
        this.dispatchEvent(new CustomEvent('book', { detail: event?.detail }));
    }

    handleDetails(event) {
        this.dispatchEvent(new CustomEvent('details', { detail: event?.detail }));
    }

    handleViewAll(event) {
        this.dispatchEvent(new CustomEvent('viewAll', { detail: event?.detail }));
    }
}
