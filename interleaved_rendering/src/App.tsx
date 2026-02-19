import { useEffect, useState } from "react";
import * as Cesium from "cesium";
import { CesiumCanvas } from "./cesium/CesiumCanvas";
import { DeckCesiumOverlay } from "./deck/DeckCesiumOverlay";
import { tleToDeckPoints } from "./utils/satelliteUtils";
import { fetchTleGroup } from "./api/celestrak";
import type { DeckSatellitePoint } from "@/types/satellite";

function App() {
  const [viewer, setViewer] = useState<Cesium.Viewer | null>(null);
  const [points, setPoints] = useState<DeckSatellitePoint[]>([]);

  useEffect(() => {
    let isCancelled = false;

    const loadPoints = async () => {
      const tleRecords = await fetchTleGroup("active");
      if (isCancelled) return;
      setPoints(tleToDeckPoints(tleRecords));
    };

    void loadPoints();

    return () => {
      isCancelled = true;
    };
  }, []);

  return (
    <div style={{ position: "relative", width: "100vw", height: "100vh" }}>
      <CesiumCanvas onViewerReady={setViewer} />
      {viewer ? <DeckCesiumOverlay viewer={viewer} points={points} /> : null}
    </div>
  );
}

export default App;
