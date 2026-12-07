# Economy, Treasure and Fortune

## Wealth and treasure

Adventuring, trade, artisan work and exploration are available to every combat
class. The economy prototype connects collecting and spending gold, trading
commodities, and funding optional discoveries. Prices, probabilities and names
below are provisional.

`data/economy/treasures.tres` is the shared item definition resource. Add a
stable key and a definition with name, description, kind, value, stack limit,
rarity, eligible sources and crafting tags. The `culture` and `regions`
dictionaries contain independent value/weight multipliers. The `buyable` and
`sellable` flags constrain market transactions. Gold goes into the existing
character balance. Gems stay in inventory, in stacks of up to 49. These values
are editable. Amethyst, pearl and diamond have definitions but no production
loot weights or merchant offers yet.

### Adding artwork

Put individually exported transparent PNGs in `assets/items/treasure/` as
`gold_coin.png`, `ruby.png`, `emerald.png`, `sapphire.png`,
`amethyst.png`, `pearl.png` and `diamond.png`. Start with a 16×16 canvas
for single icons, with a 24×24 or 32×32 canvas if a pile needs more room.
No fixed slice size applies to individual icons. Align sprites around
their center for the floating pickup animation.

In the treasure resource's Definitions dictionary, add an `icon` key with
a Texture2D value and drag in the PNG. Add optional `world_sprite` for a
world-specific version such as `ruby_pickup.png`. Small and large pile
illustrations can be separate source art. Each definition currently selects
one world sprite, with the inventory icon as fallback. The inventory
balance uses the gold icon. Loot drops use nearest-neighbor sampling at
native size. Item rows inherit the project's nearest-neighbor setting.
The gold artwork uses the eight-frame sheet at `assets/gold.png`. Missing gemstone artwork uses tinted placeholder squares for drops and text labels
in the inventory.

### Loot and transactions

A `ValLootTable` can reference a `ValTreasurePool`. Its treasure roll has
its own seeded random stream, separate from equipment and Fateknot rolls.
Tune four independent pieces of the result.

1. The pool rolls for treasure appearance. Chest 3/7, enemy 1/7,
   hidden cache 2/7, ruin 4/7, and the Road Patrol quest 3/7.
2. It picks an item by relative weight among items eligible for the source.
   Chest defaults are gold 21 and 7 per active gem. Human gold weight is
   doubled, goblin ruby weight quadrupled, and dwarf emerald weight quadrupled.
3. It draws quantity from each item's configured range. Default gold is 7–21
   and active gems 1–2.
4. After an eligible treasure roll, ruins have a separate 1/7 chance to double
   the quantity and mark the cache rich.

Set geographical origin at the reward call, and set source ownership in the
loot table or travel spawn rule. Leave either blank for neutral weighting.
A field owner can override the table's owner. Existing ordinary loot rolls
still supply gold, equipment, Fateknots, and materials. Road Patrol uses the
same treasure pool interface and queues the bonus if the bag is full. Claim it
from the inventory after freeing space.

All production gold mutations use the shared inventory transaction methods.
The wallet accepts 0 to 1 billion gold. Item purchases and pickups check
capacity before charging or committing. Locked, equipped and protected
items are exempt from ordinary sales. Physical rewards have stable claim
IDs, and the arena chest and Greenfold checkpoint chests retain rolled
contents even if only some items were collected. Travel sources continue
using the region's existing pending rewards and consumed-site records.

## Regional trade

Market resources under `data/economy/` configure region, culture, retail and
purchase margins, per-item price multipliers, stock, demand, merchant budget,
saturation, reputation discounts and restock days. Assign a market resource
to an NPC profile. Occupation or specialty is expressed through that market's
configured goods and multipliers. Supply is limited by current stock. Higher
player reputation can lower the asking price, and successive sales reduce
what a buyer will pay. A merchant's bid always stays below its own current
ask. Purchases and sales update market state and inventory together.

Scout Rowan supplies timber; Mera Alder buys it at a premium until demand or
budget runs out. The first timber costs 7 gold with no discount and sells
for 10 gold in Mera's first offer. Both are in Greenmere for this prototype.
Mera also buys gems and sells the two Fortune consumables. Existing Dialogue
Manager files display live offers and stock through controlled service tags.
Timber is the only active trade-route commodity. Add goods such as salt, fish,
textiles or iron to the catalog and list their IDs in market profiles. There
is no travel-cost simulation, speculative market, or auction system yet.

## Fortune Slot and caves

Use **I**, select Last Breath or Fate’s Favor, and click **Equip selected**.
The slot reserves exactly one item. Click **Return to bag** to unequip it.
Additional copies stay in the bag. The slot stays empty after use until the
player equips another item.

- Last Breath prevents a fatal hit in both current player-controller types
  and restores 21 HP, limited by maximum health.
- Fate’s Favor adds one numerator step to the next new eligible cave roll.
  It stays equipped if the cave is already resolved or the odds are capped.
- Add Fortune definitions with kind `fortune`, an effect ID and any effect
  parameters. Extend the effect interface in `fortune.gd` for new triggers.
  Manual-use effects are reserved.

`adaptive_fortune.tres` configures 1/7 base odds, +1 after 7, 14 and 21
qualifying encounters, and a 4/7 cap. A defeated travel encounter counts
once per spawn identity when the character is no more than three levels
above its difficulty. The system compares compatible acquired gear by slot
using actual damage bonuses and eligible equipment traits. A two-point
improvement over the best recorded score resets stagnation. Identification
can qualify. Removing or selling gear does not lower the recorded best.
Entering a cave, taking damage and waiting do not affect stagnation.
Explorer, Artisan and Merchant fortune tracks are reserved.

Greenmere Road can place a woodland cave at a reachable wilderness site.
Look for the small rock marker. Press **E** to survey, then **E** to collect
ordinary herbs or wake a guardian. Defeat the guardian before interacting
again for the chamber cache. The extraordinary cache contains a Woodland
Fateknot and can have bonus treasure. The rock marks an outdoor encounter
prototype; a dedicated cave interior and cave art are future work.
The original rare Forgotten Chamber remains independent of this roll.

## Saves and future hooks

Existing character saves gain an optional `economy/state` section and an
optional inventory `fortune_slot` field. Older saves use empty economy
defaults and initialize gear history from their existing inventory.
Markets, one-time opportunities, resolved chests, encounter history,
upgrade history and cave outcomes are stored in the same save transaction
as the inventory. Use normal saving and keep autosave enabled for immediate
persistence. Deliberately restoring older save files or disabling autosave
and loading an earlier snapshot remains ordinary rollback.

`ValWealthOpportunity` can check gold, rank, regional access, reputation,
completed quests and possessed items. Requirements other than gold are
eligibility checks. A successful payment stores a per-character unlock,
leaving the encounter to be completed separately. The lab includes a 7-gold
excavation. `ValPropertyDefinition` associates an ownership deed with its
location, scene through the deed, benefits and upgrades. Property purchases
in the main game, storage, crafting stations and construction await content.

## Local playtesting

1. Run the main project with **F5**. Start or continue a character. Follow
   the opening road into Greenmere. Speak to Rowan and Mera with **E**.
2. Earn gold from the road, arena chests or quests. Ask Rowan about timber and
   buy one, then ask Mera what she is buying and sell it. Compare the prices,
   then try more sales to see the offer decrease as demand fills.
3. Buy a Fortune consumable from Mera and equip it using **I**. Try Last
   Breath against a Hobgoblin or equip Fate’s Favor before surveying a new
   Greenmere Road cave. Exit and reload after saving to verify the outcome
   persists.
4. For isolated testing open `tests/economy/economy_lab.tscn` and use **F6**
   in the editor. It starts an unsaved lab character. Grant items, run 7,000
   chest rolls for each culture, compare market offers, simulate a fatal hit,
   raise stagnation, revisit a fixed cave, fund the excavation or round-trip
   the serialized state.
5. Run `godot --headless --path . --script tests/smoke/economy.gd` for
   automated economy and save coverage.
