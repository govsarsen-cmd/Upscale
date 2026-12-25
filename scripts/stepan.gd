extends CharacterBody3D
class_name Stepan

var active := true
var hear_radius := 40.0
var move_speed := 4.7
var target: Node3D
var _search_timer := 0.0
var _home_position := Vector3.ZERO
var _last_heard_position := Vector3.ZERO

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
	capsule.radius = 0.38
	capsule.height = 2.15
	body_shape.shape = capsule
	body_shape.position.y = 1.08
	add_child(body_shape)
	_build_model()

func _physics_process(delta: float) -> void:
	if GameState.chapter == 1 and GameState.objective_index >= 3:
		active = true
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
			rotation.y = atan2(direction.x, direction.z)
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
			rotation.y = atan2(home_direction.x, home_direction.z)
		else:
			velocity.x = move_toward(velocity.x, 0.0, move_speed * delta)
			velocity.z = move_toward(velocity.z, 0.0, move_speed * delta)

	if not is_on_floor():
		velocity.y -= 9.8 * delta
	else:
		velocity.y = 0.0
	move_and_slide()

	if not bool(target.get("is_hidden")) and global_position.distance_to(target.global_position) < 1.4 and _search_timer > 0.0:
		_search_timer = 0.0
		target.call("on_caught")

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
	var skin := _material(Color(0.48, 0.43, 0.39))
	var shirt := _material(Color(0.10, 0.18, 0.42))
	var red := _material(Color(0.48, 0.07, 0.10))
	var dark := _material(Color(0.045, 0.04, 0.045))

	_add_capsule("Torso", Vector3(0, 1.18, 0), 0.32, 0.9, shirt)
	_add_capsule("Long neck", Vector3(0, 1.78, 0), 0.14, 0.42, skin)
	_add_capsule("Elongated head", Vector3(0, 2.14, 0), 0.25, 0.76, skin)
	_add_box("Short hair", Vector3(0, 2.48, 0), Vector3(0.48, 0.13, 0.48), dark)
	_add_box("Mouth slit", Vector3(0, 2.02, -0.235), Vector3(0.16, 0.025, 0.025), dark)

	for i in range(5):
		var stripe_color := red if i % 2 == 0 else shirt
		_add_box("Jersey stripe " + str(i), Vector3(-0.2 + i * 0.1, 1.2, -0.17), Vector3(0.07, 0.61, 0.025), stripe_color)
	var jersey_name := Label3D.new()
	jersey_name.text = "MESSI"
	jersey_name.position = Vector3(0, 1.42, -0.205)
	jersey_name.font_size = 30
	jersey_name.pixel_size = 0.008
	jersey_name.modulate = Color(0.93, 0.9, 0.75)
	add_child(jersey_name)
	var jersey_number := Label3D.new()
	jersey_number.text = "10"
	jersey_number.position = Vector3(0, 1.1, -0.205)
	jersey_number.font_size = 42
	jersey_number.pixel_size = 0.008
	jersey_number.modulate = Color(0.93, 0.9, 0.75)
	add_child(jersey_number)

	_add_capsule("Left arm", Vector3(-0.49, 1.16, 0), 0.105, 1.12, skin)
	_add_capsule("Right arm", Vector3(0.49, 1.16, 0), 0.105, 1.12, skin)
	_add_capsule("Left leg", Vector3(-0.17, 0.42, 0), 0.13, 0.82, dark)
	_add_capsule("Right leg", Vector3(0.17, 0.42, 0), 0.13, 0.82, dark)
	for side in [-1.0, 1.0]:
		for finger in range(3):
			_add_box("Claw", Vector3(side * 0.49 + (finger - 1) * 0.07, 0.57, -0.06), Vector3(0.035, 0.24, 0.045), dark)

func _material(color: Color) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.roughness = 0.92
	return result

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
