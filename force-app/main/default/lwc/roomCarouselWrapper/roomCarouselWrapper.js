import { LightningElement, api, track } from 'lwc';

const SLIDE_WIDTH = 100; // percentage

export default class RoomCarouselWrapper extends LightningElement {
    @api rooms = [];
    @track currentIndex = 0;

    get slides() {
        if (!this.rooms || this.rooms.length === 0) {
            return [];
        }
        return this.rooms.map((room, index) => ({
            room,
            index
        }));
    }

    get trackStyle() {
        const translateX = -this.currentIndex * SLIDE_WIDTH;
        return `transform: translateX(${translateX}%); transition: transform 0.3s ease;`;
    }

    get dots() {
        if (!this.rooms || this.rooms.length === 0) {
            return [];
        }
        return this.rooms.map((_, index) => ({
            index,
            className: `singleDot dot ${index === this.currentIndex ? 'active' : ''}`,
            ariaLabel: `Go to slide ${index + 1}`
        }));
    }

    get isFirstSlide() {
        return this.currentIndex === 0;
    }

    get isLastSlide() {
        return this.currentIndex >= (this.rooms?.length || 0) - 1;
    }

    handlePrevious() {
        if (this.currentIndex > 0) {
            this.currentIndex--;
        }
    }

    handleNext() {
        if (this.currentIndex < (this.rooms?.length || 0) - 1) {
            this.currentIndex++;
        }
    }

    handleDotClick(event) {
        const dotIndex = parseInt(event.currentTarget.dataset.dotIndex, 10);
        if (!isNaN(dotIndex)) {
            this.currentIndex = dotIndex;
        }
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
