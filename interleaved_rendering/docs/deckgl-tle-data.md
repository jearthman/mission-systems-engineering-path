# Getting Satellite TLE Data For Deck.gl

This guide shows how to get satellite TLE data and convert it into a `deck.gl`-friendly format before full Cesium and Deck interleaved rendering.

## Why TLE Before Deck.gl

`deck.gl` renders data, but it does not provide orbital data sources by itself. A typical satellite workflow is:

1. Fetch TLE text from a provider
2. Propagate orbit state for a specific time
3. Convert to `[longitude, latitude, altitude]`
4. Pass those coordinates into your `deck.gl` layer data

## Recommended Sources

Use these sources in order of convenience:

- CelesTrak (easy public access): group feeds for active satellites, Starlink, stations, and more
- Space-Track (account required): broader catalog and operational workflows

Example CelesTrak endpoint:

```txt
https://celestrak.org/NORAD/elements/gp.php?GROUP=active&FORMAT=tle
```

## Prerequisites

- A TypeScript app (this project already uses React + TS)
- Install propagation dependency:

```bash
npm install satellite.js
```

## Fetch TLE Data

Use this helper to fetch and split TLE triplets (`name`, `line1`, `line2`).

```ts
type TleRecord = {
  name: string;
  line1: string;
  line2: string;
};

export async function fetchTleGroup(group = "active"): Promise<TleRecord[]> {
  const url = `https://celestrak.org/NORAD/elements/gp.php?GROUP=${group}&FORMAT=tle`;
  const response = await fetch(url);
  if (!response.ok) {
    throw new Error(`Failed to fetch TLE data: ${response.status} ${response.statusText}`);
  }

  const text = await response.text();
  const lines = text
    .split("\n")
    .map((line) => line.trim())
    .filter(Boolean);

  const records: TleRecord[] = [];
  for (let i = 0; i < lines.length; i += 3) {
    const name = lines[i];
    const line1 = lines[i + 1];
    const line2 = lines[i + 2];
    if (!name || !line1 || !line2) continue;
    records.push({ name, line1, line2 });
  }

  return records;
}
```

## Convert TLE To Positions (satellite.js)

Convert TLE records to geodetic positions and store altitude in meters for easy rendering and scaling.

```ts
import * as satellite from "satellite.js";

type DeckSatellitePoint = {
  id: string;
  name: string;
  position: [number, number, number]; // [lon, lat, altMeters]
};

export function tleToDeckPoints(
  tleRecords: Array<{ name: string; line1: string; line2: string }>,
  when = new Date(),
): DeckSatellitePoint[] {
  const gmst = satellite.gstime(when);
  const points: DeckSatellitePoint[] = [];

  for (const tle of tleRecords) {
    const satrec = satellite.twoline2satrec(tle.line1, tle.line2);
    const propagated = satellite.propagate(satrec, when);
    if (!propagated.position) continue;

    const geodetic = satellite.eciToGeodetic(propagated.position, gmst);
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
```

## Pass Data To Deck.gl

Start with a `ScatterplotLayer` to verify geospatial alignment and update cadence.

```ts
import { ScatterplotLayer } from "@deck.gl/layers";

const layer = new ScatterplotLayer({
  id: "satellite-points",
  data: deckPoints, // output from tleToDeckPoints(...)
  getPosition: (d: { position: [number, number, number] }) => d.position,
  getRadius: 25000,
  getFillColor: [80, 180, 255, 220],
  pickable: true,
});
```

## Operational Tips

- Refresh TLE source data periodically (for example every few hours), not every frame
- Recompute positions at a shorter interval (for example every 5 to 30 seconds)
- Cache upstream responses to avoid unnecessary requests to public providers
- Expect accuracy decay as TLE age increases; stale elements drift

## Next Step

After this data pipeline is stable, integrate it into your Cesium + Deck interleaved setup and verify camera alignment while panning, zooming, and tilting.
