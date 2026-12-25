extends Node3D
class_name TeshevleWorld

const StepanScript = preload("res://scripts/stepan.gd")
const FionaScript = preload("res://scripts/fiona.gd")
const PhantomScript = preload("res://scripts/phantom.gd")
const InteractableScript = preload("res://scripts/interactable.gd")

var player_spawn := Vector3(0, 0, 18)
var _grunge_texture: NoiseTexture2D
var _chapter_one_visuals := false
var _village_bike: Node3D
var _yuzi_rider_pivot: Node3D
var _bike_wheels: Array[Node3D] = []
var _bike_clock := 0.0
var _bike_departing := false

func _process(delta: float) -> void:
	if _village_bike == null:
		return
	_bike_clock += delta
	var spin_rate := 15.0 if _bike_departing else 0.0
	for wheel in _bike_wheels:
		if is_instance_valid(wheel):
			wheel.rotate_x(delta * spin_rate)
	if _yuzi_rider_pivot != null:
		var lean := -0.095 if _bike_departing else 0.0
		_yuzi_rider_pivot.rotation.z = lean + sin(_bike_clock * 2.7) * (0.018 if _bike_departing else 0.009)
		_yuzi_rider_pivot.rotation.x = sin(_bike_clock * 2.1) * 0.012

func begin_yuzi_departure() -> void:
	_bike_departing = true
	GameState.show_message("Юзя наклоняется к рулю. «Держись крепче!»")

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
	environment.background_color = Color(0.008, 0.012, 0.021) if chapter_number == 1 else Color(0.018, 0.023, 0.035)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.20, 0.24, 0.34) if chapter_number == 1 else Color(0.28, 0.31, 0.38)
	environment.ambient_light_energy = 0.27 if chapter_number == 1 else 0.45
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.075, 0.09, 0.13) if chapter_number == 1 else Color(0.11, 0.13, 0.17)
	environment.fog_density = 0.034 if chapter_number == 1 else 0.027
	environment.fog_sky_affect = 0.2
	environment.adjustment_enabled = true
	environment.adjustment_brightness = 0.91 if chapter_number == 1 else 1.0
	environment.adjustment_contrast = 1.16 if chapter_number == 1 else 1.0
	environment.adjustment_saturation = 0.66 if chapter_number == 1 else 1.0
	world_environment.environment = environment
	add_child(world_environment)

	if chapter_number == 1:
		_chapter_one_visuals = true
		var noise := FastNoiseLite.new()
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
		noise.frequency = 0.035
		noise.fractal_octaves = 4
		noise.fractal_gain = 0.52
		_grunge_texture = NoiseTexture2D.new()
		_grunge_texture.width = 256
		_grunge_texture.height = 256
		_grunge_texture.seamless = true
		_grunge_texture.noise = noise

	var moon := DirectionalLight3D.new()
	moon.name = "ColdMoonlight"
	moon.rotation_degrees = Vector3(-38, -32, 0)
	moon.light_color = Color(0.42, 0.52, 0.76)
	moon.light_energy = 0.42 if chapter_number == 1 else (0.34 if chapter_number == 2 else 0.18)
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 65.0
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
	_add_weathered_house_details()
	_add_village_lamps()
	_add_dead_grass_and_rubble()
	_add_power_poles_and_wires()
	_add_puddles()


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
	_add_interactable("reach_yuzi_phantom", "Подойти к силуэту у двери", Vector3(2.4, 0, -16), Color(0.55, 0.48, 0.42))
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
	var bark := _material(Color(0.075, 0.055, 0.045), 0.99)
	var bark_highlight := _material(Color(0.14, 0.09, 0.06), 0.99)
	var leaves := _material(Color(0.018, 0.042, 0.034), 1.0)
	var leaves_dead := _material(Color(0.075, 0.083, 0.06), 1.0)

	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.11
	trunk_mesh.bottom_radius = 0.31
	trunk_mesh.height = 4.2
	trunk.mesh = trunk_mesh
	trunk.position = position + Vector3(0, 2.1, 0)
	trunk.rotation.z = sin(position.x * 0.2) * 0.1
	trunk.material_override = bark
	add_child(trunk)

	for branch_index in range(4):
		var side := -1.0 if branch_index % 2 == 0 else 1.0
		var branch_y := 1.8 + float(branch_index) * 0.47
		var branch_start := position + Vector3(0, branch_y, 0)
		var branch_end := position + Vector3(side * (0.9 + float(branch_index) * 0.16), branch_y + 0.9, sin(float(branch_index) * 4.0) * 0.5)
		_add_rod(self, branch_start, branch_end, 0.075 - float(branch_index) * 0.008, bark_highlight)
		var crown := _add_ellipsoid_to(self, "Irregular dark foliage", branch_end + Vector3(0, 0.45, 0), Vector3(1.0, 0.85, 0.85), leaves)
		crown.rotation.z = side * 0.12

	for crown_index in range(5):
		var offset := Vector3(
			sin(float(crown_index) * 5.2) * 1.05,
			3.5 + cos(float(crown_index) * 2.7) * 0.8,
			cos(float(crown_index) * 4.1) * 0.9
		)
		var crown_material: Material = leaves_dead if crown_index == 2 else leaves
		var crown_size := Vector3(1.0, 1.1, 1.0) * (1.0 if crown_index == 0 else 0.78)
		var crown_mesh := _add_ellipsoid_to(self, "Broken canopy mass", position + offset, crown_size, crown_material)
		crown_mesh.rotation.y = float(crown_index) * 0.6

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

	var rubber := _material(Color(0.018, 0.021, 0.024), 0.99)
	var metal := _material(Color(0.13, 0.16, 0.17), 0.62, 0.72)
	var rust := _material(Color(0.22, 0.075, 0.035), 0.94, 0.18)
	var leather := _material(Color(0.11, 0.075, 0.052), 0.98)
	var coat := _material(Color(0.16, 0.19, 0.17), 0.98)
	var coat_light := _material(Color(0.25, 0.26, 0.22), 0.98)
	var scarf := _material(Color(0.34, 0.075, 0.045), 0.96)
	var skin := _material(Color(0.43, 0.32, 0.27), 0.98)
	var skin_light := _material(Color(0.56, 0.42, 0.34), 0.98)
	var hair := _material(Color(0.34, 0.32, 0.29), 0.98)
	var eye := _material(Color(0.012, 0.01, 0.01), 0.88)
	var lamp_glow := _material(Color(0.95, 0.5, 0.19), 0.55)
	lamp_glow.emission_enabled = true
	lamp_glow.emission = Color(0.75, 0.22, 0.045)
	lamp_glow.emission_energy_multiplier = 1.4

	# Independently rotating spoked wheels.
	_bike_wheels.clear()
	for wheel_z in [-1.12, 1.12]:
		var wheel_pivot := Node3D.new()
		wheel_pivot.name = "WheelSpinPivot"
		wheel_pivot.position = Vector3(0, 0.62, wheel_z)
		display.add_child(wheel_pivot)
		_bike_wheels.append(wheel_pivot)

		var tire := MeshInstance3D.new()
		var tire_mesh := TorusMesh.new()
		tire_mesh.inner_radius = 0.39
		tire_mesh.outer_radius = 0.47
		tire.mesh = tire_mesh
		tire.material_override = rubber
		tire.rotation.y = PI / 2.0
		wheel_pivot.add_child(tire)

		var rim := MeshInstance3D.new()
		var rim_mesh := TorusMesh.new()
		rim_mesh.inner_radius = 0.345
		rim_mesh.outer_radius = 0.365
		rim.mesh = rim_mesh
		rim.material_override = metal
		rim.rotation.y = PI / 2.0
		wheel_pivot.add_child(rim)

		for spoke_index in range(12):
			var angle := TAU * float(spoke_index) / 12.0
			var rim_point := Vector3(0, sin(angle) * 0.35, cos(angle) * 0.35)
			_add_rod(wheel_pivot, Vector3.ZERO, rim_point, 0.009, metal)
		_add_ellipsoid_to(wheel_pivot, "Rusty wheel hub", Vector3.ZERO, Vector3(0.075, 0.075, 0.075), rust)

	# Frame triangle, fork, seat post and handlebars.
	var rear_hub := Vector3(0, 0.62, 1.12)
	var crank := Vector3(0, 0.7, 0.12)
	var seat_joint := Vector3(0, 1.32, 0.42)
	var front_hub := Vector3(0, 0.62, -1.12)
	var head_joint := Vector3(0, 1.28, -0.72)
	_add_rod(display, rear_hub, crank, 0.035, rust)
	_add_rod(display, crank, seat_joint, 0.035, metal)
	_add_rod(display, seat_joint, rear_hub, 0.035, metal)
	_add_rod(display, seat_joint, head_joint, 0.035, rust)
	_add_rod(display, head_joint, front_hub, 0.035, metal)
	_add_rod(display, crank, front_hub, 0.028, metal)
	_add_rod(display, seat_joint, Vector3(0, 1.57, 0.48), 0.035, metal)
	_add_rod(display, Vector3(0, 1.57, 0.48), Vector3(0, 1.62, 0.15), 0.06, leather)
	_add_rod(display, head_joint, Vector3(0, 1.68, -0.86), 0.035, rust)
	_add_rod(display, Vector3(0, 1.68, -0.86), Vector3(0, 1.68, -1.08), 0.035, metal)
	_add_rod(display, Vector3(-0.45, 1.66, -1.08), Vector3(0.45, 1.66, -1.08), 0.035, metal)
	_add_rod(display, Vector3(-0.45, 1.66, -1.08), Vector3(-0.53, 1.66, -1.08), 0.06, leather)
	_add_rod(display, Vector3(0.45, 1.66, -1.08), Vector3(0.53, 1.66, -1.08), 0.06, leather)
	_add_rod(display, crank + Vector3(0, 0.03, 0), Vector3(-0.23, 0.52, 0.12), 0.024, metal)
	_add_rod(display, crank + Vector3(0, -0.03, 0), Vector3(0.23, 0.88, 0.12), 0.024, metal)
	_add_box_mesh(display, "Left pedal", Vector3(-0.24, 0.51, 0.12), Vector3(0.22, 0.045, 0.09), leather)
	_add_box_mesh(display, "Right pedal", Vector3(0.24, 0.89, 0.12), Vector3(0.22, 0.045, 0.09), leather)
	_add_ellipsoid_to(display, "Front lamp body", Vector3(0, 1.38, -0.91), Vector3(0.16, 0.14, 0.12), metal)
	_add_ellipsoid_to(display, "Front lamp lens", Vector3(0, 1.38, -1.025), Vector3(0.11, 0.09, 0.035), lamp_glow)
	_add_box_mesh(display, "Small front basket", Vector3(0, 1.22, -1.23), Vector3(0.58, 0.34, 0.42), rust)
	_add_box_mesh(display, "Yashcher plate", Vector3(0, 0.98, -0.81), Vector3(0.38, 0.18, 0.035), leather)

	var plate_label := Label3D.new()
	plate_label.text = "ЯЩЕР"
	plate_label.position = Vector3(0, 1.0, -0.84)
	plate_label.font_size = 26
	plate_label.pixel_size = 0.006
	plate_label.modulate = Color(0.79, 0.64, 0.39)
	display.add_child(plate_label)

	var rider_pivot := Node3D.new()
	rider_pivot.name = "YuziRiderPivot"
	rider_pivot.position = Vector3(0, 1.8, 0.25)
	display.add_child(rider_pivot)
	var rider := Node3D.new()
	rider.name = "YuziRiderGeometry"
	rider.position = -rider_pivot.position
	rider_pivot.add_child(rider)
	_yuzi_rider_pivot = rider_pivot

	# Yuzi is hunched forward over the handlebars, bundled in an old coat.
	_add_ellipsoid_to(rider, "Yuzi skirt", Vector3(0, 1.38, 0.38), Vector3(0.39, 0.31, 0.42), coat)
	_add_capsule_to(rider, "Yuzi hunched coat", Vector3(0, 1.78, 0.28), 0.29, 0.83, coat)
	_add_ellipsoid_to(rider, "Old shawl", Vector3(0, 2.05, 0.3), Vector3(0.36, 0.16, 0.31), scarf)
	_add_capsule_to(rider, "Yuzi neck", Vector3(0, 2.17, 0.05), 0.105, 0.3, skin)
	_add_ellipsoid_to(rider, "Yuzi face", Vector3(0, 2.43, -0.015), Vector3(0.21, 0.3, 0.2), skin_light)
	_add_ellipsoid_to(rider, "Deep left cheek", Vector3(-0.15, 2.37, -0.12), Vector3(0.08, 0.13, 0.08), skin)
	_add_ellipsoid_to(rider, "Deep right cheek", Vector3(0.15, 2.37, -0.12), Vector3(0.08, 0.13, 0.08), skin)
	_add_ellipsoid_to(rider, "Grey hair cap", Vector3(0, 2.68, 0.02), Vector3(0.23, 0.14, 0.22), hair)
	_add_ellipsoid_to(rider, "Grey hair bun", Vector3(0, 2.55, 0.2), Vector3(0.16, 0.17, 0.14), hair)
	_add_ellipsoid_to(rider, "Left tired eye", Vector3(-0.085, 2.47, -0.192), Vector3(0.04, 0.025, 0.018), eye)
	_add_ellipsoid_to(rider, "Right tired eye", Vector3(0.085, 2.47, -0.192), Vector3(0.04, 0.025, 0.018), eye)
	_add_box_mesh(rider, "Left heavy brow", Vector3(-0.085, 2.52, -0.19), Vector3(0.12, 0.027, 0.025), hair)
	_add_box_mesh(rider, "Right heavy brow", Vector3(0.085, 2.52, -0.19), Vector3(0.12, 0.027, 0.025), hair)
	_add_rod(rider, Vector3(-0.06, 2.35, -0.19), Vector3(-0.045, 2.29, -0.2), 0.008, skin)
	_add_rod(rider, Vector3(0.07, 2.35, -0.19), Vector3(0.055, 2.29, -0.2), 0.008, skin)
	_add_box_mesh(rider, "Yuzi closed mouth", Vector3(0, 2.29, -0.205), Vector3(0.07, 0.018, 0.018), skin_shadow_material())

	# Arms angle forward to grasp the grips, old gloves cover the hands.
	for side in [-1.0, 1.0]:
		var shoulder := Vector3(side * 0.24, 1.98, 0.05)
		var elbow := Vector3(side * 0.38, 1.72, -0.45)
		var hand := Vector3(side * 0.45, 1.66, -1.0)
		_add_rod(rider, shoulder, elbow, 0.105, coat_light)
		_add_rod(rider, elbow, hand, 0.075, coat)
		_add_ellipsoid_to(rider, "Yuzi gloved hand", hand, Vector3(0.1, 0.085, 0.09), leather)

	_village_bike = display

func _add_rod(parent: Node3D, start: Vector3, finish: Vector3, radius: float, material: Material) -> void:
	var direction := finish - start
	var rod := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = direction.length()
	rod.mesh = cylinder
	rod.material_override = material
	rod.position = (start + finish) * 0.5
	if direction.length() > 0.001:
		rod.quaternion = Quaternion(Vector3.UP, direction.normalized())
	parent.add_child(rod)

func _add_ellipsoid_to(parent: Node3D, label: String, position: Vector3, scale_value: Vector3, material: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = label
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	mesh.mesh = sphere
	mesh.position = position
	mesh.scale = scale_value
	mesh.material_override = material
	parent.add_child(mesh)
	return mesh

func _add_capsule_to(parent: Node3D, label: String, position: Vector3, radius: float, height: float, material: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = label
	var capsule := CapsuleMesh.new()
	capsule.radius = radius
	capsule.height = height
	mesh.mesh = capsule
	mesh.position = position
	mesh.material_override = material
	parent.add_child(mesh)
	return mesh

func _add_box_mesh(parent: Node3D, label: String, position: Vector3, size: Vector3, material: Material) -> void:
	var mesh := MeshInstance3D.new()
	mesh.name = label
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.position = position
	mesh.material_override = material
	parent.add_child(mesh)

func skin_shadow_material() -> StandardMaterial3D:
	return _material(Color(0.12, 0.075, 0.07), 0.98)

func _add_weathered_house_details() -> void:
	var wood_dark := _material(Color(0.055, 0.045, 0.04), 0.98)
	var wood_mid := _material(Color(0.19, 0.12, 0.075), 0.98)
	var glass := _material(Color(0.018, 0.04, 0.065), 0.42, 0.18)
	var window_glow := _material(Color(0.5, 0.22, 0.065), 0.68)
	window_glow.emission_enabled = true
	window_glow.emission = Color(0.24, 0.07, 0.012)
	window_glow.emission_energy_multiplier = 0.55

	# Boarded windows and irregular planks on grandfather's house.
	# Explicit calls keep this section simple to parse in every Godot 4.x editor.
	_add_weathered_window(-1.0, wood_dark, wood_mid, glass)
	_add_weathered_window(1.0, wood_dark, wood_mid, glass)

	_add_weathered_plank(0, wood_mid)
	_add_weathered_plank(1, wood_mid)
	_add_weathered_plank(2, wood_mid)
	_add_weathered_plank(3, wood_mid)
	_add_weathered_plank(4, wood_mid)
	_add_weathered_plank(5, wood_mid)
	_add_weathered_plank(6, wood_mid)
	_add_weathered_plank(7, wood_mid)
	_add_weathered_plank(8, wood_mid)

	# Broken boards, loose tiles and a door that looks swollen from rain.
	_add_box_mesh(self, "Grandfather door panel", Vector3(-8, 1.35, -7.68), Vector3(1.45, 2.5, 0.09), wood_dark)
	_add_box_mesh(self, "Door diagonal brace", Vector3(-8, 1.35, -7.59), Vector3(1.55, 0.12, 0.06), wood_mid)
	_add_ellipsoid_to(self, "Rusty door knob", Vector3(-7.42, 1.3, -7.54), Vector3(0.07, 0.07, 0.06), _material(Color(0.31, 0.13, 0.045), 0.55, 0.65))

	# Sparse lit window in the empty cottage, a disturbing sign that someone is home.
	_add_box_mesh(self, "Cottage distant window", Vector3(14, 2.7, -20.83), Vector3(1.15, 1.0, 0.06), window_glow)
	_add_box_mesh(self, "Cottage window divider", Vector3(14, 2.7, -20.76), Vector3(0.05, 1.0, 0.05), wood_dark)
	_add_box_mesh(self, "Cottage window sill", Vector3(14, 2.17, -20.75), Vector3(1.35, 0.08, 0.15), wood_dark)

	# A rusty warning sign hangs crookedly beside the lane.
	_add_rod(self, Vector3(2.5, 3.2, 9.0), Vector3(2.5, 2.4, 9.0), 0.045, wood_dark)
	_add_box_mesh(self, "Crooked warning plank", Vector3(2.55, 2.65, 8.95), Vector3(1.4, 0.42, 0.11), wood_mid)


func _add_weathered_window(side: float, wood_dark: Material, wood_mid: Material, glass: Material) -> void:
	var window_x: float = -8.0 + side * 3.1
	_add_box_mesh(self, "Grandpa window dark glass", Vector3(window_x, 2.85, -7.82), Vector3(1.05, 1.0, 0.06), glass)
	_add_box_mesh(self, "Grandpa window frame top", Vector3(window_x, 3.4, -7.75), Vector3(1.28, 0.09, 0.1), wood_dark)
	_add_box_mesh(self, "Grandpa window frame bottom", Vector3(window_x, 2.3, -7.75), Vector3(1.28, 0.09, 0.1), wood_dark)
	_add_box_mesh(self, "Grandpa window frame left", Vector3(window_x - 0.59, 2.85, -7.75), Vector3(0.09, 1.18, 0.1), wood_dark)
	_add_box_mesh(self, "Grandpa window frame right", Vector3(window_x + 0.59, 2.85, -7.75), Vector3(0.09, 1.18, 0.1), wood_dark)
	_add_box_mesh(self, "Window cross", Vector3(window_x, 2.85, -7.68), Vector3(0.045, 1.0, 0.045), wood_mid)
	_add_box_mesh(self, "Window shutter", Vector3(window_x - side * 0.78, 2.85, -7.73), Vector3(0.32, 1.12, 0.13), wood_mid)

func _add_weathered_plank(plank_index: int, wood_mid: Material) -> void:
	var plank_y: float = 0.55 + float(plank_index) * 0.46
	var plank_x: float = -8.0 + sin(float(plank_index) * 1.9) * 0.06
	_add_box_mesh(self, "Warped exterior board " + str(plank_index), Vector3(plank_x, plank_y, -7.79), Vector3(0.07, 0.39, 0.035), wood_mid)

func _add_village_lamps() -> void:
	var iron := _material(Color(0.035, 0.043, 0.055), 0.58, 0.65)
	var glass := _material(Color(0.78, 0.34, 0.11), 0.5)
	glass.emission_enabled = true
	glass.emission = Color(0.9, 0.19, 0.035)
	glass.emission_energy_multiplier = 1.1
	for lamp_position in [Vector3(-5.0, 0.0, 17.0), Vector3(5.5, 0.0, -6.0), Vector3(19.0, 0.0, -25.0)]:
		_add_rod(self, lamp_position, lamp_position + Vector3(0, 4.1, 0), 0.075, iron)
		_add_rod(self, lamp_position + Vector3(0, 4.05, 0), lamp_position + Vector3(0.52, 4.05, -0.15), 0.055, iron)
		_add_ellipsoid_to(self, "Old street lamp glass", lamp_position + Vector3(0.52, 3.88, -0.15), Vector3(0.17, 0.23, 0.17), glass)
		_add_point_light(lamp_position + Vector3(0.52, 3.7, -0.15), Color(0.9, 0.36, 0.13), 0.48, 7.5)

func _add_dead_grass_and_rubble() -> void:
	var grass_material := _material(Color(0.11, 0.13, 0.075), 1.0)
	var dry_material := _material(Color(0.23, 0.17, 0.095), 1.0)
	var rock_material := _material(Color(0.16, 0.17, 0.16), 0.98)
	for index in range(38):
		var x := sin(float(index) * 7.31) * 17.0
		var z := cos(float(index) * 3.77) * 39.0
		if absf(x) < 3.7:
			x += 5.2 if x >= 0.0 else -5.2
		var base := Vector3(x, 0.03, z)
		_add_rod(self, base, base + Vector3(0.09, 0.26 + fmod(float(index) * 0.07, 0.22), 0.02), 0.018, grass_material)
		_add_rod(self, base, base + Vector3(-0.1, 0.19 + fmod(float(index) * 0.05, 0.19), -0.03), 0.015, dry_material)
	for index in range(15):
		var x := sin(float(index) * 5.2) * 22.0
		var z := cos(float(index) * 8.1) * 35.0
		var stone := _add_ellipsoid_to(self, "Roadside broken stone", Vector3(x, 0.06, z), Vector3(0.25, 0.12, 0.19), rock_material)
		stone.rotation.y = float(index) * 0.77
	_add_box_mesh(self, "Broken fence plank on ground", Vector3(10.2, 0.08, 4.0), Vector3(2.2, 0.08, 0.16), dry_material)
	_add_box_mesh(self, "Fallen fence post", Vector3(9.8, 0.09, 4.5), Vector3(0.14, 0.1, 1.1), wood_material_for_debris())

func _add_power_poles_and_wires() -> void:
	var pole := _material(Color(0.12, 0.085, 0.055), 0.99)
	var wire := _material(Color(0.022, 0.025, 0.03), 0.78, 0.45)
	for pole_position in [Vector3(-7.5, 0.0, 19.0), Vector3(-7.5, 0.0, -8.0), Vector3(-7.5, 0.0, -35.0)]:
		_add_rod(self, pole_position, pole_position + Vector3(0, 6.2, 0), 0.14, pole)
		_add_rod(self, pole_position + Vector3(-0.62, 5.8, 0), pole_position + Vector3(0.62, 5.8, 0), 0.065, pole)
	for index in range(2):
		var z1 := 19.0 - float(index) * 27.0
		var z2 := z1 - 27.0
		_add_rod(self, Vector3(-7.5, 5.8, z1), Vector3(-7.5, 5.35, z2), 0.012, wire)

func _add_puddles() -> void:
	var water := _material(Color(0.025, 0.043, 0.055), 0.16, 0.38)
	for puddle_position in [Vector3(2.6, -0.015, 14.0), Vector3(-3.0, -0.012, -2.0), Vector3(4.0, -0.01, -19.0), Vector3(-5.0, -0.01, -32.0)]:
		var puddle := _add_ellipsoid_to(self, "Cold roadside puddle", puddle_position, Vector3(1.35, 0.025, 0.62), water)
		puddle.rotation.y = 0.35

func wood_material_for_debris() -> StandardMaterial3D:
	return _material(Color(0.17, 0.105, 0.06), 0.99)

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

func _material(color: Color, roughness: float = 0.92, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	if _chapter_one_visuals and _grunge_texture != null and roughness > 0.8:
		material.albedo_texture = _grunge_texture
		material.uv1_scale = Vector3(3.0, 3.0, 3.0)
	return material
