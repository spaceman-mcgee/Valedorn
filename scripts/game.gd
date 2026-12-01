extends Node2D
## VALEDORN: WOODLAND'S EDGE
## Game director: world travel, first quest, dialogue, combat, items, save/load, and HUD.
## Godot 4.x; all dependencies are included in this project.

const WorldScript = preload("res://scripts/world.gd")
const PlayerScript = preload("res://scripts/player.gd")
const EnemyScript = preload("res://scripts/enemy.gd")
const SAVE_FILE := "user://valedorn_save.json"
const MAX_HEALTH := 6

var world
var player
var enemy
var current_zone := "greenmere"
var quest_step := 0 # 0 = not accepted; 1 = investigating; 2 = spirit slain; 3 = rewarded
var clues: Array[String] = []
var gold := 25
var experience := 0
var health := MAX_HEALTH
var potions := 2
var herbs := 0
var cooldown := 0.0
var dialogue_open := false
var inventory_open := false
var dialogue_panel: PanelContainer
var dialogue_label: Label
var hud_label: Label
var quest_label: Label
var prompt_label: Label
var message_label: Label
var inventory_panel: PanelContainer
var inventory_label: Label
var message_timer := 0.0

func _ready() -> void:
    world = Node2D.new()
    world.set_script(WorldScript)
    world.name = "World"
    world.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    add_child(world)
    player = CharacterBody2D.new()
    player.set_script(PlayerScript)
    player.name = "Player"
    player.game = self
    add_child(player)
    _make_interface()
    _travel("greenmere", Vector2(700, 535))
    if FileAccess.file_exists(SAVE_FILE):
        _load_game(true)
    _show_message("Explore Greenmere. Your adventure begins...", 4.5)

func _process(delta: float) -> void:
    cooldown = maxf(0.0, cooldown - delta)
    message_timer = maxf(0.0, message_timer - delta)
    if message_timer <= 0.0:
        message_label.text = ""
    player.can_move = not dialogue_open and not inventory_open
    _refresh_hud()
    _refresh_prompt()

func _input(event: InputEvent) -> void:
    if not (event is InputEventKey):
        return
    if not event.pressed or event.echo:
        return
    match event.physical_keycode:
        KEY_E, KEY_ENTER:
            if inventory_open:
                _toggle_inventory()
            elif dialogue_open:
                _close_dialogue()
            else:
                _interact()
        KEY_SPACE, KEY_J:
            if not dialogue_open and not inventory_open:
                _attack()
        KEY_Q:
            if not dialogue_open and not inventory_open:
                _use_potion()
        KEY_B:
            if not dialogue_open and not inventory_open:
                _buy_potion()
        KEY_I:
            if not dialogue_open:
                _toggle_inventory()
        KEY_ESCAPE:
            if dialogue_open:
                _close_dialogue()
            elif inventory_open:
                _toggle_inventory()
        KEY_F5:
            _save_game()
        KEY_F9:
            _load_game()

func _travel(next_zone: String, spawn_at: Vector2) -> void:
    if is_instance_valid(enemy):
        enemy.queue_free()
    enemy = null
    current_zone = next_zone
    world.setup_zone(next_zone, clues, quest_step)
    player.position = spawn_at
    var camera: Camera2D = player.get_node("Camera2D")
    camera.limit_left = 0
    camera.limit_top = 0
    camera.limit_right = world.map_width * 32
    camera.limit_bottom = world.map_height * 32
    if next_zone == "twilight_woods" and quest_step == 1 and clues.size() == 3:
        _spawn_wisp()
    _refresh_hud()

func _interact() -> void:
    var target: Dictionary = world.find_interactable(player.position, 73.0)
    if target.is_empty():
        _show_message("No one close enough to talk to.", 1.8)
        return
    match str(target["id"]):
        "tamsin":
            match quest_step:
                0:
                    quest_step = 1
                    world.player_quest_step = quest_step
                    _say("Tamsin Alder", "There's a pale light moving past the old boundary stones. The loggers won't go near it! Please look for clues in the Twilight Woods. I'll wait here.")
                1:
                    _say("Tamsin Alder", "The western forest trail is east of the village. Find the stone, the lantern, and the strange tracks. Please be careful.")
                2:
                    quest_step = 3
                    gold += 35
                    experience += 50
                    potions += 1
                    _say("Tamsin Alder", "You actually faced that spirit? The stones haven't stirred in generations. Take this gold and tonic. I have a feeling this is only the beginning...")
                3:
                    _say("Tamsin Alder", "The forest has gone quiet, but why did the stones glow? Perhaps the Guild in Valeris knows. You're always welcome in Greenmere.")
        "reeve":
            _say("Guild Scout Reeve", "Greenmere lies east of the Crownroad. Trouble stirs along the woodland boundary. In time, the Guild will send adventurers to Valeris, Blackwake, and perhaps occupied Aurelion.")
        "edda":
            _say("Edda the Herbalist", "The old groves grow bitter this season. I sell healing tonics for 15 gold. Stand nearby and press B to buy one; Q drinks a tonic from your satchel.")
        "notice":
            _say("Adventurers' Noticeboard", "GREENMERE GUILD OUTPOST — Notices: Strange lantern-light near the Twilight Woods. Missing woodcutters. Unusual animal tracks. Speak to Tamsin Alder for details.")
        "woods_gate":
            _travel("twilight_woods", Vector2(145, 560))
            _show_message("TWILIGHT WOODS — Something ancient watches...", 3.5)
        "town_gate":
            _travel("greenmere", Vector2(1460, 560))
            _show_message("GREENMERE — Safe roads, familiar faces.", 3.2)
        "rune", "lantern", "tracks":
            _investigate(str(target["id"]))

func _investigate(clue_id: String) -> void:
    if quest_step == 0:
        _say("Twilight Woods", "You notice something unsettling, but you have no reason yet to search this place. A girl in Greenmere mentioned strange lights...")
        return
    if clues.has(clue_id):
        return
    clues.append(clue_id)
    world.collected = clues.duplicate()
    world.queue_redraw()
    herbs += 1
    var details := {
        "rune": ["Ancient Boundary Stone", "Pale green runes beat like a distant heartbeat. These stones are seals, not mere border markers. Something is weakening their ancient ward."],
        "lantern": ["Abandoned Lantern", "A woodcutter's lantern lies cold, yet its flame still casts a shadow. Scratched beneath the base: NINTH LANTERN."],
        "tracks": ["Unnatural Tracks", "Footprints circle an empty patch of earth and then abruptly stop. Between them you find silvery moss unlike any ordinary woodland growth."]
    }
    var item: Array = details[clue_id]
    var more := "\n\nCLUE %d/3 FOUND (+1 herb)" % clues.size()
    if clues.size() == 3:
        more += "\nThe ward SHUDDERS. A forest wisp awakens in the southeastern grove!"
        _spawn_wisp()
    _say(str(item[0]), str(item[1]) + more)

func _spawn_wisp() -> void:
    if current_zone != "twilight_woods" or quest_step != 1 or clues.size() < 3:
        return
    if is_instance_valid(enemy):
        return
    enemy = Node2D.new()
    enemy.set_script(EnemyScript)
    enemy.name = "MossWisp"
    enemy.position = Vector2(1300, 800)
    enemy.target = player
    add_child(enemy)
    enemy.slain.connect(_on_wisp_slain)
    enemy.struck_player.connect(_on_player_struck)

func _attack() -> void:
    if cooldown > 0.0:
        return
    cooldown = 0.35
    player.attack_flash = 0.22
    if is_instance_valid(enemy):
        var toward: Vector2 = enemy.position - player.position
        if toward.length() < 83 and player.facing.dot(toward.normalized()) > -0.1:
            enemy.hurt(1)
            _show_message("Sword strike!", 0.5)

func _on_wisp_slain() -> void:
    quest_step = 2
    experience += 18
    gold += 12
    _show_message("WISP VANQUISHED  •  +18 XP  •  +12 GOLD\nReturn to Tamsin in Greenmere!", 6.0)
    enemy = null

func _on_player_struck() -> void:
    if player.invulnerable > 0.0:
        return
    player.invulnerable = 1.25
    health -= 1
    _show_message("The forest spirit struck you! (-1 heart)", 1.5)
    if health <= 0:
        health = MAX_HEALTH
        gold = maxi(gold - 10, 0)
        _travel("greenmere", Vector2(700, 535))
        _say("The Greenmere Healer", "The woodcutters found you beyond the treeline and brought you back. You recover at the village, but lose up to 10 gold in supplies. Your investigation remains intact.")

func _use_potion() -> void:
    if potions < 1:
        _show_message("No healing tonics in your satchel!", 2.0)
    elif health >= MAX_HEALTH:
        _show_message("Your health is already full.", 1.5)
    else:
        potions -= 1
        health = mini(MAX_HEALTH, health + 3)
        _show_message("You drink a healing tonic. (+3 health maximum)", 2.0)

func _buy_potion() -> void:
    if current_zone != "greenmere":
        _show_message("There is no merchant nearby.", 1.5)
        return
    var target: Dictionary = world.find_interactable(player.position, 88.0)
    if target.is_empty() or target["id"] != "edda":
        _show_message("Visit Edda the Herbalist to buy tonics.", 2.0)
    elif gold < 15:
        _show_message("Edda: A healing tonic costs 15 gold.", 2.0)
    else:
        gold -= 15
        potions += 1
        _show_message("Purchased a healing tonic for 15 gold.", 2.5)

func _say(speaker: String, words: String) -> void:
    dialogue_open = true
    dialogue_panel.show()
    dialogue_label.text = speaker.to_upper() + "\n" + words + "\n\n[E / ENTER] Continue"

func _close_dialogue() -> void:
    dialogue_open = false
    dialogue_panel.hide()

func _toggle_inventory() -> void:
    inventory_open = not inventory_open
    inventory_panel.visible = inventory_open
    inventory_label.text = "SATCHEL\n\nGold .......... %d\nHealing tonics  %d\nWild herbs .... %d\nExperience .... %d\n\nQuest clues ... %d/3\n\n[Q] Drink a tonic (outside inventory)\n[I / ESC] Close" % [gold, potions, herbs, experience, clues.size()]

func _refresh_prompt() -> void:
    if dialogue_open:
        prompt_label.text = ""
    elif inventory_open:
        prompt_label.text = "[I] Close Satchel"
    else:
        var closest: Dictionary = world.find_interactable(player.position, 73.0)
        if closest.is_empty():
            prompt_label.text = "[WASD] Move     [SPACE] Sword     [Q] Potion     [I] Satchel     [F5] Save"
        else:
            prompt_label.text = "[E] %s      [SPACE] Sword      [I] Satchel" % closest["name"]

func _refresh_hud() -> void:
    if hud_label == null:
        return
    var region := "GREENMERE" if current_zone == "greenmere" else "TWILIGHT WOODS"
    hud_label.text = "VALEDORN  /  " + region + "\n" + "♥ ".repeat(health).strip_edges() + "   %d/%d HP" % [health, MAX_HEALTH] + "\n%d GOLD     %d XP     %d TONICS" % [gold, experience, potions]
    var objective := "Meet Tamsin Alder near the village square."
    match quest_step:
        1:
            if clues.size() < 3:
                objective = "Investigate three clues in the Twilight Woods (%d/3)." % clues.size()
            else:
                objective = "Defeat the awakened wisp in the southeastern woods."
        2:
            objective = "Return to Tamsin in Greenmere for your reward."
        3:
            objective = "Quest complete! Explore, shop, and save your progress."
    quest_label.text = "WHISPERS AT THE WOODLAND'S EDGE\n" + objective

func _show_message(words: String, duration: float = 2.0) -> void:
    if message_label != null:
        message_label.text = words
        message_timer = duration

func _make_interface() -> void:
    var layer := CanvasLayer.new()
    layer.layer = 8
    add_child(layer)
    var ui := Control.new()
    ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
    layer.add_child(ui)
    hud_label = _new_label(16)
    var hud := _make_panel(Color("233c3b"), 14, 14, 425, 100)
    ui.add_child(hud)
    hud.add_child(hud_label)
    quest_label = _new_label(15)
    var quest := _make_panel(Color("233c3b"), 547, 14, 399, 104)
    ui.add_child(quest)
    quest.add_child(quest_label)
    prompt_label = _new_label(15)
    prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    var prompt := _make_panel(Color("223d3a"), 102, 496, 756, 36)
    ui.add_child(prompt)
    prompt.add_child(prompt_label)
    message_label = _new_label(19)
    message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    message_label.add_theme_color_override("font_color", Color("ffe5a8"))
    message_label.position = Vector2(190, 150)
    message_label.size = Vector2(580, 100)
    ui.add_child(message_label)
    dialogue_panel = _make_panel(Color("1f3536"), 65, 360, 830, 128)
    ui.add_child(dialogue_panel)
    dialogue_label = _new_label(18)
    dialogue_panel.add_child(dialogue_label)
    dialogue_panel.hide()
    inventory_panel = _make_panel(Color("263c3b"), 300, 120, 360, 292)
    ui.add_child(inventory_panel)
    inventory_label = _new_label(20)
    inventory_panel.add_child(inventory_label)
    inventory_panel.hide()

func _new_label(font_size: int) -> Label:
    var label := Label.new()
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", Color("f6ebcf"))
    label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
    label.add_theme_constant_override("shadow_offset_x", 1)
    label.add_theme_constant_override("shadow_offset_y", 2)
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return label

func _make_panel(color: Color, left: float, top: float, width: float, height: float) -> PanelContainer:
    var panel := PanelContainer.new()
    panel.position = Vector2(left, top)
    panel.custom_minimum_size = Vector2(width, height)
    panel.size = Vector2(width, height)
    panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.set_border_width_all(2)
    style.border_color = Color("6c8266")
    style.set_corner_radius_all(7)
    style.content_margin_left = 12
    style.content_margin_right = 12
    style.content_margin_top = 8
    style.content_margin_bottom = 8
    panel.add_theme_stylebox_override("panel", style)
    return panel

func _save_game() -> void:
    var data := {
        "version": 1,
        "zone": current_zone,
        "x": player.position.x,
        "y": player.position.y,
        "gold": gold,
        "xp": experience,
        "hp": health,
        "potions": potions,
        "herbs": herbs,
        "quest_step": quest_step,
        "clues": clues,
    }
    var file := FileAccess.open(SAVE_FILE, FileAccess.WRITE)
    if file == null:
        _show_message("Could not save. Check game write permissions.", 3.0)
        return
    file.store_string(JSON.stringify(data, "  "))
    file.close()
    _show_message("Adventure saved! [F9] restores this save.", 3.0)

func _load_game(quiet: bool = false) -> void:
    if not FileAccess.file_exists(SAVE_FILE):
        if not quiet:
            _show_message("No saved game yet. Press F5 to save.", 2.5)
        return
    var file := FileAccess.open(SAVE_FILE, FileAccess.READ)
    if file == null:
        if not quiet:
            _show_message("Save file could not be opened.", 2.5)
        return
    var data = JSON.parse_string(file.get_as_text())
    file.close()
    if not (data is Dictionary) or int(data.get("version", -1)) != 1:
        if not quiet:
            _show_message("Save file is invalid or incompatible.", 2.5)
        return
    var loaded_clues: Array[String] = []
    for found in data.get("clues", []):
        if str(found) in ["rune", "lantern", "tracks"] and not loaded_clues.has(str(found)):
            loaded_clues.append(str(found))
    clues = loaded_clues
    quest_step = clampi(int(data.get("quest_step", 0)), 0, 3)
    gold = maxi(0, int(data.get("gold", 25)))
    experience = maxi(0, int(data.get("xp", 0)))
    health = clampi(int(data.get("hp", MAX_HEALTH)), 1, MAX_HEALTH)
    potions = maxi(0, int(data.get("potions", 2)))
    herbs = maxi(0, int(data.get("herbs", 0)))
    var zone: String = str(data.get("zone", "greenmere"))
    if zone != "greenmere" and zone != "twilight_woods":
        zone = "greenmere"
    _close_dialogue()
    if inventory_open:
        _toggle_inventory()
    _travel(zone, Vector2(float(data.get("x", 700)), float(data.get("y", 535))))
    if not quiet:
        _show_message("Saved adventure loaded.", 2.5)
