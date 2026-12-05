extends CanvasLayer

const FADE_TIME := 0.35

var _rect := ColorRect.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	_rect.color = Color(0.0, 0.008, 0.11, 1.0)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.modulate.a = 0.0
	add_child(_rect)
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func cover() -> void:
	_rect.modulate.a = 1.0


func fade_out() -> void:
	await _fade_to(1.0)


func fade_in() -> void:
	await _fade_to(0.0)


func _fade_to(alpha: float) -> void:
	var tween := create_tween()
	tween.tween_property(_rect, "modulate:a", alpha, FADE_TIME)
	await tween.finished
