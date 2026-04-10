extends Node2D

## Handles aiming and power input. Draws a dotted aim line from the ball.
## Uses ui_left/ui_right for angle, ui_accept (Space/Enter) to start power
## meter and confirm shot.

const MAX_POWER: float = 300.0
const AIM_ROTATE_SPEED: float = 2.0
const POWER_OSCILLATE_SPEED: float = 1.5
const AIM_LINE_LENGTH: float = 20.0
const AIM_LINE_SEGMENT: float = 1.5
const AIM_LINE_GAP: float = 1.0
const AIM_LINE_COLOR: Color = Color(1, 1, 1, 0.7)
const AIM_LINE_WIDTH: float = 1.0

var aim_angle: float = -PI / 4.0
var current_power: float = 0.0
var is_active: bool = false
var is_charging: bool = false
var _power_direction: float = 1.0
var _last_mouse_pos: Vector2 = Vector2.ZERO

signal shot_taken(direction: Vector2, power: float)


func _process(delta: float) -> void:
	if not is_active:
		return

	if not is_charging:
		# Keyboard aiming: arrows + A/D
		if Input.is_action_pressed("ui_right") or Input.is_key_pressed(KEY_D):
			aim_angle += AIM_ROTATE_SPEED * delta
		if Input.is_action_pressed("ui_left") or Input.is_key_pressed(KEY_A):
			aim_angle -= AIM_ROTATE_SPEED * delta

		# Mouse aiming: aim follows cursor when mouse moves
		var mouse_pos := get_global_mouse_position()
		if mouse_pos != _last_mouse_pos:
			_last_mouse_pos = mouse_pos
			var to_mouse := mouse_pos - global_position
			var mouse_angle := to_mouse.angle()
			if mouse_angle >= -PI and mouse_angle <= 0.0:
				aim_angle = mouse_angle

		aim_angle = clampf(aim_angle, -PI, 0.0)

		if Input.is_action_just_pressed("ui_accept"):
			is_charging = true
			current_power = 0.0
			_power_direction = 1.0
	else:
		current_power += _power_direction * MAX_POWER * POWER_OSCILLATE_SPEED * delta
		if current_power >= MAX_POWER:
			current_power = MAX_POWER
			_power_direction = -1.0
		elif current_power <= 0.0:
			current_power = 0.0
			_power_direction = 1.0

		if Input.is_action_just_pressed("ui_accept"):
			_take_shot()

	queue_redraw()


func _draw() -> void:
	if not is_active:
		return

	var direction := Vector2(cos(aim_angle), sin(aim_angle))
	var pos := 0.0
	while pos < AIM_LINE_LENGTH:
		var start := direction * pos
		var end := direction * minf(pos + AIM_LINE_SEGMENT, AIM_LINE_LENGTH)
		draw_line(start, end, AIM_LINE_COLOR, AIM_LINE_WIDTH)
		pos += AIM_LINE_SEGMENT + AIM_LINE_GAP

	if is_charging:
		var power_ratio := current_power / MAX_POWER
		var indicator_color := Color(1.0, 1.0 - power_ratio, 0.0)
		var indicator_length := power_ratio * 8.0
		draw_line(
			direction * (AIM_LINE_LENGTH + 2),
			direction * (AIM_LINE_LENGTH + 2 + indicator_length),
			indicator_color,
			2.0
		)


func activate(ball_position: Vector2) -> void:
	global_position = ball_position
	is_active = true
	is_charging = false
	current_power = 0.0
	aim_angle = -PI / 4.0
	queue_redraw()


func deactivate() -> void:
	is_active = false
	is_charging = false
	queue_redraw()


func get_power_ratio() -> float:
	if not is_charging:
		return 0.0
	return current_power / MAX_POWER


func _take_shot() -> void:
	var direction := Vector2(cos(aim_angle), sin(aim_angle))
	is_active = false
	is_charging = false
	shot_taken.emit(direction, current_power)
	queue_redraw()
