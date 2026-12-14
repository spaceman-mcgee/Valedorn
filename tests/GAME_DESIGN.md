# Valedorn — Game Design Foundation

## One-sentence pitch

**A top-down pixel-art fantasy action RPG where every settlement has stories to uncover, every route conceals something worth finding, and exploration changes the fate of Valedorn and Aurelion.**

## Player fantasy

You are not immediately a legendary chosen hero. You're an unproven traveler who can earn a reputation with local communities and the Adventurers Guild. You journey from relatively safe southern settlements toward ancient secrets, rival factions, ruins, occupied northern lands, and the mystery of the sentient seals.

## Design pillars

1. **Curiosity rewarded.** Hidden passages, journals, objects, NPC dialogue, and environmental puzzles all reward going off the main road. Important rewards are not just stat upgrades; they include new story context and relationships.
2. **Believable settlements.** Villagers have routines, goods, needs, and opinions. A town is a place to return to, not a list of shop interfaces.
3. **Readable action combat.** Relatively small enemy groups with distinct attacks, telegraphs, stamina/evasion later, and tactical equipment choices. No automatic grinding or inflated item numbers.
4. **Faction consequences.** Guild, Crown, coastal traders, northern houses, and ancient guardians may each see the region differently. Quests change local trust and access without forcing simplistic good/evil decisions.
5. **Slow mystery, big world.** The Ninth Lantern and ancient constructs are late-game payoff, not a tutorial cutscene. Early clues hint at something much older than the kingdoms.

## Core loop

**Explore → Notice a mystery → Talk/investigate → Survive an obstacle → Gain knowledge/gear/trust → Unlock routes → Explore farther.**

NPC quests should let the player use observation, exploration, dialogue, or combat where possible. Combat should be a meaningful option, not the only solution to every problem. Players can also return to safe settlements to shop and hear updates.

## First playable chapter: Whispers at the Woodland's Edge

**Setting:** Greenmere and the nearby Twilight Woods.

**Starting situation:** The player arrives in Greenmere as sightings of strange lights worry the loggers. A local girl, Tamsin Alder, asks for help.

**Prototype beats:**

1. Arrive in Greenmere, hear rumors from Reeve, shop at Edda's, and read the noticeboard.
2. Accept Tamsin's request.
3. Walk east to the Twilight Woods, search for a boundary stone, lantern, and unusual tracks in any order.
4. Learn that the boundary markers are ancient seals; find the words **Ninth Lantern** scratched beneath a lantern.
5. A Moss Wisp manifests. Fight it with the starting sword and healing tonics.
6. Return to Tamsin for a reward and a hint toward the larger mystery.

**What the prototype deliberately omits:** a world map, the larger capital Valeris, interiors, multiple weapons, dialogue decisions, alternative non-combat solutions, complex combat animations, and a full character-creation system. Adding those before the basic explore/quest/fight/return loop is enjoyable will slow down iteration.

## World expansion roadmap

| Zone | What it adds | Possible adventure |
| --- | --- | --- |
| **Greenmere / Greenfold** | First quests, woodland travel, gathering, local relationships | Logging disputes and failing ward stones |
| **Valeris** | Dense city NPC systems, merchants, Adventurers Guild, politics | Disappearing records in the Grand Courts |
| **Crownroad** | Travel encounters, routes, trade, caravans | Bandits, soldiers, or difficult moral choices |
| **Blackwake / Black Fort** | Coastal gameplay, pirates, ruins and dungeon bosses | The Dread Baron of Yaogul beneath the fortress |
| **Lumenhold** | Divided northern factions and occupation consequences | Choose whom to aid in a fractured capital |
| **Winter's Vigil** | Cold-biome survival and ancient magical technology | Discover a greater seal and the truth of the war |

## Proposed progression (not in the playable prototype yet)

- **Discovery experience:** locations, lore entries, routes, or clever problem-solving reward small amounts of XP, not just monster kills.
- **Character stats:** health, stamina, strength, agility, insight, and willpower; keep the first implementation simple.
- **Equipment:** weapon, body armor, accessory, and two consumable slots. Every upgrade should feel like a gameplay choice.
- **Enemy ecology:** woodland creatures, bandits, cult remnants, arcane manifestations, constructs, undead — differentiated by region.
- **Quest state:** a data-driven journal with states `unseen`, `available`, `active`, `ready_to_turn_in`, `completed`, `failed` where appropriate.
- **World events:** faction relationships and player decisions change guards, shop inventories, roads, and dialogue.

## Technical direction

The supplied 0.1 prototype prioritizes getting *something playable*. `world.gd` draws tiles and scene objects directly, which keeps the first project simple. Once the concept is proven, do not keep putting every system inside `game.gd`.

The recommended 0.2 architecture is:

```
scenes/
  player/Player.tscn
  enemies/MossWisp.tscn
  levels/Greenmere.tscn
  levels/TwilightWoods.tscn
  ui/HUD.tscn
  ui/DialogueBox.tscn
scripts/
  components/HealthComponent.gd
  components/Interactable.gd
  systems/QuestManager.gd        # autoload
  systems/GameState.gd           # autoload
  systems/InventoryManager.gd    # autoload
  systems/SaveManager.gd         # autoload
resources/
  quests/*.tres
  items/*.tres
  dialogues/*.tres
```

Move toward scene composition, custom Resources for items and quests, and TileMapLayer for editable maps, while keeping the first version's story as a regression test.

## Concrete 0.2 priorities

1. Test this kit and fix any interaction and collision issues.
2. Move the player, wisp, and HUD into separate scenes you can edit visually.
3. Introduce `TileMapLayer` and an actual shared TileSet, so you can paint towns without writing code.
4. Make dialogue data-driven and introduce one consequential choice for the first investigation.
5. Replace a single sword swing with an animated four-direction attack and readable enemy windup.
6. Add discoverable landmarks and a simple map journal.
7. Add automated build/test checks when the systems grow.

**First game-development principle:** polish the small explore/quest/fight/return cycle before expanding the world map.

## Hybrid overworld

Valedorn uses four kinds of places:

- **Settlements** are authored cities, villages, and towns.
- **Travel regions** connect destinations with authored roads. An authored roadside reserves space for trees, signs, NPCs, and quest landmarks. Walk past it into seeded wilderness in the same scene.
- **Dungeons** are procedural exploration runs with their own progression. Greenfold retains 50 forest layers, checkpoints every five layers, and enemy scaling by depth.
- **Points of interest** are authored structures or encounters. A regional profile can place them at eligible wilderness sites.

A travel-region mask protects the road, its irregular verge, and marked entrances. Wilderness terrain and major discoveries repeat from the region seed. Population checks use sites on reachable ground and apply spacing and quantity limits. Example provisional chances include 4/7 herbs, 2/7 enemies, 1/7 treasure, 1/14 camps, 1/49 ruins, 1/147 rare encounters, and 1/343 Forgotten Chambers. Region profiles control how risk increases at greater walking distances from the road.

The provisional population interval is seven in-game days. Permanent terrain and landmark discoveries survive refreshes. Unique rewards remain collected. Ordinary encounters and repeatable rewards use their current refresh period. The Greenmere Road scene provides temporary debug controls for time and regeneration while the world clock and inventory systems are pending. See [Hybrid travel region development](TRAVEL_REGIONS.md).

## Fateknots and Loose Ends

Fight guardians, open chests, and gather resources to collect physical loot. Equipment can drop ready to wear or inside a Woodland Fateknot. A knot reveals its rarity, origin and item level immediately. The item and rolls remain hidden until a Fateweaver unravels it.

At Loose Ends in Greenmere, Merriwick Thimblethorn can **Trust Fate** to roll from all eligible categories or **Guide Fate** for an added fee to narrow the category. The knot's rarity and identification seed are fixed at acquisition. Perfect Knots are independent of rarity and maximize rolled attributes. The equipment is yours as soon as the transaction succeeds. The reveal can be skipped.

Gold, stackable supplies, unique rewards, individual equipment, and individual Fateknots share the playtest inventory. Equipping compatible gear uses the existing combat damage path. Protected-item flags reserve future death rules.

**Reweaving** will reroll eligible existing attributes. **Unthreading** will salvage equipment into materials such as **Fate Thread**. Wonderseeds are cultivation rewards. Echoes are potential rewards associated with significant defeated enemies. Each will have its own lifecycle and can supply rewards through the shared inventory when implemented. [Fateknot playtest and authoring guide](FATEKNOTS.md)

## Early-game vertical slice

The arena serves as a temporary opening area. A new character receives a protected starter weapon appropriate to their class, and optional opening prompts introduce the controls. Greenmere links Scout Rowan, Greenmere Road, and Loose Ends. Woodland Watch leads through the road to the Warden on Greenfold layer five. The Warden milestone allows promotion from Wayfarer once the character reaches level ten. The fifty-layer Greenfold expedition remains available beyond that first promotion.

Experience advances character level. Adventurer rank describes proven accomplishments and sets a level cap. Settlement reputation and global renown are separate from both. Ordinary enemy kills can earn XP and advance an accepted contract. Reputation comes from specific accomplishments and quest turn-ins.

The prototype uses separate, versioned character slots and a shared transition entry point with named spawn anchors. Manual saves resume at a safe scene anchor or checkpoint. This is provisional and does not imply the final save, death, or challenge rules. See [vertical slice implementation and testing](VERTICAL_SLICE.md).

## Modular character animation

Bodies animate shared actions. Equipment definitions supply separate art and grips, while frame attachment profiles control hand positions and directional draw order. The visual rig follows the existing combat controller and cannot fire weapons or damage targets. Native 32×48 locomotion art stays in use. The temporary weaponless action frames, direction mirroring, and tool previews are documented in the [animation and artwork workflow](animation/README.md).

## Greenmere conversations and population

Major and minor NPCs use authored Dialogue Manager files. Rowan retains the quest and merchant interactions, Mera provides a second permanent shopkeeper, and Merriwick opens the existing Fateweaver interface. Ambient townsfolk reuse shared character visuals and draw authored responses from occupation, personality, reputation and story rules. Character saves retain residents and recent dialogue, and visitors refresh on an in-game interval. See the [NPC and dialogue authoring guide](npcs/README.md).

## Wealth, trade and adaptive fortune

Adventurer, Merchant, Artisan and Explorer describe compatible playstyles.
Every combat class can pursue any combination. Combat earns respect,
reputation opens doors, wealth buys optional opportunities, and fortune
improves the odds of discovering an opportunity the player still has to earn.

The prototype adds gemstone stacks, cultural treasure preferences, finite
merchant stock and demand, the Fortune Slot, and a seeded woodland cave
encounter. Gold is the standardized currency. Ruby, emerald and sapphire are
tradeable gems; amethyst, pearl and diamond are reserved content. Cultural
tendencies and market prices are data, and the examples establish no permanent
lore. See [Economy, Treasure and Fortune](ECONOMY_TREASURE_FORTUNE.md) for
configuration, provisional values, artwork paths and playtesting.

## Passive creatures and ambient wildlife

Passive animals use shared species definitions, weighted appearances and
scene-local placement groups. Greenmere chickens peck, wander and flee.
They yield one feather on defeat and award no combat XP. Horses graze and
can startle nearby, with protected livestock excluded from combat damage.
Character saves retain animal homes, appearances, respawn deadlines and
uncollected feathers. See [Passive creature authoring](wildlife/README.md)
for the lab, Inspector settings, and artwork workflow.

Species can investigate, startle, flee, or ignore nearby danger. Spawners
can restore a group on its own timer, keep defeats permanent, or wait for
the next eligible regional refresh.

## Seamless overworld foundation

The development lab uses normalized geography, fixed road geometry and
streamed terrain around one player. The synthetic fixture is for testing
chunk boundaries, collision and the travel timer. Campaign placement and
travel estimates await the original Valedorn and Aurelion map.
See [Seamless overworld development foundation](../docs/WORLD_BLOCKOUT_GUIDE.md).

## Warrior heavy momentum and specializations

Released heavy attacks carry the Warrior forward through ordinary collision.
The base profile targets 32 px at full charge and preserves the existing
damage and hit window. Blade Dancer explores longer lunges and faster
attack chaining. Bastion explores shorter commitment, stronger impacts
and resistance to lighter interruptions. Blocking, counterattacks and
skill trees remain future work. See the [heavy attack lab and authoring
guide](combat_lab/HEAVY_ATTACK.md).

Named region overlays, explicit crossing permissions and arrival timing
can be tested on the synthetic fixture.

## Physical currency

Bronze, Silver, and Gold are independent physical balances. Bankers offer
manual exchange at ten Bronze per Silver and ten Silver per Gold. Each
ordinary coin reward makes one 4/7 Bronze, 2/7 Silver, 1/7 Gold roll after
the loot system chooses currency. See [the economy guide](ECONOMY_TREASURE_FORTUNE.md)
for merchant pricing, authoring, migration, and the currency lab.

## Combat Energy and Bastion defense

Ordinary, charged and sustained actions use the shared Energy component
for all four classes. Warrior and Blade Dancer retain the charged lunge.
The experimental Bastion profile trades it for a frontal shield and a
brief rewarded parry window. See [combat costs and lab controls](combat_lab/COMBAT_ENERGY.md).

## Selectable Warrior specializations

Blade Dancer and Bastion can be activated outside combat through **K**.
They retain separate mastery levels, points and purchases across switches
and saves. Character level, rank and equipment remain shared. See the
[specialization guide](../docs/SPECIALIZATION_GUIDE.md) for implemented
skills and lab controls.

## Visual effects and training

PVFX Foundry supplies visual feedback for class attacks, defensive timing and world interactions. Combat, loot and progression remain authoritative for their events. The development-only Training Grounds are physically connected to the south end of Greenmere Approach. The class pads, practice chest and specialization tests use disposable character state. The world XP bar uses the existing 101-frame Health artwork with a separate green palette and shows progress toward the next character level. See [VFX and Training Grounds](../VFX_GUIDE.md) for authoring and playtesting.
