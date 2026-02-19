import { useEffect, useMemo, useRef } from "react";
import * as Cesium from "cesium";
import { Deck, OrthographicView } from "deck.gl";
import { ScatterplotLayer } from "@deck.gl/layers";
import type { DeckSatellitePoint, ScreenPoint } from "@/types/satellite";

/**
 * Projects satellite positions from geodetic coordinates into screen-space pixels.
 *
 * @param viewer Active Cesium viewer used for scene transforms.
 * @param points Satellite points in `[lon, lat, altMeters]`.
 * @returns Screen-space points in `[x, y, z]` for deck.gl rendering.
 * @remarks Points outside the current camera frustum or occluded by the globe are omitted.
 */
function toScreenPoints(
  viewer: Cesium.Viewer,
  points: DeckSatellitePoint[],
): ScreenPoint[] {
  const scene = viewer.scene;
  const output: ScreenPoint[] = [];

  for (const point of points) {
    // Convert geodetic coordinates into Cesium world coordinates first...
    const [lon, lat, alt] = point.position;
    const world = Cesium.Cartesian3.fromDegrees(lon, lat, alt);
    // ...then project into window pixel coordinates for deck.gl's orthographic layer.
    const win = Cesium.SceneTransforms.worldToWindowCoordinates(scene, world);
    // Cesium returns undefined when the point is off-screen / occluded.
    if (!win) continue;

    output.push({
      id: point.id,
      name: point.name,
      position: [win.x, win.y, 0],
    });
  }

  return output;
}

type DeckCesiumOverlayProps = {
  viewer: Cesium.Viewer;
  points: DeckSatellitePoint[];
};

/**
 * Renders a deck.gl scatterplot overlay that tracks Cesium's camera and viewport.
 *
 * @param viewer Cesium viewer providing scene, camera, and render loop events.
 * @param points Satellite points in geodetic coordinates.
 * @returns An absolute-positioned overlay container with no pointer interaction.
 */
export function DeckCesiumOverlay({ viewer, points }: DeckCesiumOverlayProps) {
  const containerRef = useRef<HTMLDivElement | null>(null);
  const deckRef = useRef<Deck<OrthographicView[]> | null>(null);

  const layers = useMemo(() => {
    // Rebuild deck layer data whenever Cesium viewer context or source points change.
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

    // Create one deck.gl instance mounted above the Cesium canvas.
    const deck = new Deck({
      parent: containerRef.current,
      views: [new OrthographicView({ id: "ortho" })],
      controller: false,
      width: "100%",
      height: "100%",
      initialViewState: {
        ortho: { target: [0, 0, 0], zoom: 0 },
      },
      layers: [],
    });

    deckRef.current = deck;
    return () => {
      // Dispose GPU resources on unmount.
      deck.finalize();
      deckRef.current = null;
    };
  }, []);

  useEffect(() => {
    // Keep deck layer props in sync with memoized layer objects.
    deckRef.current?.setProps({ layers });
  }, [layers]);

  useEffect(() => {
    /**
     * Matches deck viewport dimensions and center to the Cesium canvas.
     */
    const syncSize = () => {
      // Match deck viewport to Cesium canvas dimensions and center.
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

    /**
     * Re-projects point coordinates into screen space for the current Cesium frame.
     */
    const syncLayerPositions = () => {
      // Re-project points each frame because camera motion changes screen positions.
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

    // Cesium postRender fires every frame; use it to keep overlay aligned.
    const removePostRender = viewer.scene.postRender.addEventListener(() => {
      syncLayerPositions();
    });

    // Reuse postRender to continuously catch size changes from layout / window updates.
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
