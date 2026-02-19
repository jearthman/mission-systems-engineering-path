import type { DeckSatellitePoint, TleRecord } from "@/types/satellite";
import * as satellite from "satellite.js";

export function tleToDeckPoints(
  tleRecords: TleRecord[],
  when = new Date(),
): DeckSatellitePoint[] {
  const gmst = satellite.gstime(when);
  const points: DeckSatellitePoint[] = [];

  for (const tle of tleRecords) {
    const satrec = satellite.twoline2satrec(tle.line1, tle.line2);
    const propagated = satellite.propagate(satrec, when);
    if (!propagated?.position) continue;

    const geodetic = satellite.eciToGeodetic(propagated?.position, gmst);
    const lon = satellite.degreesLong(geodetic.longitude);
    const lat = satellite.degreesLat(geodetic.latitude);
    const altMeters = geodetic.height * 1000;

    points.push({
      id: tle.name,
      name: tle.name,
      position: [lon, lat, altMeters],
    });
  }

  return points;
}
