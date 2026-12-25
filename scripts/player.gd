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

	flashlight = SpotLight3D.new()
	flashlight.position = Vector3(0.18, -0.08, -0.12)
	flashlight.rotation_degrees = Vector3(-3, 0, 0)
	flashlight.light_color = Color(0.86, 0.91, 1.0)
	flashlight.light_energy = 3.2
	flashlight.spot_range = 25.0
	flashlight.spot_angle = 34.0
	flashlight.spot_angle_attenuation = 1.45
	flashlight.light_size = 0.045
	flashlight.light_volumetric_fog_energy = 0.55
	flashlight.shadow_enabled = true
	flashlight.shadow_bias = 0.045
	flashlight.shadow_normal_bias = 1.25
	flashlight.shadow_blur = 1.2
	camera.add_child(flashlight)

	interaction_ray = RayCast3D.new()
	interaction_ray.target_position = Vector3(0, 0, -3.2)
	interaction_ray.collision_mask = 1
	interaction_ray.collide_with_areas = true
	interaction_ray.enabled = true
	camera.add_child(interaction_ray)

func _input(event: InputEvent) -> void:
	if controls_locked:
		return
	if event is InputEventMouseButton and event.pressed and not get_tree().paused:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
		camera.rotate_x(-event.relative.y * MOUSE_SENSITIVITY)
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

	GameState.drain_battery(delta)
	flashlight.visible = GameState.flashlight_on and GameState.battery > 0.0
	if flashlight.visible and GameState.battery < 12.0:
		flashlight.visible = randf() > (0.22 + 0.5 * (1.0 - GameState.battery / 12.0))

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
