# Greenmere terrain atlas and showcase

Open `tests/terrain/showcase.tscn` in Godot 4.7 and press **F6**. Move with **WASD** and switch class with **F1–F4** in a debug build. The upper samples show straight sections, bends, intersections, a dirt clearing, and a cobblestone plaza. The lower samples show the unaltered source sheets, including their painted edges, corner details, and transitions.

## Atlas setup

Both PNGs are 128 × 128 painted layouts. The integration uses a **16 × 16 px working slice**, giving an 8 × 8 grid with zero margins or spacing. The sheets do not contain a labeled tile grid. A 32-pixel slice would leave no clean all-grass ground variants on the dirt sheet. Gameplay still uses its existing 32-pixel travel cells, with four visual tiles per cell.

| TileSet | Source | Opaque slices |
| --- | --- | --- |
| `assets/tiles/greenmere/grass_dirt.tres` | `grass.png` | 64 |
| `assets/tiles/greenmere/grass_cobblestone.tres` | `blockstreet.png` | 56 |

Atlas coordinates are zero-based. Examples include dirt-sheet grass at **(0,0)** and **(5,0)**, solid dirt at **(4,2)** and **(6,2)**, cobble-sheet grass at **(1,0)** and **(5,0)**, and solid cobble at **(4,2)** and **(5,2)**. The full atlas coordinates and peering bits are encoded in the two resources.

Both resources use Match Corners and Sides, with grass as terrain 0 and the path surface as terrain 1. Peering tags describe the visible material at the center, side midpoints, and corners. The cobblestone sheet has transparent pixels in slices **(0,0), (4,0), (3,1), (1,3), (4,3), (4,4), (6,6), (5,7)**. Runtime ground excludes those slices. The original sample still shows them as delivered.

These sheets provide solid variants, mixed edges and some corner patterns. They lack complete directional sets for single-tile horizontal and vertical paths, elbows, tees, and crosses. Wide paths can use available transitions along their edges and inside corners. An unsupported runtime pattern uses a solid tile of the intended material, which can leave an abrupt edge. Manual Godot terrain painting may approximate unsupported patterns. There are no direct dirt-to-cobblestone, grass-to-water or cliff transition tiles. The grass palettes also differ between the sheets. No replacement art or rotated variants were generated.

## Paint terrain in Godot

1. Add a `TileMapLayer` and assign one of the TileSet resources.
2. Under CanvasItem texture settings use **Nearest**. Open the TileMap panel, select **Terrains**, and choose the grass or path terrain in terrain set 0.
3. Use **Connect** to paint neighboring cells. Use the **Tiles** tab to choose a specific atlas slice when fine-tuning a corner or when Connect approximates a missing pattern.
4. Paint grass/dirt and grass/cobblestone on separate layers if a scene needs both. Use the atlas preview to select matching grass around each surface.

## World integration

- **Greenmere settlement** uses grass and dirt on the approaches and cobblestone at the central plaza and entrances.
- **Greenmere Road** uses the regional profile's `ground_palette`. Ground art is derived from the existing protected road and verge mask and generated walkable terrain. Water and rock still use their existing visuals and blocking behavior.
- **Greenfold** paints a dirt clearing and strips to existing room openings. The room graph, dimensions, and gameplay seed are independent of this render step.
- `ValGroundPainter` looks up peering signatures and selects atlas variants deterministically from visual seed and cell. Ground art is physics-free and contributes no new navigation regions. Existing body collisions, walkability checks and enemy movement still control gameplay.

## Add a sheet or props

Keep source PNGs grouped under `assets/tiles/<biome>/`. Add a sibling TileSet and record texture size, tile size, margins, and spacing. Tag terrain 0 as grass or the biome's walkable base, and terrain 1 as its path. Add integer custom data `solid_surface` and mark reliable solid fallback tiles as 1 (base) or 2 (path). Review every transition and alpha gap in the atlas. Greenmere Road currently expects square palette tiles that divide its 32-pixel logical cell. Assign the palette in the regional profile or scene Inspector and test it in a copy of the showcase.

Put trees, bushes, rocks, flowers, fences, bridges and buildings in prop assets or dedicated scenes. Use separate layers for water or cliffs with blocking terrain, and separate foreground layers for tree canopies and decorations. Keep gameplay collision and navigation with the actual blockers or environment layout. A bridge should change walkability explicitly through the world system. Its painted surface alone has no collision effect.
