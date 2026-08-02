extends SceneTree

var _failures: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_check_all_requested_scenes_load()
	_check_viewport_configuration()
	var packed_main := load("res://scenes/Main.tscn") as PackedScene
	_check(packed_main != null, "Main.tscn loads as a PackedScene")
	if packed_main == null:
		_finish()
		return

	var main := packed_main.instantiate()
	root.add_child(main)
	current_scene = main
	await process_frame
	await physics_frame

	var manager := root.get_node_or_null("SceneTransitionManager")
	_check(manager != null, "SceneTransitionManager autoload is present")
	_check(root.get_node_or_null("GameSession") != null, "GameSession autoload is present")
	if manager == null:
		_finish()
		return

	var exterior := main.get_node_or_null("SceneContainer/ExteriorWorld")
	_check(exterior != null, "Configured main scene starts in ExteriorWorld")
	if exterior == null:
		_finish()
		return

	var player := exterior.find_child("Player", true, false) as CharacterBody2D
	_check(player != null, "ExteriorWorld contains a CharacterBody2D Player")
	if player == null:
		_finish()
		return

	var walkable_surface := exterior.find_child("WalkableSurface", true, false) as WalkableSurface
	_check(walkable_surface != null, "ExteriorWorld contains a bridge walkability mask")
	if walkable_surface != null:
		_check(walkable_surface.is_walkable_position(player.global_position), "Exterior start is on the bridge")
		_check(walkable_surface.is_water_position(Vector2(100.0, 100.0)), "Water is identified from the reference map")
		_check(not walkable_surface.is_walkable_position(Vector2(100.0, 100.0)), "Water is not walkable")
		_check_black_tower_stairs(walkable_surface)
	_check_camera(player, Vector2(1.15, 1.15), Vector2i(2048, 2050), "exterior")
	_check_player_scale_and_markers(player, exterior)
	if walkable_surface != null:
		_check_container_entries(exterior, walkable_surface)
		_check_brown_container_footprint(walkable_surface)
	await _check_hold_pointer_steering(player)
	if walkable_surface != null:
		await _check_diagonal_bridge_edge_glide(player, walkable_surface)

	await _check_movement(player, "move_right", Vector2.RIGHT, "exterior before transition")
	await _check_walk_animation(player)
	if walkable_surface != null:
		await _check_bridge_boundary(player, walkable_surface)
	var control_room_door := exterior.find_child("ControlRoomDoor", true, false) as Area2D
	await _check_control_room_last_step_prompt(player, control_room_door)
	await _use_nearby_door(player, control_room_door, Vector2(-60.0, 35.0))
	await _wait_for_transition(manager)

	var control_room := main.get_node_or_null("SceneContainer/ControlRoom")
	_check(control_room != null, "Exterior door loads ControlRoom")
	if control_room == null:
		_finish()
		return
	player = control_room.find_child("Player", true, false) as CharacterBody2D
	_check_spawn(player, control_room, &"ControlRoomEntrance")
	_check_camera(player, Vector2(1.25, 1.25), Vector2i(1024, 1025), "control room")
	var floor_surface := control_room.find_child("FloorSurface", true, false) as PolygonWalkableSurface
	_check(floor_surface != null, "Control Room uses an isometric floor boundary")
	if floor_surface != null:
		_check(floor_surface.is_walkable_position(player.global_position), "Control Room entrance is on the floor")
		_check(not floor_surface.is_walkable_position(Vector2(600.0, 450.0)), "Control Room wall is not walkable")
		_check(not floor_surface.is_walkable_position(Vector2(345.0, 690.0)), "Lever-side wall seam is not walkable")
		_check(floor_surface.is_walkable_position(Vector2(345.0, 720.0)), "Wall-side lever passage remains walkable")
		await _check_room_wall_boundary(player, floor_surface)
	await _check_control_panel_prompt(player, control_room)
	await _check_interior_obstacles(player, control_room)
	await _check_movement(player, "move_left", Vector2.LEFT, "control room")
	await _use_nearby_door(player, control_room.find_child("ExitDoor", true, false) as Area2D)
	await _wait_for_transition(manager)

	exterior = main.get_node_or_null("SceneContainer/ExteriorWorld")
	_check(exterior != null, "Control-room exit returns to ExteriorWorld")
	if exterior == null:
		_finish()
		return
	player = exterior.find_child("Player", true, false) as CharacterBody2D
	_check_spawn(player, exterior, &"ExteriorEntrance")
	await _check_movement(player, "move_left", Vector2.LEFT, "exterior after transitions")

	var game_session := root.get_node("GameSession")
	_check(game_session.get("current_scene_path") == "res://scenes/ExteriorWorld.tscn", "GameSession current scene is updated")
	_check(game_session.get("previous_scene_path") == "res://scenes/ControlRoom.tscn", "GameSession previous scene is updated")
	_check(game_session.get("last_spawn_id") == &"ExteriorEntrance", "GameSession spawn ID is updated")
	_finish()


func _check_all_requested_scenes_load() -> void:
	var scene_paths: PackedStringArray = [
		"res://scenes/Main.tscn",
		"res://scenes/ExteriorWorld.tscn",
		"res://scenes/ControlRoom.tscn",
		"res://scenes/Player.tscn",
		"res://scenes/TransitionOverlay.tscn",
		"res://scenes/InteractionPrompt.tscn",
		"res://scenes/SceneDoor.tscn",
		"res://scenes/ContainerEntry.tscn",
	]
	for scene_path in scene_paths:
		_check(load(scene_path) is PackedScene, "%s loads" % scene_path.get_file())


func _check_viewport_configuration() -> void:
	_check(ProjectSettings.get_setting("display/window/size/viewport_width") == 1280, "Viewport width is 1280")
	_check(ProjectSettings.get_setting("display/window/size/viewport_height") == 720, "Viewport height is 720")
	_check(ProjectSettings.get_setting("display/window/stretch/aspect") == "expand", "Viewport uses expanding aspect")


func _check_black_tower_stairs(walkable_surface: WalkableSurface) -> void:
	var stair_path: PackedVector2Array = PackedVector2Array([
		Vector2(900.0, 670.0),
		Vector2(940.0, 660.0),
		Vector2(1000.0, 620.0),
		Vector2(1060.0, 590.0),
		Vector2(1100.0, 540.0),
		Vector2(1120.0, 540.0),
	])
	var entire_route_walkable := true
	for point in stair_path:
		if not walkable_surface.is_walkable_position(point):
			entire_route_walkable = false
	_check(entire_route_walkable, "Black control-room tower stairs are walkable")
	_check(not walkable_surface.is_walkable_position(Vector2(1170.0, 550.0)), "Water beside the tower landing is blocked")
	_check(not walkable_surface.is_walkable_position(Vector2(1130.0, 600.0)), "Thin stair support pipes are not walkable")
	_check(not walkable_surface.is_walkable_position(Vector2(1200.0, 440.0)), "Control tower building surface is not walkable")


func _check_player_scale_and_markers(player: CharacterBody2D, exterior: Node) -> void:
	var sprite := player.find_child("CharacterSprite", true, false) as Sprite2D
	_check(sprite != null and sprite.scale.x <= 1.65, "Character is narrower than the bridge")
	var door := exterior.find_child("ControlRoomDoor", true, false)
	_check(door != null and door.global_position.is_equal_approx(Vector2(1180.0, 505.0)), "Control Room interaction is anchored beyond the last tower step")
	_check(door != null and door.find_child("Marker", true, false) == null, "Door has no persistent translucent world marker")


func _check_container_entries(exterior: Node, walkable_surface: WalkableSurface) -> void:
	var expected_entries: Dictionary = {
		"NorthwestRedContainerEntry": Vector2(624.0, 805.0),
		"GreenContainerEntry": Vector2(715.0, 1040.0),
		"BlueContainerEntry": Vector2(1336.0, 766.0),
		"BrownContainerWestEntry": Vector2(1102.0, 847.0),
		"BrownContainerEastEntry": Vector2(1264.0, 909.0),
		"EastRedContainerEntry": Vector2(1179.0, 1180.0),
		"SouthRedContainerEntry": Vector2(679.0, 1331.0),
	}
	var found_entries := 0
	for entry_name: String in expected_entries:
		var entry := exterior.find_child(entry_name, true, false) as Interactable
		if entry == null:
			continue
		found_entries += 1
		_check(not entry is SceneDoor, "%s is a non-transitioning placeholder" % entry_name)
		_check(entry.get_interaction_prompt() == "Enter Container (Not available right now)", "%s uses the container placeholder prompt" % entry_name)
		var expected_position: Vector2 = expected_entries[entry_name]
		_check(entry.global_position.is_equal_approx(expected_position), "%s matches the marked main-scene.png entrance" % entry_name)
		_check(_has_walkable_approach(walkable_surface, entry.global_position), "%s has a reachable bridge approach" % entry_name)
	_check(found_entries == 7, "Six containers expose seven entry prompts because the brown container has two entrances")


func _has_walkable_approach(walkable_surface: WalkableSurface, anchor: Vector2) -> bool:
	for offset_y in range(-72, 73, 8):
		for offset_x in range(-72, 73, 8):
			var offset := Vector2(float(offset_x), float(offset_y))
			if offset.length() <= 72.0 and walkable_surface.is_walkable_position(anchor + offset):
				return true
	return false


func _check_brown_container_footprint(walkable_surface: WalkableSurface) -> void:
	var footprint_samples: PackedVector2Array = PackedVector2Array([
		Vector2(1120.0, 850.0),
		Vector2(1184.0, 820.0),
		Vector2(1248.0, 860.0),
		Vector2(1248.0, 900.0),
		Vector2(1184.0, 930.0),
		Vector2(1120.0, 890.0),
	])
	var entire_footprint_blocked := true
	for sample in footprint_samples:
		entire_footprint_blocked = entire_footprint_blocked and not walkable_surface.is_walkable_position(sample)
	_check(entire_footprint_blocked, "Central brown container footprint is not walkable")


func _check_hold_pointer_steering(player: Player) -> void:
	var start_position := player.global_position
	var canvas_transform := player.get_viewport().get_canvas_transform()
	var pointer_position := canvas_transform * start_position + Vector2(120.0, 0.0)
	var press_event := InputEventMouseButton.new()
	press_event.button_index = MOUSE_BUTTON_LEFT
	press_event.position = pointer_position
	press_event.pressed = true
	player._input(press_event)
	for _frame in range(18):
		await physics_frame
	_check(player.global_position.x - start_position.x > 18.0, "Holding left mouse moves the player toward the pointer")
	_check(player.is_pointer_steering_active(), "Pointer steering remains active while left mouse is held")
	canvas_transform = player.get_viewport().get_canvas_transform()
	var motion_event := InputEventMouseMotion.new()
	motion_event.position = canvas_transform * player.global_position + Vector2(0.0, 120.0)
	player._input(motion_event)
	var redirected_start := player.global_position
	for _frame in range(10):
		await physics_frame
	_check(player.global_position.y > redirected_start.y, "Held-mouse steering follows the pointer as it moves")

	var keyboard_start := player.global_position
	Input.action_press(&"move_left")
	for _frame in range(6):
		await physics_frame
	Input.action_release(&"move_left")
	await physics_frame
	_check(player.global_position.x < keyboard_start.x, "Keyboard movement takes priority while left mouse is held")

	var release_event := InputEventMouseButton.new()
	release_event.button_index = MOUSE_BUTTON_LEFT
	release_event.position = pointer_position
	release_event.pressed = false
	player._input(release_event)
	var release_position := player.global_position
	for _frame in range(6):
		await physics_frame
	_check(not player.is_pointer_steering_active(), "Releasing left mouse stops pointer steering")
	_check(player.global_position.distance_to(release_position) < 0.5, "Player stops when left mouse is released")
	player.global_position = start_position
	await physics_frame


func _check_diagonal_bridge_edge_glide(player: Player, walkable_surface: WalkableSurface) -> void:
	var original_position := player.global_position
	var edge_position := Vector2(800.0, 1430.0)
	var edge_actions: PackedStringArray = ["move_left", "move_down", "move_right"]
	for action_name in edge_actions:
		player.global_position = edge_position
		await physics_frame
		var action_start := player.global_position
		var remained_walkable := true
		Input.action_press(StringName(action_name))
		for _frame in range(14):
			await physics_frame
			remained_walkable = remained_walkable and walkable_surface.is_walkable_position(player.global_position)
		Input.action_release(StringName(action_name))
		await physics_frame
		_check(player.global_position.distance_to(action_start) > 2.0, "%s glides along the diagonal bridge edge instead of sticking" % action_name)
		_check(remained_walkable, "%s edge glide remains on the bridge" % action_name)

	player.global_position = edge_position
	var camera := player.find_child("Camera2D", true, false) as Camera2D
	if camera != null:
		camera.reset_smoothing()
	await process_frame
	var canvas_transform := player.get_viewport().get_canvas_transform()
	var pointer_position := canvas_transform * edge_position + Vector2(100.0, 100.0)
	var press_event := InputEventMouseButton.new()
	press_event.button_index = MOUSE_BUTTON_LEFT
	press_event.position = pointer_position
	press_event.pressed = true
	player._input(press_event)
	var pointer_start := player.global_position
	var pointer_remained_walkable := true
	for _frame in range(16):
		await physics_frame
		pointer_remained_walkable = pointer_remained_walkable and walkable_surface.is_walkable_position(player.global_position)
	var release_event := InputEventMouseButton.new()
	release_event.button_index = MOUSE_BUTTON_LEFT
	release_event.position = pointer_position
	release_event.pressed = false
	player._input(release_event)
	_check(player.global_position.distance_to(pointer_start) > 2.0, "Held-mouse movement glides along the diagonal bridge edge")
	_check(pointer_remained_walkable, "Held-mouse edge glide remains on the bridge")
	player.global_position = original_position
	await physics_frame


func _check_control_room_last_step_prompt(player: CharacterBody2D, door: Area2D) -> void:
	_check(door != null, "Control Room doorway exists for last-step proximity check")
	if door == null:
		return
	player.global_position = Vector2(1100.0, 540.0)
	for _frame in range(3):
		await physics_frame
		await process_frame
	_check(player.get("_focused_interactable") != door, "Control Room prompt stays hidden before the last tower step")
	player.global_position = Vector2(1120.0, 540.0)
	for _frame in range(3):
		await physics_frame
		await process_frame
	_check(player.get("_focused_interactable") == door, "Control Room prompt appears on the last tower step")


func _check_walk_animation(player: CharacterBody2D) -> void:
	var visuals := player.find_child("Visuals", true, false) as Node2D
	_check(visuals != null, "Player has an animatable visual root")
	if visuals == null:
		return
	var lowest_visual_y := visuals.position.y
	Input.action_press(&"move_right")
	for _frame in range(12):
		await process_frame
		lowest_visual_y = minf(lowest_visual_y, visuals.position.y)
	Input.action_release(&"move_right")
	await physics_frame
	_check(lowest_visual_y < -22.5, "Walking applies visible vertical bob animation")


func _check_camera(player: CharacterBody2D, expected_zoom: Vector2, expected_limit: Vector2i, context: String) -> void:
	var camera := player.get_node_or_null("Camera2D") as Camera2D
	_check(camera != null, "%s camera exists" % context.capitalize())
	if camera == null:
		return
	_check(camera.position.is_zero_approx(), "%s camera is centered on the player's feet" % context.capitalize())
	_check(camera.zoom.is_equal_approx(expected_zoom), "%s camera uses the intended zoom" % context.capitalize())
	_check(camera.limit_right == expected_limit.x and camera.limit_bottom == expected_limit.y, "%s camera stays inside scene bounds" % context.capitalize())


func _check_movement(player: CharacterBody2D, action: StringName, expected_direction: Vector2, context: String) -> void:
	var start_position := player.global_position
	Input.action_press(action)
	for _frame in range(8):
		await physics_frame
	Input.action_release(action)
	await physics_frame
	var displacement := player.global_position - start_position
	_check(displacement.dot(expected_direction) > 1.0, "Movement works in %s" % context)


func _check_bridge_boundary(player: CharacterBody2D, walkable_surface: WalkableSurface) -> void:
	var start_position := player.global_position
	var remained_walkable := true
	Input.action_press(&"move_right")
	for _frame in range(90):
		await physics_frame
		if not walkable_surface.is_walkable_position(player.global_position):
			remained_walkable = false
	Input.action_release(&"move_right")
	await physics_frame
	var travelled := player.global_position.distance_to(start_position)
	_check(remained_walkable, "Player remains on bridge pixels while pushing toward water")
	_check(travelled < 100.0, "Bridge edge stops the player before entering water")


func _check_room_wall_boundary(player: CharacterBody2D, floor_surface: PolygonWalkableSurface) -> void:
	player.global_position = Vector2(700.0, 600.0)
	var start_position := player.global_position
	var remained_on_floor := true
	Input.action_press(&"move_up")
	for _frame in range(90):
		await physics_frame
		if not floor_surface.is_walkable_position(player.global_position):
			remained_on_floor = false
	Input.action_release(&"move_up")
	await physics_frame
	_check(remained_on_floor, "Player remains inside the Control Room floor polygon")
	_check(player.global_position.distance_to(start_position) < 120.0, "Wall boundary stops movement before wall artwork")


func _check_control_panel_prompt(player: CharacterBody2D, control_room: Node) -> void:
	var control_panel := control_room.find_child("ControlPanel", true, false) as Interactable
	_check(control_panel != null, "Control Room wall panel interactable exists")
	if control_panel == null:
		return
	var panel_shape := control_panel.find_child("CollisionShape2D", true, false) as CollisionShape2D
	var rectangle: RectangleShape2D = null
	if panel_shape != null:
		rectangle = panel_shape.shape as RectangleShape2D
	_check(rectangle != null and rectangle.size.y >= 180.0, "Control panel proximity reaches from the wall artwork to the floor")
	player.global_position = Vector2(600.0, 620.0)
	for _frame in range(3):
		await physics_frame
		await process_frame
	_check(player.get("_focused_interactable") == control_panel, "Control panel prompt appears when approaching its wall")


func _check_interior_obstacles(player: CharacterBody2D, control_room: Node) -> void:
	var sprite := player.find_child("CharacterSprite", true, false) as Sprite2D
	_check(sprite != null and sprite.scale.is_equal_approx(Vector2(2.25, 2.25)), "Interior player uses the larger room scale")
	_check(control_room.find_child("Shoes", true, false) is CollisionShape2D, "Shoes have collision")
	_check(control_room.find_child("SignalLeverArm", true, false) == null, "Overhead signal lever arm does not block movement")
	_check(control_room.find_child("SignalLeverConsole", true, false) is CollisionShape2D, "Signal lever console has collision")
	var lever := control_room.find_child("SignalLever", true, false) as Area2D
	_check(lever is Interactable, "Signal lever is a reusable interactable")
	var foreground := control_room.find_child("SignalLeverForeground", true, false) as Node2D
	_check(foreground != null and foreground.position.y > 650.0, "Signal lever has a foreground occlusion layer")
	var arm_occluder := control_room.find_child("LeverArmOccluder", true, false) as Sprite2D
	_check(
		arm_occluder != null
		and arm_occluder.region_rect.position.x >= 326.0
		and arm_occluder.region_rect.end.x <= 382.0,
		"Lever foreground excludes the wall cable and cable coil"
	)

	player.global_position = Vector2(250.0, 805.0)
	await physics_frame
	var shoes_start := player.global_position
	Input.action_press(&"move_up")
	for _frame in range(40):
		await physics_frame
	Input.action_release(&"move_up")
	await physics_frame
	_check(player.global_position.distance_to(shoes_start) < 45.0, "Shoes stop the player instead of being walked over")

	player.global_position = Vector2(355.0, 720.0)
	await physics_frame
	var lever_start := player.global_position
	Input.action_press(&"move_down")
	for _frame in range(40):
		await physics_frame
	Input.action_release(&"move_down")
	await physics_frame
	_check(player.global_position.distance_to(lever_start) < 55.0, "Signal lever stops the player instead of being walked over")

	player.global_position = Vector2(345.0, 720.0)
	await physics_frame
	var passage_start := player.global_position
	Input.action_press(&"move_right")
	for _frame in range(45):
		await physics_frame
	Input.action_release(&"move_right")
	await physics_frame
	_check(player.global_position.x - passage_start.x > 70.0, "Player can cross behind the overhead lever arm")
	player.global_position = Vector2(410.0, 915.0)
	await physics_frame


func _use_nearby_door(player: CharacterBody2D, door: Area2D, approach_offset: Vector2 = Vector2(0.0, 48.0)) -> void:
	_check(door != null, "Expected SceneDoor exists")
	if door == null:
		return
	player.global_position = door.global_position + approach_offset
	for _frame in range(3):
		await physics_frame
		await process_frame
	var focused: Variant = player.get("_focused_interactable")
	_check(focused == door, "Player selects the nearby door as its sole interaction target")
	var prompt_panel := player.find_child("Panel", true, false) as Control
	_check(prompt_panel != null and prompt_panel.visible, "Nearby door displays the interaction prompt")
	_check(prompt_panel != null and prompt_panel.size.x <= 260.0, "Interaction bubble remains compact")
	var bubble := player.find_child("Bubble", true, false) as Node2D
	_check(bubble != null and bubble.scale.x > 0.8 and bubble.scale.x <= 1.01, "Interaction bubble uses a scale-in animation")
	if focused != null:
		focused.call("interact", player)


func _wait_for_transition(manager: Node) -> void:
	var deadline := Time.get_ticks_msec() + 5000
	while bool(manager.get("is_transitioning")) and Time.get_ticks_msec() < deadline:
		await process_frame
	_check(not bool(manager.get("is_transitioning")), "Fade transition completes without becoming stuck")


func _check_spawn(player: CharacterBody2D, world: Node, spawn_id: StringName) -> void:
	_check(player != null, "Destination scene contains a Player")
	var spawn := world.find_child(String(spawn_id), true, false) as Marker2D
	_check(spawn != null, "Destination spawn '%s' exists" % spawn_id)
	if player != null and spawn != null:
		_check(player.global_position.is_equal_approx(spawn.global_position), "Player appears at '%s'" % spawn_id)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		push_error("FAIL: %s" % message)
		_failures.append(message)


func _finish() -> void:
	if _failures.is_empty():
		print("PHASE 1 SMOKE TEST PASSED")
		quit(0)
	else:
		print("PHASE 1 SMOKE TEST FAILED: %d check(s)" % _failures.size())
		quit(1)
