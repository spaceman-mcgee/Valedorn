# Warrior specialization and mastery

Press **K** or select **Pause → Specializations**. Warriors start in the
base class. Switch outside combat after attacks, dodge, guard recovery and
transitions end. Switching preserves Health, Energy, equipment, character
XP, rank, inventory and story progress.

Blade Dancer retains charged heavy attacks with increased movement and a
faster swing. Bastion replaces right-click with the guard and parry stance.
An equipped Briarblade or another weapon explicitly marked as one-handed
and a shield are required in production. The first Bastion activation can
issue a protected Training Shield if the off-hand is free and the bag has
room. The item remains owned after switching.

## Mastery and points

Each tree starts at level 1 and zero points. Required XP is 100 + 50 ×
(current mastery level − 1). The cap is 35 and each level awards one point.
The last successful eligible Warrior strike records its specialization for
the enemy reward. When the enemy dies, its eligible combat XP after
trivial-enemy scaling also awards that specialization's mastery XP.
Each enemy pays once per life. Base-class kills, dummies, passive animals,
quests, and exploration do not award mastery.

Only the active tree can spend its points. Ordinary nodes cost one and
capstones cost three. Purchases check mastery, prerequisite ranks and point
balance. Both trees and unlocked nodes persist using stable IDs. Existing
saves start at base class. There is no production respec service yet.

## Implemented nodes

| Tree | Branch | Purchasable skills |
|---|---|---|
| Blade Dancer | Momentum | Flowing Blade, Featherstep, Follow Through, Dancing Whirlwind, Slipstream |
| Blade Dancer | Rhythm | Rhythm of Steel, Second Wind, Efficient Form, Unbroken Rhythm, Blade’s Breath, Perpetual Motion |
| Blade Dancer | Precision | Surgical Strike, Opening Gambit |
| Bastion | Guardian | Iron Guard, Firm Foundation, Steadfast, Unyielding |
| Bastion | Duelist | Perfect Timing, Counterforce, Guarded Breath |
| Bastion | Juggernaut | Crushing Steel, Heavy Hand |

Rhythm gains one stack per eligible landed attack up to seven, loses one
on a miss and two on enemy damage, and decays after three seconds without
an eligible hit. Each stack adds 3% light swing speed. Second Wind rewards
three landed light attacks in the same combo. Perpetual Motion activates
on a new climb to seven stacks, lasts four seconds and cannot refresh
during its own duration.

Perfect dodges use hostile attacks that pass their existing hit geometry
and connect within the first half of dodge invulnerability. A consumed
attack packet cannot reward another dodge or parry. Slipstream lasts three
seconds. Opening Gambit and Counterforce last four seconds or until the
next qualifying hit. Surgical Strike has a 1.5× critical damage multiplier.
Crushing Steel extends ordinary hit stagger on Hobgoblins. The HUD displays
temporary status text and mastery-level notifications.

## Unavailable nodes

- **Blade Dancer:** Pursuit, Unbound Blade, Cadence, Severing Edge, Exploit Weakness,
  Razor’s Edge, Perfect Form, Death’s Dance.
- **Bastion:** Iron Resolve, Last Stand, Living Fortress, Deflection, Riposte,
  Reversal, Retribution, Shield Bash, Armor Breaker, Unstoppable, Siege Breaker,
  Earthshatter.

These nodes are described in the menu and cannot be purchased. Available
nodes may bypass a planned prerequisite so unfinished mechanics do not
block the prototype. Bleeding, Vulnerable, Fortified, projectile reflection
and posture are future work.

## Authoring and modifier order

Create a ValSpecialization resource in data/specializations/ with a stable
ID, class, display text, theme/icon, mastery parameters, unlock requirements
and a ValAttackModifiers profile. Register it in ValMastery.DEFINITIONS.
A new class needs its own modifier consumer. In the Skills dictionary, add
a unique ID with branch, display text, optional Texture2D icon, position
as [branch, row], point cost, mastery level, max rank, and required skill
ranks. Branch tabs derive from this data. A prerequisite map can combine
multiple branches. Set availability only after connecting the effects.

Purchased numeric effects sum by key. A fresh combat profile applies
multiplicative travel, recovery, and upkeep changes, then flat shield
bonuses. Shield mitigation caps at 90%. Damage starts with the ordinary
strike plus equipment, applies earned damage modifiers, then critical
damage. The temporary energy multiplier is passed into the existing
Energy component. No node currently changes basic Health or Energy caps.
Transient combat effects stay on the Warrior and are cleared on switch
or death. Save data validates known IDs and purchase-rank bounds on load.

## Local testing

1. Press **F5**, start or resume a Warrior, and press **K** in a safe
   area. Activate Blade Dancer, earn combat XP and spend a point. Switch
   to Bastion after disengaging and verify the right-click changes.
2. For an isolated session, open tests/combat_lab/heavy_lab.tscn and press
   **F6**. Use **F1–F3** to select the profiles. **K** opens the mastery
   lab with XP, points, refund, and implemented-node unlock controls.
3. Use **F4–F9** for incoming-hit tests. Time a dodge for Blade Dancer
   or a shield raise for Bastion. Attack a Hobgoblin for Rhythm.
4. Run the headless test with Godot's script option and the path
   tests/smoke/specialization.gd.

Artwork still needed includes distinct specialization emblems, skill
icons, shield animation and status effects. The current lab uses the
existing shield placeholder and text status indicators.
