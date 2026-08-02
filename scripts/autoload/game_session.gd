extends Node

## Persistent, scene-independent state for the current run.
## Phase 1 intentionally stores only transition context.

var current_scene_path: String = ""
var previous_scene_path: String = ""
var last_spawn_id: StringName = &""


func record_scene_change(scene_path: String, spawn_id: StringName) -> void:
	previous_scene_path = current_scene_path
	current_scene_path = scene_path
	last_spawn_id = spawn_id

