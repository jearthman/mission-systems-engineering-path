import { useEffect, useRef } from "react";
import * as Cesium from "cesium";
import "cesium/Build/Cesium/Widgets/widgets.css";

type CesiumCanvasProps = {
  onViewerReady: (viewer: Cesium.Viewer) => void;
};

/**
 * Creates and owns a Cesium Viewer mounted in a full-viewport container.
 *
 * @returns A `div` that Cesium uses as its rendering host.
 * @remarks Initializes Cesium Ion token, quality settings, and default camera view.
 */
export function CesiumCanvas({ onViewerReady }: CesiumCanvasProps) {
  const containerRef = useRef<HTMLDivElement | null>(null);
  const viewerRef = useRef<Cesium.Viewer | null>(null);

  useEffect(() => {
    if (!containerRef.current) return;

    const cesiumIonToken = import.meta.env.VITE_CESIUM_ION_TOKEN ?? "";
    if (!cesiumIonToken) {
      console.warn(
        "Missing VITE_CESIUM_ION_TOKEN. Cesium Ion asset requests will return 401.",
      );
    }
    Cesium.Ion.defaultAccessToken = cesiumIonToken;
    const cappedDevicePixelRatio = Math.min(window.devicePixelRatio || 1, 2);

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

      // Quality-focused render settings
      contextOptions: {
        webgl: {
          antialias: true,
          powerPreference: "high-performance",
        },
      },
      msaaSamples: 4,

      // Integration-friendly render settings
      requestRenderMode: true,
      maximumRenderTimeChange: Infinity,
    });

    // Render closer to physical pixels for a sharper globe/star field.
    viewer.resolutionScale = cappedDevicePixelRatio;
    viewer.scene.globe.maximumScreenSpaceError = 1.5;

    // Keep stars crisp; FXAA can overly soften tiny bright pixels.
    viewer.scene.postProcessStages.fxaa.enabled = false;
    viewer.scene.requestRender();

    // Optional: keeps a stable, unobtrusive camera start for overlays.
    viewer.camera.setView({
      destination: Cesium.Cartesian3.fromDegrees(-95.0, 39.0, 18_000_000),
    });

    viewerRef.current = viewer;
    onViewerReady?.(viewer);

    return () => {
      viewerRef.current?.destroy();
      viewerRef.current = null;
    };
  }, []);

  return <div ref={containerRef} style={{ width: "100vw", height: "100vh" }} />;
}
