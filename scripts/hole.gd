extends Node2D

## Base script for hole scenes. Every hole .tscn has this on the root node.

@export var par: int = 3
@export var camera_left: int = 0
@export var camera_top: int = 0
@export var camera_right: int = 320
@export var camera_bottom: int = 180


func get_spawn_position() -> Vector2:
	var spawn: Marker2D = $SpawnPoint
	return spawn.global_position


func get_hole_target() -> Area2D:
	return $HoleTarget
