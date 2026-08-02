extends Node2D

const MAP_WORLD_SIZE := Vector2(2048.0, 2050.0)
var _brown_container_footprint: PackedVector2Array = PackedVector2Array([
	Vector2(1086.0, 832.0),
	Vector2(1184.0, 804.0),
	Vector2(1280.0, 854.0),
	Vector2(1280.0, 904.0),
	Vector2(1184.0, 956.0),
	Vector2(1086.0, 902.0),
])
var _black_tower_stair_centerline: PackedVector2Array = PackedVector2Array([
	Vector2(900.0, 670.0),
	Vector2(940.0, 660.0),
	Vector2(1000.0, 620.0),
	Vector2(1060.0, 570.0),
	Vector2(1100.0, 540.0),
	Vector2(1120.0, 540.0),
])

@onready var _map_sprite: Sprite2D = %ExteriorMap
@onready var _walkable_surface: WalkableSurface = %WalkableSurface
@onready var _player: Player = %Player


func _ready() -> void:
	_walkable_surface.configure(_map_sprite)
	_walkable_surface.add_blocked_polygon(_brown_container_footprint)
	_walkable_surface.add_walkable_corridor(_black_tower_stair_centerline, 22.0)
	_player.set_walkable_checker(Callable(_walkable_surface, "is_walkable_position"))
	_player.configure_visual_scale(1.65, -22.0)
	_configure_camera()


func _configure_camera() -> void:
	var camera := _player.get_node("Camera2D") as Camera2D
	camera.zoom = Vector2(1.15, 1.15)
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(MAP_WORLD_SIZE.x)
	camera.limit_bottom = int(MAP_WORLD_SIZE.y)
	camera.limit_smoothed = true
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 6.0
	camera.make_current()
