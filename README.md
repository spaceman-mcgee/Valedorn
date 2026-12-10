# Valedorn playtest

Import `project.godot` in Godot 4.7, then press **F5 → New Game**. Enter a name and choose Warrior, Ranger, Magister, or Hierophant.

| Control | Action |
| --- | --- |
| WASD | Move |
| Mouse | Aim |
| Left mouse | Basic attack |
| Right mouse | Charge or channel |
| Space | Dodge |
| 1 | Class ability |
| F1–F4 | Swap class for testing |
| F6 | Enter the dungeon from the arena |
| E | Equip or unequip the Guardian Charm after defeating all four guardians |
| F5 | Save the character, quest completion, and equipped charm in the dungeon |
| Esc | Return to the main menu from the dungeon |

The combat arena uses placeholder visuals for Ranger, Magister, and Hierophant. Appearance choices are recorded in the session. Debug class swaps retain character progression.

Open `tests/class_lab/ui/class_select.tscn` for the class lab, `tests/combat_lab/training_ground.tscn` for the combat lab, or `scenes/main.tscn` for the original Greenmere adventure. Press F6 to run the open scene. The older prototype has its own controls and save file, documented in `tests/README.md`.

The seeded dungeon uses five connected rooms and four guards. The charm adds two damage to attacks per hit. **Continue** restores the saved character profile, completed objective, and equipment in the combat arena. The dungeon starts a fresh encounter on each visit.

Run the launch smoke test with `godot --headless --script tests/smoke/launch.gd` after importing the project.

## Greenfold procedural forest

1. Import the project in Godot 4.7 and press **F5**. Start a character of any class.
2. In the combat arena, press **F7** to enter Greenfold. Use the existing controls to cross the openings between clearings and defeat the guardians.
3. Find the gold **↓** marker and press **E** next to it after clearing the layer. The last marker completes the run on layer 50.
4. The entry clearing on layers **5, 10, …, 50** contains a green **◆** checkpoint. **R** rebuilds the current checkpoint layer, with fresh encounters and the same layout. Before layer 5, the run starts over at its entry layer. Your player instance, current stats, and XP carry between layers and checkpoint restarts. Checkpoints are scoped to the current run. **Esc** returns to the main menu and ends the run.

For a quick test, open `world/dungeons/greenfold/greenfold.tscn`, select its root, set **Run Seed** and **Start Layer** in the Inspector, then press **F6** (Run Current Scene). Try layer 4 to cross a checkpoint or layer 49 to test the ending. Direct launches without a character use Warrior. Use the same seed and layer to replay a layout. The seed applies to the layout and ground tile variation.

The reusable `ValBranchingLayout` generates connected grid cells and selects a far exit by breadth-first search. Neighboring cells use matching openings in the shared `ValDungeonRoom`; floor textures and wall colors can be supplied by another region. Greenfold owns forest decorations, progression, and enemy tuning. Only the active layer's rooms and guardians are instantiated. Later layers have up to eight clearings and use the existing Hobgoblin scene with higher health, damage, movement speed, and XP rewards.

After a clean import, run the headless checks:

```sh
godot --headless --script tests/smoke/launch.gd
godot --headless --script tests/smoke/dungeon.gd
godot --headless --script tests/smoke/greenfold.gd
```

## Greenmere Road

With a character in the arena, press **F8** to enter the hybrid travel region. Follow the authored road or explore the forest on either side. Press **E** at chests, harvest nodes, discoveries, and road gates. Press **F9** to open editor-only debug controls. See [playtesting and travel-region authoring](tests/TRAVEL_REGIONS.md).

Run `godot --headless --script tests/smoke/travel.gd` after importing, using a fresh test user-data directory so the persistence checks start with an empty journal.

## Fateknots and Loose Ends

Press **E** at the arena supply chest to start with a Fateknot and gold. Walk over drops, press **I** for inventory, and press **F10** from the arena to visit Merriwick at Loose Ends. Greenfold and Greenmere Road also drop Woodland loot. See the [Fateknot playtest and authoring guide](tests/FATEKNOTS.md).

## Early-game vertical slice

Begin a new character to create a separate save slot and receive a class starter. Walk north from Greenmere Approach into town and speak to Scout Rowan. Follow the road to Greenfold and challenge the Warden on layer five. **J** opens the quest journal, **M** maps Greenmere Road, **Q** uses a tonic, and **P** opens pause/settings. [Local playtest and authoring guide](tests/VERTICAL_SLICE.md)

## Environment TileSet showcase

Open `tests/terrain/showcase.tscn` and press **F6** in Godot to walk through the dirt and cobblestone samples. See the [terrain atlas and painting guide](tests/terrain/README.md) for atlas coordinates, missing transition patterns, and future biome setup.

## Animation laboratory

Open `tests/animation/animation_lab.tscn` and press **F6**. Compare body poses, held weapons, tools, sockets and mirrored directions, or enable **Live combat** to strike the dummy. See the [animation and artwork workflow](tests/animation/README.md).

## Greenmere NPCs and dialogue

Press **E** near Rowan, Mera, or a generated townsfolk NPC in Greenmere. To inspect seeds and populations, open `tests/npcs/population_lab.tscn`, press **F6**, and then **F10**. See the [NPC and dialogue authoring guide](tests/npcs/README.md) and [third-party notices](THIRD_PARTY_NOTICES.md).
