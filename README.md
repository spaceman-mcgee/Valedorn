# Valedorn playtest

Import `project.godot` in Godot 4.7, then press **F5 → New Game**. Enter a name and choose Warrior, Ranger, Magister, or Hierophant.

| Control | Action |
| --- | --- |
| WASD | Move |
| Mouse | Aim |
| Left mouse | Basic attack |
| Right mouse | Charge or channel |
| Space | Dodge |
| 1 | Class ability |
| F1–F4 | Swap class for testing |
| F6 | Enter the dungeon from the arena |
| E | Equip or unequip the Guardian Charm after defeating all four guardians |
| F5 | Save the character, quest completion, and equipped charm in the dungeon |
| Esc | Return to the main menu from the dungeon |

The combat arena uses placeholder visuals for Ranger, Magister, and Hierophant. Appearance choices are recorded in the session. Class swaps create a fresh test character.

Open `tests/class_lab/ui/class_select.tscn` for the class lab, `tests/combat_lab/training_ground.tscn` for the combat lab, or `scenes/main.tscn` for the original Greenmere adventure. Press F6 to run the open scene. The older prototype has its own controls and save file, documented in `tests/README.md`.

The seeded dungeon uses five connected rooms and four guards. The charm adds two damage to attacks per hit. **Continue** restores the saved character profile, completed objective, and equipment in the combat arena. The dungeon starts a fresh encounter on each visit.

Run the launch smoke test with `godot --headless --script tests/smoke/launch.gd` after importing the project.
