extends Area2D

## The cup/flag. Emits hole_reached when the ball enters.

const CUP_RADIUS: float = 5.0
const CUP_COLOR: Color = Color(0.15, 0.15, 0.15)
const FLAG_COLOR: Color = Color(1.0, 0.2, 0.2)
const POLE_COLOR: Color = Color.WHITE

signal hole_reached


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _draw() -> void:
	draw_circle(Vector2.ZERO, CUP_RADIUS, CUP_COLOR)
	draw_line(Vector2(0, 0), Vector2(0, -20), POLE_COLOR, 1.0)
	draw_polygon(
		PackedVector2Array([Vector2(0, -20), Vector2(10, -16), Vector2(0, -12)]),
		PackedColorArray([FLAG_COLOR])
	)


func _on_body_entered(_body: Node2D) -> void:
	hole_reached.emit()
