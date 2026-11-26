export function formatUgx(amount: number): string {
  return `UGX ${Math.round(amount).toLocaleString('en-US')}`;
}

export function haversineKm(lat1: number, lng1: number, lat2: number, lng2: number): number {
  const toRad = (deg: number) => (deg * Math.PI) / 180;
  const R = 6371;
  const dLat = toRad(lat2 - lat1);
  const dLng = toRad(lng2 - lng1);
  const a =
    Math.sin(dLat / 2) * Math.sin(dLat / 2) +
    Math.cos(toRad(lat1)) * Math.cos(toRad(lat2)) * Math.sin(dLng / 2) * Math.sin(dLng / 2);
  const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
  return R * c;
}

export function buildGoogleMapsDirectionUrl(
  originLat: number,
  originLng: number,
  destLat: number,
  destLng: number,
): string {
  return `https://www.google.com/maps/dir/?api=1&origin=${originLat},${originLng}&destination=${destLat},${destLng}&travelmode=driving`;
}

export function buildGoogleMapsPinUrl(lat: number, lng: number, label?: string): string {
  const query = label ? encodeURIComponent(`${lat},${lng} (${label})`) : `${lat},${lng}`;
  return `https://www.google.com/maps/search/?api=1&query=${query}`;
}

export const UGANDA_PHONE_REGEX = /^(?:\+?256|0)(77|78|76|86|70|75|74|85)\d{7}$/;
export const NIRA_NIN_REGEX = /^[C][M|F][A-Z0-9]{12}$/;
