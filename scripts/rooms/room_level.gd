class_name RoomLevel
extends Node2D

signal exit_reached
signal player_spotted
signal player_caught
signal key_collected

const PLAYER_SCENE: PackedScene = preload("res://scenes/player.tscn")
const KEY_SCENE: PackedScene = preload("res://scenes/key_pickup.tscn")
const DIRS := [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]

@export var requires_key: bool = true

@export_group("Klucz")
@export var key_min_steps_from_entry: int = 10
@export var key_min_steps_from_exit: int = 5

@export_group("Debug")
@export var debug_seed: int = 0
@export var debug_draw_key_cells: bool = false

@export_group("Wrogowie")
@export var enemy_scene: PackedScene

@onready var floor_layer: TileMapLayer = $Floor
@onready var walls_layer: TileMapLayer = $Walls
@onready var entry: Marker2D = $Entry
@onready var exit_door: ExitDoor = $Exit
@onready var routes: Node2D = $PatrolRoutes

var _dist_entry: Dictionary = {}
var _dist_exit: Dictionary = {}
var _key_cells: Array[Vector2i] = []

var _nav: RoomNav


func _ready() -> void:
	exit_door.used.connect(func() -> void: exit_reached.emit())
	_analyze()
	if OS.is_debug_build():
		validate()
		if debug_draw_key_cells:
			_create_debug_overlay()
	if get_tree().current_scene == self:
		_start_debug()


func get_entry_position() -> Vector2:
	return entry.global_position


func setup(rng: RandomNumberGenerator) -> void:
	exit_door.set_locked(requires_key)
	if requires_key:
		_spawn_key(rng)
	_spawn_enemies(rng)


# ---------- Klucz ----------

func _spawn_key(rng: RandomNumberGenerator) -> void:
	var pool := _key_cells
	if pool.is_empty():
		push_warning("%s: żadna komórka nie spełnia ograniczeń klucza" % name)
		pool = _fallback_key_cells()
	if pool.is_empty():
		push_error("%s: nie da się umieścić klucza" % name)
		exit_door.set_locked(false)
		return

	var cell := pool[rng.randi_range(0, pool.size() - 1)]
	var key: KeyPickup = KEY_SCENE.instantiate()
	add_child(key)
	key.global_position = _cell_to_world(cell)
	key.collected.connect(_on_key_collected)


func _on_key_collected() -> void:
	exit_door.set_locked(false)
	key_collected.emit()


func _find_key_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for c: Vector2i in _dist_entry:
		if not _dist_exit.has(c):
			continue
		if _dist_entry[c] >= key_min_steps_from_entry and _dist_exit[c] >= key_min_steps_from_exit:
			cells.append(c)
	cells.sort_custom(_cell_less)
	return cells


func _fallback_key_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for c: Vector2i in _dist_entry:
		if _dist_exit.has(c) and _dist_entry[c] > 0 and _dist_exit[c] > 0:
			cells.append(c)
	cells.sort_custom(_cell_less)
	return cells


static func _cell_less(a: Vector2i, b: Vector2i) -> bool:
	return a.y < b.y or (a.y == b.y and a.x < b.x)



func _analyze() -> void:
	_nav = RoomNav.new(floor_layer, walls_layer)
	_dist_entry = _bfs(_world_to_cell(entry.global_position))
	_dist_exit = _bfs(_world_to_cell(exit_door.global_position))
	_key_cells = _find_key_cells()


func _bfs(start: Vector2i) -> Dictionary:
	var dist := {start: 0}
	if not _is_walkable(start):
		return dist
	var queue: Array[Vector2i] = [start]
	var head := 0
	while head < queue.size():
		var c := queue[head]
		head += 1
		for d in DIRS:
			var n: Vector2i = c + d
			if not dist.has(n) and _is_walkable(n):
				dist[n] = dist[c] + 1
				queue.append(n)
	return dist


func _is_walkable(c: Vector2i) -> bool:
	return floor_layer.get_cell_source_id(c) != -1 \
			and walls_layer.get_cell_source_id(c) == -1


func _world_to_cell(world_pos: Vector2) -> Vector2i:
	return floor_layer.local_to_map(floor_layer.to_local(world_pos))


func _cell_to_world(cell: Vector2i) -> Vector2:
	return floor_layer.to_global(floor_layer.map_to_local(cell))


func _spawn_enemies(rng: RandomNumberGenerator) -> void:
	if enemy_scene == null:
		return

	for route in routes.get_children():
		var points := _route_points(route)
		if points.is_empty():
			continue
		var start_index := _pick_start_index(rng, points)
		if start_index == -1:
			push_error("%s: trasa %s nie ma żadnego osiągalnego punktu" % [name, route.name])
			continue

		var enemy: Enemy = enemy_scene.instantiate()
		add_child(enemy)
		enemy.setup(_nav, points, start_index)
		enemy.player_spotted.connect(func() -> void: player_spotted.emit())
		enemy.player_caught.connect(func() -> void: player_caught.emit())


func _route_points(route: Node) -> Array[Vector2]:
	var pts: Array[Vector2] = []
	for m in route.get_children():
		if m is Marker2D:
			pts.append(m.global_position)
	return pts



func _pick_start_index(rng: RandomNumberGenerator, points: Array[Vector2]) -> int:
	var valid: Array[int] = []
	for i in points.size():
		if _dist_entry.has(_world_to_cell(points[i])):
			valid.append(i)
	if valid.is_empty():
		return -1
	return valid[rng.randi_range(0, valid.size() - 1)]


func _validate_routes() -> void:
	for route in routes.get_children():
		for m in route.get_children():
			if m is Marker2D and not _dist_entry.has(_world_to_cell(m.global_position)):
				push_warning("%s: punkt patrolu %s/%s leży poza osiągalną podłogą" % [name, route.name, m.name])



func validate() -> bool:
	var ok := true
	var entry_cell := _world_to_cell(entry.global_position)
	var exit_cell := _world_to_cell(exit_door.global_position)

	if not _is_walkable(entry_cell):
		push_error("%s: entry nie stoi na przechodniej komórce" % name)
		ok = false
	if not _is_walkable(exit_cell):
		push_error("%s: exit nie stoi na przechodniej komórce" % name)
		ok = false
	if ok and not _dist_entry.has(exit_cell):
		push_error("%s: wyjście nieosiągalne z wejścia" % name)
		ok = false
	if ok and requires_key and _key_cells.is_empty():
		push_warning("%s: żadna komórka nie spełnia ograniczeń klucza" % name)
	_validate_routes()
	return ok



func _start_debug() -> void:
	var rng := RandomNumberGenerator.new()
	if debug_seed == 0:
		rng.randomize()
	else:
		rng.seed = debug_seed
	print("seed testowy ", rng.seed)

	setup(rng)
	var p: Node2D = PLAYER_SCENE.instantiate()
	add_child(p)
	p.global_position = get_entry_position()

	exit_reached.connect(func() -> void: print("wyjście osiągnięte"))
	key_collected.connect(func() -> void: print("klucz zebrany"))
	exit_door.locked_attempt.connect(func() -> void: print("wyjście zablokowane"))
	player_spotted.connect(func() -> void: print("wróg zaczął pościg"))
	player_caught.connect(func() -> void: print("złapany"))


func _create_debug_overlay() -> void:
	var overlay := Node2D.new()
	overlay.z_index = 100
	add_child(overlay)
	overlay.draw.connect(_draw_key_cells.bind(overlay))


func _draw_key_cells(overlay: Node2D) -> void:
	for c in _key_cells:
		overlay.draw_circle(overlay.to_local(_cell_to_world(c)), 3.0, Color(1.0, 1.0, 1.0, 1.0))
	
