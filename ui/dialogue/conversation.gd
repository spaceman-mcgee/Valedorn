class_name ValConversation
extends AcceptDialog

var content: VBoxContainer
var source: DialogueResource
var identity := {}
var npc: ValNpcProfile
var topic_picker: Callable
var open_fateweaver: Callable
var bank: ValBankDialog
var sequence := 0
var owns_pause := false
var last_line: DialogueLine
var feedback := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	min_size = Vector2i(490, 285)
	ok_button_text = "Leave"
	confirmed.connect(close)
	canceled.connect(close)
	content = VBoxContainer.new()
	add_child(content)

func begin(path: String, cue: String, speaker: Dictionary, profile: ValNpcProfile = null,
		pick_topic: Callable = Callable(), fateweaver: Callable = Callable()) -> bool:
	if owns_pause or get_tree().paused or not ResourceLoader.exists(path):
		return false
	source = load(path) as DialogueResource
	if source == null:
		return false
	identity = speaker
	npc = profile
	topic_picker = pick_topic
	open_fateweaver = fateweaver
	feedback = ""
	owns_pause = true
	sequence += 1
	get_tree().paused = true
	title = speaker.get("name", "Conversation")
	popup_centered()
	_advance(cue)
	return true

func close() -> void:
	sequence += 1
	if owns_pause:
		owns_pause = false
		get_tree().paused = false
	hide()
	last_line = null

func _exit_tree() -> void:
	if owns_pause:
		get_tree().paused = false

func _advance(cue: String) -> void:
	sequence += 1
	var request := sequence
	last_line = null
	var line := await source.get_next_dialogue_line(cue, [ValDialogueServices.snapshot(identity, npc)], DMConstants.MutationBehaviour.Skip)
	if not owns_pause or request != sequence:
		return
	if line == null:
		close()
		return
	last_line = line
	_render(line)

func _render(line: DialogueLine) -> void:
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()
	if npc != null and npc.portrait != null:
		var portrait := TextureRect.new()
		portrait.texture = npc.portrait
		content.add_child(portrait)
	var label := Label.new()
	label.custom_minimum_size.x = 440
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text = "%s · %s\n\n%s" % [line.character, identity.get("occupation", ""), line.text]
	if not feedback.is_empty():
		label.text += "\n\n" + feedback
	content.add_child(label)
	var first: Button
	for response: DialogueResponse in line.responses:
		if not response.is_allowed:
			continue
		var option := _button(response.text, _choose.bind(response))
		if first == null:
			first = option
	if first == null:
		first = _button("Continue", _advance.bind(line.next_id))
	first.grab_focus()

func _button(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(callback)
	content.add_child(button)
	return button

func _choose(response: DialogueResponse) -> void:
	if not owns_pause or last_line == null or response not in last_line.responses or not response.is_allowed:
		return
	var service := response.get_tag_value("service")
	if service == "fateweaver" and open_fateweaver.is_valid():
		var callback := open_fateweaver
		close()
		callback.call()
		return
	if service == "bank" and npc != null and npc.offers_bank:
		close()
		if not is_instance_valid(bank):
			bank = ValBankDialog.new()
			bank.wallet = GameState.loot_inventory
			add_child(bank)
		bank.open_bank()
		return
	var quest_id := response.get_tag_value("accept")
	var completion := response.get_tag_value("complete")
	if not quest_id.is_empty() or not completion.is_empty():
		var turning_in := not completion.is_empty()
		var updated := ValDialogueServices.quest(npc, completion if turning_in else quest_id, turning_in)
		feedback = "Journal updated." if updated else "That quest is unavailable."
	else:
		feedback = ValDialogueServices.run(service, npc)
	var topic := response.get_tag_value("topic")
	var next := str(topic_picker.call(topic)) if not topic.is_empty() and topic_picker.is_valid() else response.next_id
	_advance(next)
