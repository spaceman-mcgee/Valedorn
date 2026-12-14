# Hybrid travel regions

## Playtest

1. Switch to `feature/greenfold`, import `project.godot` into Godot 4.7, and press **F5**.
2. Choose New Game and create any of the four classes. In the arena, press **F8** for Greenmere Road. You can also open `world/travel/greenmere/greenmere_road.tscn` and press **F6**. A direct launch defaults to Warrior.
3. Follow the dirt road between the named gates, then walk into the forest on either side. Controls are **WASD**, mouse aim, left/right click, Space, and 1. **F1–F4** swap classes for combat testing.
4. Press **E** near a chest, harvest node, ruin, or gate. Chests, resources, and discoveries scatter physical loot. Walk over automatic drops, or press **G** near manual drops. Press **I** to inspect your inventory. Either gate and **Esc** return to the arena. Press **F8** there to revisit the same region.
5. Press **F9** to open or close the developer panel in an editor/debug build. Release builds omit the controls. The panel reports the current seed, day, and enemy and chest counts.

| Debug key | Action |
| --- | --- |
| F8 | Cycle normal view, protected zones, difficulty bands, and eligible sites |
| N | Create and save a new seed and reset this region's discoveries, population, and debug clock |
| T | Advance one configured interval and rebuild refreshable features |
| Y | Advance one provisional in-game day |
| U | Force a configured refreshable rare encounter at an eligible site if one is available |
| L | Inspect the reward entries assigned to currently placed interactables |

For a persistence check, open the unique Lost Cache and harvest a plant. Return to the arena, reenter, and verify both are still gone. Advance the clock to day seven or press **T**. Ordinary spawns refresh while the terrain, ruins, and Lost Cache collection state stay fixed. Restarting Godot also reloads that region's state in the same project user-data directory.

To playtest **Greenfold**, press **F7** in the arena. Clear a layer, then press **E** at the gold arrow to descend. Press **R** to rebuild the last checkpoint. For faster coverage, open `world/dungeons/greenfold/greenfold.tscn`, set **Run Seed** and **Start Layer** on the root, and press **F6**. Layer 4 reaches a checkpoint on the next descent. Layer 49 tests the final stretch.

## Responsibilities

| File | Responsibility |
| --- | --- |
| `world/travel/region.gd` | Read the mask, render terrain, instantiate and activate actors, handle interaction and debugging |
| `world/travel/generator.gd` | Build the seed-based terrain and passability map, flood across walkable cells from the road, and plan site placement |
| `world/travel/regional_profile.gd` | Configure boundaries, art, difficulty bands, feature rules, seed, and refresh interval |
| `world/travel/terrain_type.gd` | Define a terrain texture or atlas tile, relative noise-band weight, and blocking |
| `world/travel/spawn_rule.gd` | Configure each feature kind, prefab or texture, difficulty range, probability, spacing, limits, and permanence |
| `systems/loot/loot_service.gd` | Roll physical loot and seeded equipment for wilderness sources |
| `world/travel/region_state.gd` | Load/save per-region state and provide the provisional clock and refresh period |
| `data/regions/greenmere.tres` | Inspector-editable profile used by the Greenmere prototype |

The generator emits data keyed by grid cells and instantiates no scene nodes. Future chunk streaming can consume the same plan. The current prototype renders one bounded region and disables enemy physics beyond the configured activation radius. The existing Greenfold layout algorithm remains separate. The site-probability helper accepts a discovery multiplier for future class, equipment, or dungeon use.

## Author a region

1. Duplicate the Greenmere Road scene and make a new `ValRegionalProfile` resource with a unique **Region ID**. Assign it to the scene. Choose bounds in grid coordinates and a default seed.
2. Draw the mask in the root's **Authored Mask** multiline field. The first character maps to the bounds origin. Cells are 32 pixels. Use `#` for road, `+` for protected walkable roadside, `X` for protected blocking roadside, and `.` for wilderness. Put `A` and `B` on the connecting road as gate markers and assign the destination scenes. Keep the road cardinally connected. Use extra `+` or `X` cells wherever the verge widens or bends.
3. Add signs, trees, NPCs, and permanent scene instances under **Authored**. Keep physical blockers on `X` cells. This lets the reachability pass include their footprint and preserves clearance on the road and at gates. Both prototype gates currently lead to the arena.
4. Set road and roadside textures. Create terrain resources for the wilderness. The prototype uses coherent seeded noise to form contiguous patches, with blocking water and stone in the outer noise bands. Weights divide the noise range and are approximate coverage controls. Set **Edge Terrain** to a walkable transition tile to blend the first wilderness cell into the authored verge. Use direct textures or set a profile TileSet and each terrain's atlas source ID and coordinates. Use a 32-pixel TileSet and let the terrain resource control collision.
5. Configure difficulty bands as **(minimum walking distance in cells, added difficulty)** pairs in ascending order. Distance is measured over traversable cells from the road. Choose baseline difficulty, HP and damage increments, and a difficulty range for each spawn rule.
6. Create spawn-rule resources with unique, stable IDs within the profile. Assign a `PackedScene` or texture, choose the feature type and persistence, then set the probability fraction, minimum, maximum, and spacing in cells. Minimums act as a best-effort floor after probability rolls and can fall short when insufficient space is available. Reserve guaranteed discoveries with a minimum of one. Greenmere uses this for the showcase ruins and unique cache.
7. For enemies, use a `Node2D` scene that participates in the existing combat system. Hobgoblins expose `max_health`, `attack_damage`, `respawn_for_testing`, and `defeated`. Other encounter scenes can share that contract for scaling and same-period defeat persistence. Point structure rules at handcrafted, cell-sized scenes. Procedurally placed non-actor scenes are nonblocking so route checks stay valid. Keep their collision footprints in the terrain plan if you extend them to larger structures.
8. Assign a `ValLootTable` to override a spawn rule’s drops, or add a bonus table to supplement them. See [Fateknot authoring](FATEKNOTS.md). Replace the sample art with new textures or scenes in the profile. The chest prefab is a simple placeholder built from colored polygons.

## Seeds, time, and provisional systems

Terrain, permanent features, and reward rolls use the region seed. Refreshable placements also use the refresh period index. Region state is stored per region ID in `user://valedorn_travel.cfg` and is independent of the character's playtest save slot. Closing the scene does not advance time or rebuild its spawn plan with another seed. Acquired unique loot and discovered permanent sites are recorded separately from ordinary consumption. Changing a released profile's mask, IDs, or generator may change a seeded layout. Content versioning and migration remain future work.

Loot is collected into the shared playtest inventory. Harvesting animations, a global clock, production save slots, and settlement destinations are still pending. Enemy placeholders use existing chase behavior and can get caught on terrain. Spawning respects walkable routes, but enemies do not yet pathfind around obstacles. Rivers and clearings are represented by noise patches and walkable ground bands. Larger authored points of interest, rivers with designed courses, and chunk streaming need further work.
