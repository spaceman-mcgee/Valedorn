# Passive creature authoring

The same controller runs Greenmere's chickens and horse, and can drive
additional passive species. The animals have no hostile combat controller,
inventory or HUD. Their movement checks solid terrain using the existing
world physics layer. They do not physically block players or NPCs.

## Define a species

1. Duplicate `data/wildlife/chicken.tres` or `data/wildlife/horse.tres`,
   or create a **ValPassiveSpecies** resource.
2. Set **Id**, **Display Name**, **Category**, and **Faction**. Keep IDs stable.
3. Set **Sprite Dimensions** to your frame canvas size and assign **Texture**
   for a static sprite or **Frames** for a SpriteFrames resource. Keep the
   feet at the bottom center of each transparent frame. The controller
   positions the sprite above the animal's ground contact point.
4. Set **Directions** to Static, Four, or Eight. By default the controller
   looks for `idle`, `walk`, `peck` or `graze`, `startled`, `flee`,
   and `hurt`, `investigate`, and `defeat`. Set **Defeat Animation Seconds**
   to show a supplied defeat animation before the animal is removed. Four-direction animations use `_n`, `_e`, `_s`, and
   `_w`. Eight-direction animations add `_ne`, `_se`, `_sw`, and `_nw`.
   **Animations** maps any of the default names to your own stems. With
   **Mirror West**, missing western directions can mirror matching eastern
   frames. Provide a directionless `idle` or a static texture as fallback.
   Missing art displays the temporary silhouette.
5. Add **Variants** as dictionaries with integer `weight` and optional
   `color`, `texture`, or `frames`. Leave existing entries in the same
   order to preserve the appearance of saved animals.
6. Tune **Speed**, **Acceleration**, **Idle Seconds**, **Wander Seconds**,
   **Wander Radius**, **Forage Chance**, and **Forage Animation**. Tune
   **Awareness Radius**, **Nearby Reaction**, **Flee Distance**, and **Flee Speed** for reactions. Nearby Reaction can startle, flee, investigate, or ignore. The species also controls forage, hurt, startle, flee, and investigation durations.
   A candidate movement segment must stay in its allowed area and pass a
   solid-world collision sweep.
7. The Protected Domestic category always disables the combat hurtbox.
   For other categories, use the **Damageable** toggle. Damageable creatures use **Max Health** and can
   receive a **Loot** resource. Use `data/wildlife/chicken_loot.tres` as
   the pattern. Its feather quantity is controlled by the entry's `amount`.
   The default defeat effect is `actors/wildlife/poof.tscn`.
8. **Respawn Hours** uses the existing in-game clock. Set zero for permanent
   removal. Chicken defaults to 24 hours, and the lab overrides this to
   three hours. **Interaction Text** and the Interactive category are
   available for future dialogue or mounting work.

## Place animals

Drag `actors/wildlife/passive_spawner.tscn` into a scene. Set **Species**,
**Region Id**, **Placement Id**, **Count**, **Spawn Radius**, and
**Movement Bounds**. Use a stable, unique Placement Id for each group
within a region. Bounds are an optional rectangle relative to the
spawner. Keep the node axis-aligned and at its default scale. The editor
draws spawn and movement guides. **Wander Radius** and **Respawn Hours**
default to the species values when set to −1. **Fixed Variant** uses
weighted selection when set to −1. **Start Foraging** starts the group
in its graze or peck state. **Respawn Policy** can use the species timer
or disable respawn. **Activation Distance** controls
when distant animals pause their movement and sprite playback.

Greenmere contains handcrafted placements named `FarmChickens` and
`StableHorse`. For procedural travel wildlife, assign a
`ValWildlifeProfile` to **Wildlife** on the regional profile. Copy
`data/wildlife/greenmere_road_example.tres` to get started. Each group
uses a reachable wilderness site and a weighted species selection.
The example is available for testing in the Inspector. Enable **Respawn On Refresh**
to restore defeated groups at the next eligible regional refresh rather than
after a time delay. Handcrafted
placements use their own IDs and are independent of generated groups.

## Save behavior and limits

The character save's optional `wildlife` section stores home offsets,
variant indices, defeat state, generations, respawn deadlines, and
uncollected drops. A defeated chicken cannot respawn early by leaving,
reentering, or reloading the committed save. Uncollected feathers are
restored with the same claim IDs. Wild animals resume from home when
their region is recreated. Moment-to-moment movement and partial HP
are transient. The spawner's scene lifecycle is the registration point
for future chunk streaming. There is no separate streaming manager.

Movement uses short collision-checked direct segments and retries,
with no route planning around large obstacles. Nearby danger reactions
run on a hit event rather than polling all wildlife each frame.
Protected horses can startle near a harmed chicken. The active threat
sources are wildlife hits. Feeding, ownership, mounts, and player
interaction with animals are reserved.

## Playtest

1. Open `tests/wildlife/wildlife_lab.tscn` in Godot and press **F6** to run
   the scene. Once running, **F6** toggles inspection of the nearest animal.
2. Switch between Warrior, Ranger, Magister, and Hierophant with **F1–F4**.
   Walk through the fence opening. Watch chickens peck and horses graze.
3. Hit a chicken and watch nearby animals react. The chicken poofs and
   drops a feather. Walk over the drop and press **I** to inspect it.
   Attack a horse with the same controls to check protection.
4. Press **R** to mature respawn timers or **T** to add one chicken and
   one horse. **F7–F10** reset the lab to 7, 14, 49, or 100 chickens plus
   two horses. The live inspection shows loaded count and engine FPS.
5. You can also start normally with **F5** and follow the opening road
   to Greenmere. Mera buys and sells feathers.

The automated test is `godot --headless --path . --script tests/smoke/wildlife.gd`.
Its timing samples cover population setup and one headless frame.

## Artwork checklist

- Chicken frames for idle, walk, peck, flee, and hurt. White, brown,
  and dark palettes can share the same poses.
- Horse frames for idle, walk, graze, and startled. Provide east-facing
  frames for mirroring and add north/south when ready.
- A transparent 16×16 feather icon to replace
  `assets/items/wildlife/feather_placeholder.svg` in the item catalog.
  A separate world pickup texture is optional.
- A short transparent puff sequence to replace the placeholder poof scene.
  Keep the motion brief and centered above the animal's feet.
