class_name PauseMenu
extends Control

signal menu_requested

@onready var _resume: Button = $Center/VBox/ResumeButton
@onready var _menu: Button = $Center/VBox/MenuButton
@onready var _seed_label: Label = $Center/VBox/SeedLabel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	_resume.pressed.connect(close)
	_menu.pressed.connect(func() -> void: menu_requested.emit())


func open() -> void:
	_seed_label.text = "Seed: %d" % RunManager.run_seed
	show()
	get_tree().paused = true
	_resume.grab_focus()


func close() -> void:
	hide()
	get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause"):
		return
	if visible:
		close()
	elif RunManager.can_pause():
		open()
	else:
		return
	get_viewport().set_input_as_handled()
