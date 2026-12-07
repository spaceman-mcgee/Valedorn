# Character animation and artwork workflow

## Walk through the lab

1. Check out `feature/greenfold`, open the project in Godot 4.7, and open `tests/animation/animation_lab.tscn`. Press **F6**. The lab runs in debug builds.
2. Select **Warrior**, **swing**, and **briar_blade**. Switch to **thorn_axe** and compare the same body poses with a different held sprite. Use **Play / pause**, **Step**, **Restart**, and **Speed** to inspect the frames.
3. Compare E/W, NE/NW and SE/SW with **Sockets / pivot** enabled. Yellow is main hand, cyan is off hand, and magenta shows held rotation. Toggle the example **Hair layer** to see the synchronized overlay. **Interrupt** clears the pose; **Restart** plays it again.
4. Inspect **bow**, **staff**, **wand**, and **focus** with the matching equipment. **Hands only** previews casting without held gear. The **tool** family demonstrates axe, pickaxe, and shovel with a shared overhead action and a `tool_impact` marker. It does not harvest objects.
5. Choose **Live combat** to use the actual class controller and attack the training dummy to the right. **Hitbox bounds** draws the Warrior shape bounds. Switch back to preview to inspect frames independently of combat.
6. For a gameplay check, run **F5**, create or load a character, and equip another compatible weapon in **I**. The combat actor uses its equipment definition's art. The two placeholder Warrior weapons demonstrate visually distinct gear using the same swing.

## Scene hierarchy and responsibilities

Both production player scenes have a `Visuals/Body` AnimatedSprite2D and a sibling `Visuals/CharacterRig`. `ValCharacterRig` adds the optional appearance overlays and a held Sprite2D as children of Body. It samples the body's clip, frame and progress for each overlay. A missing overlay is omitted; a short clip holds its last frame. Centered overlay frames are registered to the body's origin and offset. Skin colors affect the skin overlay only. Attach alternative hair frames and tints using the rig's `hair_styles` and `hair_colors` dictionaries keyed by the existing character creator labels. The saved appearance also remains available to future layer selectors.

| Source | Responsibility |
| --- | --- |
| `actors/player/animation/character_rig.gd` | Resolve facing, synchronize sprites, read weapon art on inventory changes, apply attachment poses and emit presentation events |
| `attachment_profile.gd` and `data/animation/placeholder_attachments.tres` | Editor-editable per-frame sockets, rotation, visibility, draw order and event names |
| `held_art.gd` and `data/animation/*.tres` | Reusable sprite and grip/offset settings for equipment identities |
| `actors/player/player.gd` and `class_player.gd` | Existing gameplay actions and phase durations drive the rig |
| `actors/player/classes/` | Successful projectile or spell release notifies the visual rig through the actor |
| `data/loot/woodland_catalog.tres` | Equipment definitions point to visual resources separately from their stats |

Held equipment can be attached to main, off, both, back, waist, or head sockets. Both hands uses the main-hand pivot and exposes the off-hand marker for authors; it does not simulate two-hand IK. The frame's `behind` sets draw order relative to the Body; north-facing defaults to behind when omitted. Optional front overlays can overlap the grip. This uses local CanvasItem order rather than shifting the actor's world sort position. VFX, projectiles and hitbox nodes retain their own hierarchy.

## Draw body and overlay sheets

- Keep body and clothing frames **32×48 px** with a transparent background. Register each frame to the same feet and origin. For the temporary action clip the body is centered and offset **(0, −16)** from the actor by default. Adjust **Action Body Offset** on the rig for differently registered action frames. Preserve the same registration when drawing matching layers.
- Export each action from Aseprite in playback order. In Godot, create a SpriteFrames resource, add clips, and slice the sheet on the 32×48 grid. Assign action clips to **Action Frames** on the rig, and assign optional matching clothing/hair SpriteFrames in **Layer Frames**.
- Existing Warrior clips use `idle_e`, `walk_ne`, `dodge_s`, and other uppercase-free directional suffixes. Add `<family>_n`, `_ne`, `_e`, `_se`, and `_s`; the resolver then tries matching west artwork first, then mirrors east. A non-directional `<family>` clip can be a temporary fallback. Preserve original east/west art if both exist. Overlay clips should match the selected body clip and frame order.
- Production preview families are `swing`, `heavy`, `spin`, `bow`, `staff`, `wand`, and `focus`. Tool preview uses `tool`. Add future thrust, overhead, chopping, mining, digging, casting, interact and carry families by giving them their own clips and attachment tracks, then selecting them from the requesting action. Tool gameplay is reserved.
- Existing idle/walk/roll artwork is restored after actions, and the held sprite is hidden on those legacy clips. An action clip that already includes equipment can be listed in **Baked Weapon Animations** to suppress the extra sprite while the clip is active.

## Add individual weapons or tools

1. Draw a separate transparent PNG. **28×14** is what the placeholders use; a 64×32 polearm is fine. Orient the art to point right at zero rotation. Keep the grip pixel's coordinates from the top-left.
2. Create a **ValHeldArt** resource. Set its texture, grip, optional sprite scale, family and socket. Set local or direction-specific offsets or rotation trim if necessary. A grip of `(4,7)` on a sword means that pixel will land on the hand before pose offsets. The texture can extend outside the body's canvas.
3. Set an equipment definition's `equipped_visual` to the resource path. Random equipment instances continue to use their definition ID and keep their own stats. An icon remains independently configurable. Add a tool resource to the lab's preview list to test it with the shared tool family.
4. Edit **Tracks** on the attachment resource in Godot. A track is an ordered array of dictionaries, one per normalized phase sample. Supported fields include `main`, `off`, `back`, `waist`, `head`, `equipment_offset`, `rotation` in degrees, `visible`, `behind`, and `event`. Coordinates are pixels relative to Body's node origin. The lab lets you step to each sample and inspect it. Edit and save the Resource in the Inspector; the lab currently has no in-place socket editor.
5. Name an exact override `swing_w` (or the corresponding family/direction) to override synthesized attachment mirroring. Otherwise west derives the opposite X position and signed rotation trim. Existing mouse aim supplies the actual attack direction, including for mirroring. The combat hitbox still follows its existing angle instead of the art socket. Position samples are stepped by default; **Interpolate Positions** blends main/off positions between adjacent keys.

## Timing contracts and limitations

Gameplay owns attack timing, collision shapes, charge, Energy, damage, combo and projectile lifecycles. Visual playback reads those phases. Frame event names such as `windup`, `tool_impact`, and `recovery` are hooks for presentation. Warrior also emits actual hit-window events and combo/completion markers; shared classes signal successful projectile/spell releases. Use these events for VFX or sound. The attack damage queries still run on their original gameplay windows. Preview playback cannot activate damage. Interrupted attacks clear the held pose and restore the original body frames.

The new action art consists of three temporary weaponless poses. They are reused across families so the rig can be tested while real directional and family-specific art is being made. Shared classes still use their existing placeholder locomotion outside attacks. Beam aiming updates during sustained casts without starting a new clip on each tick. Full armor/clothing collections, asymmetric character sheets, equipped off-hand item selection, dynamic tool interactions, and custom VFX are pending. Graphical playtesting is still needed for final sprite registration and overlap.

## What to draw next in Aseprite

1. Five-direction weaponless Warrior light combo, heavy windup/swing/recovery, and Whirlwind body frames.
2. Matching five-direction Ranger bow draw/release, Magister staff/wand casting, and Hierophant open-hand and focus frames.
3. A registered 32×48 standalone hair set, skin overlay, shirt, pants, boots, and one armor/headgear set for those same body clips. Start with one style to verify registration.
4. Individual sword, bow, staff, wand, focus, axe, pickaxe, and shovel sprites with an identifiable grip pixel. Draw large tools on their own larger canvases.
5. Optional grip-cover hand overlays, bowstring/arrow nock art, separate attack trails, tool impact puffs and cast release effects.

Run `godot --headless --script tests/smoke/animation_rig.gd` after import for equipment and animation regression checks.
