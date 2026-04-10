class_name HoleManager
extends RefCounted

## Tracks which hole we're on, strokes per hole, and pars.

var hole_scenes: Array[String] = []
var strokes_per_hole: Array[int] = []
var pars: Array[int] = []
var current_index: int = -1


func setup(scenes: Array[String]) -> void:
	hole_scenes = scenes
	strokes_per_hole.clear()
	pars.clear()
	current_index = -1


func next_hole() -> String:
	current_index += 1
	strokes_per_hole.append(0)
	pars.append(0)
	return hole_scenes[current_index]


func has_next_hole() -> bool:
	return current_index + 1 < hole_scenes.size()


func record_par(par: int) -> void:
	pars[current_index] = par


func add_stroke() -> void:
	strokes_per_hole[current_index] += 1


func get_current_strokes() -> int:
	return strokes_per_hole[current_index]


func get_current_par() -> int:
	return pars[current_index]


func get_hole_number() -> int:
	return current_index + 1


func get_total_strokes() -> int:
	var total := 0
	for s in strokes_per_hole:
		total += s
	return total


func get_total_par() -> int:
	var total := 0
	for p in pars:
		total += p
	return total


func get_score_name(strokes: int, par: int) -> String:
	var diff := strokes - par
	if strokes == 1:
		return "Hole in One!"
	match diff:
		-3: return "Albatross!"
		-2: return "Eagle!"
		-1: return "Birdie!"
		0: return "Par"
		1: return "Bogey"
		2: return "Double Bogey"
		_:
			if diff > 2:
				return "+%d" % diff
			return "%d" % diff
