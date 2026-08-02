extends Node2D

const ROOM_SIZE := Vector2(1024.0, 1025.0)

@onready var _player: Player = %Player
@onready var _floor_surface: PolygonWalkableSurface = %FloorSurface


func _ready() -> void:
	_player.set_walkable_checker(Callable(_floor_surface, "is_walkable_position"))
	_player.configure_visual_scale(2.25, -29.0)
	var camera := _player.get_node("Camera2D") as Camera2D
	camera.zoom = Vector2(1.25, 1.25)
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(ROOM_SIZE.x)
	camera.limit_bottom = int(ROOM_SIZE.y)
	camera.limit_smoothed = true
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 6.0
	camera.make_current()
