extends Control

## Pause menu shown on Escape. Must have process_mode = ALWAYS
## so it works while the tree is paused.

signal resume_pressed
signal restart_hole_pressed
signal restart_course_pressed
signal quit_pressed


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	$ResumeButton.pressed.connect(func(): resume_pressed.emit())
	$RestartHoleButton.pressed.connect(func(): restart_hole_pressed.emit())
	$RestartCourseButton.pressed.connect(func(): restart_course_pressed.emit())
	$QuitButton.pressed.connect(func(): quit_pressed.emit())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if visible:
			_resume()
		else:
			_pause()
		get_viewport().set_input_as_handled()


func _pause() -> void:
	visible = true
	get_tree().paused = true


func _resume() -> void:
	visible = false
	get_tree().paused = false
