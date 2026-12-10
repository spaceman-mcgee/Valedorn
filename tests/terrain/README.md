# Production terrain

Use **F6** on `tests/tile_testing/terrain_test.tscn` to open the original painted reference. It still has its 199 authored cells and now points to the shared TileSet at `assets/tiles/greenmere/terrain_test_grass_dirt.tres`. The 128×128 source image, 32×32 atlas grid, source ID 0, Match Corners and Sides mode, terrain names, center terrain assignments, and peering bits came directly from the saved scene. Terrain set 0 contains grass (0) and dirt (1). The scene has no cobblestone TileSet. The previous cobblestone palette remains on the placeholder Greenmere plaza.

## Authoring

Add a `TileMapLayer` to an authored scene and assign the shared TileSet. Set CanvasItem texture filtering to **Nearest**. Use **Tiles** to paint or copy and paste from TerrainTest. Godot's **Terrains → Connect** brush is available, but this exact TileSet cannot fill every arbitrary layout with that brush. Greenmere's placeholder ground and plaza are saved as ordinary editable layers and no script repaints them.

Keep structures, props, foreground canopies, effects, walls, and other collision on separate layers or nodes. The ground art in this integration adds no collision or navigation. Existing world rules still determine walkability.

## Procedural rendering

A headless Godot 4.7.2 test filled a logical mask with grass, then painted the dirt bends and crossing via `set_cells_terrain_connect()` using the saved mode and terrains. Godot returned **17 of 96 requested cells**. The atlas supplies all sixteen Grass/Dirt corner combinations, but these have fixed center and side assignments. The native brush also has to satisfy those constraints. No authored setting was changed to force the match.

`world/terrain/corner_ground.gd` reads the four corner peering bits from the shared TileSet and indexes its sixteen combinations. Logical grass and path samples lie at gameplay cell centers. Each visual tile is offset by 16 pixels so it spans four logical samples. Neighbors share their edge samples, so the painter picks exact corner matches without hand-picking atlas coordinates, guessing transitions, or altering texture pixels. The procedural layer and logical masks are separate from manually painted TileMapLayers.

- **Greenmere Road** reads the palette and terrain IDs from the regional profile. Its grass underlay and dirt follow the permanent mask. Wilderness seeds still control blockers, enemies, and loot, while impassable water and rocks draw above the shared ground. Protected areas and road art neither depend on wilderness seeds nor receive updates from the native terrain brush.
- **Greenfold** assembles one logical grass/dirt layer per floor. Seeded offsets vary dirt trails and clearing shapes. The existing room connections set which doors the trails must reach. Adjacent rooms share one rendered ground layer across their openings. The room graph, wall collision, fights, checkpoints and progression still use their existing systems.
- **Greenmere** uses baked placeholder terrain layers so the layout can be edited in the Godot scene. Existing entrances and buildings stay in place.

Grass/dirt transitions use the sixteen supplied patterns. Direct dirt/cobblestone and shore or cliff transitions are separate artwork gaps. Greenfold still uses its existing room wall geometry. Dirt trails can bend across the rooms, but the collision boundaries have not been reshaped into forest terrain.

## Add another biome

Put the original sheet and TileSet under `assets/tiles/<biome>/`. For a corner-pair palette, tag all sixteen combinations and set the palette, terrain set, and the two terrain IDs in the travel profile or dungeon Inspector. The renderer derives its lookup from the TileSet instead of storing atlas coordinates. For sheets authored as a conventional side-and-corner set with native brush coverage, use the regular TileMap terrain tools. Keep terrain pair transitions and terrain blocks separate from decorative assets.

## Playtest

- **TerrainTest** is the saved reference. **F6** on `tests/terrain/showcase.tscn` shows the generated dirt sample next to the old cobblestone sample and both original sheets.
- **F5**, then **F8** from the arena opens **Greenmere Road**. Walk off the road and compare the verge. In a debug build use **F9**, then **N**, to compare wilderness seeds. This debug action resets that region's discoveries and seed, so use a test slot.
- **F7** from the arena opens **Greenfold**. Compare branches and clearing shapes as you progress. Use the existing layer entrance and checkpoint controls.
- **F9** from the arena opens **Greenmere**. To author the settlement, edit the `Ground` and `Plaza` layers in `world/greenmere/greenmere.tscn`.
- Run `godot --headless --script tests/smoke/terrain_production.gd` after import for the exact corner-pattern and fixed-road regression checks.

## Cave placeholder art

Greenfold and the original dungeon prototype use
`assets/tiles/cave/cave_ground.tres`. It slices the supplied 128×128
`assets/tiles/cave_tilemap.png` into sixteen 32×32 Match Corners tiles.
The existing corner painter renders room floor and rock transitions.
Room collision and door openings still come from the dungeon room code.
Greenfold's scene can switch back to the forest by clearing Cave Presentation
and assigning the existing grass and dirt palette.
