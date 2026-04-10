extends Node2D

## Main game scene. Manages the game loop:
## load hole → place ball → aim → shoot → repeat → hole complete.

@onready var ball: RigidBody2D = $Ball
@onready var shot_controller: Node2D = $ShotController
@onready var hole_container: Node2D = $HoleContainer
@onready var camera: Camera2D = $Camera2D
@onready var hud: Control = $HUD/HUDControl
@onready var power_meter: Control = $HUD/PowerMeter

var current_hole: Node2D = null
var stroke_count: int = 0

# For now, just load hole 1. Multi-hole flow comes in Task 9.
var hole_scenes: Array[String] = [
	"res://scenes/holes/hole_01.tscn",
]
var current_hole_index: int = 0


func _ready() -> void:
	# Connect signals
	ball.ball_at_rest.connect(_on_ball_at_rest)
	ball.ball_shot.connect(_on_ball_shot)
	shot_controller.shot_taken.connect(_on_shot_taken)

	# Set camera to follow ball
	camera.target = ball

	# Load first hole
	_load_hole(0)


func _load_hole(index: int) -> void:
	# Remove old hole
	if current_hole:
		current_hole.queue_free()

	current_hole_index = index
	stroke_count = 0

	# Instance new hole
	var scene := load(hole_scenes[index]) as PackedScene
	current_hole = scene.instantiate()
	hole_container.add_child(current_hole)

	# Connect hole target signal
	var target: Area2D = current_hole.get_hole_target()
	target.hole_reached.connect(_on_hole_reached)

	# Connect all hazards in the hole
	for child in current_hole.get_children():
		if child is Area2D and child.has_signal("ball_entered_hazard"):
			child.ball_entered_hazard.connect(_on_hazard_hit)

	# Place ball at spawn point
	var spawn_pos: Vector2 = current_hole.get_spawn_position()
	ball.reset_to_position(spawn_pos)

	# Set camera limits
	camera.limit_left = current_hole.camera_left
	camera.limit_top = current_hole.camera_top
	camera.limit_right = current_hole.camera_right
	camera.limit_bottom = current_hole.camera_bottom

	# Start aiming
	shot_controller.activate(ball.global_position)

	# Update HUD
	hud.update_hole(current_hole_index + 1, current_hole.par)
	hud.update_strokes(stroke_count, current_hole.par)


func _process(_delta: float) -> void:
	if shot_controller.is_active and shot_controller.is_charging:
		power_meter.show_meter()
		power_meter.set_power(shot_controller.get_power_ratio())
	else:
		power_meter.hide_meter()


func _on_shot_taken(direction: Vector2, power: float) -> void:
	stroke_count += 1
	hud.update_strokes(stroke_count, current_hole.par)
	ball.hit(direction, power)


func _on_ball_shot() -> void:
	shot_controller.deactivate()


func _on_ball_at_rest() -> void:
	# Re-enable aiming at the ball's new position
	shot_controller.activate(ball.global_position)


func _on_hazard_hit() -> void:
	stroke_count += 1
	hud.update_strokes(stroke_count, current_hole.par)
	ball.reset_to_last()
	shot_controller.activate(ball.global_position)


func _on_hole_reached() -> void:
	shot_controller.deactivate()
	ball.freeze = true
	# For now, just print. Hole complete overlay comes in Task 9.
	print("Hole complete! Strokes: %d, Par: %d" % [stroke_count, current_hole.par])
