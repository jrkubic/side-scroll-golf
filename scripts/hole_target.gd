extends Area2D

## The cup/flag. Draws a cup depression and flag.
## The terrain has a gap at this position — the cup floor catches the ball.

const CUP_WIDTH: float = 8.0
const CUP_DEPTH: float = 4.0
const CUP_COLOR: Color = Color(0.1, 0.1, 0.1)
const FLAG_COLOR: Color = Color(1.0, 0.2, 0.2)
const POLE_COLOR: Color = Color.WHITE

signal hole_reached

var _cup_floor: StaticBody2D


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_create_cup_geometry()


func _create_cup_geometry() -> void:
	var half_w := CUP_WIDTH / 2.0

	# Cup floor only — no rims so ball can roll in freely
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

	# Cup depression — dark rectangle below ground level
	draw_polygon(
		PackedVector2Array([
			Vector2(-half_w, 0),
			Vector2(half_w, 0),
			Vector2(half_w, CUP_DEPTH),
			Vector2(-half_w, CUP_DEPTH),
		]),
		PackedColorArray([CUP_COLOR])
	)

	# Flag pole (extends up from cup)
	draw_line(Vector2(0, 0), Vector2(0, -10), POLE_COLOR, 1.0)

	# Flag triangle
	draw_polygon(
		PackedVector2Array([Vector2(0, -10), Vector2(5, -8), Vector2(0, -6)]),
		PackedColorArray([FLAG_COLOR])
	)


func _on_body_entered(body: Node2D) -> void:
	if body is RigidBody2D:
		hole_reached.emit()
