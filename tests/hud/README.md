# Authored pixel-art HUD

The source artwork lives in assets/HUD. Health and Energy sheets each
contain 101 horizontal 128×32 slots on a 12928×32 image. Both sheets have
95 distinct pixel patterns because some adjacent slots share identical
pixels. All 101 authored slots are used in their original order.
Each icon is a separate 32×32 image.

## Layout and data

The persistent screen-space HUD in ui/HUD/hud.tscn owns two
ValResourceBar controls under HUDRoot, Health above Energy. At the default
Resource Scale of 1, each display is exactly 128×32 logical pixels. Its
independent Icon child occupies X 0–31. The drawn bar samples X 32–127
of the selected frame. Both use nearest filtering. The Journal button
is anchored to the top-right and opens the same quest menu as **J**.
Tracked objectives display only when a quest is tracked.

ValResourceBar.index_for computes 100 minus the floored resource
percentage. A positive sub-1% value uses the 1% frame. Near-full values
below maximum never display full. Invalid maximum or empty resource uses
the last frame. For example, 150/200 selects index 25.
Health reads the existing actor values because there is no shared Health
signal. Energy follows the existing component signals, including rejected
and restored feedback. Bars redraw on frame changes and never autoplay.

In ui/HUD/hud.tscn edit the HUD root Inspector's **Health Art** and
**Energy Art** to assign themed resource files. Edit **Resource Scale**,
**Margins**, **Resource Spacing**, **Health Icon Offset**, **Energy Icon
Offset**, **Journal Scale**, **Journal Margin**, and **Journal Art** to
tune presentation. Prefer integer scale values for crisp pixel art.
The current controls use a 1× scale.

Edit ui/HUD/resources/health.tres or energy.tres to change **Sheet Path**,
**Icon Path**, **Frame Size**, **Frame Count**, **Columns**, **Sheet Origin**,
**Frame Spacing**, or **Reverse Order**. Columns at zero infer an exact
101-slot grid. For a larger sheet with unused cells, set Columns explicitly.
The component warns about invalid layouts. Swap or animate the Icon child
independently of the bar. Future class variants can assign alternate
art resources or border-only **Bar Material** without changing resource
logic. The current HUD uses the same authored palette for all four classes.

## Enemy bars

Hobgoblins and Thornlings use ui/HUD/resources/enemy_health_bar.tscn.
It crops out X 0–31 and the transparent top and bottom to use the
96×8 visible band. The world-space bar widths match the old bars at
44 and 38 px, respectively, with the existing vertical offsets and
camera behavior. Visible heights are approximately 3.7 and 3.2 px
at world scale, preserving the authored proportions.

The optional Palette Override points to enemy_border.tres. The shader
matches only the two measured brown tones, RGB (57,32,27) and
(69,39,33), in the outline rows and edge pixels. Source fill and empty
background pixels are outside the swap. Edit **Dark Crimson** and
**Light Crimson** on that shared ShaderMaterial. The masking geometry
assumes the current 128×32 authored outline and should be revisited
if the texture layout changes. Player HUD controls use no enemy material.
Boss and development dummy indicators retain their separate behavior.

## Playtest

1. Run the main game with **F5**. Compare the top-left bars after taking
   damage, healing, using an ability and regenerating Energy. **J** or
   the top-right Journal icon opens the existing journal.
2. Start a Warrior and use **K** in a safe area to switch specialization.
   In Bastion, hold the shield to drain Energy and parry an incoming hit.
   Use the Blade Dancer's unlocked restoration skills to see gains.
3. Open tests/hud/resource_preview.tscn and press **F6**. Drag the slider
   for all 101 states. Buttons select 100, 75, 50, 25, 10, 1 and 0 percent.
   The third bar previews the shared enemy border in isolation.
4. Run the headless scene-tree test with Godot's script option and
   tests/smoke/hud_art.gd.
