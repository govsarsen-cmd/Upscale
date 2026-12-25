extends CharacterBody3D
class_name Fiona

var target: Node3D
var speed := 4.0
var _patrol_angle := 0.0
var _helped_player := false
var _footstep_timer := 0.0
var _scare_cooldown := 0.0
var prompt_text := "Поговорить с Фионой"

func interact(_actor: Node = null) -> void:
	if GameState.chapter != 2 or GameState.current_objective_id() != "meet_fiona":
		GameState.show_message("Фиона не сводит с тебя глаз. Сейчас лучше не приближаться.")
		return
	_helped_player = true
	velocity = Vector3.ZERO
	GameState.collect_note("Фиона", "Девочка говорит, что игрушечная BMW привезла её сюда сама. На руле выгравирован номер палаты из больницы.")
	var game := get_tree().get_first_node_in_group("game")
	if game != null:
		var world := game.get_node_or_null("World")
		if world != null and world.has_method("open_school_exit"):
			world.call("open_school_exit")
	GameState.complete_action("meet_fiona")
	GameState.show_message("Фиона тихо произносит: «Я открыла заднюю дверь. Не оглядывайся».")

func _ready() -> void:
	add_to_group("fiona")
	var body_shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.42
	# The collider reaches the face so the player's eye-level interaction ray can hit Fiona.
	capsule.height = 2.0
	body_shape.shape = capsule
	body_shape.position.y = 1.0
	add_child(body_shape)
	_build_toy_bmw_and_figure()

func _physics_process(delta: float) -> void:
	if _scare_cooldown > 0.0:
		_scare_cooldown = maxf(0.0, _scare_cooldown - delta)
	if _helped_player:
		velocity = Vector3.ZERO
		return
	if GameState.chapter != 2 or GameState.objective_index < 2:
		return
	if target == null:
		target = get_tree().get_first_node_in_group("player") as Node3D
	if target == null:
		return
	if bool(target.get("is_hidden")):
		velocity.x = 0.0
		velocity.z = 0.0
		if not is_on_floor():
			velocity.y -= 9.8 * delta
		else:
			velocity.y = 0.0
		move_and_slide()
		return
	var distance := global_position.distance_to(target.global_position)
	if distance < 16.0:
		var direction := target.global_position - global_position
		direction.y = 0.0
		if direction.length() > 0.1:
			direction = direction.normalized()
			velocity.x = direction.x * speed
			velocity.z = direction.z * speed
			rotation.y = atan2(direction.x, direction.z)
	else:
		_patrol_angle += delta * 0.45
		velocity.x = cos(_patrol_angle) * 1.1
		velocity.z = sin(_patrol_angle) * 1.1

	if not is_on_floor():
		velocity.y -= 9.8 * delta
	else:
		velocity.y = 0.0
	move_and_slide()

	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	if horizontal_speed > 0.8:
		_footstep_timer -= delta
		if _footstep_timer <= 0.0:
			_footstep_timer = 0.56
			var sound_director := get_tree().get_first_node_in_group("sound_director")
			if sound_director != null:
				sound_director.call("play_footstep", global_position, false)
	else:
		_footstep_timer = 0.0

	if distance < 1.55 and _scare_cooldown <= 0.0:
		_start_fiona_scare()
		target.call("on_caught")

func _start_fiona_scare() -> void:
	if _scare_cooldown > 0.0:
		return
	_scare_cooldown = 4.5
	velocity = Vector3.ZERO
	GameState.show_message("ФИОНА ВНЕЗАПНО ОКАЗАЛАСЬ ПРЯМО ПЕРЕД ТОБОЙ!")
	var sound_director := get_tree().get_first_node_in_group("sound_director")
	if sound_director != null:
		sound_director.call("play_fiona_screamer", global_position)
	var game := get_tree().get_first_node_in_group("game")
	if game != null and game.has_method("trigger_scare_flash"):
		game.call("trigger_scare_flash", Color(0.18, 0.015, 0.12))

func _build_toy_bmw_and_figure() -> void:
	var car_red := _mat(Color(0.55, 0.035, 0.055))
	var glass := _mat(Color(0.07, 0.13, 0.17, 0.85))
	var rubber := _mat(Color(0.025, 0.025, 0.028))
	var skin := _mat(Color(0.66, 0.48, 0.39))
	var hair := _mat(Color(0.16, 0.075, 0.035))
	var dress := _mat(Color(0.28, 0.16, 0.22))
	var white := _mat(Color(0.9, 0.84, 0.72))
	var black := _mat(Color(0.025, 0.02, 0.025))

	_add_box("Toy BMW chassis", Vector3(0, 0.3, 0), Vector3(1.3, 0.34, 1.9), car_red)
	_add_box("Windshield", Vector3(0, 0.63, -0.12), Vector3(0.98, 0.45, 0.68), glass)
	_add_box("Front bumper", Vector3(0, 0.23, -0.98), Vector3(1.12, 0.16, 0.12), white)
	_add_box("Grille", Vector3(0, 0.34, -1.055), Vector3(0.34, 0.18, 0.025), black)
	for side in [-1.0, 1.0]:
		var wheel := MeshInstance3D.new()
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = 0.22
		cylinder.bottom_radius = 0.22
		cylinder.height = 0.13
		wheel.mesh = cylinder
		wheel.material_override = rubber
		wheel.position = Vector3(side * 0.64, 0.2, -0.55)
		wheel.rotation.z = PI / 2.0
		add_child(wheel)
		var rear_wheel := wheel.duplicate() as MeshInstance3D
		rear_wheel.position.z = 0.62
		add_child(rear_wheel)

	_add_capsule("Small body", Vector3(0, 1.0, 0.12), 0.25, 0.67, dress)
	_add_capsule("Long face", Vector3(0, 1.52, -0.02), 0.22, 0.58, skin)
	_add_capsule("Long hair", Vector3(0, 1.42, 0.16), 0.28, 0.9, hair)
	_add_capsule("Hair left", Vector3(-0.23, 1.25, 0.03), 0.09, 0.8, hair)
	_add_capsule("Hair right", Vector3(0.23, 1.25, 0.03), 0.09, 0.8, hair)
	for side in [-1.0, 1.0]:
		_add_sphere("Eye", Vector3(side * 0.085, 1.59, -0.225), 0.045, white)
		_add_sphere("Pupil", Vector3(side * 0.085, 1.59, -0.264), 0.021, black)

func _mat(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.85
	return material

func _add_box(label: String, position: Vector3, size: Vector3, material: Material) -> void:
	var mesh := MeshInstance3D.new()
	mesh.name = label
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = material
	mesh.position = position
	add_child(mesh)

func _add_capsule(label: String, position: Vector3, radius: float, height: float, material: Material) -> void:
	var mesh := MeshInstance3D.new()
	mesh.name = label
	var capsule := CapsuleMesh.new()
	capsule.radius = radius
	capsule.height = height
	mesh.mesh = capsule
	mesh.material_override = material
	mesh.position = position
	add_child(mesh)

func _add_sphere(label: String, position: Vector3, radius: float, material: Material) -> void:
	var mesh := MeshInstance3D.new()
	mesh.name = label
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	mesh.mesh = sphere
	mesh.material_override = material
	mesh.position = position
	add_child(mesh)
