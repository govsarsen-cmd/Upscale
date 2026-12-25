extends CharacterBody3D
class_name TeshevlePlayer

const WALK_SPEED := 4.0
const SPRINT_SPEED := 6.6
const CROUCH_SPEED := 1.85
const JUMP_SPEED := 5.25
const STANDING_HEIGHT := 1.8
const CROUCH_HEIGHT := 1.08
const MOUSE_SENSITIVITY := 0.0022

var camera: Camera3D
var flashlight: SpotLight3D
var viewmodel_root: Node3D
var _viewmodel_base_position: Vector3 = Vector3(0.34, -0.31, -0.44)
var _viewmodel_base_rotation: Vector3 = Vector3.ZERO
var _viewmodel_bob_time: float = 0.0
var _flashlight_lens_material: StandardMaterial3D
var _flashlight_flicker_timer := 0.0
var _flashlight_flicker_off := false
var _flashlight_visual_time := 0.0
var _flashlight_last_enabled := true
var _viewmodel_sway := Vector2.ZERO
var interaction_ray: RayCast3D
var noise_level := 0.0
var movement_state := "ТИХО"
var crouching := false
var is_hidden := false
var controls_locked := false
var _noise_tick := 0.0
var _noise_boost := 0.0
var _noise_boost_timer := 0.0
var _noise_burst_state := "ТИХО"
var _jump_key_was_down := false
var _target_camera_height := 1.58
var gravity := 9.8
var _body_capsule: CapsuleShape3D
var _body_collision: CollisionShape3D
var _hide_objective_elapsed := 0.0
var _hide_objective_completed := false
var _footstep_audio_timer := 0.0

func _ready() -> void:
	add_to_group("player")
	_body_collision = CollisionShape3D.new()
	_body_capsule = CapsuleShape3D.new()
	_body_capsule.radius = 0.35
	_body_capsule.height = STANDING_HEIGHT
	_body_collision.shape = _body_capsule
	_body_collision.position.y = STANDING_HEIGHT * 0.5
	add_child(_body_collision)

	camera = Camera3D.new()
	camera.position = Vector3(0, _target_camera_height, 0)
	camera.current = true
	add_child(camera)

	_create_flashlight_viewmodel()

	interaction_ray = RayCast3D.new()
	interaction_ray.target_position = Vector3(0, 0, -3.2)
	interaction_ray.collision_mask = 1
	interaction_ray.collide_with_areas = true
	interaction_ray.enabled = true
	camera.add_child(interaction_ray)

func _create_flashlight_viewmodel() -> void:
	viewmodel_root = Node3D.new()
	viewmodel_root.name = "FlashlightViewModel"
	viewmodel_root.position = _viewmodel_base_position
	viewmodel_root.rotation = _viewmodel_base_rotation
	camera.add_child(viewmodel_root)

	var sleeve_mesh := CapsuleMesh.new()
	sleeve_mesh.radius = 0.105
	sleeve_mesh.height = 0.66
	sleeve_mesh.radial_segments = 12
	sleeve_mesh.rings = 4
	var sleeve_material := StandardMaterial3D.new()
	sleeve_material.albedo_color = Color(0.105, 0.12, 0.13)
	sleeve_material.roughness = 0.94
	_add_viewmodel_part("ArmSleeve", sleeve_mesh, sleeve_material, Vector3(0.08, -0.16, 0.12), Vector3(-22, 0, 30))

	var cuff_mesh := CylinderMesh.new()
	cuff_mesh.top_radius = 0.108
	cuff_mesh.bottom_radius = 0.108
	cuff_mesh.height = 0.075
	cuff_mesh.radial_segments = 12
	var cuff_material := StandardMaterial3D.new()
	cuff_material.albedo_color = Color(0.045, 0.052, 0.058)
	cuff_material.roughness = 0.88
	_add_viewmodel_part("SleeveCuff", cuff_mesh, cuff_material, Vector3(-0.065, 0.085, -0.035), Vector3(-22, 0, 30))

	# Hand is built from a tapered palm and separate curled fingers instead of one oversized sphere.
	var hand_mesh := CapsuleMesh.new()
	hand_mesh.radius = 0.057
	hand_mesh.height = 0.17
	hand_mesh.radial_segments = 12
	hand_mesh.rings = 4
	var hand_material := StandardMaterial3D.new()
	hand_material.albedo_color = Color(0.35, 0.235, 0.19)
	hand_material.roughness = 0.9
	_add_viewmodel_part("HandPalm", hand_mesh, hand_material, Vector3(-0.13, 0.135, -0.205), Vector3(90, 0, -8), Vector3(1.0, 0.94, 0.9))

	var finger_mesh := CapsuleMesh.new()
	finger_mesh.radius = 0.016
	finger_mesh.height = 0.095
	finger_mesh.radial_segments = 8
	finger_mesh.rings = 3
	for finger_index in range(4):
		var finger_depth := -0.285 - float(finger_index) * 0.047
		_add_viewmodel_part("GripFinger" + str(finger_index + 1), finger_mesh, hand_material, Vector3(-0.13, 0.094, finger_depth), Vector3(0, 0, 90))

	var thumb_mesh := CapsuleMesh.new()
	thumb_mesh.radius = 0.019
	thumb_mesh.height = 0.105
	thumb_mesh.radial_segments = 8
	thumb_mesh.rings = 3
	_add_viewmodel_part("GripThumb", thumb_mesh, hand_material, Vector3(-0.055, 0.163, -0.325), Vector3(18, 0, -28), Vector3(0.82, 1.0, 1.0))

	var flashlight_body_mesh := CylinderMesh.new()
	flashlight_body_mesh.top_radius = 0.043
	flashlight_body_mesh.bottom_radius = 0.047
	flashlight_body_mesh.height = 0.39
	flashlight_body_mesh.radial_segments = 16
	var flashlight_body_material := StandardMaterial3D.new()
	flashlight_body_material.albedo_color = Color(0.055, 0.065, 0.072)
	flashlight_body_material.metallic = 0.72
	flashlight_body_material.roughness = 0.34
	_add_viewmodel_part("FlashlightBody", flashlight_body_mesh, flashlight_body_material, Vector3(-0.13, 0.14, -0.37), Vector3(90, 0, 0))

	var grip_band_mesh := CylinderMesh.new()
	grip_band_mesh.top_radius = 0.049
	grip_band_mesh.bottom_radius = 0.049
	grip_band_mesh.height = 0.018
	grip_band_mesh.radial_segments = 16
	var grip_material := StandardMaterial3D.new()
	grip_material.albedo_color = Color(0.018, 0.022, 0.025)
	grip_material.roughness = 0.96
	for band_index in range(4):
		_add_viewmodel_part("GripBand" + str(band_index), grip_band_mesh, grip_material, Vector3(-0.13, 0.14, -0.27 - float(band_index) * 0.045), Vector3(90, 0, 0))

	var switch_mesh := SphereMesh.new()
	switch_mesh.radius = 0.018
	switch_mesh.height = 0.036
	switch_mesh.radial_segments = 10
	switch_mesh.rings = 4
	var switch_material := StandardMaterial3D.new()
	switch_material.albedo_color = Color(0.22, 0.035, 0.025)
	switch_material.metallic = 0.25
	switch_material.roughness = 0.42
	_add_viewmodel_part("FlashlightPowerSwitch", switch_mesh, switch_material, Vector3(-0.13, 0.187, -0.31), Vector3.ZERO, Vector3(1.0, 0.65, 1.0))

	var bezel_mesh := CylinderMesh.new()
	bezel_mesh.top_radius = 0.067
	bezel_mesh.bottom_radius = 0.067
	bezel_mesh.height = 0.055
	bezel_mesh.radial_segments = 20
	var bezel_material := StandardMaterial3D.new()
	bezel_material.albedo_color = Color(0.12, 0.14, 0.15)
	bezel_material.metallic = 0.86
	bezel_material.roughness = 0.25
	_add_viewmodel_part("FlashlightBezel", bezel_mesh, bezel_material, Vector3(-0.13, 0.14, -0.555), Vector3(90, 0, 0))

	var inner_ring_mesh := CylinderMesh.new()
	inner_ring_mesh.top_radius = 0.056
	inner_ring_mesh.bottom_radius = 0.056
	inner_ring_mesh.height = 0.018
	inner_ring_mesh.radial_segments = 20
	var inner_ring_material := StandardMaterial3D.new()
	inner_ring_material.albedo_color = Color(0.025, 0.03, 0.035)
	inner_ring_material.metallic = 0.78
	inner_ring_material.roughness = 0.3
	_add_viewmodel_part("FlashlightInnerRing", inner_ring_mesh, inner_ring_material, Vector3(-0.13, 0.14, -0.584), Vector3(90, 0, 0))

	var lens_mesh := CylinderMesh.new()
	lens_mesh.top_radius = 0.051
	lens_mesh.bottom_radius = 0.051
	lens_mesh.height = 0.012
	lens_mesh.radial_segments = 20
	_flashlight_lens_material = StandardMaterial3D.new()
	_flashlight_lens_material.albedo_color = Color(0.44, 0.53, 0.60)
	_flashlight_lens_material.roughness = 0.16
	_flashlight_lens_material.emission_enabled = false
	_flashlight_lens_material.emission = Color(0.72, 0.86, 1.0)
	_flashlight_lens_material.emission_energy_multiplier = 1.8
	_add_viewmodel_part("FlashlightLens", lens_mesh, _flashlight_lens_material, Vector3(-0.13, 0.14, -0.59), Vector3(90, 0, 0))

	flashlight = SpotLight3D.new()
	flashlight.name = "FlashlightBeam"
	flashlight.position = Vector3(-0.13, 0.14, -0.615)
	flashlight.rotation_degrees = Vector3(-3, 0, 0)
	flashlight.light_color = Color(0.86, 0.91, 1.0)
	flashlight.light_energy = 9.5
	flashlight.spot_range = 40.0
	flashlight.spot_angle = 50.0
	flashlight.spot_angle_attenuation = 1.15
	flashlight.light_size = 0.07
	flashlight.light_volumetric_fog_energy = 1.25
	flashlight.shadow_enabled = true
	flashlight.shadow_bias = 0.045
	flashlight.shadow_normal_bias = 1.25
	flashlight.shadow_blur = 1.2
	viewmodel_root.add_child(flashlight)
	_flashlight_last_enabled = GameState.flashlight_on and GameState.battery > 0.0
	flashlight.visible = _flashlight_last_enabled


func _add_viewmodel_part(node_name: String, mesh: Mesh, material: Material, local_position: Vector3, local_rotation_degrees: Vector3 = Vector3.ZERO, part_scale: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = node_name
	part.mesh = mesh
	part.material_override = material
	part.position = local_position
	part.rotation_degrees = local_rotation_degrees
	part.scale = part_scale
	viewmodel_root.add_child(part)
	return part


func _update_viewmodel_animation(delta: float) -> void:
	if viewmodel_root == null:
		return

	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	var moving := is_on_floor() and horizontal_speed > 0.2 and not is_hidden and not controls_locked
	var target_position := _viewmodel_base_position
	var target_rotation := _viewmodel_base_rotation

	if moving:
		var sprinting := horizontal_speed > WALK_SPEED + 0.8
		var bob_speed := 12.0 if sprinting else (5.5 if crouching else 8.0)
		var bob_amount := 0.024 if sprinting else (0.005 if crouching else 0.010)
		_viewmodel_bob_time += delta * bob_speed
		var vertical_bob := absf(sin(_viewmodel_bob_time)) * bob_amount
		target_position += Vector3(
			sin(_viewmodel_bob_time * 0.5) * bob_amount * 0.65,
			vertical_bob,
			sin(_viewmodel_bob_time) * bob_amount * 0.12
		)
		target_rotation += Vector3(
			sin(_viewmodel_bob_time) * (0.035 if sprinting else 0.014),
			sin(_viewmodel_bob_time * 0.5) * 0.012,
			sin(_viewmodel_bob_time * 0.5) * (0.045 if sprinting else 0.018)
		)
	elif not is_on_floor():
		target_position.y += clampf(velocity.y * 0.003, -0.018, 0.018)

	_viewmodel_sway = _viewmodel_sway.lerp(Vector2.ZERO, 1.0 - exp(-delta * 7.0))
	target_position += Vector3(_viewmodel_sway.x, -_viewmodel_sway.y, 0.0)
	target_rotation += Vector3(_viewmodel_sway.y * 0.7, _viewmodel_sway.x * 0.7, -_viewmodel_sway.x * 0.55)
	var blend := 1.0 - exp(-delta * (18.0 if moving else 12.0))
	viewmodel_root.position = viewmodel_root.position.lerp(target_position, blend)
	viewmodel_root.rotation = viewmodel_root.rotation.lerp(target_rotation, blend)


func _input(event: InputEvent) -> void:
	if controls_locked:
		return
	if event is InputEventMouseButton and event.pressed and not get_tree().paused:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
		camera.rotate_x(-event.relative.y * MOUSE_SENSITIVITY)
		_viewmodel_sway.x = clampf(_viewmodel_sway.x - event.relative.x * 0.0007, -0.035, 0.035)
		_viewmodel_sway.y = clampf(_viewmodel_sway.y - event.relative.y * 0.00055, -0.03, 0.03)
		camera.rotation.x = clampf(camera.rotation.x, deg_to_rad(-83), deg_to_rad(83))

	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_E:
				if is_hidden:
					leave_hiding()
				else:
					_interact()
			KEY_F:
				GameState.toggle_flashlight()
			KEY_C:
				_toggle_crouch()
			KEY_F5:
				GameState.save_game()
				GameState.show_message("Игра сохранена.")

func _process(delta: float) -> void:
	if camera != null:
		camera.position.y = move_toward(camera.position.y, _target_camera_height, delta * 3.8)
	_update_viewmodel_animation(delta)
	if viewmodel_root != null:
		viewmodel_root.visible = not is_hidden

	GameState.drain_battery(delta)
	_update_flashlight(delta)

	if is_hidden:
		GameState.set_hint("E — Выйти из укрытия")
		if GameState.chapter == 2 and GameState.current_objective_id() == "hide_from_stepan" and not _hide_objective_completed:
			_hide_objective_elapsed += delta
			if _hide_objective_elapsed >= 3.0:
				_hide_objective_completed = true
				GameState.complete_action("hide_from_stepan")
				GameState.show_message("Ты переждал Степана. Теперь можно выбираться.")
		return
	interaction_ray.force_raycast_update()
	if interaction_ray.is_colliding():
		var target := interaction_ray.get_collider()
		if target != null and target.has_method("interact"):
			var prompt := str(target.get("prompt_text"))
			GameState.set_hint("E — " + prompt)
			return
	GameState.set_hint("")

func _update_flashlight(delta: float) -> void:
	if flashlight == null:
		return
	_flashlight_visual_time += delta
	var powered := GameState.flashlight_on and GameState.battery > 0.0
	if powered != _flashlight_last_enabled:
		_flashlight_last_enabled = powered
		_flashlight_flicker_off = false
		_flashlight_flicker_timer = 0.0
	if powered and GameState.battery < 18.0:
		_flashlight_flicker_timer -= delta
		if _flashlight_flicker_timer <= 0.0:
			var low_charge := 1.0 - GameState.battery / 18.0
			_flashlight_flicker_off = randf() < (0.08 + low_charge * 0.28)
			_flashlight_flicker_timer = randf_range(0.045, 0.12) if _flashlight_flicker_off else randf_range(0.18, 0.62)
	else:
		_flashlight_flicker_off = false
		_flashlight_flicker_timer = 0.0
	flashlight.visible = powered and not _flashlight_flicker_off
	var charge_ratio := clampf(GameState.battery / 100.0, 0.0, 1.0)
	var gentle_pulse := 1.0 + sin(_flashlight_visual_time * 2.1) * 0.012
	var low_charge_factor := lerpf(0.78, 1.0, charge_ratio)
	flashlight.light_energy = 9.5 * gentle_pulse * low_charge_factor
	if _flashlight_lens_material != null:
		_flashlight_lens_material.emission_enabled = flashlight.visible
		_flashlight_lens_material.emission_energy_multiplier = 1.8 if flashlight.visible else 0.0


func _physics_process(delta: float) -> void:
	if controls_locked or is_hidden:
		velocity = Vector3.ZERO
		noise_level = 0.0
		movement_state = "СКРЫТ" if is_hidden else "ТИХО"
		_footstep_audio_timer = 0.0
		return

	var was_on_floor := is_on_floor()
	var input_vector := Vector2.ZERO
	if Input.is_key_pressed(KEY_A):
		input_vector.x -= 1.0
	if Input.is_key_pressed(KEY_D):
		input_vector.x += 1.0
	if Input.is_key_pressed(KEY_W):
		input_vector.y -= 1.0
	if Input.is_key_pressed(KEY_S):
		input_vector.y += 1.0
	input_vector = input_vector.normalized()

	var sprinting := Input.is_key_pressed(KEY_SHIFT) and not crouching and input_vector.length() > 0.0
	var speed := CROUCH_SPEED if crouching else (SPRINT_SPEED if sprinting else WALK_SPEED)
	var direction := (global_transform.basis * Vector3(input_vector.x, 0, input_vector.y)).normalized()

	var jump_key_down := Input.is_key_pressed(KEY_SPACE)
	var jump_pressed := jump_key_down and not _jump_key_was_down
	_jump_key_was_down = jump_key_down

	if not is_on_floor():
		velocity.y -= gravity * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0

	# Apply the jump only after grounding has been resolved, or the floor branch
	# would zero the jump velocity in the same physics frame.
	if jump_pressed:
		_try_jump()

	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	move_and_slide()

	if not was_on_floor and is_on_floor():
		_emit_noise_burst(0.68, 0.34, "приземление")

	var base_noise := 0.0
	if crouching:
		base_noise = 0.025 if input_vector.length() > 0.0 else 0.0
	elif sprinting:
		base_noise = 1.0
	elif input_vector.length() > 0.0:
		base_noise = 0.34

	if _noise_boost_timer > 0.0:
		_noise_boost_timer = maxf(0.0, _noise_boost_timer - delta)
	else:
		_noise_boost = 0.0
	noise_level = maxf(base_noise, _noise_boost)

	if is_on_floor() and crouching:
		movement_state = "ПРИСЕДАНИЕ"
	elif _noise_boost_timer > 0.0 and _noise_boost >= 0.68:
		movement_state = _noise_burst_state
	elif sprinting:
		movement_state = "БЕГ"
	elif input_vector.length() > 0.0:
		movement_state = "ШАГИ"
	else:
		movement_state = "ТИХО"

	_noise_tick += delta
	if base_noise > 0.0 and _noise_tick >= (0.34 if sprinting else 0.48):
		_noise_tick = 0.0
		GameState.emit_noise(global_position, base_noise, "шаги")

	if is_on_floor() and input_vector.length() > 0.05:
		_footstep_audio_timer -= delta
		if _footstep_audio_timer <= 0.0:
			var sound_director := get_tree().get_first_node_in_group("sound_director")
			if sound_director != null:
				if crouching:
					sound_director.call("play_rustle", global_position, 0.24)
				else:
					sound_director.call("play_footstep", global_position, sprinting)
			_footstep_audio_timer = 0.82 if crouching else (0.34 if sprinting else 0.55)
	else:
		_footstep_audio_timer = 0.0

func _try_jump() -> bool:
	if crouching or controls_locked or is_hidden or not is_on_floor():
		return false
	velocity.y = JUMP_SPEED
	_emit_noise_burst(0.78, 0.42, "прыжок")
	return true

func _emit_noise_burst(strength: float, duration: float, source: String) -> void:
	_noise_boost = maxf(_noise_boost, strength)
	_noise_boost_timer = maxf(_noise_boost_timer, duration)
	noise_level = maxf(noise_level, strength)
	_noise_burst_state = "ПРЫЖОК" if source == "прыжок" else "ПРИЗЕМЛЕНИЕ"
	movement_state = _noise_burst_state
	GameState.emit_noise(global_position, strength, source)

func _toggle_crouch() -> void:
	if controls_locked or is_hidden:
		return
	if not crouching and not is_on_floor():
		return
	if crouching and not _can_stand_up():
		GameState.show_message("Здесь слишком низкий потолок, чтобы встать.")
		return
	crouching = not crouching
	_apply_stance()

func _apply_stance() -> void:
	var target_height := CROUCH_HEIGHT if crouching else STANDING_HEIGHT
	_body_capsule.height = target_height
	_body_collision.position.y = target_height * 0.5
	_target_camera_height = 0.94 if crouching else 1.58
	if crouching:
		GameState.show_message("Ты присел. Теперь Степану сложнее услышать тебя.")
	else:
		GameState.show_message("Ты встал.")

func _can_stand_up() -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	var standing_capsule := CapsuleShape3D.new()
	standing_capsule.radius = 0.32
	standing_capsule.height = STANDING_HEIGHT
	query.shape = standing_capsule
	query.transform = Transform3D(Basis(), global_position + Vector3(0, 0.96, 0))
	query.collision_mask = 1
	query.collide_with_areas = false
	query.exclude = [get_rid()]
	var hits := get_world_3d().direct_space_state.intersect_shape(query, 8)
	return hits.is_empty()

func enter_hiding() -> void:
	is_hidden = true
	velocity = Vector3.ZERO
	noise_level = 0.0
	_noise_boost = 0.0
	_noise_boost_timer = 0.0
	_noise_tick = 0.0
	movement_state = "СКРЫТ"
	if GameState.chapter == 2 and GameState.current_objective_id() == "hide_from_stepan":
		_hide_objective_elapsed = 0.0
		_hide_objective_completed = false
	GameState.show_message("Ты затаился. Не двигайся и не издавай звуков.")
	GameState.set_hint("E — Выйти из укрытия")

func leave_hiding() -> void:
	if GameState.chapter == 2 and GameState.current_objective_id() == "hide_from_stepan" and not _hide_objective_completed:
		GameState.show_message("Ты вышел слишком рано. Нужно переждать Степана в укрытии.")
	is_hidden = false
	_hide_objective_elapsed = 0.0
	noise_level = 0.0
	movement_state = "ТИХО"
	GameState.show_message("Ты покинул укрытие.")
	GameState.set_hint("")

func _interact() -> void:
	interaction_ray.force_raycast_update()
	if interaction_ray.is_colliding():
		var target := interaction_ray.get_collider()
		if target != null and target.has_method("interact"):
			target.interact(self)
		else:
			GameState.show_message("Здесь нечего использовать.")

func on_caught() -> void:
	if is_hidden or controls_locked:
		return
	var game := get_tree().get_first_node_in_group("game")
	if game != null and game.has_method("player_caught"):
		game.player_caught()
