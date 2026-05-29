import { LightningElement, api } from 'lwc';

const FALLBACK_IMG =
  'https://cdn.jsdelivr.net/gh/kvirtue/assets/placeholders/hotel-placeholder.png';

const HARD_ROCK_HOTELS_URL = 'https://hotel.hardrock.com/';

export default class HotelCardCarousel extends LightningElement {
  @api hotel;

  fallbackSrc = FALLBACK_IMG;

  get hotelName() {
    return this.hotel?.name || 'Unnamed Hotel';
  }

  get hasAddress() {
    return !!this.address;
  }

  get address() {
    const addr = this.hotel?.address;
    if (typeof addr === 'string') return addr;
    if (addr && typeof addr === 'object') {
      const parts = [
        addr.street,
        addr.city,
        addr.state,
        addr.postalCode,
        addr.country
      ].filter(Boolean);
      return parts.join(', ');
    }
    return '';
  }

  get hasStars() {
    const star = this.hotel?.hotelCategory?.star;
    return typeof star === 'number' || (typeof star === 'string' && star.length > 0);
  }

  get starRating() {
    const star = this.hotel?.hotelCategory?.star;
    return star ?? '';
  }

  get computedImageUrl() {
    return this.hotel?.imageUrl || this.fallbackSrc;
  }

  get altText() {
    return `${this.hotelName} image`;
  }

  get isUnityParticipating() {
    return this.hotel?.unityParticipating === true || this.hotel?.unityParticipating === 'true';
  }

  get cityLabel() {
    return this.hotel?.city || '';
  }

  get hasCityLabel() {
    return !!this.cityLabel;
  }

  get roomSummary() {
    const rooms = this.hotel?.rooms;
    if (!Array.isArray(rooms) || rooms.length === 0) return '';
    const count = rooms.length;
    const first = rooms[0];
    const parts = [];
    if (first?.name) parts.push(first.name);
    if (first?.price) parts.push(`from ${first.price}`);
    if (parts.length === 0) return `${count} room(s) available`;
    return `${count} room(s) \u2022 ${parts.join(' \u2022 ')}`;
  }

  useFallback = (e) => {
    try {
      e.target.src = this.fallbackSrc;
    } catch (err) {
      // no-op
    }
  };

  handleBookClick = () => {
    this.dispatchEvent(
      new CustomEvent('book', {
        detail: { hotel: this.hotel },
        bubbles: true,
        composed: true
      })
    );
  };

  handleViewAllClick = () => {
    this.dispatchEvent(
      new CustomEvent('viewall', {
        detail: { url: HARD_ROCK_HOTELS_URL },
        bubbles: true,
        composed: true
      })
    );
  };
}