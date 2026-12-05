class_name Enemy
extends CharacterBody2D

signal player_spotted
signal player_caught

enum State { PATROL, INVESTIGATE, LOOK_AROUND, CHASE }

const CONE_RAYS := 24
const CONE_COLOR := Color(1.0, 0.9, 0.2, 0.22)
const ARRIVE_DISTANCE := 3.0
const SUSPICION_THRESHOLD := 0.25
const REPATH_INTERVAL := 0.2

@export_group("Ruch")
@export var patrol_speed: float = 55.0
@export var investigate_speed: float = 85.0
@export var chase_speed: float = 130.0
@export var turn_speed: float = 8.0
#@export var wait_time_at_point: float = 1.2
@export var look_around_time: float = 2.0

@export_group("Wzrok")
@export var vision_range: float = 150.0
@export_range(10.0, 180.0) var fov_degrees: float = 70.0
@export var awareness_gain: float = 1.4
@export var awareness_decay: float = 0.5
@export var grace_time: float = 1.0
@export_flags_2d_physics var wall_mask: int = 1

@export_group("Pościg")
@export_range(10.0, 360.0) var chase_fov_degrees: float = 120.0
@export var chase_range_multiplier: float = 1.25
@export var lose_target_time: float = 3.0
@export var catch_distance: float = 14.0

@export_group("Słuch")
@export var hearing_enabled: bool = true

@export_group("Debug")
@export var show_vision_cone: bool = true
@export var show_state_label: bool = true

@onready var _sprite: Sprite2D = $Sprite2D
@onready var _cone: Polygon2D = $VisionCone
@onready var _label: Label = $StateLabel

var state: State = State.PATROL
var facing: float = 0.0
var awareness: float = 0.0

var _nav: RoomNav
var _player: Node2D
var _path := PackedVector2Array()
var _path_index: int = 0
var _patrol_points: Array[Vector2] = []
var _patrol_index: int = 0
var _investigate_target := Vector2.ZERO
var _last_known := Vector2.ZERO
var _lost_time: float = 0.0
var _repath_left: float = 0.0
var _look_left: float = 0.0
var _look_base: float = 0.0
var _grace_left: float = 0.0
var _caught: bool = false


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	add_to_group("enemy")
	_cone.visible = show_vision_cone
	_label.visible = show_state_label


func setup(room_nav: RoomNav, points: Array[Vector2], start_index: int) -> void:
	_nav = room_nav
	_patrol_points = points
	_patrol_index = start_index
	_grace_left = grace_time
	global_position = points[start_index]
	_next_patrol_target()
	if _path.size() > 1:
		facing = (_path[1] - global_position).angle()


func _physics_process(delta: float) -> void:
	if _caught:
		velocity = Vector2.ZERO
		return

	_find_player()
	_update_perception(delta)
	if _caught:
		return

	match state:
		State.PATROL:
			_state_patrol(delta)
		State.INVESTIGATE:
			_state_investigate(delta)
		State.LOOK_AROUND:
			_state_look_around(delta)
		State.CHASE:
			_state_chase(delta)
	_update_visuals()


func _find_player() -> void:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D


func _update_perception(delta: float) -> void:
	if _player == null:
		return
	if _grace_left > 0.0:
		_grace_left -= delta
		return

	var to_player := _player.global_position - global_position
	var dist := to_player.length()

	if dist <= catch_distance:
		_catch()
		return

	var vis := _visibility(to_player, dist)
	var sees := vis > 0.0

	if state == State.CHASE:
		if sees:
			_last_known = _player.global_position
			_lost_time = 0.0
		else:
			_lost_time += delta
		return

	if sees:
		awareness = minf(awareness + awareness_gain * vis * delta, 1.0)
		if awareness >= 1.0:
			_start_chase()
			return
		if awareness >= SUSPICION_THRESHOLD:
			_investigate(_player.global_position)
	else:
		awareness = maxf(awareness - awareness_decay * delta, 0.0)

	if hearing_enabled and _player.has_method("get_noise_radius"):
		if dist <= float(_player.call("get_noise_radius")):
			_investigate(_player.global_position)


func _current_range() -> float:
	return vision_range * (chase_range_multiplier if state == State.CHASE else 1.0)


func _current_fov() -> float:
	return chase_fov_degrees if state == State.CHASE else fov_degrees


func _visibility(to_player: Vector2, dist: float) -> float:
	var view_range := _current_range()
	if dist > view_range:
		return 0.0
	var angle_off := absf(angle_difference(facing, to_player.angle()))
	if angle_off > deg_to_rad(_current_fov()) * 0.5:
		return 0.0
	var query := PhysicsRayQueryParameters2D.create(global_position, _player.global_position, wall_mask)
	if not get_world_2d().direct_space_state.intersect_ray(query).is_empty():
		return 0.0
	return lerpf(0.25, 1.0, 1.0 - dist / view_range)


func _start_chase() -> void:
	state = State.CHASE
	awareness = 1.0
	_lost_time = 0.0
	_repath_left = 0.0
	_last_known = _player.global_position
	player_spotted.emit()


func _catch() -> void:
	if _caught:
		return
	_caught = true
	player_caught.emit()


func _state_patrol(delta: float) -> void:
	if _follow_path(patrol_speed, delta):
		_next_patrol_target()

func _state_investigate(delta: float) -> void:
	if _follow_path(investigate_speed, delta):
		_look_left = look_around_time
		_look_base = facing
		velocity = Vector2.ZERO
		state = State.LOOK_AROUND


func _state_look_around(delta: float) -> void:
	velocity = Vector2.ZERO
	_look_left -= delta
	var t := 1.0 - _look_left / look_around_time
	facing = _look_base + sin(t * TAU) * deg_to_rad(80.0)
	if _look_left <= 0.0:
		state = State.PATROL
		_set_path_to(_patrol_points[_patrol_index])


func _state_chase(delta: float) -> void:
	if _lost_time >= lose_target_time:
		awareness = 0.5
		_investigate(_last_known)
		return
	_repath_left -= delta
	if _repath_left <= 0.0:
		_repath_left = REPATH_INTERVAL
		_set_path_to(_last_known)
	_follow_path(chase_speed, delta)


func _investigate(target: Vector2) -> void:
	if state == State.INVESTIGATE and _investigate_target.distance_to(target) < 24.0:
		return
	state = State.INVESTIGATE
	_investigate_target = target
	_set_path_to(target)


func _next_patrol_target() -> void:
	_patrol_index = (_patrol_index + 1) % _patrol_points.size()
	_set_path_to(_patrol_points[_patrol_index])


func _set_path_to(target: Vector2) -> void:
	_path = _nav.get_path_world(global_position, target)
	_path_index = 1 if _path.size() > 1 else 0
	if _path.is_empty():
		push_warning("%s: brak ścieżki do %s" % [name, target])


func _follow_path(speed: float, delta: float) -> bool:
	if _path_index >= _path.size():
		velocity = Vector2.ZERO
		return true
	var to_target := _path[_path_index] - global_position
	if to_target.length() < ARRIVE_DISTANCE:
		_path_index += 1
		return _path_index >= _path.size()
	var dir := to_target.normalized()
	velocity = dir * speed
	facing = lerp_angle(facing, dir.angle(), clampf(turn_speed * delta, 0.0, 1.0))
	move_and_slide()
	return false


func _update_visuals() -> void:
	_update_sprite_flip()
	if show_vision_cone:
		_update_cone()
	if show_state_label:
		_label.text = "%s %d%%" % [State.keys()[state], roundi(awareness * 100.0)]

func _update_sprite_flip() -> void:
	var x := cos(facing)
	if absf(x) > 0.15:
		_sprite.flip_h = x < 0.0


func _update_cone() -> void:
	var space := get_world_2d().direct_space_state
	var half := deg_to_rad(_current_fov()) * 0.5
	var view_range := _current_range()
	var pts := PackedVector2Array([Vector2.ZERO])
	for i in CONE_RAYS + 1:
		var a := facing - half + 2.0 * half * float(i) / float(CONE_RAYS)
		var target := global_position + Vector2.from_angle(a) * view_range
		var query := PhysicsRayQueryParameters2D.create(global_position, target, wall_mask)
		var hit := space.intersect_ray(query)
		var p: Vector2 = hit["position"] if not hit.is_empty() else target
		pts.append(to_local(p))
	_cone.polygon = pts
