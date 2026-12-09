# Seamless overworld development foundation

## Campaign source

The original Valedorn and Aurelion campaign map was absent from the current
branch, the original project archive and the supplied attachments. The
synthetic terrain fixture has no campaign settlement, coastline or road
placements. Copy the original map to
`docs/references/valedorn_campaign_map.png` before recording any campaign
coordinates or publishing campaign travel estimates.

## Run the lab

1. Open `tests/overworld/blockout_lab.tscn` in Godot 4.7 and run it with
   **F6** from a fresh editor session. This is a development-only scene.
2. Walk east from West Test Camp with ordinary player controls and follow
   the dirt road across the river toward East Test Camp. Follow the
   northeastern fork up to Test Pass.
3. Press **M** for the map and **C** for loaded chunk, region, and protected settlement outlines. The orange
   marker follows the current player. **Tab** changes the destination and
   recalculates the road distance. **R** returns to the selected origin and
   starts a timer. Entering the destination footprint stops the timer. The HUD
   shows elapsed wall time, equivalent game minutes and actual distance
   walked. **T** cancels a trial and sets a new origin.
4. **T** jumps to the selected settlement and makes it the current origin.
   This is an explicit development control.
5. **7**, **8**, and **9** reset terrain to Compact, Standard, and Expansive.
   These rebuild the fixture in memory. Standard is the initial preset.
   The player controller, camera, art dimensions and walking speeds are
   the regular game defaults. Debug class switching remains available.
6. Run the smoke test with
   `godot --headless --path . --script tests/smoke/overworld.gd`.

Start the regular game separately with **F5**. The lab does not link to the
production save slots, existing travel doors or quest flows. Greenfold and
the existing production travel scenes continue to use their existing entry
points.

## Design and editing

- `ValOverworldGeography` holds the normalized land outlines, biome
  polygons, settlement anchors, and road graph. Define a road with `from`,
  `to`, optional normalized `bends`, and a pixel `width`. The route
  calculation uses the shortest connected road route and counts every bend.
  Road segments should only cross blocked terrain where a crossing or pass
  is intended. Add the terrain ID to the road’s `crossings` list to authorize a crossing.
  A permitted river crossing draws as a bridge. Keep the permitted road
  segments limited to the intended valleys and crossings. Define named
  regions with normalized polygons. The lab shows the latest region entered.
- `ValOverworldSampler` samples deterministic terrain from absolute tile
  coordinates and authored polygons. A protected settlement footprint
  takes precedence over wilderness tints. Existing roads stay connected
  through those footprints. Solid coast, river and mountain terrain has
  physics collision.
- `ValOverworldStreamer` loads 24×24 tiles per chunk by default with a
  two-chunk preload radius and a one-ring unload margin. The inner ring is
  built before physics and the outer ring loads at one chunk per physics
  frame. Neighboring global samples let the existing authored TerrainTest
  TileSet render across chunk edges. Collision is built as contiguous row
  segments. Biome colors are configurable on the geography resource.
- Replace a camp by setting the settlement entry's `scene` to any
  independently editable Node2D scene. Position its anchor at local
  `(0, 0)` and keep its doors and street alignment consistent with the
  road approaching it. The settlement's `size` covers its authored
  footprint in pixels. Leave enough margin for its objects. The sample
  camp has two huts and future NPC and entrance markers.
- To change distance, adjust `standard_size` or a preset multiplier.
  Settlement anchors and road bends scale with the map, while pixel
  widths, settlement footprints, 32×32 tiles, player and props retain
  their authored dimensions.

## Fixture travel estimates

| Preset | Bounds in pixels | West Camp to Test Pass via East Camp |
|---|---:|---:|
| Compact | 9,984 × 6,656 | 6,857 px |
| Standard | 15,360 × 10,240 | 10,550 px |
| Expansive | 23,040 × 15,360 | 15,825 px |

| Standard fixture route | Distance | Tiles | Warrior estimate | Shared class estimate |
|---|---:|---:|---:|---:|
| West Camp → East Camp | 6,346 px | 198.3 | 30.2 s | 37.3 s |
| East Camp → Test Pass | 4,204 px | 131.4 | 20.0 s | 24.7 s |
| West Camp → East Camp → Test Pass | 10,550 px | 329.7 | 50.2 s | 62.1 s |

Estimates divide each road's polyline length by the selected class's
normal movement speed. The Warrior's base speed is 210 px/s and the
shared class controller defaults to 170 px/s. These figures exclude
stops, obstacles, combat and deviations. The automated traversal measures
a shorter live section of the fixture and reports the elapsed time,
streamed chunks, maximum chunk build, node count and static memory.
Campaign routes and travel times are pending the source map.

## Prototype limits

This foundation has no campaign layout, production save migration,
hostile encounters, cross-settlement trade or world-specific NPC content.
Sample roads only open blocked terrain with an explicit crossing entry;
production bridge and pass authoring needs the original geographic reference.
The map has a fixed view with a loaded-chunk overlay. The lab's persistent
outdoor scene is separate from the game's existing intentional scene transitions.
