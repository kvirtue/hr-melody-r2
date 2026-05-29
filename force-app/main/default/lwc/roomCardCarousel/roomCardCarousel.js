import { LightningElement, api } from 'lwc';

const FALLBACK_IMG = 'https://cdn.jsdelivr.net/gh/kvirtue/assets/placeholders/room-placeholder.png';

export default class RoomCardCarousel extends LightningElement {
    @api room;
    @api rateMode = 'bar'; // 'bar' | 'member'

    fallbackSrc = FALLBACK_IMG;

    get roomName() { return this.room?.name || 'Unnamed Room'; }
    get bedType() { return this.room?.bedType || ''; }
    get roomView() { return this.room?.view || ''; }
    get hasView() { return !!this.room?.view; }
    get maxOccupancy() { return this.room?.maxOccupancy || 1; }
    get computedImageUrl() { return this.room?.imageUrl || this.fallbackSrc; }
    get altText() { return `${this.roomName} image`; }

    get isCompEligible() { return this.room?.compEligible === true; }
    get showRateBlock() { return this.room?.barRate != null; }
    get barRateFormatted() { return this.room?.barRate ? `$${this.room.barRate}/night` : ''; }
    get unityRateFormatted() { return this.room?.unityRate ? `$${this.room.unityRate}/night` : ''; }
    get showUnityRate() { return this.rateMode === 'member' && this.room?.unityRate != null; }
    get showUnityNudge() { return this.rateMode === 'bar'; }

    useFallback = (e) => {
        try { e.target.src = this.fallbackSrc; } catch (err) { /* no-op */ }
    };

    handleBookClick = () => {
        this.dispatchEvent(new CustomEvent('book', {
            detail: { roomId: this.room?.roomId ?? this.room?.id, room: this.room },
            bubbles: true,
            composed: true
        }));
    };

    handleDetailsClick = () => {
        this.dispatchEvent(new CustomEvent('details', {
            detail: { roomId: this.room?.roomId ?? this.room?.id, room: this.room },
            bubbles: true,
            composed: true
        }));
    };

    handleViewAllClick = () => {
        this.dispatchEvent(new CustomEvent('viewAll', {
            detail: { room: this.room },
            bubbles: true,
            composed: true
        }));
    };
}
