# Fateknot playtest and authoring

## Play the loop

1. Check out `feature/greenfold`, import `project.godot` in Godot 4.7, and press **F5**. Create any of the four classes.
2. In the arena, walk a short distance right to **E Supplies** and press **E**. This chest guarantees a Woodland Fateknot and drops 28 gold for testing. Fight the Hobgoblins to find additional gold and gear. Walk over loot to collect it, or use **G** for manual pickup. **I** opens your bag.
3. Press **F10** from the arena to visit Loose Ends. Press **E** within reach of Merriwick. Select a knot and choose **Trust Fate** or an eligible **Guide Fate** category. **Unravel** charges the listed gold and shows a skippable reveal. **Trust Fate (bulk)** handles affordable knots in bag order and lists the results.
4. Select the item to compare it against the equipped slot. Use **Equip / Unequip** on compatible gear. At Loose Ends you can sell spare, unprotected, unequipped equipment. Press **F5** to save the character and inventory and use **Continue** on the main menu to reload.
5. Return to the arena with **Esc** after closing the panel. Press **F7** for Greenfold, where defeated guardians drop Woodland loot and checkpoints have chests. Press **F8** for Greenmere Road, where enemies, supply chests, harvestables and permanent discoveries use the same drop pipeline. Greenmere keeps unclaimed rewards when you leave and reenter within the relevant refresh period. Greenfold discards floor drops when a layer is replaced. Collect them before descending.

In a Godot debug build, **F11** toggles the inventory debug tools. **0–4** drop manual-pickup knots from Legendary to Common, **P** drops a Perfect Knot, **H** drops direct equipment, **O** adds gold, **Z** sets gold to zero, **B** toggles a full-bag capacity test, and **M** simulates 20,000 rarity rolls. Inspect an item in the debug panel to see its instance ID and seed or pool where applicable. Use the shop's Guide Fate choice to force an eligible category. Greenmere's **F9**, then **L**, inspects assigned regional reward entries. The debug controls are guarded by Godot's debug-build flag.

## Rule of Seven and stored results

The table first checks whether a reward occurs, then selects a category using entry weights. For an eligible equipment reward, rarity checks cascade from the highest eligible tier. Each failure advances to the next tier. After rarity, the table chooses between direct equipment and a Fateknot. The Perfect chance is conditional on a knot and independent of rarity.

| Rarity | Conditional chance | Effective chance among equipment rewards with all tiers eligible |
| --- | --- | --- |
| Legendary | 1/343 | 0.292% |
| Epic | 1/49 | 2.035% |
| Rare | 1/14 | 6.977% |
| Uncommon | 2/7 | 25.913% |
| Common | Guaranteed fallback | 64.784% |

Effective chance is the tier's conditional chance multiplied by the chance of failing every earlier eligible tier. It excludes the chance of dropping loot and selecting the equipment category. Catalog order controls the cascade. Configure the last eligible tier as guaranteed. A knot stores its own seed, rarity, pool, origin, level, categories, condition and protection flags. Unraveling selects and rolls equipment from that seed and category choice. The same content catalog and the same choice reproduce the result. Identification never rerolls rarity.

## Author new content

- **Equipment definitions and rarity.** Open `data/loot/woodland_catalog.tres` in the Inspector. Add a stable key to **Equipment**, with name, description, category, slot, class list, base stats, attribute ranges as `Vector2i`, eligible tiers, and optional effect IDs. An empty class list is universal. Set an optional `icon` texture. Reserve an `equipped_visual` reference for future appearance work. Add the definition ID to one or more named **Pools**. Rarity dictionaries hold the conditional fraction, color, visual intensity, maximum extra attributes, stat range offsets, trait IDs, gold fee, and optional `drop_sound`.
- **Loot tables.** Duplicate a `.tres` in `data/loot` or create a `ValLootTable`. Set the regional pool ID, knot title, number of rolls, overall drop chance, Fateknot chance, Perfect chance, pickup mode and pickup radius. Each weighted row uses `kind` and `weight`. Use `gear` for the equipment pipeline. Supply `id`, `name`, `amount` and optional `protected` for ordinary rewards. Enable **Protect Generated Equipment** for protected gear sources. Disable **Allow Perfect** to balance without Perfect Knots.
- **Reward sources.** Assign **Loot Table** and optionally **Bonus Loot Table** on a Hobgoblin or regional spawn rule. Greenmere, Greenfold and the arena use the optional enemy overrides. To wire a new chest or quest reward, call `ValWorldLoot.rewards` with its table, position, origin, item level, stable source ID and seed. Travel region tables are resolved in `region.gd` and saved as pending rewards. Pass a reachability predicate to the spawner when the scene has invalid terrain.
- **Fateweavers.** Attach `ui/loot/fateweaver.gd` to an NPC node. Set its name, shop title, greeting, interaction radius, and path to an instance of `inventory_panel.tscn`. The interaction opens a shop panel. `ValFateweaverService` validates ownership, gold, category and result before replacing a knot in its existing slot. A full bag can still unravel a knot because the operation needs no new slot. Physical pickups remain on the ground when the bag is full. Unraveling consumes gold and the original knot once.
- **Stat and effect hooks.** `equipment_effects.gd` aggregates the compatible gear selected by the existing class entry. `GameState.damage_bonus()` supplies base and rolled damage to the existing Warrior and shared-class attacks. Briar Edge adds one damage. The Ring of Wandering increases equipment discovery rolls by 1/7 when its trait is eligible. Defense and maximum Energy affixes are shown as provisional data. Add later effects as handlers here or via specific combat events. Avoid adding item-specific branches to player controllers.

## Presentation, files and limitations

`systems/loot` contains the probability helper, catalog/table Resources, generation, equipment effects, inventory, Fateweaver service, and reusable `world_drop.tscn`. `ui/loot` contains the bag, shop, NPC interaction and skippable reveal. `data/loot` contains Woodland data and placeholder reward sources. The prior mock travel reward Resource was replaced by these tables.

Recommended art includes item and category icons, a seven-thread Fateknot sprite for each regional motif, rarity glows and beams, a Perfect Knot trail, a soft landing puff and shadow, two chest states, Merriwick and the loom, and a silhouette-to-icon reveal. Replace drawing in `world_drop.gd` and the reveal tween in `inventory_panel.gd` without changing loot generation. Add rarity-specific sounds in the catalog.

Prototype state is part of the existing explicit playtest save. Greenmere's regional clock and pending geography rewards still use their separate region file. Loot on dungeon floors and in the arena is session-local. Existing player death behavior is preserved. Protection flags are saved for future death rules. Consumables, defense and Energy affixes are inventory/data prototypes. Reweaving, Unthreading, Fate Thread crafting, Wonderseeds, Echoes, final balancing and layered equipment art remain reserved.
