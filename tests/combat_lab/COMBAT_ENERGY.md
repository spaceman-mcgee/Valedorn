# Combat Energy, guarding and parrying

Both live player controllers use the same Energy component. Its default
100 Energy cap, 14/s combat regeneration, 28/s out-of-combat regeneration,
0.5 s spend delay and 5 s combat persistence are configurable. Active hostile
engagement keeps combat regeneration active. Charging, shielding, Whirlwind,
beam and tendrils suspend ordinary regeneration. Walking and dodging are free.

| Class | Ordinary | Right-click | Ability |
|---|---|---|---|
| Warrior | 4, 4, 6 | 7 windup + up to 14 as charge accumulates | Whirlwind 28 |
| Ranger | 3 | 7 windup + up to 14 as charge accumulates | Multishot 21 |
| Magister | 5 | 7 windup, then 14/s during the released beam | Fireball 28 |
| Hierophant | 5 | Radiance 7 windup + up to 14 while healing | Tendrils 28 |

Energy is charged on commitment even if the action misses. If incremental
charge becomes unaffordable, the current attained strength remains available
on release. Full charge stops spending. Cancelling never refunds Energy.
Radiance heals only for paid charge time, up to its existing 0.70 s charge
duration. The Magister still aims the beam during its existing released
duration, which ends early if upkeep cannot be paid. Whirlwind has no
additional cooldown.

## The Bastion profile

In the Bastion profile right-click raises the shield instead
of charging a heavy attack. Raising costs 7 and opens a 0.20 s parry window.
Holding costs 14/s and slows movement to 50%. Normal attack inputs are
rejected while the shield is maintained. Release or dodge lowers the shield
and starts the 0.35 s re-raise delay. Depletion or an eligible guard-breaking
hit instead causes a 0.70 s break. A new press is required after recovery.

A block tests the incoming direction against a 120° frontal arc and reduces
damage by 70%. Rear and unblockable hits use ordinary damage handling.
The shield can aim at 10 radians/s. Check dodge and invulnerability first,
then guard-break or parry eligibility, then block mitigation, then receive
remaining health damage. Charge resistance applies only during a heavy
charge, so the current shield and charge profiles do not stack mitigation.

A valid parry negates damage, restores up to 21 Energy and closes the
window immediately. Rewards require an explicit parryable hit from a live
hostile source. An individual attack packet is consumed once. Periodic,
environmental, and ordinary untyped damage never rewards a parry.
A parry emits the Warrior guard signal and game event. Hobgoblins support
a 0.40 s stagger hook. Thornlings and bosses without a configured response
do not receive additional stagger.

## Test in Godot

1. Open `tests/combat_lab/heavy_lab.tscn` and press **F6** from the editor.
2. **F1** selects Base Warrior, **F2** selects Blade Dancer, and **F3**
   selects Bastion on the same actor. Both heavy profiles retain their
   previous momentum. A profile switch cancels the current action.
3. Left-click to test combo costs, then hold right-click and release at
   different Energy levels. In Bastion, face the incoming attack and hold
   right-click early for a block. Raise it just before impact for a parry.
4. In-game **F4–F9** schedule quick frontal, slow frontal, rear, projectile
   packet, unblockable, and guard-break strikes respectively. Their countdown
   is visible. The lab has two real Hobgoblins and a training dummy.
5. **F10** refills Energy. **Tab** chooses a tuning field and **[** or **]**
   changes it. The lab shows Energy, action ID, latest spend/restoration,
   guard state, remaining window and mitigated or parried damage.

## Extensions and artwork

A specialization selects a `ValAttackModifiers` resource with optional
`ValShieldRules`. Equipment, skills and future statuses can resolve
`maximum_multiplier`, `regeneration_multiplier`, `cost_multiplier`, and
`prevent_regeneration` through `ValEnergy.apply_modifiers()`. Bastion is selectable in the live Warrior menu. Counterforce is a
purchased skill. See the [specialization guide](../../docs/SPECIALIZATION_GUIDE.md).

Replace the placeholder shield overlay in `combat/shield_visual.gd`
with off-hand equipment art and directional raise, hold, walk, lower,
block, parry, and break clips when available. The current visual uses a
separate overlay with colored feedback and a temporary synthesized parry
chime. The lab projectile option sends tagged damage through the same
receiver. It does not simulate a hostile projectile flight or reflection.
