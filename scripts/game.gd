extends Node2D

## Main game scene. Manages the full game loop using HoleManager.

@onready var ball: RigidBody2D = $Ball
@onready var shot_controller: Node2D = $ShotController
@onready var hole_container: Node2D = $HoleContainer
@onready var camera: Camera2D = $Camera2D
@onready var hud: Control = $HUD/HUDControl
@onready var power_meter: Control = $HUD/PowerMeter
@onready var hole_complete_overlay: Control = $HUD/HoleCompleteOverlay
@onready var pause_menu: Control = $HUD/PauseMenu

const MAX_STROKES_PER_HOLE: int = 10

var current_hole: Node2D = null
var hole_manager: RefCounted = HoleManager.new()
var _hazard_resetting: bool = false

var hole_scenes: Array[String] = [
	"res://scenes/holes/hole_01.tscn",
	"res://scenes/holes/hole_02.tscn",
	"res://scenes/holes/hole_03.tscn",
	"res://scenes/holes/hole_04.tscn",
	"res://scenes/holes/hole_05.tscn",
]


func _ready() -> void:
	GameData.clear()
	ball.ball_at_rest.connect(_on_ball_at_rest)
	ball.ball_shot.connect(_on_ball_shot)
	shot_controller.shot_taken.connect(_on_shot_taken)
	hole_complete_overlay.continue_pressed.connect(_on_continue_pressed)
	hole_complete_overlay.visible = false
	camera.target = ball

	# Pause menu
	pause_menu.resume_pressed.connect(_on_resume)
	pause_menu.restart_hole_pressed.connect(_on_restart_hole)
	pause_menu.restart_course_pressed.connect(_on_restart_course)
	pause_menu.quit_pressed.connect(_on_quit)

	hole_manager.setup(hole_scenes)
	_load_next_hole()


func _process(_delta: float) -> void:
	if shot_controller.is_active and shot_controller.is_charging:
		power_meter.show_meter()
		power_meter.set_power(shot_controller.get_power_ratio())
	else:
		power_meter.hide_meter()

	# Recover ball that fell off-screen
	if not _hazard_resetting and current_hole and ball.state != ball.State.AT_REST:
		if ball.global_position.y > current_hole.camera_bottom + 50:
			_on_hazard_hit()


func _load_next_hole() -> void:
	if current_hole:
		current_hole.queue_free()
		current_hole = null

	var scene_path: String = hole_manager.next_hole()
	var scene := load(scene_path) as PackedScene
	current_hole = scene.instantiate()
	hole_container.add_child(current_hole)

	hole_manager.record_par(current_hole.par)

	# Connect signals
	var target: Area2D = current_hole.get_hole_target()
	target.hole_reached.connect(_on_hole_reached)
	for child in current_hole.get_children():
		if child is Area2D and child.has_signal("ball_entered_hazard"):
			child.ball_entered_hazard.connect(_on_hazard_hit)

	# Place ball
	var spawn_pos: Vector2 = current_hole.get_spawn_position()
	ball.reset_to_position(spawn_pos)

	# Camera
	camera.limit_left = current_hole.camera_left
	camera.limit_top = current_hole.camera_top
	camera.limit_right = current_hole.camera_right
	camera.limit_bottom = current_hole.camera_bottom

	# HUD
	hud.update_hole(hole_manager.get_hole_number(), current_hole.par)
	hud.update_strokes(0, current_hole.par)

	# Start
	shot_controller.activate(ball.global_position)


func _on_shot_taken(direction: Vector2, power: float) -> void:
	hole_manager.add_stroke()
	hud.update_strokes(hole_manager.get_current_strokes(), current_hole.par)
	ball.hit(direction, power)


func _on_ball_shot() -> void:
	shot_controller.deactivate()


func _on_ball_at_rest() -> void:
	if hole_complete_overlay.visible:
		return
	if hole_manager.get_current_strokes() >= MAX_STROKES_PER_HOLE:
		_on_hole_reached()
		return
	shot_controller.activate(ball.global_position)


func _on_hazard_hit() -> void:
	if _hazard_resetting:
		return
	_hazard_resetting = true
	shot_controller.deactivate()
	hole_manager.add_stroke()
	hud.update_strokes(hole_manager.get_current_strokes(), current_hole.par)
	# Let the ball visually sink/fall for a moment before resetting
	await get_tree().create_timer(0.5).timeout
	ball.reset_to_last()
	shot_controller.activate(ball.global_position)
	_hazard_resetting = false


func _on_hole_reached() -> void:
	shot_controller.deactivate()
	ball.freeze = true

	var strokes: int = hole_manager.get_current_strokes()
	var par: int = current_hole.par
	var score_name: String = hole_manager.get_score_name(strokes, par)
	hole_complete_overlay.show_result(
		hole_manager.get_hole_number(), strokes, par, score_name
	)


func _on_continue_pressed() -> void:
	if hole_manager.has_next_hole():
		_load_next_hole()
	else:
		_show_scorecard()


func _show_scorecard() -> void:
	GameData.store_scores(hole_manager.strokes_per_hole, hole_manager.pars)
	get_tree().change_scene_to_file("res://scenes/scorecard.tscn")


func _on_resume() -> void:
	pause_menu.visible = false
	get_tree().paused = false


func _on_restart_hole() -> void:
	pause_menu.visible = false
	get_tree().paused = false
	# Reset current hole strokes and reload ball at spawn
	hole_manager.strokes_per_hole[hole_manager.current_index] = 0
	var spawn_pos: Vector2 = current_hole.get_spawn_position()
	ball.reset_to_position(spawn_pos)
	shot_controller.deactivate()
	hud.update_strokes(0, current_hole.par)
	shot_controller.activate(ball.global_position)


func _on_restart_course() -> void:
	pause_menu.visible = false
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_quit() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
