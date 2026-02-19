import type { DeckSatellitePoint, TleRecord } from "@/types/satellite";
import * as satellite from "satellite.js";

/**
 * Converts TLE records into deck.gl-ready geodetic point coordinates.
 *
 * @param tleRecords Satellite elements in standard two-line element format.
 * @param when Timestamp used for orbit propagation.
 * @returns Satellite points with `[lon, lat, altMeters]` positions.
 * @remarks Records that fail propagation at `when` are skipped.
 */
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
