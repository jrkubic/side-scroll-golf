extends Area2D

## The cup/flag. Emits hole_reached when the ball enters.

const CUP_RADIUS: float = 2.5
const CUP_COLOR: Color = Color(0.15, 0.15, 0.15)
const FLAG_COLOR: Color = Color(1.0, 0.2, 0.2)
const POLE_COLOR: Color = Color.WHITE

signal hole_reached


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _draw() -> void:
	draw_circle(Vector2.ZERO, CUP_RADIUS, CUP_COLOR)
	draw_line(Vector2(0, 0), Vector2(0, -10), POLE_COLOR, 1.0)
	draw_polygon(
		PackedVector2Array([Vector2(0, -10), Vector2(5, -8), Vector2(0, -6)]),
		PackedColorArray([FLAG_COLOR])
	)


func _on_body_entered(body: Node2D) -> void:
	if body is RigidBody2D:
		hole_reached.emit()
