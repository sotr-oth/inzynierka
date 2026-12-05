extends Node

@onready var _world: Node = $World
@onready var _hud: Hud = $UI/Hud
@onready var _main_menu: MainMenu = $UI/MainMenu
@onready var _pause_menu: PauseMenu = $UI/PauseMenu
@onready var _end_screen: EndScreen = $UI/EndScreen

var _busy: bool = false


func _ready() -> void:
	RunManager.host = _world
	RunManager.room_entered.connect(_hud.on_room_entered)
	RunManager.run_failed.connect(func() -> void: _show_end(false))
	RunManager.run_won.connect(func() -> void: _show_end(true))

	_main_menu.start_requested.connect(_begin_run)
	_main_menu.quit_requested.connect(get_tree().quit)
	_pause_menu.menu_requested.connect(_to_menu)
	_end_screen.new_run_requested.connect(func() -> void: _begin_run(0))
	_end_screen.menu_requested.connect(_to_menu)

	_hud.hide()
	_pause_menu.hide()
	_end_screen.hide()
	_main_menu.open()


func _begin_run(seed_value: int) -> void:
	if _busy:
		return
	_busy = true
	await Transition.fade_out()
	_main_menu.hide()
	_pause_menu.hide()
	_end_screen.hide()
	_hud.show()
	await RunManager.start_run(seed_value)
	_busy = false


func _to_menu() -> void:
	if _busy:
		return
	_busy = true
	await Transition.fade_out()
	RunManager.stop_run()
	_hud.hide()
	_pause_menu.hide()
	_end_screen.hide()
	_main_menu.open()
	await Transition.fade_in()
	_busy = false


func _show_end(won: bool) -> void:
	_hud.hide()
	_end_screen.show_result(won, RunManager.get_stats())
