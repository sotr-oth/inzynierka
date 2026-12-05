extends Node

signal room_entered(room: RoomLevel, index: int)
signal run_failed
signal run_won

const CONFIG: RunConfig = preload("res://data/run_config.tres")
const PLAYER_SCENE: PackedScene = preload("res://scenes/player.tscn")

var host: Node
var run_seed: int = 0
var sequence: Array[RoomData] = []
var index: int = 0
var current: RoomLevel

var run_active: bool = false
var transitioning: bool = false
var elapsed: float = 0.0

func _process(delta: float) -> void:
	if run_active and not transitioning:
		elapsed += delta

func start_run(seed_value: int = 0) -> void:
	var errors := CONFIG.validate()
	if not errors.is_empty():
		for e in errors:
			push_error(e)
		return
	
	var rng := RandomNumberGenerator.new()
	if seed_value == 0:
		rng.randomize()
	else:
		rng.seed = seed_value
	run_seed = rng.seed
	sequence = RunGenerator.generate(rng, CONFIG)
	index = 0
	elapsed = 0.0
	
	transitioning = true
	get_tree().paused = true
	Transition.cover()
	_enter(0)
	run_active = true
	get_tree().paused = false
	await Transition.fade_in()
	transitioning = false


func stop_run() -> void:
	run_active = false
	transitioning = false
	if is_instance_valid(current):
		current.queue_free()
	current = null
	get_tree().paused = false


func can_pause() -> bool:
	return run_active and not transitioning


func get_stats() -> Dictionary:
	return {"seed": run_seed, "time": elapsed}

func _sub_rng(i: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash([run_seed, i])
	return r

func _enter(i: int) -> void:
	if is_instance_valid(current):
		current.queue_free()
	var room: RoomLevel = sequence[i].scene.instantiate()
	host.add_child(room)
	current = room
	room.setup(_sub_rng(i))
	
	var player: Node2D = PLAYER_SCENE.instantiate()
	room.add_child(player)
	player.global_position = room.get_entry_position()
	
	room.exit_reached.connect(_on_exit_reached, CONNECT_ONE_SHOT)
	room.player_caught.connect(_on_caught, CONNECT_ONE_SHOT)
	room_entered.emit(room, i)

func _on_exit_reached() -> void:
	if not run_active:
		return
	index += 1
	if index >= sequence.size():
		_finish_run(true)
		return
	_change_room.call_deferred(index)

func _change_room(i: int) -> void:
	if not run_active:
		return
	transitioning = true
	get_tree().paused = true
	await Transition.fade_out()
	_enter(i)
	get_tree().paused = false
	await Transition.fade_in()
	transitioning = false

func _on_caught() -> void:
	if run_active:
		_finish_run(false)

func _finish_run(won: bool) -> void:
	run_active = false
	get_tree().paused = true
	if won:
		run_won.emit()
	else:
		run_failed.emit()
