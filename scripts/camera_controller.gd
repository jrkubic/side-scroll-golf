extends Camera2D

## Smoothly follows the ball. Limits are set by game.gd when a hole loads.
## Uses Godot's built-in position_smoothing for the follow lag.

var target: Node2D = null


func _process(_delta: float) -> void:
	if target:
		global_position = target.global_position
