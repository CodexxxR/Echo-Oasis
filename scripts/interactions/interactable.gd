class_name Interactable
extends Area2D

signal interaction_requested(interactable: Interactable, player: CharacterBody2D)

@export_multiline var interaction_text: String = "Interact"
@export var interaction_enabled: bool = true


func get_interaction_prompt() -> String:
	return interaction_text


func can_interact(_player: CharacterBody2D) -> bool:
	return interaction_enabled


func interact(player: CharacterBody2D) -> void:
	if not can_interact(player):
		return
	interaction_requested.emit(self, player)

