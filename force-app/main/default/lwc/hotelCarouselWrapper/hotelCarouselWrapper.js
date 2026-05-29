import { LightningElement, api, track } from 'lwc';

const SLIDE_WIDTH = 100; // Percentage

export default class HotelCarouselWrapper extends LightningElement {
    @api hotels = [];
    @track currentIndex = 0;

    get slides() {
        if (!this.hotels || this.hotels.length === 0) {
            return [];
        }
        return this.hotels.map((hotel, index) => ({
            hotel,
            index
        }));
    }

    get trackStyle() {
        const translateX = -this.currentIndex * SLIDE_WIDTH;
        return `transform: translateX(${translateX}%); transition: transform 0.3s ease;`;
    }

    get dots() {
        if (!this.hotels || this.hotels.length === 0) {
            return [];
        }
        return this.hotels.map((_, index) => ({
            index,
            className: `singleDot dot ${index === this.currentIndex ? 'active' : ''}`,
            ariaLabel: `Go to slide ${index + 1}`
        }));
    }

    get isFirstSlide() {
        return this.currentIndex === 0;
    }

    get isLastSlide() {
        return this.currentIndex >= (this.hotels?.length || 0) - 1;
    }

    handlePrevious() {
        if (this.currentIndex > 0) {
            this.currentIndex--;
        }
    }

    handleNext() {
        if (this.currentIndex < (this.hotels?.length || 0) - 1) {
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
        const hotel = event?.detail?.hotel || event?.detail;
        this.dispatchEvent(new CustomEvent('book', { detail: { hotel } }));
    }

    handleViewAll(event) {
        this.dispatchEvent(new CustomEvent('viewall', {
            detail: event?.detail,
            bubbles: true,
            composed: true
        }));
    }
}