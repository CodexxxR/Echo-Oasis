class_name Player
extends CharacterBody2D

const EDGE_SLIDE_ANGLES := [15.0, 30.0, 45.0, 60.0, 75.0, 85.0]
const EDGE_SLIDE_FRACTIONS := [1.0, 0.5, 0.25]

@export_range(50.0, 400.0, 5.0) var movement_speed: float = 150.0
@export_range(2.0, 24.0, 1.0) var pointer_deadzone: float = 8.0

@onready var _interaction_area: Area2D = %InteractionArea
@onready var _interaction_prompt: InteractionPrompt = %InteractionPrompt
@onready var _visual_root: Node2D = %Visuals
@onready var _character_sprite: Sprite2D = %CharacterSprite
@onready var _foot_shadow: Polygon2D = %FootShadow

var _nearby_interactables: Array[Interactable] = []
var _focused_interactable: Interactable
var _walkable_checker: Callable = Callable()
var _step_time: float = 0.0
var _is_moving: bool = false
var _visual_base_y: float = -22.0
var _pointer_steering_active: bool = false
var _pointer_viewport_position: Vector2 = Vector2.ZERO
var _preferred_slide_sign: float = 1.0


func _ready() -> void:
	_interaction_area.area_entered.connect(_on_interaction_area_entered)
	_interaction_area.area_exited.connect(_on_interaction_area_exited)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT:
			if mouse_event.pressed:
				begin_pointer_steering(mouse_event.position)
			else:
				end_pointer_steering()
	elif event is InputEventMouseMotion and _pointer_steering_active:
		var motion_event := event as InputEventMouseMotion
		update_pointer_steering(motion_event.position)


func _physics_process(delta: float) -> void:
	var keyboard_direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var movement_direction := keyboard_direction
	if keyboard_direction.length_squared() <= 0.001 and _pointer_steering_active:
		movement_direction = _get_pointer_movement_direction()

	velocity = movement_direction * movement_speed
	var start_position := global_position
	if _walkable_checker.is_valid():
		_move_on_walkable_surface(movement_direction * movement_speed * delta)
	else:
		move_and_slide()
	_is_moving = global_position.distance_squared_to(start_position) > 0.001
	if absf(movement_direction.x) > 0.05:
		_character_sprite.flip_h = movement_direction.x < 0.0


func begin_pointer_steering(viewport_position: Vector2) -> void:
	_pointer_viewport_position = viewport_position
	_pointer_steering_active = true


func update_pointer_steering(viewport_position: Vector2) -> void:
	_pointer_viewport_position = viewport_position


func end_pointer_steering() -> void:
	_pointer_steering_active = false


func is_pointer_steering_active() -> bool:
	return _pointer_steering_active


func _get_pointer_movement_direction() -> Vector2:
	var inverse_canvas_transform := get_viewport().get_canvas_transform().affine_inverse()
	var pointer_world_position := inverse_canvas_transform * _pointer_viewport_position
	var pointer_offset := pointer_world_position - global_position
	if pointer_offset.length() <= pointer_deadzone:
		return Vector2.ZERO
	return pointer_offset.normalized()


func set_walkable_checker(checker: Callable) -> void:
	_walkable_checker = checker


func clear_walkable_checker() -> void:
	_walkable_checker = Callable()


func configure_visual_scale(scale_factor: float, base_y: float) -> void:
	_character_sprite.scale = Vector2.ONE * scale_factor
	_visual_base_y = base_y
	_visual_root.position.y = _visual_base_y


func _move_on_walkable_surface(motion: Vector2) -> bool:
	if motion.length_squared() <= 0.0001:
		return false
	if _try_walkable_motion(motion):
		return true

	var motion_length := motion.length()
	var desired_direction := motion / motion_length
	var slide_signs := PackedFloat32Array([_preferred_slide_sign, -_preferred_slide_sign])
	for angle_degrees: float in EDGE_SLIDE_ANGLES:
		for slide_sign: float in slide_signs:
			var slide_direction: Vector2 = desired_direction.rotated(deg_to_rad(angle_degrees * slide_sign))
			for motion_fraction: float in EDGE_SLIDE_FRACTIONS:
				var slide_motion: Vector2 = slide_direction * motion_length * motion_fraction
				if _try_walkable_motion(slide_motion):
					_preferred_slide_sign = slide_sign
					return true
	return false


func _try_walkable_motion(motion: Vector2) -> bool:
	if motion.length_squared() <= 0.0001:
		return false
	var target_position := global_position + motion
	if not bool(_walkable_checker.call(target_position)):
		return false
	if test_move(global_transform, motion):
		return false
	global_position = target_position
	return true


func _process(delta: float) -> void:
	_animate_character(delta)
	_update_focused_interactable()
	if (
		_focused_interactable != null
		and Input.is_action_just_pressed("interact")
		and not _is_scene_transition_running()
	):
		_focused_interactable.interact(self)


func _is_scene_transition_running() -> bool:
	var transition_manager := get_node_or_null("/root/SceneTransitionManager")
	return transition_manager != null and bool(transition_manager.get("is_transitioning"))


func _animate_character(delta: float) -> void:
	if _is_moving:
		_step_time += delta * 11.0
		var stride := sin(_step_time)
		_visual_root.position.y = _visual_base_y - absf(stride) * 2.0
		_visual_root.rotation = clampf(-stride * 0.035, -0.035, 0.035)
		_foot_shadow.scale = Vector2(1.0 + absf(stride) * 0.08, 1.0 + absf(stride) * 0.04)
	else:
		_step_time += delta * 2.0
		_visual_root.position.y = _visual_base_y + sin(_step_time) * 0.35
		_visual_root.rotation = lerp_angle(_visual_root.rotation, 0.0, minf(delta * 9.0, 1.0))
		_foot_shadow.scale = _foot_shadow.scale.lerp(Vector2.ONE, minf(delta * 8.0, 1.0))


func _update_focused_interactable() -> void:
	_nearby_interactables = _nearby_interactables.filter(_is_interactable_valid)
	var nearest: Interactable = null
	var nearest_distance_squared := INF
	for interactable in _nearby_interactables:
		if not interactable.can_interact(self):
			continue
		var distance_squared := global_position.distance_squared_to(interactable.global_position)
		if distance_squared < nearest_distance_squared:
			nearest = interactable
			nearest_distance_squared = distance_squared

	_focused_interactable = nearest
	if _focused_interactable == null:
		_interaction_prompt.hide_prompt()
	else:
		_interaction_prompt.show_prompt("E — %s" % _focused_interactable.get_interaction_prompt())


func _is_interactable_valid(interactable: Interactable) -> bool:
	return is_instance_valid(interactable)


func _on_interaction_area_entered(area: Area2D) -> void:
	if area is Interactable and not _nearby_interactables.has(area):
		_nearby_interactables.append(area as Interactable)


func _on_interaction_area_exited(area: Area2D) -> void:
	if area is Interactable:
		_nearby_interactables.erase(area)
