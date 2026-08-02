class_name WalkableSurface
extends Node

## Converts the painted exterior draft into an exact bridge-only movement mask.
## The logic lives outside Player so interiors can continue to use physics walls.

@export var water_color: Color = Color(40.0 / 255.0, 102.0 / 255.0, 110.0 / 255.0, 1.0)
@export_range(0.0, 0.2, 0.005) var water_match_tolerance: float = 0.055
@export var foot_probe_offsets: PackedVector2Array = PackedVector2Array([
	Vector2.ZERO,
	Vector2(-8.0, -2.0),
	Vector2(8.0, -2.0),
	Vector2(-7.0, 3.0),
	Vector2(7.0, 3.0),
])

var _map_sprite: Sprite2D
var _map_image: Image
var _additional_walkable_corridors: Array[Dictionary] = []
var _blocked_polygons: Array[PackedVector2Array] = []


func configure(map_sprite: Sprite2D) -> void:
	_map_sprite = map_sprite
	if _map_sprite.texture == null:
		push_error("WalkableSurface: exterior map sprite has no texture.")
		return
	_map_image = _map_sprite.texture.get_image()


func add_walkable_corridor(centerline: PackedVector2Array, half_width: float) -> void:
	_additional_walkable_corridors.append({
		"centerline": centerline,
		"half_width": half_width,
	})


func add_blocked_polygon(polygon: PackedVector2Array) -> void:
	if polygon.size() >= 3:
		_blocked_polygons.append(polygon)


func is_walkable_position(world_position: Vector2) -> bool:
	if _map_sprite == null or _map_image == null or _map_image.is_empty():
		return false
	for probe_offset in foot_probe_offsets:
		var probe_position := world_position + probe_offset
		if _is_inside_blocked_polygon(probe_position):
			return false
		if _is_inside_additional_corridor(probe_position):
			continue
		var map_position := _map_sprite.to_local(probe_position)
		var pixel := Vector2i(roundi(map_position.x), roundi(map_position.y))
		if not _is_inside_map(pixel):
			return false
		if not _is_dense_walkable_pixel(pixel):
			return false
	return true


func _is_inside_blocked_polygon(world_position: Vector2) -> bool:
	for polygon in _blocked_polygons:
		if Geometry2D.is_point_in_polygon(world_position, polygon):
			return true
	return false


func _is_inside_additional_corridor(world_position: Vector2) -> bool:
	for corridor in _additional_walkable_corridors:
		var centerline: PackedVector2Array = corridor["centerline"]
		var half_width: float = corridor["half_width"]
		for index in range(centerline.size() - 1):
			var closest := Geometry2D.get_closest_point_to_segment(
				world_position,
				centerline[index],
				centerline[index + 1]
			)
			if world_position.distance_squared_to(closest) <= half_width * half_width:
				return true
	return false


func _is_dense_walkable_pixel(pixel: Vector2i) -> bool:
	if not _is_walkable_wood_color(_map_image.get_pixelv(pixel)):
		return false
	var walkable_count := 0
	var sample_count := 0
	for offset_y in range(-5, 6):
		for offset_x in range(-5, 6):
			var sample := pixel + Vector2i(offset_x, offset_y)
			if not _is_inside_map(sample):
				continue
			sample_count += 1
			if _is_walkable_wood_color(_map_image.get_pixelv(sample)):
				walkable_count += 1
	return sample_count > 0 and float(walkable_count) / float(sample_count) >= 0.32


func is_water_position(world_position: Vector2) -> bool:
	if _map_sprite == null or _map_image == null or _map_image.is_empty():
		return false
	var map_position := _map_sprite.to_local(world_position)
	var pixel := Vector2i(roundi(map_position.x), roundi(map_position.y))
	return _is_inside_map(pixel) and _is_water_color(_map_image.get_pixelv(pixel))


func _is_inside_map(pixel: Vector2i) -> bool:
	return pixel.x >= 0 and pixel.y >= 0 and pixel.x < _map_image.get_width() and pixel.y < _map_image.get_height()


func _is_water_color(color: Color) -> bool:
	var color_delta := Vector3(
		color.r - water_color.r,
		color.g - water_color.g,
		color.b - water_color.b
	)
	return color_delta.length() <= water_match_tolerance


func _is_walkable_wood_color(color: Color) -> bool:
	if color.a < 0.5 or _is_water_color(color):
		return false

	var orange_plank := color.r >= 0.34 and color.r <= 0.92 and color.g >= 0.15 and color.g <= 0.64 and color.b <= 0.28
	var dark_plank_edge := color.r >= 0.16 and color.r <= 0.45 and color.g >= 0.08 and color.g <= 0.32 and color.b <= 0.20
	var red_container := color.r > 0.55 and color.g < 0.32 and color.b < 0.18
	var blue_container := color.b > 0.45 and color.r < 0.22
	var green_container := color.g > 0.32 and color.r < 0.42 and color.b < 0.34
	var brown_container := color.r >= 0.38 and color.r <= 0.65 and color.g >= 0.16 and color.g <= 0.36 and color.b >= 0.10 and color.b <= 0.30

	return (orange_plank or dark_plank_edge) and not red_container and not blue_container and not green_container and not brown_container
