# Side Scroll Golf — Game Design Document

## Overview

A 2D side-scrolling golf game built in Godot 4.6. Players aim and hit a golf ball through creative, obstacle-filled holes using a classic angle + power meter mechanic. Each hole is a self-contained puzzle with terrain variety, hazards, bouncy surfaces, moving elements, and floating platforms. Pixel art visual style. Desktop-first, architected for eventual web and mobile export.

**MVP scope:** 3-5 holes (one course), stroke-based scoring with par, minimal UI.

---

## Core Mechanic: Shot System

### Aiming
- When the ball is at rest, a **dotted aim line** extends from the ball
- **Left/Right arrow keys** (or A/D) rotate the aim angle; mouse position can also control angle
- Direction only — no trajectory preview (skill-based)

### Power Meter
- Press **Space** (or click) to start the power meter
- A vertical bar oscillates up and down in a loop
- Press **Space** again to lock in power at the current fill level
- Power maps linearly to impulse force applied to the ball

### Input Mapping
- All inputs defined as Godot **Input Actions** (not raw key checks) for easy remapping to gamepad/touch later

---

## Ball Physics

**Ball node:** `RigidBody2D`

| Property | Value | Notes |
|----------|-------|-------|
| Bounce | 0.4 | Default, overridden per surface |
| Friction | 0.6 | Default, overridden per surface |
| Gravity scale | 1.0 | Standard Godot gravity |

### States
- **Airborne:** Normal physics, no extra damping
- **Rolling:** When velocity drops below a threshold, apply extra linear damping for natural deceleration
- **At rest:** Velocity < ~5 px/s for 0.5s — shot controller reactivates

### Special Surfaces (PhysicsMaterial overrides)

| Surface | Bounce | Friction | Behavior |
|---------|--------|----------|----------|
| Bouncy walls/bumpers | 1.2+ | — | Amplifies bounce |
| Sand traps | — | 2.0 | Heavy deceleration |
| Ice | — | 0.05 | Ball slides |
| Sticky surfaces | 0.0 | 3.0 | Ball stops on contact |

### Hazards
- **Water/lava** (`Area2D`): Ball resets to last resting position, +1 stroke penalty
- **Out of bounds** (`Area2D` at hole edges): Same as water — reset + penalty

---

## Architecture

### Project Structure

```
side-scroll-golf/
├── scenes/
│   ├── main_menu.tscn
│   ├── game.tscn
│   ├── hole_complete.tscn
│   └── holes/
│       ├── hole_01.tscn
│       ├── hole_02.tscn
│       └── ...
├── scripts/
│   ├── ball.gd
│   ├── shot_controller.gd
│   ├── hole_manager.gd
│   ├── camera_controller.gd
│   └── ui/
│       ├── hud.gd
│       ├── power_meter.gd
│       └── scorecard.gd
├── assets/
│   ├── sprites/
│   ├── tilesets/
│   └── audio/
└── project.godot
```

### Scene Tree (during play)

```
Game (Node2D)
├── HoleManager (Node2D)
│   └── CurrentHole (loaded dynamically)
│       ├── TileMapLayer (terrain)
│       ├── StaticBody2Ds (collision, hazards, special surfaces)
│       ├── MovingObstacles (AnimatableBody2D)
│       ├── FloatingPlatforms (StaticBody2D)
│       ├── HoleTarget (Area2D)
│       └── SpawnPoint (Marker2D)
├── Ball (RigidBody2D)
├── ShotController (Node2D)
├── Camera2D
└── HUD (CanvasLayer)
```

### Renderer
- **GL Compatibility** renderer for best cross-platform support (web, mobile, desktop)

### Base Resolution
- **320x180** pixels (16:9), scaled with `canvas_items` stretch mode
- Gives chunky pixel art look at any window size

---

## Camera

- Camera is on the game scene, not parented to the ball
- On shot: **smoothly follows the ball** with slight lag for feel
- **Clamped** to hole bounds (never shows outside the level)
- On rest: gently centers on the ball's resting position
- Each hole defines camera limits via Camera2D limit properties

---

## Level Design

### Hole Structure
Each hole is a separate `.tscn` containing:
- **TileMapLayer** — terrain drawn with pixel art tileset (grass, dirt, rock, sand, ice)
- **SpawnPoint** (Marker2D) — ball starting position
- **HoleTarget** (Area2D + sprite) — the cup/flag; ball entering = hole complete
- **Par value** — exported int on the hole scene root
- **Collision shapes** on terrain
- **Hazard areas, moving obstacles, floating platforms** as needed

### Hole Size
- Roughly **1-3 screens wide** (320-960 px at base resolution)

### Obstacle Types
- **Terrain variety:** Hills, slopes, ramps, valleys, cliffs
- **Hazards:** Water, sand traps, lava — penalize or reset
- **Moving elements:** Windmills, moving platforms, conveyor belts, fans
- **Bouncy/special surfaces:** Bumpers, bouncy walls, ice, sticky surfaces
- **Floating elements:** Platforms and greens suspended in the air, some moving on paths

### Moving Platforms
- `StaticBody2D` nodes with `AnimationPlayer` or `Tween` for path movement
- Ball interacts via normal physics

---

## Scoring

- Track **strokes per hole** vs **par**
- HUD shows running stroke count during play
- After each hole: hole number, strokes, par, score name (Hole-in-one, Eagle, Birdie, Par, Bogey, etc.)
- After course: **scorecard table** — Hole | Par | Strokes | +/-  with total

---

## Game Flow

```
Main Menu → Hole 1 → Hole Complete → Hole 2 → ... → Scorecard → Main Menu
                                                                      ↓
                                                                "Play Again"
```

### Main Menu
- Pixel art title: "Side Scroll Golf"
- Buttons: "Play", "Quit"
- MVP: one course, "Play" goes straight into hole 1

### HUD
- Top-left: Hole number
- Top-right: Stroke count and par
- Bottom/side: Power meter (visible only during shot)
- Minimal, pixel art style

### Hole Complete Overlay
- Hole number, strokes, par, score name
- "Next Hole" button (or auto-advance after 2s)

### Scorecard
- Table of all holes with strokes, par, +/-
- Total score
- "Play Again" and "Main Menu" buttons

---

## Audio

Placeholder-friendly — game works without audio, polish later:
- **SFX:** Ball hit (scaled by power), bounce, roll, water splash, hole-in
- **Music:** Light looping background track

---

## Out of MVP Scope (future additions)

- Course select screen (multiple courses)
- Persistent save data
- Multiplayer
- Unlockables / progression
- Settings menu
- Touch controls / mobile UI
- Leaderboards
