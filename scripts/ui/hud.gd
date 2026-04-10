extends Control

## Displays hole number, stroke count, and par.

@onready var hole_label: Label = $HoleLabel
@onready var stroke_label: Label = $StrokeLabel


func update_hole(hole_number: int, par: int) -> void:
	hole_label.text = "Hole %d" % hole_number


func update_strokes(strokes: int, par: int) -> void:
	stroke_label.text = "Strokes: %d  |  Par: %d" % [strokes, par]
