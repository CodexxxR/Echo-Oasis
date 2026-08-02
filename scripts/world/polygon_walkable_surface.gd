class_name PolygonWalkableSurface
extends Node2D

## A logical walkable floor boundary for flattened interior artwork.

@export var walkable_polygon: PackedVector2Array
@export var foot_probe_offsets: PackedVector2Array = PackedVector2Array([
	Vector2.ZERO,
	Vector2(-6.0, -2.0),
	Vector2(6.0, -2.0),
	Vector2(-5.0, 3.0),
	Vector2(5.0, 3.0),
])


func is_walkable_position(world_position: Vector2) -> bool:
	for probe_offset in foot_probe_offsets:
		var local_probe := to_local(world_position + probe_offset)
		if not Geometry2D.is_point_in_polygon(local_probe, walkable_polygon):
			return false
	return true
