extends Area2D

## Generic hazard (water, lava, out-of-bounds).

enum HazardType { WATER, LAVA, OUT_OF_BOUNDS }

@export var hazard_type: HazardType = HazardType.WATER

signal ball_entered_hazard


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if body is RigidBody2D:
		ball_entered_hazard.emit()
