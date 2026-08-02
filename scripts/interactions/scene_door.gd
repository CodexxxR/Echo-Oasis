class_name SceneDoor
extends Interactable

@export_file("*.tscn") var destination_scene_path: String
@export var destination_spawn_id: StringName


func can_interact(player: CharacterBody2D) -> bool:
	var transition_manager := get_node_or_null("/root/SceneTransitionManager")
	return (
		super.can_interact(player)
		and transition_manager != null
		and not bool(transition_manager.get("is_transitioning"))
		and not destination_scene_path.is_empty()
		and not destination_spawn_id.is_empty()
	)


func interact(player: CharacterBody2D) -> void:
	if not can_interact(player):
		return
	super.interact(player)
	var transition_manager := get_node("/root/SceneTransitionManager")
	transition_manager.call("change_scene", destination_scene_path, destination_spawn_id)
