extends Node

signal transition_started(destination_scene_path: String, destination_spawn_id: StringName)
signal transition_completed(destination_scene_path: String, destination_spawn_id: StringName)

const TRANSITION_OVERLAY_SCENE: PackedScene = preload("res://scenes/TransitionOverlay.tscn")

var is_transitioning: bool = false
var _overlay: TransitionOverlay


func _ready() -> void:
	_overlay = TRANSITION_OVERLAY_SCENE.instantiate() as TransitionOverlay
	add_child(_overlay)


func change_scene(destination_scene_path: String, destination_spawn_id: StringName) -> void:
	if is_transitioning:
		return
	if not ResourceLoader.exists(destination_scene_path, "PackedScene"):
		push_error("SceneTransitionManager: destination does not exist: %s" % destination_scene_path)
		return

	is_transitioning = true
	transition_started.emit(destination_scene_path, destination_spawn_id)
	await _overlay.fade_to_black()

	var main_scene := get_tree().current_scene
	var scene_container := main_scene.get_node_or_null("SceneContainer")
	if scene_container == null:
		push_error("SceneTransitionManager: Main scene is missing SceneContainer.")
		await _overlay.fade_from_black()
		is_transitioning = false
		return

	var packed_scene := load(destination_scene_path) as PackedScene
	if packed_scene == null:
		push_error("SceneTransitionManager: could not load: %s" % destination_scene_path)
		await _overlay.fade_from_black()
		is_transitioning = false
		return

	for child in scene_container.get_children():
		child.queue_free()
	await get_tree().process_frame

	var destination_scene := packed_scene.instantiate()
	scene_container.add_child(destination_scene)
	await get_tree().process_frame

	var spawn_point := destination_scene.find_child(String(destination_spawn_id), true, false) as Marker2D
	var player := destination_scene.find_child("Player", true, false) as CharacterBody2D
	if spawn_point == null:
		push_error("SceneTransitionManager: spawn point '%s' was not found." % destination_spawn_id)
	elif player == null:
		push_error("SceneTransitionManager: destination scene has no Player node.")
	else:
		player.global_position = spawn_point.global_position

	var game_session := get_node_or_null("/root/GameSession")
	if game_session != null:
		game_session.call("record_scene_change", destination_scene_path, destination_spawn_id)
	await _overlay.fade_from_black()
	is_transitioning = false
	transition_completed.emit(destination_scene_path, destination_spawn_id)
