class_name Hud
extends Control

@onready var _key_icon_missing: TextureRect = $Margin/KeyIconMissing
@onready var _key_icon_collected: TextureRect = $Margin/KeyIconCollected

func _ready() -> void:
	_key_icon_missing.visible = false
	_key_icon_collected.visible = false


func on_room_entered(room: RoomLevel, _index: int) -> void:
	_key_icon_missing.visible = room.requires_key
	_key_icon_collected.visible = false
	if room.requires_key:
		room.key_collected.connect(_on_key_collected)


func _on_key_collected() -> void:
	_key_icon_missing.visible = false
	_key_icon_collected.visible = true
