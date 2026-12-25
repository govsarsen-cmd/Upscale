extends CharacterBody3D
class_name Stepan

var active := true
var hear_radius := 40.0
var move_speed := 4.7
var target: Node3D
var _search_timer := 0.0
var _home_position := Vector3.ZERO
var _last_heard_position := Vector3.ZERO
var _model_time := 0.0
var _head: Node3D
var _torso: Node3D
var _left_arm: Node3D
var _right_arm: Node3D
var _left_leg: Node3D
var _right_leg: Node3D
var _head_rest_rotation := Vector3.ZERO
var _walk_phase := 0.0
var _scaring := false
var _footstep_timer := 0.0

func _ready() -> void:
	add_to_group("stepan")
	_home_position = global_position
	_last_heard_position = global_position
	if not GameState.noise_emitted.is_connected(_on_noise_heard):
		GameState.noise_emitted.connect(_on_noise_heard)
	if not GameState.objective_updated.is_connected(_on_objective_updated):
		GameState.objective_updated.connect(_on_objective_updated)

	var body_shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 2.55
	body_shape.shape = capsule
	body_shape.position.y = 1.26
	add_child(body_shape)
	_build_model()

func _process(delta: float) -> void:
	_model_time += delta
	if _scaring:
		return

	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	var moving := active and horizontal_speed > 0.22
	if moving:
		var running := _search_timer > 0.0
		var animation_rate := 9.2 if running else 5.4
		var intensity := clampf(horizontal_speed / move_speed, 0.18, 1.0)
		_walk_phase += delta * animation_rate
		var stride := sin(_walk_phase)
		var bounce := absf(cos(_walk_phase * 2.0)) * 0.075 * intensity

		_torso.position.y = 1.32 + bounce
		_torso.rotation.x = lerpf(_torso.rotation.x, 0.075 + absf(stride) * 0.06, delta * 9.0)
		_torso.rotation.z = sin(_walk_phase * 0.5) * 0.045
		_head.rotation.x = _head_rest_rotation.x + 0.035 + sin(_walk_phase * 0.5) * 0.045
		_head.rotation.y = sin(_walk_phase * 0.32) * 0.055
		_head.rotation.z = _head_rest_rotation.z + sin(_walk_phase * 0.5) * 0.045
		_left_arm.rotation.x = stride * 0.34 * intensity
		_right_arm.rotation.x = -stride * 0.34 * intensity
		_left_arm.rotation.z = -0.12 - absf(stride) * 0.08
		_right_arm.rotation.z = 0.16 + absf(stride) * 0.08
		_left_leg.rotation.x = -stride * (0.43 if running else 0.29) * intensity
		_right_leg.rotation.x = stride * (0.43 if running else 0.29) * intensity
	else:
		var breath := sin(_model_time * 1.7)
		_torso.position.y = lerpf(_torso.position.y, 1.32 + breath * 0.018, delta * 3.5)
		_torso.rotation.x = lerpf(_torso.rotation.x, sin(_model_time * 0.63) * 0.018, delta * 3.0)
		_torso.rotation.z = lerpf(_torso.rotation.z, sin(_model_time * 0.42) * 0.025, delta * 2.5)
		_head.rotation.x = lerpf(_head.rotation.x, _head_rest_rotation.x + sin(_model_time * 0.39) * 0.035, delta * 2.2)
		_head.rotation.y = lerpf(_head.rotation.y, sin(_model_time * 0.27) * 0.045, delta * 1.8)
		_head.rotation.z = lerpf(_head.rotation.z, _head_rest_rotation.z + sin(_model_time * 0.72) * 0.045, delta * 2.0)
		_left_arm.rotation.x = lerpf(_left_arm.rotation.x, sin(_model_time * 0.8) * 0.045, delta * 2.5)
		_right_arm.rotation.x = lerpf(_right_arm.rotation.x, sin(_model_time * 0.8 + 1.4) * 0.045, delta * 2.5)
		_left_arm.rotation.z = lerpf(_left_arm.rotation.z, -0.12 + sin(_model_time * 0.8) * 0.045, delta * 2.5)
		_right_arm.rotation.z = lerpf(_right_arm.rotation.z, 0.16 + sin(_model_time * 0.8 + 1.4) * 0.055, delta * 2.5)
		_left_leg.rotation.x = lerpf(_left_leg.rotation.x, 0.0, delta * 4.0)
		_right_leg.rotation.x = lerpf(_right_leg.rotation.x, 0.0, delta * 4.0)

func _physics_process(delta: float) -> void:
	if GameState.chapter == 1 and GameState.objective_index >= 3:
		active = true
	if _scaring:
		velocity = Vector3.ZERO
		return
	if not active:
		velocity = Vector3.ZERO
		return

	if target == null:
		target = get_tree().get_first_node_in_group("player") as Node3D
	if target == null:
		return

	if _search_timer > 0.0:
		var to_sound := _last_heard_position - global_position
		to_sound.y = 0.0
		if to_sound.length() > 1.15:
			var direction := to_sound.normalized()
			velocity.x = direction.x * move_speed
			velocity.z = direction.z * move_speed
			rotation.y = atan2(direction.x, direction.z) + PI
		else:
			velocity.x = move_toward(velocity.x, 0.0, move_speed * delta * 2.0)
			velocity.z = move_toward(velocity.z, 0.0, move_speed * delta * 2.0)
			_search_timer -= delta
	else:
		var home_direction := _home_position - global_position
		home_direction.y = 0.0
		if home_direction.length() > 2.5:
			home_direction = home_direction.normalized()
			velocity.x = home_direction.x * 1.15
			velocity.z = home_direction.z * 1.15
			rotation.y = atan2(home_direction.x, home_direction.z) + PI
		else:
			velocity.x = move_toward(velocity.x, 0.0, move_speed * delta)
			velocity.z = move_toward(velocity.z, 0.0, move_speed * delta)

	if not is_on_floor():
		velocity.y -= 9.8 * delta
	else:
		velocity.y = 0.0
	move_and_slide()

	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	if horizontal_speed > 0.9:
		_footstep_timer -= delta
		if _footstep_timer <= 0.0:
			_footstep_timer = 0.46 if _search_timer > 0.0 else 0.78
			var sound_director := get_tree().get_first_node_in_group("sound_director")
			if sound_director != null:
				sound_director.call("play_footstep", global_position, true)
	else:
		_footstep_timer = 0.0

	if not bool(target.get("is_hidden")) and global_position.distance_to(target.global_position) < 1.4 and _search_timer > 0.0:
		_search_timer = 0.0
		_start_grab_scare()

func _start_grab_scare() -> void:
	if _scaring or target == null:
		return
	_scaring = true
	velocity = Vector3.ZERO
	var victim := target
	var toward_victim := victim.global_position - global_position
	toward_victim.y = 0.0
	if toward_victim.length() > 0.01:
		toward_victim = toward_victim.normalized()
		rotation.y = atan2(toward_victim.x, toward_victim.z) + PI
		GameState.show_message("СТЕПАН БРОСАЕТСЯ НА ТЕБЯ!")
		var sound_director := get_tree().get_first_node_in_group("sound_director")
		if sound_director != null:
			sound_director.call("play_stepan_screamer", global_position)
		var game := get_tree().get_first_node_in_group("game")
		if game != null and game.has_method("trigger_scare_flash"):
			game.call("trigger_scare_flash", Color(0.42, 0.008, 0.018))

	victim.set("controls_locked", true)
	var lunge_position := victim.global_position - toward_victim * 0.72
	var attack := create_tween()
	attack.set_parallel(true)
	attack.tween_property(self, "global_position", lunge_position, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	attack.tween_property(_head, "rotation", _head_rest_rotation + Vector3(-0.48, 0.0, 0.0), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	attack.tween_property(_torso, "rotation", Vector3(-0.22, 0.0, 0.0), 0.16)
	attack.tween_property(_left_arm, "rotation", Vector3(-0.3, 0.0, -0.82), 0.16)
	attack.tween_property(_right_arm, "rotation", Vector3(-0.3, 0.0, 0.82), 0.16)
	await attack.finished

	if is_instance_valid(victim):
		victim.set("controls_locked", false)
		victim.call("on_caught")
	_scaring = false

func _on_objective_updated(_objective_text: String) -> void:
	if GameState.chapter == 1 and GameState.objective_index >= 3:
		active = true

func _on_noise_heard(sound_position: Vector3, strength: float, _source: String) -> void:
	if not active or strength < 0.12:
		return
	var distance := global_position.distance_to(sound_position)
	var hearing_distance := hear_radius * clampf(strength, 0.18, 1.0)
	if distance > hearing_distance:
		return
	_last_heard_position = sound_position
	_search_timer = 5.5 if strength >= 0.75 else 3.8

func _build_model() -> void:
	var skin := _material(Color(0.39, 0.34, 0.31), 0.96)
	var skin_light := _material(Color(0.52, 0.44, 0.39), 0.97)
	var skin_shadow := _material(Color(0.12, 0.095, 0.09), 1.0)
	var jersey_blue := _material(Color(0.055, 0.11, 0.27), 0.96)
	var jersey_red := _material(Color(0.43, 0.035, 0.055), 0.95)
	var jersey_dark := _material(Color(0.018, 0.027, 0.07), 1.0)
	var dirty_white := _material(Color(0.68, 0.62, 0.48), 0.98)
	var hair := _material(Color(0.012, 0.011, 0.014), 0.88)
	var claw := _material(Color(0.055, 0.048, 0.045), 0.9)
	var stain := _material(Color(0.16, 0.025, 0.03), 0.98)

	# Narrow torso and neck create a silhouette noticeably taller than Vlad.
	_torso = Node3D.new()
	_torso.name = "CrookedTorso"
	_torso.position = Vector3(0, 1.32, 0)
	add_child(_torso)
	_add_capsule_to(_torso, "Torn football jersey", Vector3(0, 0, 0), 0.265, 0.98, jersey_blue)
	_add_ellipsoid_to(_torso, "Left collapsed shoulder", Vector3(-0.26, 0.35, 0), Vector3(0.25, 0.18, 0.26), jersey_dark)
	_add_ellipsoid_to(_torso, "Right collapsed shoulder", Vector3(0.26, 0.35, 0), Vector3(0.25, 0.18, 0.26), jersey_blue)
	_add_box_to(_torso, "Red jersey stripe 1", Vector3(-0.17, 0.02, -0.245), Vector3(0.055, 0.72, 0.018), jersey_red)
	_add_box_to(_torso, "Red jersey stripe 2", Vector3(-0.04, 0.02, -0.257), Vector3(0.055, 0.72, 0.018), jersey_red)
	_add_box_to(_torso, "Red jersey stripe 3", Vector3(0.09, 0.02, -0.257), Vector3(0.055, 0.72, 0.018), jersey_red)
	_add_box_to(_torso, "Red jersey stripe 4", Vector3(0.21, 0.02, -0.235), Vector3(0.045, 0.72, 0.018), jersey_red)
	_add_box_to(_torso, "Stretched collar", Vector3(0, 0.47, -0.05), Vector3(0.2, 0.055, 0.3), jersey_dark)
	_add_box_to(_torso, "Ripped hem left", Vector3(-0.18, -0.49, -0.05), Vector3(0.16, 0.21, 0.27), jersey_red)
	_add_box_to(_torso, "Ripped hem center", Vector3(0.02, -0.53, -0.06), Vector3(0.13, 0.29, 0.24), jersey_blue)
	_add_box_to(_torso, "Ripped hem right", Vector3(0.2, -0.45, 0.02), Vector3(0.12, 0.18, 0.24), jersey_dark)
	_add_box_to(_torso, "Dark tear across chest", Vector3(-0.08, 0.12, -0.268), Vector3(0.19, 0.035, 0.018), jersey_dark)
	_add_box_to(_torso, "Old stain on shirt", Vector3(0.15, -0.08, -0.269), Vector3(0.1, 0.15, 0.012), stain)

	var jersey_name := Label3D.new()
	jersey_name.text = "MESSI"
	jersey_name.position = Vector3(0, 0.25, -0.285)
	jersey_name.font_size = 30
	jersey_name.pixel_size = 0.008
	jersey_name.modulate = dirty_white.albedo_color
	_torso.add_child(jersey_name)
	var jersey_number := Label3D.new()
	jersey_number.text = "10"
	jersey_number.position = Vector3(0, -0.12, -0.29)
	jersey_number.font_size = 42
	jersey_number.pixel_size = 0.008
	jersey_number.modulate = dirty_white.albedo_color
	_torso.add_child(jersey_number)

	# The neck is too long and bends forward, as if it cannot support the head.
	_add_capsule("Long exposed neck", Vector3(0, 2.02, 0.02), 0.12, 0.55, skin)
	_add_ellipsoid("Throat tendon left", Vector3(-0.085, 1.99, -0.1), Vector3(0.035, 0.33, 0.045), skin_light)
	_add_ellipsoid("Throat tendon right", Vector3(0.085, 1.99, -0.1), Vector3(0.035, 0.33, 0.045), skin_shadow)

	_head = Node3D.new()
	_head.name = "BlindElongatedHead"
	_head.position = Vector3(0.025, 2.47, -0.055)
	_head.rotation_degrees = Vector3(8, 0, -4)
	add_child(_head)
	_head_rest_rotation = _head.rotation
	_add_capsule_to(_head, "Long skull", Vector3(0, 0.12, 0), 0.205, 0.82, skin)
	_add_ellipsoid_to(_head, "Narrow jaw", Vector3(0, -0.17, -0.04), Vector3(0.17, 0.23, 0.18), skin_light)
	_add_ellipsoid_to(_head, "Left cheek bone", Vector3(-0.17, -0.02, -0.11), Vector3(0.075, 0.16, 0.1), skin)
	_add_ellipsoid_to(_head, "Right cheek bone", Vector3(0.17, -0.02, -0.11), Vector3(0.075, 0.16, 0.1), skin)
	_add_ellipsoid_to(_head, "Long nose bridge", Vector3(0, 0.02, -0.205), Vector3(0.055, 0.24, 0.09), skin_light)
	_add_ellipsoid_to(_head, "Nose tip", Vector3(0, -0.13, -0.26), Vector3(0.075, 0.07, 0.09), skin)
	_add_ellipsoid_to(_head, "Left nostril", Vector3(-0.045, -0.17, -0.316), Vector3(0.025, 0.018, 0.012), skin_shadow)
	_add_ellipsoid_to(_head, "Right nostril", Vector3(0.045, -0.17, -0.316), Vector3(0.025, 0.018, 0.012), skin_shadow)

	# Empty, deep eye sockets. No eyeballs or pupils are ever created.
	_add_ellipsoid_to(_head, "Left empty eye socket", Vector3(-0.105, 0.12, -0.181), Vector3(0.078, 0.11, 0.032), skin_shadow)
	_add_ellipsoid_to(_head, "Right empty eye socket", Vector3(0.105, 0.12, -0.181), Vector3(0.078, 0.11, 0.032), skin_shadow)
	_add_ellipsoid_to(_head, "Left socket ridge", Vector3(-0.105, 0.23, -0.17), Vector3(0.095, 0.035, 0.045), skin_light)
	_add_ellipsoid_to(_head, "Right socket ridge", Vector3(0.105, 0.23, -0.17), Vector3(0.095, 0.035, 0.045), skin_light)
	_add_box_to(_head, "Vertical mouth cavity", Vector3(0, -0.255, -0.225), Vector3(0.135, 0.075, 0.035), skin_shadow)
	_add_box_to(_head, "Upper broken teeth", Vector3(0, -0.226, -0.247), Vector3(0.1, 0.018, 0.012), dirty_white)
	for tooth_index in range(4):
		_add_box_to(_head, "Uneven tooth " + str(tooth_index), Vector3(-0.043 + tooth_index * 0.029, -0.275, -0.25), Vector3(0.014, 0.025, 0.012), dirty_white)

	# Tight cropped hair with small irregular locks.
	_add_ellipsoid_to(_head, "Short black crop", Vector3(0, 0.47, 0.015), Vector3(0.22, 0.105, 0.22), hair)
	for lock_index in range(7):
		var lock_x := -0.17 + float(lock_index) * 0.055
		_add_ellipsoid_to(_head, "Uneven hair lock " + str(lock_index), Vector3(lock_x, 0.43 + sin(float(lock_index)) * 0.025, -0.015), Vector3(0.045, 0.095, 0.07), hair)

	# Arms are unusually long, with exposed joints and hands almost at the knees.
	_left_arm = Node3D.new()
	_left_arm.name = "LeftLongArm"
	_left_arm.position = Vector3(-0.36, 1.63, 0)
	add_child(_left_arm)
	_add_capsule_to(_left_arm, "Left upper arm", Vector3(-0.05, -0.38, 0), 0.085, 0.78, skin)
	_add_ellipsoid_to(_left_arm, "Left elbow", Vector3(-0.06, -0.77, -0.01), Vector3(0.09, 0.12, 0.1), skin_shadow)
	_add_capsule_to(_left_arm, "Left forearm", Vector3(-0.08, -1.03, -0.015), 0.065, 0.66, skin_light)
	_add_ellipsoid_to(_left_arm, "Left wrist", Vector3(-0.08, -1.36, -0.02), Vector3(0.07, 0.1, 0.075), skin)
	_add_hand(_left_arm, Vector3(-0.08, -1.49, -0.04), skin, skin_light, claw, -1.0)

	_right_arm = Node3D.new()
	_right_arm.name = "RightLongArm"
	_right_arm.position = Vector3(0.36, 1.62, 0)
	add_child(_right_arm)
	_add_capsule_to(_right_arm, "Right upper arm", Vector3(0.04, -0.4, 0), 0.085, 0.82, skin)
	_add_ellipsoid_to(_right_arm, "Right elbow", Vector3(0.05, -0.82, 0.01), Vector3(0.09, 0.12, 0.1), skin_shadow)
	_add_capsule_to(_right_arm, "Right forearm", Vector3(0.07, -1.1, 0), 0.062, 0.72, skin_light)
	_add_ellipsoid_to(_right_arm, "Right wrist", Vector3(0.07, -1.45, -0.02), Vector3(0.07, 0.1, 0.075), skin)
	_add_hand(_right_arm, Vector3(0.07, -1.58, -0.045), skin, skin_light, claw, 1.0)

	# Hinged legs: the hip pivots allow a visible asymmetrical stalking gait.
	_left_leg = Node3D.new()
	_left_leg.name = "LeftLegPivot"
	_left_leg.position = Vector3(-0.15, 0.84, 0.025)
	add_child(_left_leg)
	_add_capsule_to(_left_leg, "Left thigh", Vector3(0.0, -0.12, 0.0), 0.095, 0.72, jersey_dark)
	_add_capsule_to(_left_leg, "Left shin", Vector3(0.0, -0.52, -0.015), 0.062, 0.52, skin_shadow)
	_add_ellipsoid_to(_left_leg, "Left bare foot", Vector3(0.0, -0.75, -0.095), Vector3(0.11, 0.075, 0.22), claw)

	_right_leg = Node3D.new()
	_right_leg.name = "RightLegPivot"
	_right_leg.position = Vector3(0.15, 0.84, 0.025)
	add_child(_right_leg)
	_add_capsule_to(_right_leg, "Right thigh", Vector3(0.0, -0.12, 0.0), 0.095, 0.72, jersey_dark)
	_add_capsule_to(_right_leg, "Right shin", Vector3(0.0, -0.52, -0.015), 0.062, 0.52, skin_shadow)
	_add_ellipsoid_to(_right_leg, "Right bare foot", Vector3(0.0, -0.75, -0.095), Vector3(0.11, 0.075, 0.22), claw)

func _add_hand(parent: Node3D, palm_position: Vector3, skin: Material, skin_light: Material, claw: Material, direction: float) -> void:
	_add_ellipsoid_to(parent, "Knuckled palm", palm_position, Vector3(0.105, 0.15, 0.07), skin)
	for finger in range(4):
		var offset_x := (float(finger) - 1.5) * 0.052
		var length := 0.22 + (0.025 if finger == 1 else 0.0)
		var finger_position := palm_position + Vector3(offset_x, -length * 0.52, -0.015)
		_add_capsule_to(parent, "Long finger " + str(finger), finger_position, 0.022, length, skin_light)
		_add_cone_to(parent, "Black hooked claw " + str(finger), finger_position + Vector3(0, -length * 0.62, -0.012), 0.035, 0.11, claw, direction)
	var thumb_position := palm_position + Vector3(-0.105 * direction, -0.035, -0.03)
	_add_capsule_to(parent, "Thumb", thumb_position, 0.027, 0.19, skin)
	_add_cone_to(parent, "Thumb claw", thumb_position + Vector3(-0.02 * direction, -0.09, -0.015), 0.03, 0.09, claw, direction)

func _material(color: Color, roughness: float = 0.92) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.roughness = roughness
	return result

func _add_box(label: String, position: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = label
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = material
	mesh.position = position
	add_child(mesh)
	return mesh

func _add_box_to(parent: Node3D, label: String, position: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = label
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = material
	mesh.position = position
	parent.add_child(mesh)
	return mesh

func _add_capsule(label: String, position: Vector3, radius: float, height: float, material: Material) -> MeshInstance3D:
	return _add_capsule_to(self, label, position, radius, height, material)

func _add_capsule_to(parent: Node3D, label: String, position: Vector3, radius: float, height: float, material: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = label
	var capsule := CapsuleMesh.new()
	capsule.radius = radius
	capsule.height = height
	mesh.mesh = capsule
	mesh.material_override = material
	mesh.position = position
	parent.add_child(mesh)
	return mesh

func _add_ellipsoid(label: String, position: Vector3, scale_value: Vector3, material: Material) -> MeshInstance3D:
	return _add_ellipsoid_to(self, label, position, scale_value, material)

func _add_ellipsoid_to(parent: Node3D, label: String, position: Vector3, scale_value: Vector3, material: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = label
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	mesh.mesh = sphere
	mesh.scale = scale_value
	mesh.material_override = material
	mesh.position = position
	parent.add_child(mesh)
	return mesh

func _add_cone_to(parent: Node3D, label: String, position: Vector3, radius: float, height: float, material: Material, bend: float) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = label
	var cone := CylinderMesh.new()
	cone.top_radius = 0.002
	cone.bottom_radius = radius
	cone.height = height
	mesh.mesh = cone
	mesh.material_override = material
	mesh.position = position
	mesh.rotation.z = deg_to_rad(180.0 if bend < 0.0 else -180.0)
	mesh.rotation.x = deg_to_rad(14.0 * bend)
	parent.add_child(mesh)
	return mesh
