extends Node

const INITIAL_SCENE_PATH := "res://scenes/ExteriorWorld.tscn"


func _ready() -> void:
	if GameSession.current_scene_path.is_empty():
		GameSession.record_scene_change(INITIAL_SCENE_PATH, &"ExteriorStart")

