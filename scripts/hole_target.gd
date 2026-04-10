extends Area2D

## The cup/flag. Draws a cup depression and flag.
## Creates small rim walls so the ball has to roll in.

const CUP_WIDTH: float = 8.0
const CUP_DEPTH: float = 4.0
const CUP_COLOR: Color = Color(0.1, 0.1, 0.1)
const RIM_COLOR: Color = Color(0.3, 0.3, 0.3)
const FLAG_COLOR: Color = Color(1.0, 0.2, 0.2)
const POLE_COLOR: Color = Color.WHITE

signal hole_reached

var _left_rim: StaticBody2D
var _right_rim: StaticBody2D
var _cup_floor: StaticBody2D


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_create_cup_geometry()


func _create_cup_geometry() -> void:
	var half_w := CUP_WIDTH / 2.0

	# Left rim — small angled wall
	_left_rim = StaticBody2D.new()
	var left_shape := CollisionPolygon2D.new()
	left_shape.polygon = PackedVector2Array([
		Vector2(-half_w - 1, -1),
		Vector2(-half_w, -1),
		Vector2(-half_w, CUP_DEPTH),
		Vector2(-half_w - 1, 0),
	])
	_left_rim.add_child(left_shape)
	add_child(_left_rim)

	# Right rim — small angled wall
	_right_rim = StaticBody2D.new()
	var right_shape := CollisionPolygon2D.new()
	right_shape.polygon = PackedVector2Array([
		Vector2(half_w, -1),
		Vector2(half_w + 1, -1),
		Vector2(half_w + 1, 0),
		Vector2(half_w, CUP_DEPTH),
	])
	_right_rim.add_child(right_shape)
	add_child(_right_rim)

	# Cup floor
	_cup_floor = StaticBody2D.new()
	var floor_shape := CollisionPolygon2D.new()
	floor_shape.polygon = PackedVector2Array([
		Vector2(-half_w, CUP_DEPTH),
		Vector2(half_w, CUP_DEPTH),
		Vector2(half_w, CUP_DEPTH + 2),
		Vector2(-half_w, CUP_DEPTH + 2),
	])
	_cup_floor.add_child(floor_shape)
	add_child(_cup_floor)


func _draw() -> void:
	var half_w := CUP_WIDTH / 2.0

	# Cup depression
	draw_polygon(
		PackedVector2Array([
			Vector2(-half_w, 0),
			Vector2(half_w, 0),
			Vector2(half_w, CUP_DEPTH),
			Vector2(-half_w, CUP_DEPTH),
		]),
		PackedColorArray([CUP_COLOR])
	)

	# Rim highlights
	draw_line(Vector2(-half_w - 1, -1), Vector2(-half_w, 0), RIM_COLOR, 1.0)
	draw_line(Vector2(half_w, 0), Vector2(half_w + 1, -1), RIM_COLOR, 1.0)

	# Flag pole
	draw_line(Vector2(0, 0), Vector2(0, -10), POLE_COLOR, 1.0)

	# Flag triangle
	draw_polygon(
		PackedVector2Array([Vector2(0, -10), Vector2(5, -8), Vector2(0, -6)]),
		PackedColorArray([FLAG_COLOR])
	)


func _on_body_entered(body: Node2D) -> void:
	if body is RigidBody2D:
		hole_reached.emit()
