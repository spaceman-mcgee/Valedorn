class_name ValStatusVisuals
extends RefCounted

const EFFECTS := {
	"burning": "status/burning-aura", "poisoned": "status/poisoned", "slowed": "status/slowed",
	"bleeding": "status/bleeding", "frozen": "ice/freeze-encase", "stunned": "status/stun-stars",
	"shocked": "status/electrified", "silenced": "status/silenced", "marked": "status/target-mark",
	"regeneration": "holy/regen-aura", "haste": "status/haste", "fortified": "holy/shield-bubble",
	"blessed": "status/blessed", "cursed": "shadow/curse", "misfortune": "shadow/doom-mark",
	"fortunate": "emotes/happy-sparkles", "perpetual_motion": "movement/speed-lines"
}
var visuals := {}

func sync(actor: Node2D, status: String, active: bool) -> void:
	if active and not GameState.preferences.values.reduced_effects:
		if not visuals.has(status) and EFFECTS.has(status):
			var sprite := ValFoundry.play(actor, EFFECTS[status], Vector2(0, -8), 0.55, 0.0, true, true)
			if sprite != null:
				visuals[status] = sprite
	elif visuals.has(status):
		visuals[status].queue_free()
		visuals.erase(status)
