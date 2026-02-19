export type TleRecord = {
  name: string;
  line1: string;
  line2: string;
};

export type DeckSatellitePoint = {
  id: string;
  name: string;
  position: [number, number, number]; // [lon, lat, altMeters]
};
