# Greenmere terrain atlas and showcase

Open `tests/terrain/showcase.tscn` in Godot 4.7 and press **F6**. Walk with **WASD**. The upper displays use the runtime terrain painter. The lower displays show the two unaltered source sheets.

## Native tiles and transitions

Both 128 × 128 PNGs use **32 × 32 tiles** in a 4 × 4 atlas, with zero spacing and margins. Coordinates are zero-based. Both sheets have a solid grass base at **(0,3)** and their fullest path tile at **(2,1)**. Intermediate cells contain the painted shoulders, edges and corners. The resources retain all 16 cells for manual placement. The cobblestone sheet has some alpha gaps and the runtime painter skips affected cells. The original art remains unchanged.

`grass_dirt.tres` uses Grass and Dirt. `grass_cobblestone.tres` uses Grass and Cobblestone. Both terrain sets use Match Corners and Sides. Peering bits describe the atlas tiles in their original orientation. For procedural placement, each tile also records path coverage and eight grass/path samples along each edge. The painter ranks intact tiles by the intended surface, then compares neighboring edge profiles in two passes. It may rotate transition cells at runtime to match different approach directions. Hard edges and visible joins can still occur where the sheet lacks an exact edge combination.

The two sheets have different grass palettes and no dedicated dirt-to-cobblestone transition. They do not provide a complete atlas of interchangeable corners, narrow-path turns or intersections. The painter chooses the closest supplied art. No new transition artwork was generated.

## Paint in Godot

1. Add a `TileMapLayer`, assign a TileSet from `assets/tiles/greenmere/`, and choose **Nearest** texture filtering.
2. Open the TileMap panel and choose **Terrains → Connect** to paint with the native peering tags. Switch to **Tiles** to hand-select a particular source cell. The editor's Connect brush uses peering bits, while the procedural renderer also uses the edge profiles.
3. Keep collisions, blockers, navigation data and foreground decoration on separate layers. The terrain painter adds no physics or navigation.

The Greenmere Road profile's `ground_palette` uses the existing road and verge mask and walkable wilderness; water and blocking stone retain their existing rendering. Greenfold uses its existing room openings to lay out visual paths. Greenmere's plaza and approaches use the two palettes on separate visual layers. Gameplay seeds, walls, masks and room dimensions are independent of terrain artwork.

For future sheets, add the originals under `assets/tiles/<biome>/`. Make a sibling TileSet with the correct grid and consistent peering tags. To use `ValGroundPainter`, add integer `path_coverage` (0–100), boolean `has_alpha`, and Vector4i `edge_profiles` metadata. The edge components are right, bottom, left and top, each an eight-bit mask sampled in increasing world X or Y. Set the palette in the regional profile or scene Inspector. Keep prop art such as trees, rocks, fences and buildings in separate textures or scenes and define actual walkability in the world layout.
