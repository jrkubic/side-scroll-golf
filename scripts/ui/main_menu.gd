extends Control

## Main menu. Play starts the game, Quit exits.


func _ready() -> void:
	$PlayButton.pressed.connect(_on_play)
	$QuitButton.pressed.connect(_on_quit)


func _on_play() -> void:
	get_tree().change_scene_to_file("res://scenes/game.tscn")


func _on_quit() -> void:
	get_tree().quit()
