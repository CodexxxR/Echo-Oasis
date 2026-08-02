class_name TransitionOverlay
extends CanvasLayer

@export_range(0.05, 2.0, 0.05) var fade_duration: float = 0.3
@onready var _fade_rect: ColorRect = %FadeRect


func _ready() -> void:
	_fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE


func fade_to_black() -> void:
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_fade_rect, "color", Color.BLACK, fade_duration)
	await tween.finished


func fade_from_black() -> void:
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_fade_rect, "color", Color(0.0, 0.0, 0.0, 0.0), fade_duration)
	await tween.finished
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

