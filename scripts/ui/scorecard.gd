extends Control

## End-of-course scorecard. Reads score data from GameData autoload.

@onready var score_container: VBoxContainer = $ScoreContainer
@onready var total_label: Label = $TotalLabel

var _strokes: Array[int] = []
var _pars: Array[int] = []


func setup(strokes: Array[int], pars: Array[int]) -> void:
	_strokes = strokes
	_pars = pars
	_build_scorecard()


func _ready() -> void:
	$PlayAgainButton.pressed.connect(_on_play_again)
	$MenuButton.pressed.connect(_on_menu)

	if GameData.has_score_data():
		setup(GameData.strokes, GameData.pars)


func _build_scorecard() -> void:
	for child in score_container.get_children():
		child.queue_free()

	_add_row("Hole", "Par", "Strokes", "+/-", Color(0.7, 0.7, 0.7))

	var total_strokes := 0
	var total_par := 0

	for i in _strokes.size():
		var strokes := _strokes[i]
		var par := _pars[i]
		var diff := strokes - par
		var diff_text := ""
		if diff > 0:
			diff_text = "+%d" % diff
		elif diff < 0:
			diff_text = "%d" % diff
		else:
			diff_text = "E"

		_add_row(str(i + 1), str(par), str(strokes), diff_text, Color.WHITE)
		total_strokes += strokes
		total_par += par

	var total_diff := total_strokes - total_par
	var total_diff_text := ""
	if total_diff > 0:
		total_diff_text = "+%d" % total_diff
	elif total_diff < 0:
		total_diff_text = "%d" % total_diff
	else:
		total_diff_text = "E"

	total_label.text = "Total: %d strokes  (Par %d)  %s" % [total_strokes, total_par, total_diff_text]


func _add_row(hole: String, par: String, strokes: String, diff: String, color: Color) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)

	for text in [hole, par, strokes, diff]:
		var label := Label.new()
		label.text = text
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.custom_minimum_size = Vector2(40, 12)
		label.add_theme_color_override("font_color", color)
		row.add_child(label)

	score_container.add_child(row)


func _on_play_again() -> void:
	get_tree().change_scene_to_file("res://scenes/game.tscn")


func _on_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
