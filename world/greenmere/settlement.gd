extends Node2D

const PLAYER = preload("res://world/class_entry/class_entry.tscn")
@export var npc: ValNpcProfile
@export var interaction_range := 65.0
@export var banker: ValNpcProfile
@export var merchant: ValNpcProfile
@export var population_profile: ValPopulationProfile
@export var enable_population_lab := false
@export var lab_profiles: Array[ValPopulationProfile]
var population_lab: AcceptDialog
var player_entry: Node2D
var conversation: ValConversation
var population: ValNpcPopulation
var handcrafted: Array[ValAmbientNpc] = []

func _ready() -> void:
	player_entry = PLAYER.instantiate()
	var markers := {"road": $RoadReturn, "loom": $LoomReturn, "south": $SouthReturn}
	var spawn: Marker2D = markers.get(GameState.location.get("spawn"), $Arrival)
	player_entry.position = spawn.position
	player_entry.player_changed.connect($HUD.bind_player)
	add_child(player_entry)
	ValWalkExit.add_exit(self, Vector2(360, 0), Vector2(16, 132), GameState.TRAVEL, "A")
	ValWalkExit.add_exit(self, Vector2(0, 216), Vector2(124, 16), GameState.APPROACH, "town")
	ValWalkExit.add_exit(self, Vector2(-169, -15), Vector2(48, 24), GameState.SHOP, "greenmere")
	conversation = ValConversation.new()
	add_child(conversation)
	population = ValNpcPopulation.new()
	population.profile = population_profile
	population.y_sort_enabled = true
	add_child(population)
	_add_handcrafted(npc, $Scout.position)
	_add_handcrafted(merchant, $Merchant.position)
	_add_handcrafted(banker, $Bank.position)
	if OS.is_debug_build() and enable_population_lab:
		population_lab = load("res://tests/npcs/population_controls.gd").new()
		population_lab.town = self
		population_lab.profiles.assign([population_profile] if lab_profiles.is_empty() else lab_profiles)
		add_child(population_lab)

func _add_handcrafted(profile: ValNpcProfile, point: Vector2) -> void:
	if profile == null:
		return
	var actor := ValAmbientNpc.new()
	actor.npc_profile = profile
	actor.identity = {"id": profile.id, "name": profile.display_name, "occupation": profile.occupation,
		"home": profile.settlement, "appearance": profile.appearance, "permanent": true}
	actor.position = point
	add_child(actor)
	handcrafted.append(actor)

func _process(_delta: float) -> void:
	var speaker := _nearest_speaker()
	if speaker != null:
		$HUD/Notice.text = "E · Speak with " + str(speaker.identity.name)
	elif _near($Road):
		$HUD/Notice.text = "Follow the road east to leave Greenmere"
	elif _near($Loom):
		$HUD/Notice.text = "Walk up to the Loose Ends door"
	else:
		$HUD/Notice.text = "Greenmere · East to the woodland road · South to the approach"

func _near(point: Node2D) -> bool:
	return player_entry.active_player.global_position.distance_to(point.global_position) <= interaction_range

func _nearest_speaker() -> ValAmbientNpc:
	var origin: Vector2 = player_entry.active_player.global_position
	var closest := population.nearest(origin, interaction_range)
	var limit := interaction_range if closest == null else origin.distance_to(closest.global_position)
	for actor in handcrafted:
		var distance := origin.distance_to(actor.global_position)
		if distance <= limit:
			limit = distance
			closest = actor
	return closest

func speak(speaker: ValAmbientNpc) -> void:
	speaker.face(player_entry.active_player.global_position)
	var authored := speaker.npc_profile
	if authored != null:
		if conversation.begin(authored.dialogue_file, authored.dialogue_cue, speaker.identity, authored):
			GameState.game_event.emit("speak", {"id": authored.id})
	elif population.profile.rolodex != null:
		var deck := population.profile.rolodex
		conversation.begin(deck.dialogue_file, speaker.identity.get("dialogue", deck.default_cue),
			speaker.identity, null, population.select_topic.bind(speaker.identity))

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_F10 and population_lab != null:
		population_lab.open()
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_E:
		var speaker := _nearest_speaker()
		if speaker != null:
			get_viewport().set_input_as_handled()
			speak(speaker)
