extends Control

## Overlay shown between holes. Shows score, then advances.

@onready var hole_label: Label = $HoleLabel
@onready var score_label: Label = $ScoreLabel
@onready var name_label: Label = $NameLabel
@onready var continue_label: Label = $ContinueLabel

signal continue_pressed

var _auto_advance_timer: float = 0.0
const AUTO_ADVANCE_TIME: float = 3.0


func show_result(hole_number: int, strokes: int, par: int, score_name: String) -> void:
	hole_label.text = "Hole %d" % hole_number
	score_label.text = "%d strokes  (Par %d)" % [strokes, par]
	name_label.text = score_name
	continue_label.text = "Press Space to continue..."
	visible = true
	_auto_advance_timer = 0.0


func _process(delta: float) -> void:
	if not visible:
		return
	_auto_advance_timer += delta
	if Input.is_action_just_pressed("ui_accept") or _auto_advance_timer >= AUTO_ADVANCE_TIME:
		visible = false
		continue_pressed.emit()
