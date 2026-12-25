extends Node3D
class_name TeshevleWorld

const StepanScript = preload("res://scripts/stepan.gd")
const FionaScript = preload("res://scripts/fiona.gd")
const PhantomScript = preload("res://scripts/phantom.gd")
const InteractableScript = preload("res://scripts/interactable.gd")

var player_spawn := Vector3(0, 0, 18)

func build(chapter_number: int) -> void:
	_add_environment(chapter_number)
	match chapter_number:
		1:
			_build_village()
		2:
			_build_school()
		3:
			_build_hospital()

func _add_environment(chapter_number: int) -> void:
	var world_environment := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.018, 0.023, 0.035)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.28, 0.31, 0.38)
	environment.ambient_light_energy = 0.45
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.11, 0.13, 0.17)
	environment.fog_density = 0.018 if chapter_number == 1 else 0.027
	world_environment.environment = environment
	add_child(world_environment)

	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-47, -28, 0)
	moon.light_color = Color(0.48, 0.55, 0.72)
	moon.light_energy = 0.34 if chapter_number != 3 else 0.18
	moon.shadow_enabled = true
	add_child(moon)

func _build_village() -> void:
	player_spawn = Vector3(0, 0, 25)
	_add_static_box("Village ground", Vector3(0, -0.55, 0), Vector3(110, 1, 110), Color(0.10, 0.13, 0.105))
	_add_static_box("Old road", Vector3(0, 0.02, -1), Vector3(5.5, 0.12, 88), Color(0.16, 0.16, 0.15))
	_add_static_box("Roadside mud", Vector3(-4.3, -0.44, 0), Vector3(3.2, 0.12, 82), Color(0.095, 0.085, 0.075), false)

	_add_open_house("Дом деда", Vector3(-8, 2.5, -12), Vector3(10, 5, 8), Color(0.24, 0.22, 0.19))
	_add_static_box("Grandpa house roof", Vector3(-8, 5.25, -12), Vector3(11, 0.5, 9), Color(0.105, 0.075, 0.07), false)
	_add_static_box("Grandpa table", Vector3(-6.3, 0.58, -12.4), Vector3(1.7, 0.16, 1.0), Color(0.24, 0.16, 0.105), false)
	_add_static_box("Grandpa chair", Vector3(-9.2, 0.48, -12.2), Vector3(0.7, 0.9, 0.7), Color(0.18, 0.13, 0.09))
	_add_static_box("Old wardrobe", Vector3(-11.0, 1.2, -11.9), Vector3(1.0, 2.4, 1.1), Color(0.12, 0.09, 0.07))
	_add_static_box("Old bed", Vector3(-5.4, 0.45, -14.3), Vector3(2.4, 0.8, 1.1), Color(0.2, 0.17, 0.14))
	_add_point_light(Vector3(-8, 3.8, -12), Color(0.82, 0.58, 0.34), 0.32, 7.0)

	_add_building("Пустой дом", Vector3(14, 2.3, -25), Vector3(9, 4.6, 8), Color(0.19, 0.2, 0.18))
	_add_static_box("Cottage roof", Vector3(14, 4.8, -25), Vector3(10, 0.45, 9), Color(0.1, 0.075, 0.07), false)
	_add_building("Сарай", Vector3(17, 2.5, 3), Vector3(9, 5, 10), Color(0.16, 0.13, 0.11))

	for tree_pos in [Vector3(-20, 0, -15), Vector3(-23, 0, 1), Vector3(23, 0, -17), Vector3(27, 0, 10), Vector3(-16, 0, 23), Vector3(18, 0, -39), Vector3(-19, 0, -38)]:
		_add_tree(tree_pos)

	_add_static_box("Broken fence left", Vector3(-15, 0.8, -2), Vector3(0.25, 1.6, 19), Color(0.19, 0.12, 0.08))
	_add_static_box("Broken fence yard", Vector3(8, 0.8, -4), Vector3(0.25, 1.6, 12), Color(0.19, 0.12, 0.08))
	_add_static_box("Crooked gate", Vector3(5.0, 0.7, 8), Vector3(3.5, 1.4, 0.18), Color(0.15, 0.10, 0.07))
	_add_static_box("Village sign post", Vector3(0, 1.3, 21.5), Vector3(0.22, 2.6, 0.22), Color(0.19, 0.12, 0.07))
	_add_static_box("Village sign board", Vector3(0, 2.25, 21.5), Vector3(2.5, 1.0, 0.18), Color(0.24, 0.16, 0.09))

	_add_interactable("inspect_sign", "Прочитать указатель «Тешевле»", Vector3(0, 0, 20), Color(0.55, 0.42, 0.2))
	_add_interactable("enter_grandpa_house", "Войти в дом деда", Vector3(-8, 0, -7.0), Color(0.55, 0.42, 0.2))
	_add_interactable("read_grandpa_note", "Прочитать записку на столе", Vector3(-6.3, 0, -12.4), Color(0.75, 0.68, 0.45))
	_add_interactable("hide_wardrobe_village", "Спрятаться в шкафу", Vector3(-11.0, 0, -10.35), Color(0.25, 0.38, 0.34))
	_add_interactable("search_old_yard", "Осмотреть следы во дворе", Vector3(11, 0, 10), Color(0.42, 0.38, 0.27))
	_add_interactable("noise_metal_can", "Пнуть жестяную банку", Vector3(4, 0, -4), Color(0.48, 0.5, 0.46))
	_add_interactable("noise_broken_glass", "Задеть разбитое стекло", Vector3(16, 0, 5), Color(0.42, 0.6, 0.64))
	_add_interactable("battery_village_1", "Поднять батарейку", Vector3(-17, 0, 9), Color(0.25, 0.65, 0.35))
	_add_interactable("battery_village_2", "Поднять батарейку", Vector3(21, 0, -29), Color(0.25, 0.65, 0.35))

	_add_yuzi_bicycle(Vector3(0, 0, -33))
	_add_interactable("meet_yuzi", "Позвать бабушку Юзю у велосипеда «Ящер»", Vector3(0, 0, -30.8), Color(0.65, 0.44, 0.23))

	var stepan := StepanScript.new()
	stepan.name = "Stepan"
	stepan.position = Vector3(18, 0, -1)
	stepan.active = GameState.objective_index >= 3
	add_child(stepan)

func _add_open_house(label: String, position: Vector3, size: Vector3, color: Color) -> void:
	var wall := color
	var dark_wood := Color(0.12, 0.085, 0.065)
	_add_static_box(label + " floor", position + Vector3(0, -2.65, 0), Vector3(size.x, 0.3, size.z), dark_wood)
	_add_static_box(label + " back wall", position + Vector3(0, 0, -size.z * 0.48), Vector3(size.x, size.y, 0.3), wall)
	_add_static_box(label + " left wall", position + Vector3(-size.x * 0.48, 0, 0), Vector3(0.3, size.y, size.z), wall)
	_add_static_box(label + " right wall", position + Vector3(size.x * 0.48, 0, 0), Vector3(0.3, size.y, size.z), wall)
	var door_width := 2.0
	var segment_width := (size.x - door_width) * 0.5
	_add_static_box(label + " front wall left", position + Vector3(-door_width * 0.5 - segment_width * 0.5, 0, size.z * 0.48), Vector3(segment_width, size.y, 0.3), wall)
	_add_static_box(label + " front wall right", position + Vector3(door_width * 0.5 + segment_width * 0.5, 0, size.z * 0.48), Vector3(segment_width, size.y, 0.3), wall)

func _build_school() -> void:
	player_spawn = Vector3(0, 0, 17)
	_add_static_box("School courtyard", Vector3(0, -0.55, 0), Vector3(70, 1, 70), Color(0.12, 0.13, 0.14))
	_add_static_box("School floor", Vector3(0, -0.04, -15), Vector3(24, 0.25, 24), Color(0.17, 0.16, 0.14))
	_add_static_box("School back wall", Vector3(0, 3.2, -27), Vector3(24, 6.5, 0.6), Color(0.25, 0.24, 0.22))
	_add_static_box("School left wall", Vector3(-12, 3.2, -15), Vector3(0.6, 6.5, 24), Color(0.25, 0.24, 0.22))
	_add_static_box("School right wall", Vector3(12, 3.2, -15), Vector3(0.6, 6.5, 24), Color(0.25, 0.24, 0.22))
	_add_static_box("School front left", Vector3(-8, 3.2, -3), Vector3(8, 6.5, 0.6), Color(0.25, 0.24, 0.22))
	_add_static_box("School front right", Vector3(8, 3.2, -3), Vector3(8, 6.5, 0.6), Color(0.25, 0.24, 0.22))
	_add_static_box("School roof", Vector3(0, 6.6, -15), Vector3(24, 0.5, 24), Color(0.12, 0.12, 0.13))
	_add_static_box("Hall divider", Vector3(0, 2.1, -15), Vector3(0.25, 4.2, 13), Color(0.2, 0.19, 0.17))
	_add_static_box("Old lockers", Vector3(-8.6, 1.1, -15), Vector3(2.1, 2.2, 5.2), Color(0.14, 0.2, 0.19))
	_add_static_box("Teacher desk", Vector3(5, 0.65, -12), Vector3(2.6, 1.2, 1.3), Color(0.27, 0.19, 0.12))
	_add_static_box("Classroom desks", Vector3(5, 0.55, -19), Vector3(1.8, 1.0, 1.1), Color(0.25, 0.18, 0.12))
	_add_static_box("School yard fence", Vector3(0, 1.2, 27), Vector3(50, 2.4, 0.3), Color(0.12, 0.13, 0.14))
	_add_point_light(Vector3(0, 4.7, -15), Color(0.72, 0.72, 0.58), 1.3, 10.0)
	_add_point_light(Vector3(-7, 4.1, -22), Color(0.58, 0.66, 0.78), 0.7, 8.0)

	_add_interactable("find_school_key", "Поднять ключ со стола", Vector3(5, 0, -10), Color(0.72, 0.62, 0.3))
	_add_interactable("hide_from_stepan", "Спрятаться в шкафу", Vector3(-6.5, 0, -18), Color(0.25, 0.48, 0.45))
	_add_interactable("meet_fiona", "Осмотреть игрушечную BMW", Vector3(7.2, 0, -16), Color(0.55, 0.035, 0.055))
	_add_interactable("escape_school", "Открыть задний выход", Vector3(0, 0, -25.5), Color(0.3, 0.5, 0.35))
	_add_interactable("battery_school_1", "Поднять батарейку", Vector3(-8, 0, -23), Color(0.25, 0.65, 0.35))
	_add_interactable("battery_school_2", "Поднять батарейку", Vector3(9, 0, -23), Color(0.25, 0.65, 0.35))

	var stepan := StepanScript.new()
	stepan.position = Vector3(-5, 0, -20)
	stepan.active = true
	add_child(stepan)

	var fiona := FionaScript.new()
	fiona.position = Vector3(5, 0, -16)
	add_child(fiona)

func _build_hospital() -> void:
	player_spawn = Vector3(0, 0, 17)
	_add_static_box("Hospital floor", Vector3(0, -0.55, 0), Vector3(38, 1, 75), Color(0.19, 0.2, 0.2))
	_add_static_box("Left corridor wall", Vector3(-7, 2.5, -5), Vector3(0.5, 5, 55), Color(0.3, 0.31, 0.3))
	_add_static_box("Right corridor wall", Vector3(7, 2.5, -5), Vector3(0.5, 5, 55), Color(0.3, 0.31, 0.3))
	_add_static_box("Hospital ceiling", Vector3(0, 5.1, -5), Vector3(14, 0.35, 55), Color(0.22, 0.23, 0.22))
	_add_static_box("Ward wall", Vector3(-2.5, 2, 12), Vector3(9, 4, 0.3), Color(0.28, 0.29, 0.28))
	_add_static_box("Archive door frame", Vector3(0, 2, -29), Vector3(3.2, 4, 0.35), Color(0.2, 0.21, 0.2))
	_add_static_box("Hospital bed", Vector3(-3.4, 0.55, 14), Vector3(2.2, 0.35, 3.5), Color(0.55, 0.57, 0.53))
	_add_static_box("Bed pillow", Vector3(-3.4, 0.82, 15.1), Vector3(1.5, 0.25, 0.8), Color(0.7, 0.7, 0.64))
	_add_static_box("Nurse station", Vector3(3.8, 0.7, -9), Vector3(2.2, 1.3, 1.0), Color(0.29, 0.28, 0.25))
	_add_static_box("Archive desk", Vector3(3.6, 0.65, -25), Vector3(2.5, 1.2, 1.3), Color(0.24, 0.18, 0.13))
	for z in [8.0, -2.0, -12.0, -22.0]:
		_add_point_light(Vector3(0, 4.3, z), Color(0.65, 0.72, 0.67), 0.65, 8.0)

	_add_interactable("leave_ward", "Выйти из палаты", Vector3(3.2, 0, 10), Color(0.4, 0.46, 0.4))
	_add_interactable("follow_grandpa_phantom", "Осмотреть старую фотографию", Vector3(2.4, 0, -3), Color(0.5, 0.55, 0.65))
	_add_interactable("find_pig_record", "Прочитать медицинскую запись", Vector3(3.6, 0, -23), Color(0.72, 0.68, 0.52))
	_add_interactable("reach_yuzi_phantom", "Подойти к силуэту у двери", Vector3(-2.5, 0, -17), Color(0.55, 0.48, 0.42))
	_add_interactable("open_archive", "Открыть архив", Vector3(2.2, 0, -27.5), Color(0.32, 0.42, 0.36))
	_add_interactable("battery_hospital_1", "Поднять батарейку", Vector3(-4.5, 0, -7), Color(0.25, 0.65, 0.35))
	_add_interactable("battery_hospital_2", "Поднять батарейку", Vector3(4.5, 0, 1), Color(0.25, 0.65, 0.35))

	_add_phantom("Дед", "Влад, ты приехал не за историей. Ты приехал вспомнить.", Vector3(0, 0, -2))
	_add_phantom("Свинья", "Под полом есть записи. Не верь тому, что написано в карте.", Vector3(-3.8, 0, -11))
	_add_phantom("Бабушка Юзя", "Я довезла тебя до школы. Дальше ты пошёл сам.", Vector3(3.2, 0, -16))
	_add_phantom("Степан", "Тише... Я всё ещё слышу тебя.", Vector3(0, 0, -22))

func _add_building(label: String, position: Vector3, size: Vector3, color: Color) -> void:
	_add_static_box(label, position, size, color)
	_add_static_box(label + " doorway shadow", position + Vector3(0, -0.9, size.z * 0.51), Vector3(1.4, 2.4, 0.15), Color(0.045, 0.04, 0.04), false)

func _add_static_box(label: String, position: Vector3, size: Vector3, color: Color, solid: bool = true) -> Node3D:
	var root: Node3D = StaticBody3D.new() if solid else Node3D.new()
	root.name = label
	root.position = position
	add_child(root)

	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = _material(color)
	root.add_child(mesh)

	if solid:
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		collision.shape = shape
		root.add_child(collision)
	return root

func _add_interactable(action_id: String, prompt: String, position: Vector3, color: Color) -> void:
	if (action_id.begins_with("battery_") or action_id.begins_with("noise_")) and GameState.collected_items.has(action_id):
		return
	var item = InteractableScript.new()
	item.name = action_id
	item.action_id = action_id
	item.prompt_text = prompt
	item.position = position
	add_child(item)

	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.85
	collision.shape = shape
	collision.position.y = 0.9
	item.add_child(collision)

	var marker := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.23
	sphere.height = 0.46
	marker.mesh = sphere
	marker.position.y = 0.9
	var marker_material := _material(color)
	marker_material.emission_enabled = true
	marker_material.emission = color * 0.35
	marker.material_override = marker_material
	item.add_child(marker)

func _add_tree(position: Vector3) -> void:
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.18
	trunk_mesh.bottom_radius = 0.3
	trunk_mesh.height = 2.8
	trunk.mesh = trunk_mesh
	trunk.position = position + Vector3(0, 1.4, 0)
	trunk.material_override = _material(Color(0.16, 0.11, 0.08))
	add_child(trunk)
	var crown := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.8
	sphere.height = 3.6
	crown.mesh = sphere
	crown.position = position + Vector3(0, 3.2, 0)
	crown.material_override = _material(Color(0.045, 0.09, 0.065))
	add_child(crown)

func _add_point_light(position: Vector3, color: Color, energy: float, radius: float) -> void:
	var light := OmniLight3D.new()
	light.position = position
	light.light_color = color
	light.light_energy = energy
	light.omni_range = radius
	light.shadow_enabled = false
	add_child(light)

func _add_yuzi_bicycle(position: Vector3) -> void:
	var display := Node3D.new()
	display.name = "YuziBicycle"
	display.position = position
	add_child(display)
	var metal := _material(Color(0.11, 0.13, 0.12))
	var cloth := _material(Color(0.25, 0.18, 0.15))
	var skin := _material(Color(0.58, 0.44, 0.36))
	for z in [-0.75, 0.75]:
		var wheel := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.34
		torus.outer_radius = 0.43
		wheel.mesh = torus
		wheel.material_override = metal
		wheel.position = Vector3(0, 0.54, z)
		wheel.rotation.y = PI / 2.0
		display.add_child(wheel)
	_add_display_box(display, Vector3(0, 0.8, 0), Vector3(0.12, 0.1, 1.25), metal)
	_add_display_box(display, Vector3(0, 1.15, 0.12), Vector3(0.42, 0.55, 0.38), cloth)
	_add_display_box(display, Vector3(0, 0.58, 0.02), Vector3(0.65, 0.09, 0.26), metal)
	_add_display_box(display, Vector3(0, 1.54, -0.35), Vector3(0.72, 0.08, 0.08), metal)
	_add_display_sphere(display, Vector3(0, 1.65, 0.08), 0.24, skin)
	_add_display_sphere(display, Vector3(0, 1.83, 0.08), 0.26, _material(Color(0.58, 0.57, 0.52)))
	_add_display_box(display, Vector3(-0.3, 1.25, -0.1), Vector3(0.12, 0.55, 0.12), cloth)
	_add_display_box(display, Vector3(0.3, 1.25, -0.1), Vector3(0.12, 0.55, 0.12), cloth)
	_add_display_box(display, Vector3(0, 2.03, 0.08), Vector3(0.35, 0.08, 0.3), _material(Color(0.35, 0.34, 0.3)))
	_add_display_box(display, Vector3(0, 0.9, -0.4), Vector3(0.65, 0.08, 0.08), metal)

func _add_phantom(name_text: String, dialogue_text: String, position: Vector3) -> void:
	var phantom = PhantomScript.new()
	phantom.phantom_name = name_text
	phantom.dialogue = dialogue_text
	phantom.position = position
	add_child(phantom)

func _add_display_box(parent: Node3D, position: Vector3, size: Vector3, material: Material) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.position = position
	mesh.material_override = material
	parent.add_child(mesh)

func _add_display_sphere(parent: Node3D, position: Vector3, radius: float, material: Material) -> void:
	var mesh := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	mesh.mesh = sphere
	mesh.position = position
	mesh.material_override = material
	parent.add_child(mesh)

func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.92
	return material
