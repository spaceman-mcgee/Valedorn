# Vertical slice playtest and implementation

## Play the connected route

1. Check out the existing `feature/greenfold` branch. Import `project.godot` into Godot 4.7 and press **F5**. Choose **New Game**, then make a character of any class. This creates a new slot and equips the class's protected starter.
2. New characters start on Greenmere Approach. Walk north with **WASD** to enter town. Movement through the marked openings handles scene transitions. In combat, use the mouse to aim and attack, **Space** to dodge, and **1** for the class ability.
3. Approach Scout Rowan and press **E**. Accept **Woodland Watch** and optionally **Road Patrol**. **J** opens the journal. Walk east through the tree line opening to reach the woodland road.
4. Follow Greenmere Road toward Woodland Gate, fight and collect drops along the way, and press **M** to see the authored road, gates, player, and explored countryside. Unknown structures and treasure are absent from the map. Walk through the far gate to enter Greenfold.
5. Clear guardians and press **E** near each gold exit arrow. Layer five has a checkpoint and a purple Warden using placeholder Hobgoblin art. Defeat it to earn the first rank milestone. Level ten plus the milestone permits promotion. **R** restarts at the latest checkpoint. For a quick test open the Greenfold scene, set **Start Layer** to five, and run it with **F6** outside a loaded slot, or use **F12** in a debug build.
6. Press **Esc** in Greenfold to return to Woodland Gate when you entered from the road. Cross back and walk west through Greenmere Gate. Return to Rowan to turn in your quests and see the Trusted greeting and merchant discount. Open **I** to sort, filter, compare, lock, or equip items. **Q** consumes a Healing Tonic when missing health.
7. Visit Loose Ends on the west side of Greenmere and press **E** near Merriwick. Unravel a Fateknot, compare it, and equip the result if appropriate. See [Fateknot authoring and testing](FATEKNOTS.md).
8. Press **F5** or **P → Save**. Use **P → Return to main menu**, select the character's slot, and choose **Continue**. **F7** and **F8** from the arena still open Greenfold and Greenmere Road directly for focused playtests.

## Architecture and authoring

| Area | Source and behavior |
| --- | --- |
| Character state | The existing `GameState` autoload captures one active player and owns the save snapshot, inventory, achievements, reputation, quest records, and named transition destination. `ValClassEntry` restores health, Energy, and the shared progression component for the chosen class. Dungeon layers keep the existing player instance. |
| Save files | `systems/save/character_saves.gd` stores version 2 ConfigFiles under `user://characters/`, with character, loot, and game sections. A temporary file is written before replacing the slot and the previous file is backed up. An unreadable primary is attempted from its backup. A legacy version 1 slot is selectable and migrates to a new slot on the next save. Settings use a separate INI-style file. |
| World state | Managed slots store their region seed, exploration, permanent journal, consumption records, pending loot, checkpoints, seed, day and time. Region visits do not reroll geography. Greenmere's existing seven-day refresh uses the shared clock. Standalone test scenes without a slot retain the older regional test journal. |
| Transitions | Call `GameState.travel_to(scene_path, spawn_id)` and resolve the identifier against authored markers in the destination. Greenmere understands `south`, `road`, and `loom`; the travel scene understands gates `A` and `B`. Greenfold uses its latest recorded five-layer checkpoint when entering from the road or resuming. Arena shortcuts also support a fresh run. |
| XP and ranks | Edit `data/progression/early_game.tres` for the XP curve, stat growth, trivial-enemy reward reduction, bank size, rank caps and requirements. The optional rank keys include level, minimum lifetime XP, boss, quest, dungeon milestone and renown. Enemies expose reward XP and source level. The next milestone appears on the HUD when capped. |
| Quests | Add stable definition IDs to `data/quests/greenmere.tres`. Define category, giver, description, location, goals, and XP, gold or reputation rewards. Objectives match event and ID and may require a count. Persistent accomplishments can satisfy objectives accepted later. To offer a follow-up, add its ID to the NPC and use a `quest:<prior-id>` prerequisite. |
| NPCs and reputation | `ValNpcProfile` holds identity, portrait, greetings, quest IDs and a base price. Assign it to the placeholder Greenmere scene for another authored NPC demonstration. Price and relationship thresholds live in `data/progression/reputation.tres`. Services can check the same scope points; the merchant uses Greenmere's local relationship. |
| UI and events | `GameState.game_event` is the shared signal for gameplay achievements and UI notices. `ui/HUD/` hosts health, Energy, XP/rank, gold, tonic quick-use, tracked goals, journal, map, pause/settings and the reusable boss health bar. `ui/loot/inventory_panel.gd` retains inventory identity when sorting and filtering. Locks protect against sale separately from narrative protection. |
| Debug | **F12** in editor/debug builds opens development controls for XP, the cap, boss milestones, quests, reputation, death, and teleporting. Existing inventory and travel debug panels still provide loot, gold, and seed controls. Create another slot from the main menu to test a clean character. |

### Provisional decisions

- Seven rank caps advance by ten levels up to seventy. Higher-rank requirements are placeholders. The layer-five Warden awards a one-time 1,470 XP as a playtest shortcut. XP banking holds two current-level thresholds, and enemies at least six levels below the player award 25% XP. Each level adds two maximum HP. These numbers are tuning values.
- Autosaves occur at settlement arrival, checkpoint milestones, the Warden, and quest acceptance/turn-in, with a settings toggle. Manual saves store the area's named entry, or the latest Greenfold checkpoint, rather than mid-combat position. Enemy HP, projectiles, floor drops and transient encounters in Greenfold are not serialized. Returning to a checkpoint rebuilds its layout from the same seed.
- Death preserves gear and the existing immediate respawn model. The active layer uses its own entry, so death does not regenerate its loot or encounter state. Greenfold checkpoint restart is separate. Destructive penalties, death choices, and a standalone death screen are pending.
- The quest engine can listen for arbitrary named events. Starter content exercises discovery, boss and enemy objectives. Delivery consumption, repeatable resets, rank-event objectives and branching conversations need dedicated gameplay integrations.
- The settings panel includes volumes, fullscreen/windowed, autosave, damage numbers, loot notices and reduced effects. Control rebinding, UI/pixel scaling controls and a screen-shake setting remain pending. The map is a local schematic for Greenmere Road.
- Inventory supports stack consumption, single-item locking, comparison, sorting and filtering. Stack splitting, discard confirmation and configurable quick-slot assignment remain pending. No inventory item discard flow is provided.
- Scene changes use the existing class factory and a centralized routing method. Fades, production portals, character deletion and a dedicated boss arena are pending. Greenmere and the Warden are provisional layouts, not final geography or story.

### Artwork to replace

Opening-area training signs and prompts, Greenmere settlement tiles and buildings, Rowan and Merriwick portraits, the Warden sprite and telegraphs, rank badges, boss and player HUD frames, journal/map icons and backgrounds, tonic/quick-slot sprites, and eventually death/checkpoint visuals. The prior Fateknot guide lists loot and identification artwork.
