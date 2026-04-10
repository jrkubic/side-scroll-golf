extends Control

## Vertical power meter bar. Shows fill level during charging.

const BAR_WIDTH: float = 4.0
const BAR_HEIGHT: float = 25.0
const BG_COLOR: Color = Color(0.2, 0.2, 0.2, 0.8)
const BORDER_COLOR: Color = Color(0.6, 0.6, 0.6, 0.8)

var power_ratio: float = 0.0
var visible_meter: bool = false


func _draw() -> void:
	if not visible_meter:
		return

	var bg_rect := Rect2(0, 0, BAR_WIDTH, BAR_HEIGHT)
	draw_rect(bg_rect, BG_COLOR)
	draw_rect(bg_rect, BORDER_COLOR, false, 1.0)

	var fill_height: float = power_ratio * BAR_HEIGHT
	var fill_color := Color(1.0, 1.0 - power_ratio, 0.0)
	var fill_rect := Rect2(0, BAR_HEIGHT - fill_height, BAR_WIDTH, fill_height)
	draw_rect(fill_rect, fill_color)


func set_power(ratio: float) -> void:
	power_ratio = ratio
	queue_redraw()


func show_meter() -> void:
	visible_meter = true
	queue_redraw()


func hide_meter() -> void:
	visible_meter = false
	queue_redraw()
