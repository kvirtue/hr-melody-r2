import { LightningElement, api } from 'lwc';

export default class RoomRequestInput extends LightningElement {
    @api value;

    get propertyTag() {
        return this.value?.propertyTag || '';
    }

    get checkInDate() {
        return this.value?.checkInDate || '';
    }

    get checkOutDate() {
        return this.value?.checkOutDate || '';
    }

    get adults() {
        return this.value?.adults ?? 1;
    }

    get children() {
        return this.value?.children ?? 0;
    }

    get rateMode() {
        return this.value?.rateMode || 'bar';
    }

    get rateModeOptions() {
        return [
            { label: 'BAR (Standard)', value: 'bar' },
            { label: 'Member Rate', value: 'member' }
        ];
    }

    handlePropertyTagChange(event) {
        this.updateValue('propertyTag', event.target.value);
    }

    handleCheckInDateChange(event) {
        this.updateValue('checkInDate', event.target.value);
    }

    handleCheckOutDateChange(event) {
        this.updateValue('checkOutDate', event.target.value);
    }

    handleAdultsChange(event) {
        this.updateValue('adults', parseInt(event.target.value, 10));
    }

    handleChildrenChange(event) {
        this.updateValue('children', parseInt(event.target.value, 10));
    }

    handleRateModeChange(event) {
        this.updateValue('rateMode', event.target.value);
    }

    updateValue(field, fieldValue) {
        const updatedValue = {
            ...this.value,
            [field]: fieldValue
        };
        this.dispatchEvent(new CustomEvent('valuechange', {
            detail: { value: updatedValue }
        }));
    }
}
