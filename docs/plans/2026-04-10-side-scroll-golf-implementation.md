# Side Scroll Golf Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Build an MVP 2D side-scrolling golf game with 5 holes, physics-driven ball, aim+power shot mechanic, and full game loop (menu → play → scorecard).

**Architecture:** Godot 4.6 with GL Compatibility renderer. RigidBody2D ball with state machine (airborne/rolling/at_rest). Discrete holes as separate scenes loaded by a HoleManager. Polygon-based terrain (no external art assets — all visuals via `_draw()` and Polygon2D for prototyping). Camera smoothly follows ball. CanvasLayer HUD for strokes/par/power meter.

**Tech Stack:** Godot 4.6, GDScript, GL Compatibility renderer, 320×180 base resolution scaled with `canvas_items` stretch mode.

**Godot-specific notes for the implementer:**
- "Run tests" = press F5 (run project) or F6 (run current scene) in the Godot editor
- `.tscn` files are text-based scene files — write them exactly as shown
- `.gd` files are GDScript — Python-like syntax with static typing support
- Properties in `.tscn` use Godot's internal names, not editor display names
- `RigidBody2D.contact_monitor` MUST be `true` and `max_contacts_reported` > 0 for `get_contact_count()` to work
- `Camera2D` must exist in the scene tree — the first one added becomes active by default
- `CanvasLayer` children render in screen space, not world space — use this for HUD

---

### Task 1: Project Setup & Folder Structure

**Files:**
- Modify: `project.godot`
- Create: `.gitignore`
- Create: `scripts/`, `scenes/`, `scenes/holes/`, `assets/sprites/`, `assets/tilesets/`, `assets/audio/`, `scripts/ui/` (empty directories)

**Step 1: Create .gitignore**

Create `c:/Projects/side-scroll-golf/.gitignore`:

```
# Godot 4 cache
.godot/
```

**Step 2: Update project.godot**

Replace the entire contents of `c:/Projects/side-scroll-golf/project.godot` with:

```ini
; Engine configuration file.
; It's best edited using the editor UI and not directly,
; since the parameters that go here are not all obvious.
;
; Format:
;   [section] ; section goes between []
;   param=value ; assign values to parameters

config_version=5

[application]

config/name="Side Scroll Golf"
run/main_scene="res://scenes/game.tscn"
config/features=PackedStringArray("4.6", "GL Compatibility")
config/icon="res://icon.svg"

[display]

window/size/viewport_width=320
window/size/viewport_height=180
window/size/window_width_override=1280
window/size/window_height_override=720
window/stretch/mode="canvas_items"

[rendering]

renderer/rendering_method="gl_compatibility"
renderer/rendering_method.mobile="gl_compatibility"
```

**Step 3: Create folder structure**

Run these commands to create all needed directories:

```bash
cd c:/Projects/side-scroll-golf
mkdir -p scripts/ui scenes/holes assets/sprites assets/tilesets assets/audio
```

**Step 4: Commit**

```bash
git add .gitignore project.godot
git commit -m "Configure project: 320x180 viewport, GL Compatibility renderer"
```

---

### Task 2: Ball — RigidBody2D with Physics States

**Files:**
- Create: `scripts/ball.gd`
- Create: `scenes/ball.tscn`

**Step 1: Write ball.gd**

Create `c:/Projects/side-scroll-golf/scripts/ball.gd`:

```gdscript
extends RigidBody2D

## The golf ball. Uses a state machine to track airborne/rolling/at-rest.
## Draws itself as a small white circle (no sprite asset needed).

enum State { AIRBORNE, ROLLING, AT_REST }

const REST_VELOCITY_THRESHOLD: float = 5.0
const REST_TIME_REQUIRED: float = 0.5
const ROLLING_DAMPING: float = 3.0
const AIRBORNE_DAMPING: float = 0.0
const AT_REST_DAMPING: float = 10.0
const BALL_RADIUS: float = 3.0
const BALL_COLOR: Color = Color.WHITE

var state: State = State.AT_REST
var last_rest_position: Vector2
var _rest_timer: float = 0.0

signal ball_at_rest
signal ball_shot


func _ready() -> void:
	last_rest_position = global_position
	linear_damp = AT_REST_DAMPING


func _physics_process(delta: float) -> void:
	var speed := linear_velocity.length()

	match state:
		State.AIRBORNE:
			if get_contact_count() > 0 and speed < 150.0:
				_enter_state(State.ROLLING)
		State.ROLLING:
			if get_contact_count() == 0 and speed > 20.0:
				_enter_state(State.AIRBORNE)
			elif speed < REST_VELOCITY_THRESHOLD:
				_rest_timer += delta
				if _rest_timer >= REST_TIME_REQUIRED:
					_enter_state(State.AT_REST)
			else:
				_rest_timer = 0.0
		State.AT_REST:
			# Freeze in place until next shot
			pass


func _draw() -> void:
	draw_circle(Vector2.ZERO, BALL_RADIUS, BALL_COLOR)


func hit(direction: Vector2, power: float) -> void:
	if state != State.AT_REST:
		return
	_enter_state(State.AIRBORNE)
	apply_impulse(direction * power)
	ball_shot.emit()


func reset_to_position(pos: Vector2) -> void:
	linear_velocity = Vector2.ZERO
	angular_velocity = 0.0
	global_position = pos
	_enter_state(State.AT_REST)


func reset_to_last() -> void:
	reset_to_position(last_rest_position)


func _enter_state(new_state: State) -> void:
	state = new_state
	match new_state:
		State.AIRBORNE:
			linear_damp = AIRBORNE_DAMPING
			freeze = false
		State.ROLLING:
			linear_damp = ROLLING_DAMPING
			_rest_timer = 0.0
		State.AT_REST:
			linear_velocity = Vector2.ZERO
			angular_velocity = 0.0
			linear_damp = AT_REST_DAMPING
			last_rest_position = global_position
			freeze = true
			ball_at_rest.emit()
```

**Step 2: Write ball.tscn**

Create `c:/Projects/side-scroll-golf/scenes/ball.tscn`:

```
[gd_scene load_steps=4 format=3]

[ext_resource type="Script" path="res://scripts/ball.gd" id="ball_script"]

[sub_resource type="CircleShape2D" id="ball_shape"]
radius = 3.0

[sub_resource type="PhysicsMaterial" id="ball_physics"]
bounce = 0.5
friction = 0.5

[node name="Ball" type="RigidBody2D"]
physics_material_override = SubResource("ball_physics")
gravity_scale = 1.0
continuous_cd = 1
contact_monitor = true
max_contacts_reported = 4
freeze = true
script = ExtResource("ball_script")

[node name="CollisionShape2D" type="CollisionShape2D" parent="."]
shape = SubResource("ball_shape")
```

**Step 3: Commit**

```bash
git add scripts/ball.gd scenes/ball.tscn
git commit -m "Add ball with RigidBody2D physics and state machine"
```

---

### Task 3: Hole Base Script + First Hole Scene

**Files:**
- Create: `scripts/hole.gd`
- Create: `scripts/hole_target.gd`
- Create: `scenes/holes/hole_01.tscn`

**Step 1: Write hole.gd (base script for all holes)**

Create `c:/Projects/side-scroll-golf/scripts/hole.gd`:

```gdscript
extends Node2D

## Base script for hole scenes. Every hole .tscn has this on the root node.
## Set par in the editor or in the .tscn file via the @export.

@export var par: int = 3

## The camera bounds for this hole (left, top, right, bottom).
## Camera will be clamped within these limits.
@export var camera_left: int = 0
@export var camera_top: int = 0
@export var camera_right: int = 320
@export var camera_bottom: int = 180


func get_spawn_position() -> Vector2:
	var spawn: Marker2D = $SpawnPoint
	return spawn.global_position


func get_hole_target() -> Area2D:
	return $HoleTarget
```

**Step 2: Write hole_target.gd**

Create `c:/Projects/side-scroll-golf/scripts/hole_target.gd`:

```gdscript
extends Area2D

## The cup/flag. Emits hole_reached when the ball enters.
## Draws itself as a dark circle with a simple flag.

const CUP_RADIUS: float = 5.0
const CUP_COLOR: Color = Color(0.15, 0.15, 0.15)
const FLAG_COLOR: Color = Color(1.0, 0.2, 0.2)
const POLE_COLOR: Color = Color.WHITE

signal hole_reached


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _draw() -> void:
	# Cup (dark circle)
	draw_circle(Vector2.ZERO, CUP_RADIUS, CUP_COLOR)
	# Flag pole
	draw_line(Vector2(0, 0), Vector2(0, -20), POLE_COLOR, 1.0)
	# Flag triangle
	draw_polygon(
		PackedVector2Array([Vector2(0, -20), Vector2(10, -16), Vector2(0, -12)]),
		PackedColorArray([FLAG_COLOR])
	)


func _on_body_entered(_body: Node2D) -> void:
	hole_reached.emit()
```

**Step 3: Write hole_01.tscn — simple flat hole**

Create `c:/Projects/side-scroll-golf/scenes/holes/hole_01.tscn`:

```
[gd_scene load_steps=4 format=3]

[ext_resource type="Script" path="res://scripts/hole.gd" id="hole_script"]
[ext_resource type="Script" path="res://scripts/hole_target.gd" id="target_script"]

[sub_resource type="CircleShape2D" id="target_shape"]
radius = 5.0

[node name="Hole01" type="Node2D"]
script = ExtResource("hole_script")
par = 2
camera_left = 0
camera_top = 0
camera_right = 320
camera_bottom = 180

[node name="SpawnPoint" type="Marker2D" parent="."]
position = Vector2(30, 155)

[node name="Ground" type="StaticBody2D" parent="."]

[node name="GroundCollision" type="CollisionPolygon2D" parent="Ground"]
polygon = PackedVector2Array(0, 160, 320, 160, 320, 180, 0, 180)

[node name="GroundVisual" type="Polygon2D" parent="Ground"]
color = Color(0.2, 0.55, 0.2, 1)
polygon = PackedVector2Array(0, 160, 320, 160, 320, 180, 0, 180)

[node name="Sky" type="Polygon2D" parent="."]
color = Color(0.4, 0.7, 1.0, 1)
polygon = PackedVector2Array(0, 0, 320, 0, 320, 160, 0, 160)

[node name="HoleTarget" type="Area2D" parent="."]
position = Vector2(280, 157)
script = ExtResource("target_script")

[node name="TargetCollision" type="CollisionShape2D" parent="HoleTarget"]
shape = SubResource("target_shape")
```

**Step 4: Commit**

```bash
git add scripts/hole.gd scripts/hole_target.gd scenes/holes/hole_01.tscn
git commit -m "Add hole base scripts and first hole (flat ground, par 2)"
```

---

### Task 4: Shot Controller — Aim Line + Power Meter

**Files:**
- Create: `scripts/shot_controller.gd`

**Step 1: Write shot_controller.gd**

Create `c:/Projects/side-scroll-golf/scripts/shot_controller.gd`:

```gdscript
extends Node2D

## Handles aiming and power input. Draws a dotted aim line from the ball.
## Uses ui_left/ui_right for angle, ui_accept (Space/Enter) to start power
## meter and confirm shot.

const MAX_POWER: float = 300.0
const AIM_ROTATE_SPEED: float = 2.0
const POWER_OSCILLATE_SPEED: float = 1.5
const AIM_LINE_LENGTH: float = 40.0
const AIM_LINE_SEGMENT: float = 3.0
const AIM_LINE_GAP: float = 2.0
const AIM_LINE_COLOR: Color = Color(1, 1, 1, 0.7)
const AIM_LINE_WIDTH: float = 1.0

var aim_angle: float = -PI / 4.0  # Default: 45 degrees up-right
var current_power: float = 0.0
var is_active: bool = false
var is_charging: bool = false
var _power_direction: float = 1.0

signal shot_taken(direction: Vector2, power: float)


func _process(delta: float) -> void:
	if not is_active:
		return

	if not is_charging:
		# Aiming phase
		if Input.is_action_pressed("ui_right"):
			aim_angle += AIM_ROTATE_SPEED * delta
		if Input.is_action_pressed("ui_left"):
			aim_angle -= AIM_ROTATE_SPEED * delta
		aim_angle = clampf(aim_angle, -PI, 0.0)

		if Input.is_action_just_pressed("ui_accept"):
			is_charging = true
			current_power = 0.0
			_power_direction = 1.0
	else:
		# Power meter phase — oscillates up and down
		current_power += _power_direction * MAX_POWER * POWER_OSCILLATE_SPEED * delta
		if current_power >= MAX_POWER:
			current_power = MAX_POWER
			_power_direction = -1.0
		elif current_power <= 0.0:
			current_power = 0.0
			_power_direction = 1.0

		if Input.is_action_just_pressed("ui_accept"):
			_take_shot()

	queue_redraw()


func _draw() -> void:
	if not is_active:
		return

	# Draw dotted aim line
	var direction := Vector2(cos(aim_angle), sin(aim_angle))
	var pos := 0.0
	while pos < AIM_LINE_LENGTH:
		var start := direction * pos
		var end := direction * minf(pos + AIM_LINE_SEGMENT, AIM_LINE_LENGTH)
		draw_line(start, end, AIM_LINE_COLOR, AIM_LINE_WIDTH)
		pos += AIM_LINE_SEGMENT + AIM_LINE_GAP

	# Draw power indicator (small filled arc near base of line)
	if is_charging:
		var power_ratio := current_power / MAX_POWER
		var indicator_color := Color(1.0, 1.0 - power_ratio, 0.0)  # Yellow → Red
		var indicator_length := power_ratio * 15.0
		draw_line(
			direction * (AIM_LINE_LENGTH + 2),
			direction * (AIM_LINE_LENGTH + 2 + indicator_length),
			indicator_color,
			2.0
		)


func activate(ball_position: Vector2) -> void:
	global_position = ball_position
	is_active = true
	is_charging = false
	current_power = 0.0
	queue_redraw()


func deactivate() -> void:
	is_active = false
	is_charging = false
	queue_redraw()


func get_power_ratio() -> float:
	if not is_charging:
		return 0.0
	return current_power / MAX_POWER


func _take_shot() -> void:
	var direction := Vector2(cos(aim_angle), sin(aim_angle))
	is_active = false
	is_charging = false
	shot_taken.emit(direction, current_power)
	queue_redraw()
```

**Step 2: Commit**

```bash
git add scripts/shot_controller.gd
git commit -m "Add shot controller with aim line and oscillating power meter"
```

---

### Task 5: Game Scene — First Playable

This is the critical task: compose ball, hole, and shot controller into a playable game scene.

**Files:**
- Create: `scripts/game.gd`
- Create: `scenes/game.tscn`

**Step 1: Write game.gd**

Create `c:/Projects/side-scroll-golf/scripts/game.gd`:

```gdscript
extends Node2D

## Main game scene. Manages the game loop:
## load hole → place ball → aim → shoot → repeat → hole complete.

@onready var ball: RigidBody2D = $Ball
@onready var shot_controller: Node2D = $ShotController
@onready var hole_container: Node2D = $HoleContainer
@onready var camera: Camera2D = $Camera2D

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


func _on_shot_taken(direction: Vector2, power: float) -> void:
	stroke_count += 1
	ball.hit(direction, power)


func _on_ball_shot() -> void:
	shot_controller.deactivate()


func _on_ball_at_rest() -> void:
	# Re-enable aiming at the ball's new position
	shot_controller.activate(ball.global_position)


func _on_hole_reached() -> void:
	shot_controller.deactivate()
	ball.freeze = true
	# For now, just print. Hole complete overlay comes in Task 9.
	print("Hole complete! Strokes: %d, Par: %d" % [stroke_count, current_hole.par])
```

**Step 2: Write game.tscn**

Create `c:/Projects/side-scroll-golf/scenes/game.tscn`:

```
[gd_scene load_steps=3 format=3]

[ext_resource type="Script" path="res://scripts/game.gd" id="game_script"]
[ext_resource type="PackedScene" path="res://scenes/ball.tscn" id="ball_scene"]
[ext_resource type="Script" path="res://scripts/shot_controller.gd" id="shot_script"]

[node name="Game" type="Node2D"]
script = ExtResource("game_script")

[node name="HoleContainer" type="Node2D" parent="."]

[node name="Ball" parent="." instance=ExtResource("ball_scene")]

[node name="ShotController" type="Node2D" parent="."]
script = ExtResource("shot_script")

[node name="Camera2D" type="Camera2D" parent="."]
position_smoothing_enabled = true
position_smoothing_speed = 8.0
```

**Step 3: Verify — run the project**

Open the project in Godot 4.6 and press F5 (or run from command line).

Expected behavior:
- Blue sky and green ground visible
- White ball sitting on the ground at the left side
- Dotted aim line visible from the ball
- Left/Right arrows rotate the aim line
- Press Space to start power meter (line extends with color indicator)
- Press Space again to shoot — ball launches in aimed direction with set power
- Ball bounces on ground, rolls, and comes to rest
- Aim line reappears at ball's new resting position
- When ball reaches the flag area at the right side, "Hole complete!" prints in console

**Step 4: Commit**

```bash
git add scripts/game.gd scenes/game.tscn
git commit -m "Add game scene: first playable hole with aim-shoot-rest loop"
```

---

### Task 6: Camera Controller

**Files:**
- Create: `scripts/camera_controller.gd`
- Modify: `scenes/game.tscn` (add script reference)

**Step 1: Write camera_controller.gd**

Create `c:/Projects/side-scroll-golf/scripts/camera_controller.gd`:

```gdscript
extends Camera2D

## Smoothly follows the ball. Limits are set by game.gd when a hole loads.
## Uses Godot's built-in position_smoothing for the follow lag.

var target: Node2D = null


func _process(_delta: float) -> void:
	if target:
		global_position = target.global_position
```

**Step 2: Update game.tscn — add camera script**

In `scenes/game.tscn`, update the Camera2D node to use the script. Replace the Camera2D node section:

Find in `scenes/game.tscn`:
```
[node name="Camera2D" type="Camera2D" parent="."]
position_smoothing_enabled = true
position_smoothing_speed = 8.0
```

Add the script ext_resource. The updated `scenes/game.tscn` should be:

```
[gd_scene load_steps=4 format=3]

[ext_resource type="Script" path="res://scripts/game.gd" id="game_script"]
[ext_resource type="PackedScene" path="res://scenes/ball.tscn" id="ball_scene"]
[ext_resource type="Script" path="res://scripts/shot_controller.gd" id="shot_script"]
[ext_resource type="Script" path="res://scripts/camera_controller.gd" id="camera_script"]

[node name="Game" type="Node2D"]
script = ExtResource("game_script")

[node name="HoleContainer" type="Node2D" parent="."]

[node name="Ball" parent="." instance=ExtResource("ball_scene")]

[node name="ShotController" type="Node2D" parent="."]
script = ExtResource("shot_script")

[node name="Camera2D" type="Camera2D" parent="."]
position_smoothing_enabled = true
position_smoothing_speed = 8.0
script = ExtResource("camera_script")
```

**Note:** The `load_steps` at the top must be updated to match the total count of ext_resources + sub_resources + 1. With 4 ext_resources and 0 sub_resources, `load_steps=5`.

Actually — Godot auto-corrects `load_steps` on save, and it's optional. To be safe, simply **omit load_steps** or set it to a high enough number. Godot will not error on a higher-than-needed value.

**Step 3: Update game.gd — wire camera target**

Add this line to the `_ready()` function in `scripts/game.gd`, after the signal connections:

```gdscript
	# Set camera to follow ball
	camera.target = ball
```

**Step 4: Verify**

Run the project (F5). After shooting, the camera should smoothly follow the ball across the level. The camera should not show outside the hole bounds (limits are set to 0,0 → 320,180 for hole 1).

**Step 5: Commit**

```bash
git add scripts/camera_controller.gd scenes/game.tscn scripts/game.gd
git commit -m "Add camera controller: smooth follow with hole-bound limits"
```

---

### Task 7: HUD — Strokes, Par, Power Meter Bar

**Files:**
- Create: `scripts/ui/hud.gd`
- Create: `scripts/ui/power_meter.gd`
- Modify: `scenes/game.tscn` (add HUD CanvasLayer)
- Modify: `scripts/game.gd` (update HUD on events)

**Step 1: Write hud.gd**

Create `c:/Projects/side-scroll-golf/scripts/ui/hud.gd`:

```gdscript
extends Control

## Displays hole number, stroke count, and par.

@onready var hole_label: Label = $HoleLabel
@onready var stroke_label: Label = $StrokeLabel


func update_hole(hole_number: int, par: int) -> void:
	hole_label.text = "Hole %d" % hole_number


func update_strokes(strokes: int, par: int) -> void:
	stroke_label.text = "Strokes: %d  |  Par: %d" % [strokes, par]
```

**Step 2: Write power_meter.gd**

Create `c:/Projects/side-scroll-golf/scripts/ui/power_meter.gd`:

```gdscript
extends Control

## Vertical power meter bar. Shows fill level during charging.

const BAR_WIDTH: float = 8.0
const BAR_HEIGHT: float = 50.0
const BG_COLOR: Color = Color(0.2, 0.2, 0.2, 0.8)
const BORDER_COLOR: Color = Color(0.6, 0.6, 0.6, 0.8)

var power_ratio: float = 0.0
var visible_meter: bool = false


func _draw() -> void:
	if not visible_meter:
		return

	# Background
	var bg_rect := Rect2(0, 0, BAR_WIDTH, BAR_HEIGHT)
	draw_rect(bg_rect, BG_COLOR)
	draw_rect(bg_rect, BORDER_COLOR, false, 1.0)

	# Fill (bottom-up)
	var fill_height: float = power_ratio * BAR_HEIGHT
	var fill_color := Color(1.0, 1.0 - power_ratio, 0.0)  # Yellow → Red
	var fill_rect := Rect2(0, BAR_HEIGHT - fill_height, BAR_WIDTH, fill_height)
	draw_rect(fill_rect, fill_color)


func set_power(ratio: float) -> void:
	power_ratio = ratio
	queue_redraw()


func show_meter() -> void:
	visible_meter = true
	queue_redraw()


func hide_meter() -> void:
	visible_meter = false
	queue_redraw()
```

**Step 3: Update game.tscn — add HUD nodes**

Add these nodes to the bottom of `scenes/game.tscn`:

```
[ext_resource type="Script" path="res://scripts/ui/hud.gd" id="hud_script"]
[ext_resource type="Script" path="res://scripts/ui/power_meter.gd" id="power_script"]
```

And add the HUD node tree:

```
[node name="HUD" type="CanvasLayer" parent="."]

[node name="HUDControl" type="Control" parent="HUD"]
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
script = ExtResource("hud_script")

[node name="HoleLabel" type="Label" parent="HUD/HUDControl"]
offset_left = 4.0
offset_top = 2.0
offset_right = 100.0
offset_bottom = 14.0
text = "Hole 1"

[node name="StrokeLabel" type="Label" parent="HUD/HUDControl"]
offset_left = 180.0
offset_top = 2.0
offset_right = 316.0
offset_bottom = 14.0
horizontal_alignment = 2
text = "Strokes: 0  |  Par: 3"

[node name="PowerMeter" type="Control" parent="HUD"]
offset_left = 4.0
offset_top = 120.0
offset_right = 12.0
offset_bottom = 170.0
script = ExtResource("power_script")
```

**Important:** The full `game.tscn` now has many ext_resources. Update the `load_steps` count at the top to match (count all `[ext_resource]` and `[sub_resource]` lines, add 1). Or simply omit `load_steps` — Godot handles it.

**Step 4: Update game.gd — wire HUD updates**

Add `@onready` references at the top of `scripts/game.gd`:

```gdscript
@onready var hud: Control = $HUD/HUDControl
@onready var power_meter: Control = $HUD/PowerMeter
```

Update `_load_hole()` to update the HUD:

```gdscript
	# After placing ball and setting camera, add:
	hud.update_hole(current_hole_index + 1, current_hole.par)
	hud.update_strokes(stroke_count, current_hole.par)
```

Update `_on_shot_taken()`:

```gdscript
func _on_shot_taken(direction: Vector2, power: float) -> void:
	stroke_count += 1
	hud.update_strokes(stroke_count, current_hole.par)
	ball.hit(direction, power)
```

Add a `_process()` to update the power meter visual:

```gdscript
func _process(_delta: float) -> void:
	if shot_controller.is_active and shot_controller.is_charging:
		power_meter.show_meter()
		power_meter.set_power(shot_controller.get_power_ratio())
	else:
		power_meter.hide_meter()
```

**Step 5: Verify**

Run the project (F5). Expected:
- "Hole 1" label in top-left
- "Strokes: 0 | Par: 2" in top-right
- Power meter bar appears on left side when charging (Space held)
- Stroke count increases after each shot

**Step 6: Commit**

```bash
git add scripts/ui/hud.gd scripts/ui/power_meter.gd scenes/game.tscn scripts/game.gd
git commit -m "Add HUD: stroke counter, hole label, and power meter bar"
```

---

### Task 8: Hazards & Special Surfaces

**Files:**
- Create: `scripts/hazard.gd`
- Modify: `scripts/game.gd` (handle hazard signal)
- Create: `assets/physics/` directory
- Modify: `scenes/holes/hole_01.tscn` (add a water hazard for testing)

**Step 1: Write hazard.gd**

Create `c:/Projects/side-scroll-golf/scripts/hazard.gd`:

```gdscript
extends Area2D

## Generic hazard (water, lava, out-of-bounds).
## Draws itself with the configured color.

enum HazardType { WATER, LAVA, OUT_OF_BOUNDS }

@export var hazard_type: HazardType = HazardType.WATER

const COLORS: Dictionary = {
	HazardType.WATER: Color(0.2, 0.4, 0.8, 0.8),
	HazardType.LAVA: Color(0.9, 0.3, 0.1, 0.8),
	HazardType.OUT_OF_BOUNDS: Color(0.0, 0.0, 0.0, 0.0),  # Invisible
}

signal ball_entered_hazard


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(_body: Node2D) -> void:
	ball_entered_hazard.emit()
```

**Step 2: Update game.gd — handle hazards**

Add a method to `scripts/game.gd`:

```gdscript
func _on_hazard_hit() -> void:
	stroke_count += 1
	hud.update_strokes(stroke_count, current_hole.par)
	ball.reset_to_last()
	shot_controller.activate(ball.global_position)
```

Update `_load_hole()` to connect hazard signals. Add this after connecting the hole target:

```gdscript
	# Connect all hazards in the hole
	for child in current_hole.get_children():
		if child is Area2D and child.has_signal("ball_entered_hazard"):
			child.ball_entered_hazard.connect(_on_hazard_hit)
```

**Step 3: Add a water hazard to hole_01.tscn for testing**

Add these nodes to `scenes/holes/hole_01.tscn`:

```
[ext_resource type="Script" path="res://scripts/hazard.gd" id="hazard_script"]

[sub_resource type="RectangleShape2D" id="water_shape"]
size = Vector2(40, 10)

[node name="WaterHazard" type="Area2D" parent="."]
position = Vector2(160, 165)
script = ExtResource("hazard_script")
hazard_type = 0

[node name="WaterCollision" type="CollisionShape2D" parent="WaterHazard"]
shape = SubResource("water_shape")

[node name="WaterVisual" type="Polygon2D" parent="WaterHazard"]
color = Color(0.2, 0.4, 0.8, 0.8)
polygon = PackedVector2Array(-20, -5, 20, -5, 20, 5, -20, 5)
```

**Step 4: Create PhysicsMaterial .tres resource files for special surfaces**

Create `c:/Projects/side-scroll-golf/assets/physics/` directory.

Create `c:/Projects/side-scroll-golf/assets/physics/bouncy.tres`:

```
[gd_resource type="PhysicsMaterial" format=3]

[resource]
friction = 0.3
bounce = 1.2
absorbent = true
```

Create `c:/Projects/side-scroll-golf/assets/physics/sand.tres`:

```
[gd_resource type="PhysicsMaterial" format=3]

[resource]
friction = 2.0
rough = true
bounce = 0.1
absorbent = true
```

Create `c:/Projects/side-scroll-golf/assets/physics/ice.tres`:

```
[gd_resource type="PhysicsMaterial" format=3]

[resource]
friction = 0.05
rough = true
bounce = 0.3
```

Create `c:/Projects/side-scroll-golf/assets/physics/sticky.tres`:

```
[gd_resource type="PhysicsMaterial" format=3]

[resource]
friction = 3.0
rough = true
bounce = 0.0
absorbent = true
```

**Step 5: Verify**

Run the project. Hit the ball into the water area at the center of the hole. Expected:
- Ball enters water area → resets to last resting position
- Stroke count increases by 1 (penalty)
- Aim line reappears

**Step 6: Commit**

```bash
git add scripts/hazard.gd scripts/game.gd scenes/holes/hole_01.tscn assets/physics/
git commit -m "Add hazards (water/lava/OOB) and special surface physics materials"
```

---

### Task 9: Hole Manager & Multi-Hole Flow

**Files:**
- Create: `scripts/hole_manager.gd`
- Create: `scripts/ui/hole_complete_overlay.gd`
- Modify: `scripts/game.gd` (refactor to use HoleManager, add hole complete flow)
- Create: `scenes/holes/hole_02.tscn` (minimal second hole for testing flow)

**Step 1: Write hole_manager.gd**

Create `c:/Projects/side-scroll-golf/scripts/hole_manager.gd`:

```gdscript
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
```

**Step 2: Write hole_complete_overlay.gd**

Create `c:/Projects/side-scroll-golf/scripts/ui/hole_complete_overlay.gd`:

```gdscript
extends Control

## Overlay shown between holes. Shows score, then advances.

@onready var hole_label: Label = $HoleLabel
@onready var score_label: Label = $ScoreLabel
@onready var name_label: Label = $NameLabel
@onready var continue_label: Label = $ContinueLabel

signal continue_pressed

var _auto_advance_timer: float = 0.0
const AUTO_ADVANCE_TIME: float = 3.0


func show_result(hole_number: int, strokes: int, par: int, score_name: String) -> void:
	hole_label.text = "Hole %d" % hole_number
	score_label.text = "%d strokes  (Par %d)" % [strokes, par]
	name_label.text = score_name
	continue_label.text = "Press Space to continue..."
	visible = true
	_auto_advance_timer = 0.0


func _process(delta: float) -> void:
	if not visible:
		return
	_auto_advance_timer += delta
	if Input.is_action_just_pressed("ui_accept") or _auto_advance_timer >= AUTO_ADVANCE_TIME:
		visible = false
		continue_pressed.emit()
```

**Step 3: Refactor game.gd to use HoleManager**

Replace the entire contents of `scripts/game.gd`:

```gdscript
extends Node2D

## Main game scene. Manages the full game loop using HoleManager.

@onready var ball: RigidBody2D = $Ball
@onready var shot_controller: Node2D = $ShotController
@onready var hole_container: Node2D = $HoleContainer
@onready var camera: Camera2D = $Camera2D
@onready var hud: Control = $HUD/HUDControl
@onready var power_meter: Control = $HUD/PowerMeter
@onready var hole_complete_overlay: Control = $HUD/HoleCompleteOverlay

var current_hole: Node2D = null
var hole_manager := HoleManager.new()

var hole_scenes: Array[String] = [
	"res://scenes/holes/hole_01.tscn",
	"res://scenes/holes/hole_02.tscn",
]


func _ready() -> void:
	ball.ball_at_rest.connect(_on_ball_at_rest)
	ball.ball_shot.connect(_on_ball_shot)
	shot_controller.shot_taken.connect(_on_shot_taken)
	hole_complete_overlay.continue_pressed.connect(_on_continue_pressed)
	hole_complete_overlay.visible = false
	camera.target = ball

	hole_manager.setup(hole_scenes)
	_load_next_hole()


func _process(_delta: float) -> void:
	if shot_controller.is_active and shot_controller.is_charging:
		power_meter.show_meter()
		power_meter.set_power(shot_controller.get_power_ratio())
	else:
		power_meter.hide_meter()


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
	shot_controller.activate(ball.global_position)


func _on_hazard_hit() -> void:
	hole_manager.add_stroke()
	hud.update_strokes(hole_manager.get_current_strokes(), current_hole.par)
	ball.reset_to_last()
	shot_controller.activate(ball.global_position)


func _on_hole_reached() -> void:
	shot_controller.deactivate()
	ball.freeze = true

	var strokes := hole_manager.get_current_strokes()
	var par := current_hole.par
	var score_name := hole_manager.get_score_name(strokes, par)
	hole_complete_overlay.show_result(
		hole_manager.get_hole_number(), strokes, par, score_name
	)


func _on_continue_pressed() -> void:
	if hole_manager.has_next_hole():
		_load_next_hole()
	else:
		# Show scorecard — implemented in Task 10
		_show_scorecard()


func _show_scorecard() -> void:
	# Placeholder — prints to console for now
	print("=== SCORECARD ===")
	for i in hole_manager.strokes_per_hole.size():
		print("Hole %d: %d strokes (par %d)" % [i + 1, hole_manager.strokes_per_hole[i], hole_manager.pars[i]])
	print("Total: %d strokes (par %d)" % [hole_manager.get_total_strokes(), hole_manager.get_total_par()])
```

**Step 4: Update game.tscn — add HoleCompleteOverlay**

Add the overlay to the HUD CanvasLayer in `scenes/game.tscn`. Add the ext_resource:

```
[ext_resource type="Script" path="res://scripts/ui/hole_complete_overlay.gd" id="overlay_script"]
```

And the nodes (under the HUD CanvasLayer):

```
[node name="HoleCompleteOverlay" type="Control" parent="HUD"]
visible = false
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
script = ExtResource("overlay_script")

[node name="Background" type="ColorRect" parent="HUD/HoleCompleteOverlay"]
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
color = Color(0, 0, 0, 0.7)

[node name="HoleLabel" type="Label" parent="HUD/HoleCompleteOverlay"]
offset_left = 60.0
offset_top = 40.0
offset_right = 260.0
offset_bottom = 55.0
horizontal_alignment = 1
text = "Hole 1"

[node name="NameLabel" type="Label" parent="HUD/HoleCompleteOverlay"]
offset_left = 60.0
offset_top = 60.0
offset_right = 260.0
offset_bottom = 80.0
horizontal_alignment = 1
text = "Par"

[node name="ScoreLabel" type="Label" parent="HUD/HoleCompleteOverlay"]
offset_left = 60.0
offset_top = 85.0
offset_right = 260.0
offset_bottom = 100.0
horizontal_alignment = 1
text = "3 strokes (Par 3)"

[node name="ContinueLabel" type="Label" parent="HUD/HoleCompleteOverlay"]
offset_left = 60.0
offset_top = 120.0
offset_right = 260.0
offset_bottom = 135.0
horizontal_alignment = 1
text = "Press Space to continue..."
```

**Step 5: Create hole_02.tscn — minimal second hole for testing multi-hole flow**

Create `c:/Projects/side-scroll-golf/scenes/holes/hole_02.tscn`:

```
[gd_scene load_steps=3 format=3]

[ext_resource type="Script" path="res://scripts/hole.gd" id="hole_script"]
[ext_resource type="Script" path="res://scripts/hole_target.gd" id="target_script"]

[sub_resource type="CircleShape2D" id="target_shape"]
radius = 5.0

[node name="Hole02" type="Node2D"]
script = ExtResource("hole_script")
par = 3
camera_left = 0
camera_top = 0
camera_right = 480
camera_bottom = 180

[node name="SpawnPoint" type="Marker2D" parent="."]
position = Vector2(30, 140)

[node name="Ground" type="StaticBody2D" parent="."]

[node name="GroundCollision" type="CollisionPolygon2D" parent="Ground"]
polygon = PackedVector2Array(0, 160, 80, 155, 160, 145, 240, 150, 320, 155, 400, 145, 480, 160, 480, 180, 0, 180)

[node name="GroundVisual" type="Polygon2D" parent="Ground"]
color = Color(0.25, 0.5, 0.2, 1)
polygon = PackedVector2Array(0, 160, 80, 155, 160, 145, 240, 150, 320, 155, 400, 145, 480, 160, 480, 180, 0, 180)

[node name="Sky" type="Polygon2D" parent="."]
color = Color(0.4, 0.7, 1.0, 1)
polygon = PackedVector2Array(0, 0, 480, 0, 480, 160, 0, 160)

[node name="HoleTarget" type="Area2D" parent="."]
position = Vector2(440, 155)
script = ExtResource("target_script")

[node name="TargetCollision" type="CollisionShape2D" parent="HoleTarget"]
shape = SubResource("target_shape")
```

**Step 6: Verify**

Run the project. Expected:
- Play hole 1, sink the ball
- Hole complete overlay appears with score name (e.g., "Birdie!" or "Par")
- Press Space → loads hole 2 (wider, with hills)
- Complete hole 2 → scorecard prints to console

**Step 7: Commit**

```bash
git add scripts/hole_manager.gd scripts/ui/hole_complete_overlay.gd scripts/game.gd scenes/game.tscn scenes/holes/hole_02.tscn
git commit -m "Add hole manager and multi-hole flow with hole complete overlay"
```

---

### Task 10: Main Menu, Scorecard & Complete Game Loop

**Files:**
- Create: `scripts/ui/main_menu.gd`
- Create: `scenes/main_menu.tscn`
- Create: `scripts/ui/scorecard.gd`
- Create: `scenes/scorecard.tscn`
- Modify: `scripts/game.gd` (navigate to scorecard on finish)
- Modify: `project.godot` (main scene → main_menu)

**Step 1: Write main_menu.gd**

Create `c:/Projects/side-scroll-golf/scripts/ui/main_menu.gd`:

```gdscript
extends Control

## Main menu. Play starts the game, Quit exits.


func _ready() -> void:
	$PlayButton.pressed.connect(_on_play)
	$QuitButton.pressed.connect(_on_quit)


func _on_play() -> void:
	get_tree().change_scene_to_file("res://scenes/game.tscn")


func _on_quit() -> void:
	get_tree().quit()
```

**Step 2: Write main_menu.tscn**

Create `c:/Projects/side-scroll-golf/scenes/main_menu.tscn`:

```
[gd_scene load_steps=2 format=3]

[ext_resource type="Script" path="res://scripts/ui/main_menu.gd" id="menu_script"]

[node name="MainMenu" type="Control"]
layout_mode = 3
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
script = ExtResource("menu_script")

[node name="Background" type="ColorRect" parent="."]
layout_mode = 1
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
color = Color(0.15, 0.4, 0.15, 1)

[node name="Title" type="Label" parent="."]
layout_mode = 1
offset_left = 60.0
offset_top = 30.0
offset_right = 260.0
offset_bottom = 60.0
horizontal_alignment = 1
text = "SIDE SCROLL GOLF"

[node name="PlayButton" type="Button" parent="."]
layout_mode = 1
offset_left = 120.0
offset_top = 90.0
offset_right = 200.0
offset_bottom = 108.0
text = "Play"

[node name="QuitButton" type="Button" parent="."]
layout_mode = 1
offset_left = 120.0
offset_top = 115.0
offset_right = 200.0
offset_bottom = 133.0
text = "Quit"
```

**Step 3: Write scorecard.gd**

Create `c:/Projects/side-scroll-golf/scripts/ui/scorecard.gd`:

```gdscript
extends Control

## End-of-course scorecard. Reads score data from a global/autoload or
## receives it via a setup method.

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

	# Check if score data was passed via autoload
	if GameData.has_score_data():
		setup(GameData.strokes, GameData.pars)


func _build_scorecard() -> void:
	# Clear old entries
	for child in score_container.get_children():
		child.queue_free()

	# Header row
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
```

**Step 4: Create GameData autoload for passing score data between scenes**

Create `c:/Projects/side-scroll-golf/scripts/game_data.gd`:

```gdscript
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
```

**Step 5: Write scorecard.tscn**

Create `c:/Projects/side-scroll-golf/scenes/scorecard.tscn`:

```
[gd_scene load_steps=2 format=3]

[ext_resource type="Script" path="res://scripts/ui/scorecard.gd" id="scorecard_script"]

[node name="Scorecard" type="Control"]
layout_mode = 3
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
script = ExtResource("scorecard_script")

[node name="Background" type="ColorRect" parent="."]
layout_mode = 1
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
color = Color(0.1, 0.15, 0.1, 1)

[node name="Title" type="Label" parent="."]
layout_mode = 1
offset_left = 60.0
offset_top = 8.0
offset_right = 260.0
offset_bottom = 22.0
horizontal_alignment = 1
text = "SCORECARD"

[node name="ScoreContainer" type="VBoxContainer" parent="."]
layout_mode = 1
offset_left = 40.0
offset_top = 30.0
offset_right = 280.0
offset_bottom = 130.0
theme_override_constants/separation = 2

[node name="TotalLabel" type="Label" parent="."]
layout_mode = 1
offset_left = 40.0
offset_top = 132.0
offset_right = 280.0
offset_bottom = 146.0
horizontal_alignment = 1
text = "Total: 0"

[node name="PlayAgainButton" type="Button" parent="."]
layout_mode = 1
offset_left = 80.0
offset_top = 155.0
offset_right = 160.0
offset_bottom = 170.0
text = "Play Again"

[node name="MenuButton" type="Button" parent="."]
layout_mode = 1
offset_left = 170.0
offset_top = 155.0
offset_right = 240.0
offset_bottom = 170.0
text = "Menu"
```

**Step 6: Update game.gd — navigate to scorecard**

Replace the `_show_scorecard()` method in `scripts/game.gd`:

```gdscript
func _show_scorecard() -> void:
	GameData.store_scores(hole_manager.strokes_per_hole, hole_manager.pars)
	get_tree().change_scene_to_file("res://scenes/scorecard.tscn")
```

**Step 7: Update project.godot — register autoload and set main scene**

Add to `project.godot`:

Under `[application]`, change `run/main_scene`:
```ini
run/main_scene="res://scenes/main_menu.tscn"
```

Add a new `[autoload]` section:
```ini
[autoload]

GameData="*res://scripts/game_data.gd"
```

**Step 8: Verify — complete game loop**

Run the project. Expected:
1. Main menu appears with "SIDE SCROLL GOLF" title
2. Click "Play" → loads game, hole 1 starts
3. Complete hole 1 → overlay → Space → hole 2
4. Complete hole 2 → overlay → Space → scorecard
5. Scorecard shows table with all holes, strokes, par, +/-
6. "Play Again" → restarts game, "Menu" → back to main menu
7. "Quit" on main menu closes the game

**Step 9: Commit**

```bash
git add scripts/ui/main_menu.gd scenes/main_menu.tscn scripts/ui/scorecard.gd scenes/scorecard.tscn scripts/game_data.gd scripts/game.gd project.godot
git commit -m "Add main menu, scorecard, and complete game loop"
```

---

### Task 11: Level Design — Holes 3-5

Now we design the actual holes with variety. Each hole introduces new elements.

**Files:**
- Create: `scenes/holes/hole_03.tscn`
- Create: `scenes/holes/hole_04.tscn`
- Create: `scenes/holes/hole_05.tscn`
- Modify: `scripts/game.gd` (add holes to the scene list)

**Step 1: Hole 3 — Water hazard + bouncy bumper**

Create `c:/Projects/side-scroll-golf/scenes/holes/hole_03.tscn`:

```
[gd_scene load_steps=6 format=3]

[ext_resource type="Script" path="res://scripts/hole.gd" id="hole_script"]
[ext_resource type="Script" path="res://scripts/hole_target.gd" id="target_script"]
[ext_resource type="Script" path="res://scripts/hazard.gd" id="hazard_script"]
[ext_resource type="PhysicsMaterial" path="res://assets/physics/bouncy.tres" id="bouncy_mat"]

[sub_resource type="CircleShape2D" id="target_shape"]
radius = 5.0

[sub_resource type="RectangleShape2D" id="water_shape"]
size = Vector2(60, 15)

[sub_resource type="RectangleShape2D" id="bumper_collision"]
size = Vector2(6, 20)

[node name="Hole03" type="Node2D"]
script = ExtResource("hole_script")
par = 3
camera_left = 0
camera_top = 0
camera_right = 500
camera_bottom = 180

[node name="SpawnPoint" type="Marker2D" parent="."]
position = Vector2(30, 140)

[node name="Sky" type="Polygon2D" parent="."]
color = Color(0.35, 0.65, 0.95, 1)
polygon = PackedVector2Array(0, 0, 500, 0, 500, 180, 0, 180)

[node name="GroundLeft" type="StaticBody2D" parent="."]

[node name="GroundLeftCollision" type="CollisionPolygon2D" parent="GroundLeft"]
polygon = PackedVector2Array(0, 155, 100, 150, 170, 148, 170, 180, 0, 180)

[node name="GroundLeftVisual" type="Polygon2D" parent="GroundLeft"]
color = Color(0.2, 0.55, 0.2, 1)
polygon = PackedVector2Array(0, 155, 100, 150, 170, 148, 170, 180, 0, 180)

[node name="GroundRight" type="StaticBody2D" parent="."]

[node name="GroundRightCollision" type="CollisionPolygon2D" parent="GroundRight"]
polygon = PackedVector2Array(330, 148, 400, 152, 500, 158, 500, 180, 330, 180)

[node name="GroundRightVisual" type="Polygon2D" parent="GroundRight"]
color = Color(0.2, 0.55, 0.2, 1)
polygon = PackedVector2Array(330, 148, 400, 152, 500, 158, 500, 180, 330, 180)

[node name="WaterHazard" type="Area2D" parent="."]
position = Vector2(250, 167)
script = ExtResource("hazard_script")

[node name="WaterCollision" type="CollisionShape2D" parent="WaterHazard"]
shape = SubResource("water_shape")

[node name="WaterVisual" type="Polygon2D" parent="WaterHazard"]
color = Color(0.2, 0.4, 0.8, 0.8)
polygon = PackedVector2Array(-30, -8, 30, -8, 30, 8, -30, 8)

[node name="Bumper" type="StaticBody2D" parent="."]
position = Vector2(150, 138)
physics_material_override = ExtResource("bouncy_mat")

[node name="BumperCollision" type="CollisionShape2D" parent="Bumper"]
shape = SubResource("bumper_collision")

[node name="BumperVisual" type="Polygon2D" parent="Bumper"]
color = Color(1.0, 0.4, 0.4, 1)
polygon = PackedVector2Array(-3, -10, 3, -10, 3, 10, -3, 10)

[node name="HoleTarget" type="Area2D" parent="."]
position = Vector2(460, 155)
script = ExtResource("target_script")

[node name="TargetCollision" type="CollisionShape2D" parent="HoleTarget"]
shape = SubResource("target_shape")
```

**Step 2: Hole 4 — Elevated platforms + ice surface**

Create `c:/Projects/side-scroll-golf/scenes/holes/hole_04.tscn`:

```
[gd_scene load_steps=5 format=3]

[ext_resource type="Script" path="res://scripts/hole.gd" id="hole_script"]
[ext_resource type="Script" path="res://scripts/hole_target.gd" id="target_script"]
[ext_resource type="PhysicsMaterial" path="res://assets/physics/ice.tres" id="ice_mat"]

[sub_resource type="CircleShape2D" id="target_shape"]
radius = 5.0

[sub_resource type="RectangleShape2D" id="platform_shape"]
size = Vector2(50, 6)

[node name="Hole04" type="Node2D"]
script = ExtResource("hole_script")
par = 4
camera_left = 0
camera_top = 0
camera_right = 560
camera_bottom = 180

[node name="SpawnPoint" type="Marker2D" parent="."]
position = Vector2(30, 148)

[node name="Sky" type="Polygon2D" parent="."]
color = Color(0.5, 0.6, 0.8, 1)
polygon = PackedVector2Array(0, 0, 560, 0, 560, 180, 0, 180)

[node name="GroundStart" type="StaticBody2D" parent="."]

[node name="GroundStartCollision" type="CollisionPolygon2D" parent="GroundStart"]
polygon = PackedVector2Array(0, 158, 120, 155, 120, 180, 0, 180)

[node name="GroundStartVisual" type="Polygon2D" parent="GroundStart"]
color = Color(0.2, 0.55, 0.2, 1)
polygon = PackedVector2Array(0, 158, 120, 155, 120, 180, 0, 180)

[node name="FloatingPlatform1" type="StaticBody2D" parent="."]
position = Vector2(200, 130)

[node name="PlatformCollision" type="CollisionShape2D" parent="FloatingPlatform1"]
shape = SubResource("platform_shape")

[node name="PlatformVisual" type="Polygon2D" parent="FloatingPlatform1"]
color = Color(0.5, 0.35, 0.2, 1)
polygon = PackedVector2Array(-25, -3, 25, -3, 25, 3, -25, 3)

[node name="IcePlatform" type="StaticBody2D" parent="."]
position = Vector2(320, 110)
physics_material_override = ExtResource("ice_mat")

[node name="IceCollision" type="CollisionShape2D" parent="IcePlatform"]
shape = SubResource("platform_shape")

[node name="IceVisual" type="Polygon2D" parent="IcePlatform"]
color = Color(0.7, 0.85, 1.0, 1)
polygon = PackedVector2Array(-25, -3, 25, -3, 25, 3, -25, 3)

[node name="FloatingPlatform2" type="StaticBody2D" parent="."]
position = Vector2(430, 120)

[node name="PlatformCollision" type="CollisionShape2D" parent="FloatingPlatform2"]
shape = SubResource("platform_shape")

[node name="PlatformVisual" type="Polygon2D" parent="FloatingPlatform2"]
color = Color(0.5, 0.35, 0.2, 1)
polygon = PackedVector2Array(-25, -3, 25, -3, 25, 3, -25, 3)

[node name="GroundEnd" type="StaticBody2D" parent="."]

[node name="GroundEndCollision" type="CollisionPolygon2D" parent="GroundEnd"]
polygon = PackedVector2Array(500, 150, 560, 155, 560, 180, 500, 180)

[node name="GroundEndVisual" type="Polygon2D" parent="GroundEnd"]
color = Color(0.2, 0.55, 0.2, 1)
polygon = PackedVector2Array(500, 150, 560, 155, 560, 180, 500, 180)

[node name="HoleTarget" type="Area2D" parent="."]
position = Vector2(530, 148)
script = ExtResource("target_script")

[node name="TargetCollision" type="CollisionShape2D" parent="HoleTarget"]
shape = SubResource("target_shape")
```

**Step 3: Hole 5 — Floating green + bouncy walls + sand**

Create `c:/Projects/side-scroll-golf/scenes/holes/hole_05.tscn`:

```
[gd_scene load_steps=7 format=3]

[ext_resource type="Script" path="res://scripts/hole.gd" id="hole_script"]
[ext_resource type="Script" path="res://scripts/hole_target.gd" id="target_script"]
[ext_resource type="Script" path="res://scripts/hazard.gd" id="hazard_script"]
[ext_resource type="PhysicsMaterial" path="res://assets/physics/bouncy.tres" id="bouncy_mat"]
[ext_resource type="PhysicsMaterial" path="res://assets/physics/sand.tres" id="sand_mat"]

[sub_resource type="CircleShape2D" id="target_shape"]
radius = 5.0

[sub_resource type="RectangleShape2D" id="wall_shape"]
size = Vector2(6, 40)

[sub_resource type="RectangleShape2D" id="green_shape"]
size = Vector2(60, 6)

[sub_resource type="RectangleShape2D" id="sand_area_shape"]
size = Vector2(50, 8)

[sub_resource type="RectangleShape2D" id="oob_shape"]
size = Vector2(600, 20)

[node name="Hole05" type="Node2D"]
script = ExtResource("hole_script")
par = 5
camera_left = 0
camera_top = 0
camera_right = 600
camera_bottom = 180

[node name="SpawnPoint" type="Marker2D" parent="."]
position = Vector2(30, 145)

[node name="Sky" type="Polygon2D" parent="."]
color = Color(0.6, 0.5, 0.7, 1)
polygon = PackedVector2Array(0, 0, 600, 0, 600, 180, 0, 180)

[node name="GroundLeft" type="StaticBody2D" parent="."]

[node name="GroundLeftCollision" type="CollisionPolygon2D" parent="GroundLeft"]
polygon = PackedVector2Array(0, 155, 150, 150, 150, 180, 0, 180)

[node name="GroundLeftVisual" type="Polygon2D" parent="GroundLeft"]
color = Color(0.2, 0.55, 0.2, 1)
polygon = PackedVector2Array(0, 155, 150, 150, 150, 180, 0, 180)

[node name="SandTrap" type="StaticBody2D" parent="."]
position = Vector2(200, 155)
physics_material_override = ExtResource("sand_mat")

[node name="SandCollision" type="CollisionShape2D" parent="SandTrap"]
shape = SubResource("sand_area_shape")

[node name="SandVisual" type="Polygon2D" parent="SandTrap"]
color = Color(0.85, 0.75, 0.5, 1)
polygon = PackedVector2Array(-25, -4, 25, -4, 25, 4, -25, 4)

[node name="BouncyWallLeft" type="StaticBody2D" parent="."]
position = Vector2(300, 130)
physics_material_override = ExtResource("bouncy_mat")

[node name="WallCollision" type="CollisionShape2D" parent="BouncyWallLeft"]
shape = SubResource("wall_shape")

[node name="WallVisual" type="Polygon2D" parent="BouncyWallLeft"]
color = Color(1.0, 0.3, 0.3, 1)
polygon = PackedVector2Array(-3, -20, 3, -20, 3, 20, -3, 20)

[node name="BouncyWallRight" type="StaticBody2D" parent="."]
position = Vector2(400, 130)
physics_material_override = ExtResource("bouncy_mat")

[node name="WallCollision" type="CollisionShape2D" parent="BouncyWallRight"]
shape = SubResource("wall_shape")

[node name="WallVisual" type="Polygon2D" parent="BouncyWallRight"]
color = Color(1.0, 0.3, 0.3, 1)
polygon = PackedVector2Array(-3, -20, 3, -20, 3, 20, -3, 20)

[node name="FloatingGreen" type="StaticBody2D" parent="."]
position = Vector2(500, 100)

[node name="GreenCollision" type="CollisionShape2D" parent="FloatingGreen"]
shape = SubResource("green_shape")

[node name="GreenVisual" type="Polygon2D" parent="FloatingGreen"]
color = Color(0.15, 0.6, 0.15, 1)
polygon = PackedVector2Array(-30, -3, 30, -3, 30, 3, -30, 3)

[node name="HoleTarget" type="Area2D" parent="FloatingGreen"]
position = Vector2(0, -2)
script = ExtResource("target_script")

[node name="TargetCollision" type="CollisionShape2D" parent="FloatingGreen/HoleTarget"]
shape = SubResource("target_shape")

[node name="OutOfBounds" type="Area2D" parent="."]
position = Vector2(300, 190)
script = ExtResource("hazard_script")
hazard_type = 2

[node name="OOBCollision" type="CollisionShape2D" parent="OutOfBounds"]
shape = SubResource("oob_shape")
```

**Step 4: Update game.gd — add all holes to the scene list**

In `scripts/game.gd`, update the `hole_scenes` array:

```gdscript
var hole_scenes: Array[String] = [
	"res://scenes/holes/hole_01.tscn",
	"res://scenes/holes/hole_02.tscn",
	"res://scenes/holes/hole_03.tscn",
	"res://scenes/holes/hole_04.tscn",
	"res://scenes/holes/hole_05.tscn",
]
```

**Step 5: Verify each hole**

Run the project and play through all 5 holes:
- Hole 1: Flat and simple, par 2
- Hole 2: Rolling hills, par 3
- Hole 3: Water hazard gap + bouncy bumper, par 3
- Hole 4: Elevated platforms + ice platform, par 4
- Hole 5: Sand trap, bouncy wall corridor, floating green, par 5

Check that:
- Water/OOB resets the ball with penalty
- Bouncy walls amplify bounce
- Ice platform is slippery
- Sand slows the ball
- Floating green is reachable and hole target works
- Scorecard shows all 5 holes at the end

**Step 6: Commit**

```bash
git add scenes/holes/hole_03.tscn scenes/holes/hole_04.tscn scenes/holes/hole_05.tscn scripts/game.gd
git commit -m "Add holes 3-5: water+bumper, platforms+ice, floating green+sand"
```

---

### Task 12: Polish & Final Integration

**Files:**
- Modify: Various files for edge cases and polish

**Step 1: Add out-of-bounds to all holes**

Each hole needs an OOB Area2D below the playable area so the ball resets if it falls off the map. Add an OOB hazard Area2D at the bottom of holes 1-4 (hole 5 already has one):

For each hole (1-4), add:
```
[ext_resource type="Script" path="res://scripts/hazard.gd" id="hazard_script"]

[sub_resource type="RectangleShape2D" id="oob_shape"]
size = Vector2(800, 20)

[node name="OutOfBounds" type="Area2D" parent="."]
position = Vector2(250, 200)
script = ExtResource("hazard_script")
hazard_type = 2

[node name="OOBCollision" type="CollisionShape2D" parent="OutOfBounds"]
shape = SubResource("oob_shape")
```

Adjust the position and size to cover below each hole's playable area.

**Step 2: Add walls to prevent ball from leaving holes sideways**

Add invisible StaticBody2D walls at the left and right edges of each hole. Example for a 320px-wide hole:

```
[node name="WallLeft" type="StaticBody2D" parent="."]

[node name="WallLeftCollision" type="CollisionPolygon2D" parent="WallLeft"]
polygon = PackedVector2Array(-5, 0, 0, 0, 0, 180, -5, 180)

[node name="WallRight" type="StaticBody2D" parent="."]

[node name="WallRightCollision" type="CollisionPolygon2D" parent="WallRight"]
polygon = PackedVector2Array(320, 0, 325, 0, 325, 180, 320, 180)
```

Adjust the x-positions to match each hole's width.

**Step 3: Add a stroke limit**

In `scripts/game.gd`, add a max strokes constant and check in `_on_shot_taken`:

```gdscript
const MAX_STROKES_PER_HOLE: int = 10

func _on_shot_taken(direction: Vector2, power: float) -> void:
	hole_manager.add_stroke()
	hud.update_strokes(hole_manager.get_current_strokes(), current_hole.par)
	ball.hit(direction, power)

	if hole_manager.get_current_strokes() >= MAX_STROKES_PER_HOLE:
		# Force complete the hole
		_on_hole_reached()
```

**Step 4: Prevent shooting while ball is moving or overlay is showing**

The shot controller's `is_active` flag already prevents shooting while the ball moves. Additionally, in `_on_ball_at_rest`, check that the overlay isn't showing:

```gdscript
func _on_ball_at_rest() -> void:
	if hole_complete_overlay.visible:
		return
	shot_controller.activate(ball.global_position)
```

**Step 5: Reset aim angle between holes**

In shot_controller's `activate()`, reset to default angle:

```gdscript
func activate(ball_position: Vector2) -> void:
	global_position = ball_position
	is_active = true
	is_charging = false
	current_power = 0.0
	aim_angle = -PI / 4.0  # Reset to default
	queue_redraw()
```

**Step 6: Clear GameData when starting a new game**

In `scripts/game.gd` `_ready()`, add:

```gdscript
	GameData.clear()
```

**Step 7: Final verification**

Run the full game loop:
1. Main Menu → Play
2. Play all 5 holes
3. Verify hazards, special surfaces, and floating green work
4. Verify scorecard shows correct data
5. Play Again → works
6. Menu → works
7. Quit → works

**Step 8: Commit**

```bash
git add -A
git commit -m "Polish: OOB safety, walls, stroke limit, edge case fixes"
```

---

## Summary

| Task | What it delivers |
|------|-----------------|
| 1 | Project config, folders, .gitignore |
| 2 | Ball with physics state machine |
| 3 | Hole base scripts + first hole |
| 4 | Shot controller (aim + power) |
| 5 | **First playable** — game scene composing everything |
| 6 | Camera follow with limits |
| 7 | HUD (strokes, par, power bar) |
| 8 | Hazards + 4 physics materials |
| 9 | Multi-hole flow + hole complete overlay |
| 10 | Main menu + scorecard = **complete game loop** |
| 11 | Holes 3-5 with increasing complexity |
| 12 | Polish and edge cases |
