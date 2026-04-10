extends RigidBody2D

## The golf ball. Uses a state machine to track airborne/rolling/at-rest.
## Draws itself as a small white circle (no sprite asset needed).

enum State { AIRBORNE, ROLLING, AT_REST }

const REST_VELOCITY_THRESHOLD: float = 5.0
const REST_TIME_REQUIRED: float = 0.5
const ROLLING_DAMPING: float = 3.0
const AIRBORNE_DAMPING: float = 0.0
const AT_REST_DAMPING: float = 10.0
const BALL_RADIUS: float = 3.0
const BALL_COLOR: Color = Color.WHITE

var state: State = State.AT_REST
var last_rest_position: Vector2
var _rest_timer: float = 0.0

signal ball_at_rest
signal ball_shot


func _ready() -> void:
	last_rest_position = global_position
	linear_damp = AT_REST_DAMPING


func _physics_process(delta: float) -> void:
	var speed := linear_velocity.length()

	match state:
		State.AIRBORNE:
			if get_contact_count() > 0 and speed < 150.0:
				_enter_state(State.ROLLING)
		State.ROLLING:
			if get_contact_count() == 0 and speed > 20.0:
				_enter_state(State.AIRBORNE)
			elif speed < REST_VELOCITY_THRESHOLD:
				_rest_timer += delta
				if _rest_timer >= REST_TIME_REQUIRED:
					_enter_state(State.AT_REST)
			else:
				_rest_timer = 0.0
		State.AT_REST:
			pass


func _draw() -> void:
	draw_circle(Vector2.ZERO, BALL_RADIUS, BALL_COLOR)


func hit(direction: Vector2, power: float) -> void:
	if state != State.AT_REST:
		return
	_enter_state(State.AIRBORNE)
	apply_impulse(direction * power)
	ball_shot.emit()


func reset_to_position(pos: Vector2) -> void:
	linear_velocity = Vector2.ZERO
	angular_velocity = 0.0
	global_position = pos
	_enter_state(State.AT_REST)


func reset_to_last() -> void:
	reset_to_position(last_rest_position)


func _enter_state(new_state: State) -> void:
	state = new_state
	match new_state:
		State.AIRBORNE:
			linear_damp = AIRBORNE_DAMPING
			freeze = false
		State.ROLLING:
			linear_damp = ROLLING_DAMPING
			_rest_timer = 0.0
		State.AT_REST:
			linear_velocity = Vector2.ZERO
			angular_velocity = 0.0
			linear_damp = AT_REST_DAMPING
			last_rest_position = global_position
			freeze = true
			ball_at_rest.emit()
