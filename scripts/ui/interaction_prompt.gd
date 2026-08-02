class_name InteractionPrompt
extends Node2D

@onready var _bubble: Node2D = %Bubble
@onready var _label: Label = %PromptLabel

var _bubble_tween: Tween
var _target_visible: bool = false


func _ready() -> void:
	_bubble.visible = false
	_bubble.modulate.a = 0.0


func show_prompt(message: String) -> void:
	if _target_visible and _label.text == message:
		return
	_target_visible = true
	_label.text = message
	if _bubble_tween != null and _bubble_tween.is_valid():
		_bubble_tween.kill()
	_bubble.visible = true
	_bubble.scale = Vector2(0.82, 0.82)
	_bubble.modulate.a = 0.0
	_bubble_tween = create_tween().set_parallel(true)
	_bubble_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_bubble_tween.tween_property(_bubble, "scale", Vector2.ONE, 0.16)
	_bubble_tween.tween_property(_bubble, "modulate:a", 1.0, 0.11)


func hide_prompt() -> void:
	if not _target_visible:
		return
	_target_visible = false
	if _bubble_tween != null and _bubble_tween.is_valid():
		_bubble_tween.kill()
	_bubble_tween = create_tween().set_parallel(true)
	_bubble_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_bubble_tween.tween_property(_bubble, "scale", Vector2(0.9, 0.9), 0.1)
	_bubble_tween.tween_property(_bubble, "modulate:a", 0.0, 0.1)
	await _bubble_tween.finished
	if not _target_visible:
		_bubble.visible = false
