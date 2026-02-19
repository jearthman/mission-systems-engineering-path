# Cesium Viewer Without Default Widgets (Deck.gl Ready)

This guide shows how to initialize a `Cesium.Viewer` with default UI widgets disabled so you have a clean scene for future Deck.gl interleaved rendering.

## Why Disable Default Widgets?

For an eventual Deck.gl integration, disabling Cesium's built-in controls helps you:

- Keep the canvas visually clean for custom overlays and controls
- Reduce UI clutter and avoid duplicate interaction patterns
- Keep the render loop and camera interactions easier to reason about

## Prerequisites

- A Vite + React + TypeScript app (this project already has it)
- Install Cesium:

```bash
npm install cesium
```

- Set your Cesium Ion token (environment variable or inline assignment)
- Ensure Cesium static assets are configured in your Vite setup (if not already done in your project)

## Minimal Viewer Setup (No Default Widgets)

Use this pattern in your React app when creating the viewer instance.

```ts
import { useEffect, useRef } from "react";
import * as Cesium from "cesium";
import "cesium/Build/Cesium/Widgets/widgets.css";

export function CesiumCanvas() {
  const containerRef = useRef<HTMLDivElement | null>(null);
  const viewerRef = useRef<Cesium.Viewer | null>(null);

  useEffect(() => {
    if (!containerRef.current) return;

    // Prefer sourcing this from an environment variable in real apps.
    Cesium.Ion.defaultAccessToken = import.meta.env.VITE_CESIUM_ION_TOKEN ?? "";

    const viewer = new Cesium.Viewer(containerRef.current, {
      // Turn off default widgets
      animation: false,
      timeline: false,
      geocoder: false,
      homeButton: false,
      sceneModePicker: false,
      baseLayerPicker: false,
      navigationHelpButton: false,
      fullscreenButton: false,
      infoBox: false,
      selectionIndicator: false,

      // Integration-friendly render settings
      requestRenderMode: true,
      maximumRenderTimeChange: Infinity,
    });

    // Optional: keeps a stable, unobtrusive camera start for overlays.
    viewer.camera.setView({
      destination: Cesium.Cartesian3.fromDegrees(-95.0, 39.0, 18_000_000),
    });

    viewerRef.current = viewer;

    return () => {
      viewerRef.current?.destroy();
      viewerRef.current = null;
    };
  }, []);

  return <div ref={containerRef} style={{ width: "100vw", height: "100vh" }} />;
}
```

## Notes on Render and Terrain Choices

- `requestRenderMode: true` helps avoid unnecessary frame rendering while idle
- `maximumRenderTimeChange: Infinity` avoids time-driven rerenders unless interaction or scene changes occur
- Add terrain later only if needed for your use case; interleaved overlays are easier to debug first on a simpler globe setup

## Quality Tuning (Aliasing and Stars)

If globe edges look jagged or stars appear blurry, tune these in your viewer setup:

- `viewer.resolutionScale = Math.min(window.devicePixelRatio || 1, 2)` for sharper output on high-DPI displays
- `msaaSamples: 4` in `Viewer` options for stronger geometric anti-aliasing
- `viewer.scene.globe.maximumScreenSpaceError = 1.5` (or `1.0` for higher detail)

For star sharpness specifically:

- Keep `viewer.scene.postProcessStages.fxaa.enabled = false` when stars look too soft
- Re-enable FXAA if you prefer smoother coastline/horizon edges and can accept slightly softer point-like stars

## Next Step for Deck.gl Integration

Once this viewer baseline is stable, the next integration step is to mount a Deck.gl overlay and synchronize view/camera state with Cesium.

At a high level:

1. Keep Cesium as the globe and camera authority
2. Feed camera/view updates into Deck.gl
3. Render a first `ScatterplotLayer` to verify alignment while panning/zooming/tilting

This sequence keeps the first integration milestone focused on alignment and interaction correctness before adding high-volume data.
