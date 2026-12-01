# VALEDORN: WHISPERS AT THE WOODLAND'S EDGE
### A playable Godot 4 exploration-RPG prototype

**Goal:** a *first vertical slice* of your fantasy world, not a full game yet. The project uses hand-made pixel art and original placeholder assets, no third-party plugins, and fully local GDScript.

## Launch

1. Install **Godot 4.7.x (standard version)** from https://godotengine.org/download/ . Godot 4.5+ should also work, but the project is targeted at the 4.7 release series.
2. Unzip this project anywhere on your computer.
3. Open Godot's **Project Manager** → **Import** → locate `project.godot` inside the `Valedorn_Godot_Starter` folder.
4. Select the imported project → **Edit**, then press **F6** (or the toolbar **Play Project** button / F5) to run.
5. Begin at Greenmere's crossroads. Walk up to **Tamsin Alder** and press **E** to accept the quest.

**Important:** Pressing F5 *inside the game* saves your progress. Pressing F5 in the *Godot editor* runs the game. Saves are stored in Godot's `user://valedorn_save.json` application-data location, not inside the project.

## Controls

| Key | Action |
| --- | --- |
| W/A/S/D or arrow keys | Walk around |
| E or Enter | Interact / advance dialogue / travel between zones |
| Space or J | Swing sword toward the direction you're facing |
| Q | Use healing tonic (restores up to 3 HP) |
| I | Open / close satchel |
| B | Buy a healing tonic for 15 gold when next to Edda |
| F5 | Quick-save (in game) |
| F9 | Load save (in game) |
| Escape | Close dialogue / inventory |

## What is implemented

- Two connected explorable maps: **Greenmere village** and **Twilight Woods**.
- Original simple pixel tiles, trees, buildings, player, NPC and spirit artwork.
- Character movement, solid-building and solid-tree collisions, camera follow.
- Tamsin Alder, Edda the Herbalist, and Guild Scout Reeve, plus the village noticeboard.
- Main quest **Whispers at the Woodland's Edge** with 3 discoverable clues, a forest wisp battle, return-to-Tamsin reward, and lore hints about the Ninth Lantern.
- Sword combat, hit points, healing, basic wisp AI, gold, experience, herbs, and potion buying.
- HUD, quest tracking, inventory overlay, dialogue, save/load.

## Your first playtest path

1. Find **Tamsin Alder** at the village crossroads (near the village square).
2. Follow the road **east** to the edge of the village and interact with **Path to the Twilight Woods**.
3. Find clues at the **northwestern stone (14,8)**, **southern lantern (27,23)**, and **northeastern tracks (40,10)**. They can be discovered in any order.
4. After the third clue, a **Moss Wisp** awakens in the southeastern forest. Use **Space/J** while facing the wisp to hit it (4 hits). Use **Q** when your HP is low.
5. Follow the trail **west** to Greenmere and speak to Tamsin to complete the quest.
6. Save with F5 and test loading with F9.

## Structure

```
Valedorn_Godot_Starter/
  project.godot
  scenes/
    main.tscn             # the Godot main scene
  scripts/
    game.gd               # game logic, quest, GUI, interaction, saving
    world.gd              # map rendering, scenery, solid terrain, interactables
    player.gd             # character movement, camera, combat animation
    enemy.gd              # roaming enemy AI, combat damage
  assets/
    tiles/                # 32x32 map textures
    props/                # buildings, trees, clue sprites
    actors/               # player, NPCs, wisp sprite
```

## How to learn by modifying it

1. **Dialogue**: open `scripts/game.gd`, find `_interact()` and change Tamsin's dialogue.
2. **Map**: open `scripts/world.gd`, find `_make_greenmere()` or `_make_woods()`. Add decorations using `_add_prop("flowers", point(25, 15))` and NPCs using `_add_object(...)`.
3. **Combat**: edit `scripts/enemy.gd` to change enemy speed, or `game.gd` to change sword range and damage.
4. **Movement**: edit `WALK_SPEED` in `scripts/player.gd`.
5. **Art**: edit PNG files under `assets/`. Keep consistent pixel dimensions for simple replacement. For real content production later, switch to proper TileMapLayer resources.

## Next development milestones

**0.2: Exploration foundations** — Replace code-drawn terrain with an editable Godot TileMapLayer. Add multi-room interiors, map transitions, persistent gathering, and true depth sorting.

**0.3: RPG systems** — Equipment and a 6-slot inventory, weapon stats, damage numbers, enemy types, XP-based leveling and skill points.

**0.4: World simulation** — Dialogue trees with choices, NPC schedules, quest journal, faction reputation, and regional discoveries.

**0.5: Valedorn expands** — Valeris city hub, Adventurers Guild, the Crownroad, Greenfold, Blackwake, northern Aurelion, and chapter-driven mysteries.

## Creative direction

**Genre:** 2D top-down story-driven action RPG. **Core pillars:** rewarding exploration, memorable characters, meaningful factions/choices, engaging small-scale combat, and a world that feels lived-in.

**Scope:** This kit is intentionally hand-authored and lightweight; the final Valedorn game will be much larger. This is not Stardew Valley code or assets.

## Known limitations

- Artwork is prototype-scale original placeholder pixel art. There are no animated sprite sheets yet.
- No gamepad support or mobile touch controls yet.
- The forest wisp flies freely through trees (intended ghost behavior).
- Main-quest progress is linear in this proof of concept.
- Two small bounded maps; no world-map travel or additional cities yet.
- Untested inside a local Godot runtime during assembly; if your installed editor reports a parse error, capture the exact line and it can be patched quickly.
