/** Raw two-line element set with a display name. */

export type TleRecord = {
  name: string;
  line1: string;
  line2: string;
};

/** Satellite point shaped for deck.gl layers: `[lon, lat, altMeters]`. */
export type DeckSatellitePoint = {
  id: string;
  name: string;
  position: [number, number, number]; // [lon, lat, altMeters]
};

export type ScreenPoint = {
  id: string;
  name: string;
  position: [number, number, number]; // [x, y, z]
};
