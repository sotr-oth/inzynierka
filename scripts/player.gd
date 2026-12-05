extends CharacterBody2D

@export var walk_speed: float = 120.0
@export var sprint_speed: float = 240.0
@export var acceleration: float = 1200.0
@export var friction: float = 1400.0

@export var noise_radius_sprint: float = 150.0

@onready var _sprite: Sprite2D = $Sprite2D

enum MoveState { IDLE, WALK, SPRINT }
var move_state: MoveState = MoveState.IDLE

func _physics_process(delta: float) -> void:
	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")

	var target_speed: float = walk_speed
	if Input.is_action_pressed("sprint"):
		target_speed = sprint_speed

	if input_dir != Vector2.ZERO:
		velocity = velocity.move_toward(input_dir * target_speed, acceleration * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)

	_update_move_state(input_dir)
	_update_flip(input_dir)
	move_and_slide()
	queue_redraw()

func _update_flip(input_dir: Vector2) -> void:
	if absf(input_dir.x) > 0.1:
		_sprite.flip_h = input_dir.x < 0.0

func _update_move_state(input_dir: Vector2) -> void:
	if input_dir == Vector2.ZERO:
		move_state = MoveState.IDLE
	elif Input.is_action_pressed("sprint"):
		move_state = MoveState.SPRINT
	else:
		move_state = MoveState.WALK
		
func get_noise_radius() -> float:
	match move_state:
		MoveState.SPRINT: return noise_radius_sprint
		_: return 0.0
		
func _draw() -> void:
	draw_circle(Vector2(0.0, 0.0), get_noise_radius(), Color.DIM_GRAY, false,-1.0,false)
