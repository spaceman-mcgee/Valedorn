# Valedorn VFX and Training Grounds

## Launch and test

1. Open the project in Godot and let the initial import finish. Press **F5** and choose **New Game**, then create a character. The character starts at the existing Greenmere Approach marker. The normal route into town still runs north.
2. Walk south along the dirt trail until you reach the Training Grounds sign. The entrance is about 1,900 world pixels from the original starting marker, or about 9 seconds at Warrior speed and 11 seconds at 170 px/s. These are estimates for uninterrupted walking.
3. Walk onto a labeled class pad. Try a left-click attack, right-click attack or charge, **1** for the class ability, and **Space** to dodge. The training profiles start at level 10 so the active class abilities are available.
4. For Warrior, press **F7** to cycle Base, Blade Dancer, and Bastion. Press **K** for the specialization tree and its training controls. Practice against dummies and the moving Hobgoblin. Press **F6** for a timed frontal practice strike. Hold **Shift** for a rear strike, **Alt** for unblockable, or **Ctrl** for guard break. Press **F10** to toggle unlimited Energy.
5. Walk to the practice chest and press **E**. Collect the loot as usual. Press **R** to refill resources and reset the targets and chest. Press **F8** for the effect gallery. The selector searches family, effect, variant, and strict or lit mode. It supports replay, pause, single frames, speed, scale, rotation, offset, pivot display, background color and player, cursor or moving projectile previews. The asset path appears under the timing and frame readout and is also available as a tooltip.
6. Walk north through the entrance. Your original class, resources, XP, equipment, inventory, and specialization are restored. Saving and external travel are disabled during training. The temporary session is available in debug builds.

The editable room is `world/training/training_grounds.tscn`, with the station positions defined in `world/training/training_grounds.gd`. The trail connects to it in `world/greenmere/approach.gd`. Both use the existing corner terrain painter. The field sits outside the procedural region and is bounded by the existing tree collision component.

## Supplied pack and import

The supplied PVFX Foundry 1.3.0 files stay in `assets/effects/` by family, effect, variant, strict or lit and grid or packed profile. Legacy releases remain under `assets/legacy/`; Godot skips them. See `assets/PROVENANCE.json`, `assets/LICENSE.txt`, and `assets/THIRD_PARTY_NOTICES.txt` for the exact source commit and coverage. CC0 applies to the listed sprites, manifests and other enumerated files. Refer to the supplied notices for everything outside that scope.

Regenerate the checked-in index with `python3 tools/vfx/catalog.py`, then run Godot's editor import. The index provides 353 distinct effects and 992 selectable strict, lit and color entries. Valedorn loads the **grid** export for runtime playback. The supplied packed export and Godot EditorScript are retained for authoring. They do not create a second runtime entry for the same clip.

For a Godot export preset that invokes Foundry, include `combat/vfx/foundry_catalog.json, assets/effects/**/manifest.json` as non-resource files and select **Export all resources** so the dynamically referenced PNG textures are packaged. To smoke-test locally with the editor executable, use:

```sh
godot --headless --editor --import --quit
godot --headless --path . --script tests/smoke/foundry_training.gd
```

## Connecting an effect

Call `ValFoundry.play(parent, effect_id, point, scale, angle, keep, local)` from an existing committed-action or resolved-impact event. The standard ID is `family/effect`; append `/variant/strict` or `/variant/lit` to select a particular entry. The helper uses manifest pixel rectangles, pivot, frame durations and loop mode, nearest filtering, and a cache of at most 24 recently used clips. Set `local` when supplying a socket offset. Transient effects clean up automatically. For attachments and sustained effects, set `keep` and release the returned node in the action's normal cancellation and completion paths. Use the gallery to establish scale, offsets and timing before tuning the calling script.

The animation never creates hitboxes, spends Energy or awards loot. Existing attack intervals, charge and recovery, target geometry, shield rules, projectile sweeps, item claims and progression remain authoritative.

| Gameplay | Live Foundry hooks |
|---|---|
| Warrior | Directional light and Blade Dancer slashes, charged sweep and glint, lunge dust, Whirlwind, dodge, perfect-dodge cue, confirmed combo and critical feedback, Blade Dancer speed lines and Bastion raise, block, parry and guard break |
| Ranger | Arrow flight and impact, charged-shot glint and release burst, Multishot using the same arrow assets |
| Magister | Bolt and fireball flight and impact, Arcane Cast, steerable beam and Fire Cast |
| Hierophant | Cursor-targeted Ghost Wisp and Shadow Burst, charge-bound Regeneration Aura, Holy Heal and seven independently drawn tendrils driven by a single gameplay ability |
| World | Existing impact numbers with Hit Spark, chicken Death Poof, opened chests, coin and gem pickup, rare Fateknot beam, level-up and Greenfold checkpoint |
| Status and ambience | Blade Dancer Haste and Perpetual Motion visuals follow their timers. `ValStatusVisuals.EFFECTS` reserves other authored states for matching mechanics. Training demonstrates ambient and ritual placements. |

For a standalone environmental or ritual placement, attach `combat/vfx/emitter.gd` to a Node2D. Its Inspector properties are **Effect Id**, **Density**, **Spawn Radius**, **Playback Speed**, **Effect Scale**, and **Enabled**. Parent it under the region or chunk that owns it so it is freed when that area unloads.

The gallery includes the reserved combat, elemental, status, shrine, ritual, crafting and ambient assets. These remain previews unless the relevant gameplay hook is in the table above. Existing charge, damage and accessibility cues remain available where needed. The training selector has no persisted VFX presets. Reduced Effects suppresses optional ambient and secondary feedback while retaining action and impact cues. Regional ambient placements and specialized status effects can be integrated when suitable authored locations and mechanics exist.

## Character artwork and XP

`actors/player/class_player.tscn` assigns `data/animation/shared_warrior_locomotion.tres` to **Visuals → Body → Sprite Frames** as the temporary body for the other three classes. The existing rig continues to choose held art and generic action poses. Class-specific body sheets can be provided as separate scene variants or assigned to that property, using the existing rig naming conventions and 32×48 frames. Keep the bow, staff, and spiritual focus independent.

**HUDRoot → ExperienceBar** in `ui/HUD/hud.tscn` uses `ui/HUD/resources/health.tres` and the shared `ValResourceBar`. Full is index 0 and empty is index 100. It displays current-level XP, including rollover when leveling. The level label shows a milestone lock when applicable. Defaults are 90% width, 10 logical pixels high, and 7 pixels from the bottom. Adjust the node's **Layout → Anchors/Offsets**, **Vertical Crop**, and **Edge Width** in the Inspector. **HUDRoot → LevelLabel** controls text placement. The 8-pixel endcaps stay fixed while the center stretches. The icon is disabled.

`ui/HUD/resources/experience.gdshader` identifies equal green and blue channels in the source red shades and uses **Fill Palette** for their green replacement. The source browns have unequal channels, keeping the original outlines and border. The shader material belongs to the Experience bar only.
