// Geohash encoding (base32, interleaved lat/lng bits). Ticketmaster's
// `geoPoint` parameter takes a geohash rather than a latitude and longitude.
// Reference value: (57.64911, 10.40744) encodes to "u4pruydqqvj" at precision 11.
const BASE32 = '0123456789bcdefghjkmnpqrstuvwxyz';

export function geohash(lat: number, lng: number, precision = 9): string {
  let latMin = -90;
  let latMax = 90;
  let lngMin = -180;
  let lngMax = 180;
  let evenBit = true;
  let bit = 0;
  let index = 0;
  let out = '';

  while (out.length < precision) {
    if (evenBit) {
      const mid = (lngMin + lngMax) / 2;
      if (lng >= mid) {
        index |= 1 << (4 - bit);
        lngMin = mid;
      } else {
        lngMax = mid;
      }
    } else {
      const mid = (latMin + latMax) / 2;
      if (lat >= mid) {
        index |= 1 << (4 - bit);
        latMin = mid;
      } else {
        latMax = mid;
      }
    }
    evenBit = !evenBit;
    if (bit < 4) {
      bit++;
    } else {
      out += BASE32[index];
      bit = 0;
      index = 0;
    }
  }
  return out;
}
