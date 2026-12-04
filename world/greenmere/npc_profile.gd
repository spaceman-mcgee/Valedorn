class_name ValNpcProfile
extends Resource

@export var id: String
@export var display_name: String
@export var portrait: Texture2D
@export_multiline var greeting: String
@export_multiline var trusted_greeting: String
@export var settlement := "greenmere"
@export var quest_ids: Array[String]
@export var base_tonic_price := 14
