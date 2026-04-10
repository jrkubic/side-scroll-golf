extends Node

## Autoload singleton to pass data between scenes (game → scorecard).

var strokes: Array[int] = []
var pars: Array[int] = []


func store_scores(s: Array[int], p: Array[int]) -> void:
	strokes = s.duplicate()
	pars = p.duplicate()


func has_score_data() -> bool:
	return strokes.size() > 0


func clear() -> void:
	strokes.clear()
	pars.clear()
