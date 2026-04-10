extends Control

## Pause menu shown on Escape. Builds its own UI with a VBoxContainer
## so buttons are properly spaced regardless of theme size.

signal resume_pressed
signal restart_hole_pressed
signal restart_course_pressed
signal quit_pressed


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()


func _build_ui() -> void:
	# Clear any editor-placed children (we build everything in code)
	for child in get_children():
		child.queue_free()

	# Dark overlay background
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.7)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# Centered VBoxContainer for buttons
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	vbox.set_anchors_preset(Control.PRESET_CENTER)
	vbox.offset_left = -40
	vbox.offset_right = 40
	vbox.offset_top = -50
	vbox.offset_bottom = 50
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(vbox)

	# Title
	var title := Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	# Spacer
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 4)
	vbox.add_child(spacer)

	# Buttons
	var resume_btn := Button.new()
	resume_btn.text = "Resume"
	resume_btn.pressed.connect(func(): resume_pressed.emit())
	vbox.add_child(resume_btn)

	var restart_hole_btn := Button.new()
	restart_hole_btn.text = "Restart Hole"
	restart_hole_btn.pressed.connect(func(): restart_hole_pressed.emit())
	vbox.add_child(restart_hole_btn)

	var restart_course_btn := Button.new()
	restart_course_btn.text = "Restart Course"
	restart_course_btn.pressed.connect(func(): restart_course_pressed.emit())
	vbox.add_child(restart_course_btn)

	var quit_btn := Button.new()
	quit_btn.text = "Quit"
	quit_btn.pressed.connect(func(): quit_pressed.emit())
	vbox.add_child(quit_btn)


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
