class_name EndScreen
extends Control

signal new_run_requested
signal menu_requested

const COLOR_LOSE := Color(0.86, 0.0, 0.0, 1.0)
const COLOR_BACKGROUND_LOSE := Color(0.55, 0.0, 0.0, 0.592)
const COLOR_WIN := Color(1.0, 0.753, 0.0, 1.0)
const COLOR_BACKGROUND_WIN := Color(0.55, 0.44, 0.0, 0.592)

@onready var _background: ColorRect = $Dim
@onready var _title: Label = $Center/VBox/Title
@onready var _stats: Label = $Center/VBox/Stats
@onready var _new_run: Button = $Center/VBox/NewRunButton
@onready var _menu: Button = $Center/VBox/MenuButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	_new_run.pressed.connect(func() -> void: new_run_requested.emit())
	_menu.pressed.connect(func() -> void: menu_requested.emit())


func show_result(won: bool, stats: Dictionary) -> void:
	_title.text = "WYGRANO" if won else "PRZEGRANO"
	_title.add_theme_color_override("font_color", COLOR_WIN if won else COLOR_LOSE)
	_background.color = COLOR_BACKGROUND_WIN if won else COLOR_BACKGROUND_LOSE

	var t: float = stats["time"]
	_stats.text = "Czas: %02d:%02d\nSeed: %d" % [	floori(t / 60.0), int(t) % 60, stats["seed"]]

	show()
	_set_buttons_disabled(true)
	await get_tree().create_timer(0.6).timeout
	_set_buttons_disabled(false)
	_new_run.grab_focus()


func _set_buttons_disabled(value: bool) -> void:
	for b in [_new_run, _menu]:
		b.disabled = value
