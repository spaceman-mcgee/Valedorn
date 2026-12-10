# Warrior heavy attack and specialization lab

Open `tests/combat_lab/heavy_lab.tscn` in Godot and press **F6**. Hold
right-click, aim with the mouse, and release. Test a quick release and
a full charge in the open. Try the upright wall on the right and the
short corridor below it. Left click, dodge and Whirlwind use the usual
controls. The arena also contains a dummy and two moving Hobgoblins.

- **F1** selects Base Warrior (11.2–32 px, original damage).
- **F2** selects Blade Dancer (33.6–96 px, 1.2× swing speed, 0.85× base damage).
- **F3** selects Bastion (2.8–8 px, 0.9× swing speed, 0.16 s additional
  recovery, 1.25× base damage, plus knockback and stagger). During
  charging it takes 20% less damage. Heavy actions withstand nonlethal
  hits of up to 12 damage after resistance.
- **Tab** cycles the tuning field. Use **[** or **]** to change it.
  Adjust minimum and maximum travel, duration, charge power, deceleration,
  recovery, damage multiplier, knockback, stagger or swing speed.
  Settings are local to this instance. Selecting a profile again restores
  its starting values. An attack already released keeps its snapshot.

The HUD shows charge, state, desired momentum distance and actual net
movement from release. The net movement includes any manual movement.
Stand still while releasing to isolate momentum. Damage per hit is the
attack's current outgoing value including equipment. Dummy HP shows
the result after the target processes the hit.

## Authoring modifiers

`combat/attack_modifiers.gd` defines `ValAttackModifiers`. The production
Warrior uses `data/combat/warrior_heavy.tres`. Clone that resource for
another profile. The two experimental specializations are stored in
`tests/combat_lab/profiles/`. The same fields can serve later class
specializations when their attack controllers are wired to consume them.

After resolving equipment, temporary effects and skill-tree values, pass
a per-character resource copy to `heavy_modifiers`. Shared resources
should be treated as templates. The Warrior snapshots the result on
release. The base damage curve remains 16–32 before equipment bonuses.
Heavy impact modifiers currently extend the Hobgoblin's normal hit
reaction. Targets without that reaction hook retain their usual damage
handling.

The movement curve is cumulative distance `1 - (1 - t)^power`, where
`t` is normalized momentum time. Power 2 gives linear deceleration.
Increase **Deceleration Power** to front-load the movement. The initial
speed is derived from distance × power ÷ duration. **Charge Power**
controls interpolation between the minimum and maximum distances
independently. **Steering Rate** defaults to zero. When enabled it limits
how quickly the committed direction can turn toward mouse aim, and the
attack visuals, sword pivot and forward velocity use that same direction.

The difference between two curve samples yields the desired movement
for a physics step. It is applied through the player's existing
`move_and_slide()` alongside ordinary movement and knockback. Blocked
movement is spent rather than accumulated. The hit window still uses the
original swing progress thresholds. Momentum ends within the visual
swing. Movement returns toward full speed near the end of the swing,
and optional recovery gates further attacks. Lunge movement grants no
dodge invulnerability.

These are experimental profiles. Equipment and skill trees can author
resolved profiles in the future. Actual graphical tuning remains open.
