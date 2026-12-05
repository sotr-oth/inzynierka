class_name MainMenu
extends Control

signal start_requested(seed_value: int)
signal quit_requested

@onready var _start: Button = $Center/VBox/StartButton
@onready var _quit: Button = $Center/VBox/QuitButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_start.pressed.connect(_on_start_pressed)
	_quit.pressed.connect(func() -> void: quit_requested.emit())


func open() -> void:
	show()
	_start.grab_focus()


func _on_start_pressed() -> void:
	start_requested.emit(0)
