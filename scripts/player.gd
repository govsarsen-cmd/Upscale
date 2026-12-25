extends CharacterBody3D
class_name TeshevlePlayer

const WALK_SPEED := 4.0
const SPRINT_SPEED := 6.6
const CROUCH_SPEED := 2.0
const MOUSE_SENSITIVITY := 0.0022

var camera: Camera3D
var flashlight: SpotLight3D
var interaction_ray: RayCast3D
var noise_level := 0.0
var crouching := false
var is_hidden := false
var controls_locked := false
var _noise_tick := 0.0
var gravity := 9.8

func _ready() -> void:
	add_to_group("player")
	var body_shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	body_shape.shape = capsule
	body_shape.position.y = 0.9
	add_child(body_shape)

	camera = Camera3D.new()
	camera.position = Vector3(0, 1.58, 0)
	camera.current = true
	add_child(camera)

	flashlight = SpotLight3D.new()
	flashlight.position = Vector3(0.18, -0.08, -0.12)
	flashlight.rotation_degrees = Vector3(-3, 0, 0)
	flashlight.light_color = Color(0.86, 0.91, 1.0)
	flashlight.light_energy = 3.2
	flashlight.spot_range = 23.0
	flashlight.spot_angle = 38.0
	flashlight.shadow_enabled = true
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
				crouching = not crouching
				camera.position.y = 1.08 if crouching else 1.58
			KEY_F5:
				GameState.save_game()
				GameState.show_message("Игра сохранена.")

func _process(delta: float) -> void:
	GameState.drain_battery(delta)
	flashlight.visible = GameState.flashlight_on and GameState.battery > 0.0
	if flashlight.visible and GameState.battery < 12.0:
		flashlight.visible = randf() > (0.22 + 0.5 * (1.0 - GameState.battery / 12.0))

	if is_hidden:
		GameState.set_hint("E — Выйти из укрытия")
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
		return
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

	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0

	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	move_and_slide()

	if crouching:
		noise_level = 0.025 if input_vector.length() > 0.0 else 0.0
	elif sprinting:
		noise_level = 1.0
	elif input_vector.length() > 0.0:
		noise_level = 0.34
	else:
		noise_level = 0.0

	_noise_tick += delta
	if noise_level > 0.0 and _noise_tick >= 0.42:
		_noise_tick = 0.0
		GameState.emit_noise(global_position, noise_level, "шаги")

func enter_hiding() -> void:
	is_hidden = true
	velocity = Vector3.ZERO
	noise_level = 0.0
	GameState.show_message("Ты затаился. Не двигайся и не издавай звуков.")
	GameState.set_hint("E — Выйти из укрытия")

func leave_hiding() -> void:
	is_hidden = false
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
