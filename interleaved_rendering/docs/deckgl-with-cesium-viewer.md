# Integrating Deck.gl With A Cesium Viewer

This guide shows a reliable way to integrate `deck.gl` with your existing `Cesium.Viewer` setup in this project.

The pattern below keeps Cesium as the camera/render authority and draws Deck.gl in a transparent canvas overlay that tracks Cesium camera movement.

## Integration Strategy

Use a two-canvas approach:

1. Cesium canvas renders the globe and owns camera controls
2. Deck.gl canvas sits on top with transparent background
3. You project world positions to screen coordinates through Cesium each render tick

Why this is a good first milestone:

- Minimal risk to Cesium render stability
- Easy to debug alignment and interaction
- Works well for satellite markers, labels, and selection overlays

## Prerequisites

- Existing Cesium viewer initialization (already in `src/cesium/CesiumCanvas.tsx`)
- Satellite positions in `[longitude, latitude, altitudeMeters]` format (already produced by `src/utils/satelliteUtils.ts`)
- Deck.gl dependencies (already present in `package.json`)

If Deck.gl is not installed in another project:

```bash
npm install deck.gl @deck.gl/core @deck.gl/layers
```

## 1) Expose The Viewer Instance

You need the `Cesium.Viewer` instance in a parent component so the overlay can subscribe to camera and render events.

Recommended shape:

- `CesiumCanvas` accepts `onViewerReady?: (viewer: Cesium.Viewer) => void`
- Call `onViewerReady(viewer)` right after viewer creation

This keeps your current Cesium component mostly unchanged.

## 2) Create A Deck Overlay Component

Create `src/deck/DeckCesiumOverlay.tsx`:

```ts
import { useEffect, useMemo, useRef } from "react";
import * as Cesium from "cesium";
import { Deck, OrthographicView } from "deck.gl";
import { ScatterplotLayer } from "@deck.gl/layers";
import type { DeckSatellitePoint } from "@/types/satellite";

type ScreenPoint = {
  id: string;
  name: string;
  position: [number, number, number]; // [x, y, z]
};

type Props = {
  viewer: Cesium.Viewer;
  points: DeckSatellitePoint[];
};

function toScreenPoints(
  viewer: Cesium.Viewer,
  points: DeckSatellitePoint[],
): ScreenPoint[] {
  const scene = viewer.scene;
  const output: ScreenPoint[] = [];

  for (const point of points) {
    const [lon, lat, alt] = point.position;
    const world = Cesium.Cartesian3.fromDegrees(lon, lat, alt);
    const win = Cesium.SceneTransforms.wgs84ToWindowCoordinates(scene, world);
    if (!win) continue;

    output.push({
      id: point.id,
      name: point.name,
      position: [win.x, win.y, 0],
    });
  }

  return output;
}

export function DeckCesiumOverlay({ viewer, points }: Props) {
  const containerRef = useRef<HTMLDivElement | null>(null);
  const deckRef = useRef<Deck | null>(null);

  const layers = useMemo(() => {
    const screenPoints = toScreenPoints(viewer, points);
    return [
      new ScatterplotLayer<ScreenPoint>({
        id: "satellite-screen-points",
        data: screenPoints,
        getPosition: (d) => d.position,
        getRadius: 4,
        radiusUnits: "pixels",
        getFillColor: [80, 180, 255, 220],
        pickable: true,
      }),
    ];
  }, [viewer, points]);

  useEffect(() => {
    if (!containerRef.current) return;

    const deck = new Deck({
      parent: containerRef.current,
      views: [new OrthographicView({ id: "ortho" })],
      controller: false,
      width: "100%",
      height: "100%",
      initialViewState: { target: [0, 0, 0], zoom: 0 },
      parameters: { clearColor: [0, 0, 0, 0] },
      layers: [],
    });

    deckRef.current = deck;
    return () => {
      deck.finalize();
      deckRef.current = null;
    };
  }, []);

  useEffect(() => {
    deckRef.current?.setProps({ layers });
  }, [layers]);

  useEffect(() => {
    const syncSize = () => {
      const { clientWidth, clientHeight } = viewer.container;
      deckRef.current?.setProps({
        width: clientWidth,
        height: clientHeight,
        viewState: {
          ortho: {
            target: [clientWidth / 2, clientHeight / 2, 0],
            zoom: 0,
          },
        },
      });
    };

    const syncLayerPositions = () => {
      const screenPoints = toScreenPoints(viewer, points);
      deckRef.current?.setProps({
        layers: [
          new ScatterplotLayer<ScreenPoint>({
            id: "satellite-screen-points",
            data: screenPoints,
            getPosition: (d) => d.position,
            getRadius: 4,
            radiusUnits: "pixels",
            getFillColor: [80, 180, 255, 220],
            pickable: true,
          }),
        ],
      });
    };

    syncSize();
    syncLayerPositions();

    const removePostRender = viewer.scene.postRender.addEventListener(() => {
      syncLayerPositions();
    });

    const removeResize = viewer.scene.postRender.addEventListener(() => {
      syncSize();
    });

    return () => {
      removePostRender();
      removeResize();
    };
  }, [viewer, points]);

  return (
    <div
      ref={containerRef}
      style={{
        position: "absolute",
        inset: 0,
        pointerEvents: "none",
      }}
    />
  );
}
```

## 3) Mount Cesium And Deck Together

In `src/App.tsx`, render both layers in a shared positioned container:

```ts
import { useMemo, useState } from "react";
import * as Cesium from "cesium";
import { CesiumCanvas } from "./cesium/CesiumCanvas";
import { DeckCesiumOverlay } from "./deck/DeckCesiumOverlay";

function App() {
  const [viewer, setViewer] = useState<Cesium.Viewer | null>(null);

  // Replace with your fetched/propagated satellite points.
  const points = useMemo(() => [], []);

  return (
    <div style={{ position: "relative", width: "100vw", height: "100vh" }}>
      <CesiumCanvas onViewerReady={setViewer} />
      {viewer ? <DeckCesiumOverlay viewer={viewer} points={points} /> : null}
    </div>
  );
}

export default App;
```

## 4) Interaction Modes

- Keep `pointerEvents: "none"` on the Deck overlay while validating camera alignment
- If you need Deck picking/tooltips later, change to `pointerEvents: "auto"` and forward missed pointer events to Cesium
- Start with non-interactive overlays first, then add mixed interaction intentionally

## 5) Performance Notes

- Re-project only visible points if your list gets large
- Throttle position sync to every N frames if updates become expensive
- Keep TLE fetch interval low-frequency (minutes/hours) and propagation interval moderate (seconds)
- Use `viewer.scene.requestRender()` when data changes if request-render mode is enabled

## Common Pitfalls

- **Y-axis confusion:** Cesium and canvas coordinates can differ across contexts; verify with one known marker at the equator
- **Hidden points:** `wgs84ToWindowCoordinates` can return `undefined` when behind the globe or outside the frustum
- **Double interaction:** avoid enabling both Deck and Cesium controllers at the same time initially

## Next Step

Once this baseline is stable:

1. Swap `ScatterplotLayer` for your mission layer types (paths, coverage, labels)
2. Add hover/select state in Deck
3. Introduce smarter update scheduling (camera moved vs data changed)

That sequence keeps integration risk low while giving you visible progress quickly.
