class_name ExitDoor
extends Area2D

signal used
signal locked_attempt

var locked: bool = false

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func set_locked(value: bool) -> void:
	locked = value
	if not locked:
		for b in get_overlapping_bodies():
			if b.is_in_group("player"):
				used.emit()
				return

func _on_body_entered(body: Node) -> void:
	if not body.is_in_group("player"):
		return
	if locked:
		locked_attempt.emit()
	else:
		used.emit()
