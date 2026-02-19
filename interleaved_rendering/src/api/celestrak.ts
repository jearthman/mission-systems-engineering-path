import type { TleRecord } from "@/types/satellite";

export async function fetchTleGroup(group = "active"): Promise<TleRecord[]> {
  const url = `https://celestrak.org/NORAD/elements/gp.php?GROUP=${group}&FORMAT=tle`;
  const response = await fetch(url);
  if (!response.ok) {
    throw new Error(
      `Failed to fetch TLE data: ${response.status} ${response.statusText}`,
    );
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
