extends Node3D
class_name TeshevleWorld

const StepanScript = preload("res://scripts/stepan.gd")
const FionaScript = preload("res://scripts/fiona.gd")
const PhantomScript = preload("res://scripts/phantom.gd")
const InteractableScript = preload("res://scripts/interactable.gd")
const VillageMapExpansionScene: PackedScene = preload("res://scenes/chapters/village_map_expansion.tscn")

var player_spawn := Vector3(0, 0, 18)
var _grunge_texture: NoiseTexture2D
var _surface_normal_texture: NoiseTexture2D
var _wall_texture: NoiseTexture2D
var _wood_texture: NoiseTexture2D
var _floor_texture: NoiseTexture2D
var _metal_texture: NoiseTexture2D
var _chapter_one_visuals := false
var _village_bike: Node3D
var _yuzi_rider_pivot: Node3D
var _bike_wheels: Array[Node3D] = []
var _bike_clock := 0.0
var _bike_departing := false
var _quest_triggers: Array[Area3D] = []

func _process(delta: float) -> void:
	_scan_quest_triggers()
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

func open_school_exit() -> void:
	var door := get_node_or_null("SchoolExitDoorPivot") as AnimatableBody3D
	if door == null or bool(door.get_meta("opening", false)):
		return
	door.set_meta("opening", true)
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(door, "rotation:y", PI * 0.5, 1.15)
	await tween.finished
	GameState.show_message("Задняя дверь школы скрипит и остаётся открытой.")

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
	_create_surface_textures()
	var world_environment := WorldEnvironment.new()
	world_environment.name = "CinematicWorldEnvironment"
	var environment := Environment.new()

	# Procedural night sky: the moonlight direction is shared with the sky shader.
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.008, 0.014, 0.035)
	sky_material.sky_horizon_color = Color(0.045, 0.065, 0.105) if chapter_number == 1 else Color(0.065, 0.075, 0.09)
	sky_material.ground_bottom_color = Color(0.008, 0.009, 0.013)
	sky_material.ground_horizon_color = Color(0.025, 0.032, 0.045)
	sky_material.sky_curve = 0.22
	sky_material.ground_curve = 0.12
	sky_material.energy_multiplier = 0.42
	sky_material.use_debanding = true
	var sky := Sky.new()
	sky.sky_material = sky_material
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.background_energy_multiplier = 0.72
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.28, 0.34, 0.49) if chapter_number == 1 else (Color(0.32, 0.36, 0.40) if chapter_number == 2 else Color(0.29, 0.34, 0.37))
	environment.ambient_light_energy = 0.38 if chapter_number == 1 else (0.42 if chapter_number == 2 else 0.34)
	environment.ambient_light_sky_contribution = 0.58

	# Filmic contrast and controlled highlights preserve detail in flashlight beams.
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	environment.tonemap_agx_contrast = 1.12
	environment.tonemap_agx_white = 15.0
	environment.adjustment_enabled = true
	environment.adjustment_brightness = 1.08 if chapter_number == 1 else (1.10 if chapter_number == 2 else 1.04)
	environment.adjustment_contrast = 1.10 if chapter_number == 1 else 1.08
	environment.adjustment_saturation = 0.70 if chapter_number == 1 else (0.76 if chapter_number == 2 else 0.58)

	# Forward+ screen-space effects: restrained SSAO and a small amount of indirect bounce.
	environment.ssao_enabled = true
	environment.ssao_radius = 1.05
	environment.ssao_intensity = 1.05
	environment.ssao_power = 1.32
	environment.ssao_detail = 0.22
	environment.ssao_sharpness = 0.88
	environment.ssil_enabled = false
	environment.ssil_radius = 1.8
	environment.ssil_intensity = 0.18
	environment.ssil_sharpness = 0.92

	# Reflections are restricted to the wet village road and hospital floor scenes.
	environment.ssr_enabled = chapter_number == 3
	environment.ssr_max_steps = 20
	environment.ssr_fade_in = 0.12
	environment.ssr_fade_out = 2.5
	environment.ssr_depth_tolerance = 0.22

	# Glow makes practical lamps and the flashlight bloom softly, not as neon blobs.
	environment.glow_enabled = true
	environment.glow_intensity = 0.30
	environment.glow_strength = 0.62
	environment.glow_bloom = 0.055
	environment.glow_hdr_threshold = 1.22
	environment.glow_hdr_scale = 1.35

	# Cheap distance fog plus low-density volumetric fog for visible light shafts.
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	environment.fog_light_color = Color(0.09, 0.12, 0.20) if chapter_number == 1 else (Color(0.12, 0.14, 0.16) if chapter_number == 2 else Color(0.10, 0.14, 0.15))
	environment.fog_light_energy = 0.72
	environment.fog_density = 0.007 if chapter_number == 1 else 0.006
	environment.fog_sky_affect = 0.32
	environment.fog_height = 0.0
	environment.fog_height_density = 0.018
	environment.volumetric_fog_enabled = true
	environment.volumetric_fog_density = 0.0045 if chapter_number == 1 else (0.0035 if chapter_number == 2 else 0.0040)
	environment.volumetric_fog_albedo = Color(0.40, 0.47, 0.63) if chapter_number == 1 else Color(0.47, 0.53, 0.54)
	environment.volumetric_fog_emission = Color(0.018, 0.022, 0.038)
	environment.volumetric_fog_emission_energy = 0.28
	environment.volumetric_fog_anisotropy = 0.32
	environment.volumetric_fog_length = 36.0 if chapter_number == 1 else 30.0
	environment.volumetric_fog_detail_spread = 2.4
	environment.volumetric_fog_gi_inject = 0.0
	environment.volumetric_fog_temporal_reprojection_enabled = true
	environment.volumetric_fog_temporal_reprojection_amount = 0.72

	world_environment.environment = environment
	add_child(world_environment)

	var moon := DirectionalLight3D.new()
	moon.name = "ColdMoonlight"
	moon.rotation_degrees = Vector3(-38, -32, 0)
	moon.light_color = Color(0.46, 0.56, 0.82)
	moon.light_energy = 0.68 if chapter_number == 1 else (0.60 if chapter_number == 2 else 0.50)
	moon.light_angular_distance = 0.32
	moon.light_volumetric_fog_energy = 0.72
	moon.shadow_enabled = true
	moon.shadow_opacity = 0.82
	moon.shadow_bias = 0.035
	moon.shadow_normal_bias = 1.45
	moon.shadow_blur = 1.35
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	moon.directional_shadow_blend_splits = true
	moon.directional_shadow_max_distance = 32.0
	moon.directional_shadow_split_1 = 0.18
	moon.directional_shadow_split_2 = 0.56
	moon.directional_shadow_split_3 = 0.48
	add_child(moon)

	# A dim, broad fill keeps silhouettes readable without flattening the night.
	var fill := DirectionalLight3D.new()
	fill.name = "ColdSkyFill"
	fill.rotation_degrees = Vector3(-18, 148, 0)
	fill.light_color = Color(0.18, 0.25, 0.42)
	fill.light_energy = 0.14 if chapter_number == 1 else 0.16
	fill.shadow_enabled = false
	fill.light_volumetric_fog_energy = 0.18
	add_child(fill)

func _create_surface_textures() -> void:
	var color_noise := FastNoiseLite.new()
	color_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	color_noise.frequency = 0.038
	color_noise.fractal_octaves = 5
	color_noise.fractal_gain = 0.52
	color_noise.fractal_lacunarity = 2.15

	_grunge_texture = NoiseTexture2D.new()
	_grunge_texture.width = 512
	_grunge_texture.height = 512
	_grunge_texture.seamless = true
	_grunge_texture.generate_mipmaps = true
	_grunge_texture.noise = color_noise
	var grunge_gradient := Gradient.new()
	grunge_gradient.set_color(0, Color(0.43, 0.43, 0.43))
	grunge_gradient.add_point(0.28, Color(0.61, 0.61, 0.61))
	grunge_gradient.add_point(0.58, Color(0.82, 0.82, 0.82))
	grunge_gradient.set_color(1, Color(1.0, 1.0, 1.0))
	_grunge_texture.color_ramp = grunge_gradient

	var normal_noise := FastNoiseLite.new()
	normal_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	normal_noise.frequency = 0.19
	normal_noise.fractal_octaves = 4
	normal_noise.fractal_gain = 0.55
	_surface_normal_texture = NoiseTexture2D.new()
	_surface_normal_texture.width = 256
	_surface_normal_texture.height = 256
	_surface_normal_texture.seamless = true
	_surface_normal_texture.generate_mipmaps = true
	_surface_normal_texture.as_normal_map = true
	_surface_normal_texture.bump_strength = 0.62
	_surface_normal_texture.noise = normal_noise
	_wall_texture = _make_detail_texture(0.052, 5, 0.48, Color(0.48, 0.48, 0.48), Color(1.0, 1.0, 1.0), false)
	_wood_texture = _make_detail_texture(0.095, 4, 0.58, Color(0.35, 0.35, 0.35), Color(1.0, 1.0, 1.0), false)
	_floor_texture = _make_detail_texture(0.032, 5, 0.52, Color(0.42, 0.42, 0.42), Color(1.0, 1.0, 1.0), false)
	_metal_texture = _make_detail_texture(0.16, 3, 0.62, Color(0.60, 0.60, 0.60), Color(1.0, 1.0, 1.0), false)
	_chapter_one_visuals = true


func _make_detail_texture(frequency: float, octaves: int, gain: float, dark: Color, light: Color, normal_map: bool) -> NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = frequency
	noise.fractal_octaves = octaves
	noise.fractal_gain = gain
	var texture := NoiseTexture2D.new()
	texture.width = 512
	texture.height = 512
	texture.seamless = true
	texture.generate_mipmaps = true
	texture.as_normal_map = normal_map
	texture.noise = noise
	var gradient := Gradient.new()
	gradient.set_color(0, dark)
	gradient.set_color(1, light)
	texture.color_ramp = gradient
	return texture


func _textured_material(color: Color, texture: Texture2D, uv_scale: Vector3, roughness: float = 0.94, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.albedo_texture = texture
	material.uv1_scale = uv_scale
	material.roughness = roughness
	material.metallic = metallic
	if _surface_normal_texture != null:
		material.normal_enabled = true
		material.normal_texture = _surface_normal_texture
		material.normal_scale = 0.16 if metallic > 0.3 else 0.24
	return material


func _add_textured_detail(parent: Node3D, label: String, position: Vector3, size: Vector3, material: Material, rotation: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = label
	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box
	mesh_instance.material_override = material
	mesh_instance.position = position
	mesh_instance.rotation_degrees = rotation
	parent.add_child(mesh_instance)
	return mesh_instance


func _add_interior_furniture_detail(chapter_number: int) -> void:
	var wood := _textured_material(Color(0.30, 0.19, 0.11), _wood_texture, Vector3(1.4, 1.4, 1.4), 0.96)
	var wood_dark := _textured_material(Color(0.095, 0.065, 0.045), _wood_texture, Vector3(1.8, 1.8, 1.8), 0.98)
	var wall := _textured_material(Color(0.28, 0.27, 0.23), _wall_texture, Vector3(2.2, 2.2, 2.2), 0.98)
	var floor := _textured_material(Color(0.19, 0.15, 0.11), _floor_texture, Vector3(2.0, 2.0, 2.0), 0.98)
	var metal := _textured_material(Color(0.18, 0.20, 0.20), _metal_texture, Vector3(1.0, 1.0, 1.0), 0.62, 0.68)
	var fabric := _material(Color(0.23, 0.20, 0.16), 1.0)
	var paper := _material(Color(0.62, 0.57, 0.43), 0.99)
	if chapter_number == 1:
		# Grandfather's table: four turned legs, apron, drawer and iron pulls.
		for x in [-0.68, 0.68]:
			for z in [-0.37, 0.37]:
				_add_textured_detail(self, "GrandpaTable_TurnedLeg_" + str(x) + "_" + str(z), Vector3(-6.3 + x, 0.30, -12.4 + z), Vector3(0.10, 0.56, 0.10), wood_dark)
		_add_textured_detail(self, "GrandpaTable_Apron", Vector3(-6.3, 0.48, -12.4), Vector3(1.48, 0.16, 0.72), wood_dark)
		_add_textured_detail(self, "GrandpaTable_DrawerFront", Vector3(-6.3, 0.57, -11.88), Vector3(0.72, 0.19, 0.035), wood)
		_add_textured_detail(self, "GrandpaTable_DrawerPull", Vector3(-6.3, 0.57, -11.84), Vector3(0.10, 0.035, 0.035), metal)
		# Bed frame, layered mattress, rumpled blanket and a sagging pillow.
		for x in [-1.0, 1.0]:
			for z in [-0.42, 0.42]:
				_add_textured_detail(self, "GrandpaBed_Leg_" + str(x) + "_" + str(z), Vector3(-5.4 + x, 0.24, -14.3 + z), Vector3(0.13, 0.44, 0.13), wood_dark)
		_add_textured_detail(self, "GrandpaBed_BedsideRail", Vector3(-5.4, 0.54, -13.78), Vector3(2.15, 0.18, 0.12), wood)
		_add_textured_detail(self, "GrandpaBed_Mattress", Vector3(-5.4, 0.91, -14.3), Vector3(2.18, 0.18, 0.94), fabric)
		_add_textured_detail(self, "GrandpaBed_RumpledBlanket", Vector3(-5.4, 1.025, -14.05), Vector3(2.02, 0.07, 0.57), fabric, Vector3(0, 0, -2.0))
		_add_textured_detail(self, "GrandpaBed_Pillow", Vector3(-5.4, 1.04, -14.92), Vector3(0.78, 0.12, 0.42), paper, Vector3(0, 0, 3.0))
		# Wardrobe panels, crown moulding, hinges and two old handles.
		_add_textured_detail(self, "GrandpaWardrobe_Crown", Vector3(-11.0, 2.46, -11.9), Vector3(1.18, 0.13, 1.22), wood)
		_add_textured_detail(self, "GrandpaWardrobe_Base", Vector3(-11.0, 0.10, -11.9), Vector3(1.12, 0.16, 1.16), wood_dark)
		for x in [-11.25, -10.75]:
			_add_textured_detail(self, "GrandpaWardrobe_DoorInset_" + str(x), Vector3(x, 1.22, -11.32), Vector3(0.38, 1.95, 0.035), wood)
			_add_textured_detail(self, "GrandpaWardrobe_Handle_" + str(x), Vector3(x + 0.16, 1.2, -11.27), Vector3(0.035, 0.18, 0.045), metal)
		# Chair back and crossbars.
		for x in [-9.48, -8.92]:
			_add_textured_detail(self, "GrandpaChair_BackPost_" + str(x), Vector3(x, 1.12, -12.55), Vector3(0.09, 0.92, 0.10), wood_dark)
		_add_textured_detail(self, "GrandpaChair_Backrest", Vector3(-9.2, 1.48, -12.55), Vector3(0.72, 0.15, 0.12), wood)
		# Wall shelf with a few old books and ceramic jars.
		_add_textured_detail(self, "GrandpaShelf_Board", Vector3(-9.8, 2.35, -15.72), Vector3(2.2, 0.12, 0.30), wood_dark)
		for i in range(4):
			_add_textured_detail(self, "GrandpaShelf_Book_" + str(i), Vector3(-10.55 + float(i) * 0.34, 2.57, -15.72), Vector3(0.22, 0.34 + float(i % 2) * 0.08, 0.24), paper if i % 2 == 0 else wood)
		# Wall cracks and damp skirting strips, kept as non-colliding geometry.
		for i in range(5):
			_add_textured_detail(self, "GrandpaWall_DampSkirting_" + str(i), Vector3(-10.0 + float(i) * 0.95, 0.22, -15.82), Vector3(0.9, 0.22, 0.06), wall)
	elif chapter_number == 2:
		# Classroom desks receive individual tops, metal legs, books and inkwells.
		for desk_index in range(3):
			var x := 3.4 + float(desk_index % 2) * 2.2
			var z := -18.0 - float(desk_index) * 2.0
			_add_textured_detail(self, "SchoolDesk_Top_" + str(desk_index), Vector3(x, 1.12, z), Vector3(1.75, 0.12, 0.92), wood)
			for leg_x in [-0.72, 0.72]:
				for leg_z in [-0.34, 0.34]:
					_add_textured_detail(self, "SchoolDesk_Leg_" + str(desk_index) + "_" + str(leg_x) + "_" + str(leg_z), Vector3(x + leg_x, 0.55, z + leg_z), Vector3(0.055, 1.05, 0.055), metal)
			_add_textured_detail(self, "SchoolDesk_Book_" + str(desk_index), Vector3(x - 0.25, 1.22, z), Vector3(0.48, 0.07, 0.34), paper, Vector3(0, 0, -4.0))
		# Locker doors, ventilation slots and handles.
		for locker_index in range(4):
			var x := -9.72 + float(locker_index) * 0.74
			_add_textured_detail(self, "SchoolLocker_Door_" + str(locker_index), Vector3(x, 1.1, -12.32), Vector3(0.66, 2.05, 0.055), metal)
			_add_textured_detail(self, "SchoolLocker_Handle_" + str(locker_index), Vector3(x + 0.22, 1.12, -12.27), Vector3(0.035, 0.20, 0.045), wood_dark)
			for slot in range(3):
				_add_textured_detail(self, "SchoolLocker_Vent_" + str(locker_index) + "_" + str(slot), Vector3(x, 1.72 + float(slot) * 0.09, -12.265), Vector3(0.30, 0.025, 0.018), wood_dark)
	else:
		# Hospital bed rails, undercarriage, casters and instrument tray.
		for x in [-4.25, -2.55]:
			for z in [13.0, 15.0]:
				_add_textured_detail(self, "HospitalBed_Leg_" + str(x) + "_" + str(z), Vector3(x, 0.32, z), Vector3(0.08, 0.58, 0.08), metal)
				_add_textured_detail(self, "HospitalBed_Caster_" + str(x) + "_" + str(z), Vector3(x, 0.08, z), Vector3(0.18, 0.12, 0.18), wood_dark)
		_add_textured_detail(self, "HospitalBed_Rail_Left", Vector3(-4.5, 0.92, 14.0), Vector3(0.07, 0.55, 2.8), metal)
		_add_textured_detail(self, "HospitalBed_Rail_Right", Vector3(-2.3, 0.92, 14.0), Vector3(0.07, 0.55, 2.8), metal)
		_add_textured_detail(self, "HospitalBed_Mattress", Vector3(-3.4, 0.79, 14.0), Vector3(1.95, 0.18, 3.2), fabric)
		# Archive cabinet drawers, labels, and file folders.
		for drawer in range(4):
			_add_textured_detail(self, "ArchiveCabinet_Drawer_" + str(drawer), Vector3(-5.45, 0.7 + float(drawer) * 0.58, -22.0), Vector3(1.15, 0.48, 0.07), metal)
			_add_textured_detail(self, "ArchiveCabinet_Label_" + str(drawer), Vector3(-5.45, 0.7 + float(drawer) * 0.58, -21.95), Vector3(0.26, 0.08, 0.025), paper)
		# Small medicine bottles on the nurse station.
		for bottle in range(3):
			var bottle_material := _material(Color(0.35 + float(bottle) * 0.08, 0.48, 0.44), 0.34, 0.08)
			_add_textured_detail(self, "NurseStation_Bottle_" + str(bottle), Vector3(3.2 + float(bottle) * 0.48, 1.42, -9.0), Vector3(0.16, 0.34, 0.16), bottle_material)

func _build_village() -> void:
	player_spawn = Vector3(0, 0, 25)
	_add_static_box("Village ground", Vector3(0, -0.55, 0), Vector3(110, 1, 110), Color(0.10, 0.13, 0.105))
	_add_static_box("Old road", Vector3(0, 0.02, -1), Vector3(5.5, 0.12, 88), Color(0.16, 0.16, 0.15), true, 0.48, 0.08)
	_add_static_box("Roadside mud", Vector3(-4.3, -0.44, 0), Vector3(3.2, 0.12, 82), Color(0.095, 0.085, 0.075), false)

	_add_open_house("Дом деда", Vector3(-8, 2.5, -12), Vector3(10, 5, 8), Color(0.24, 0.22, 0.19))
	_add_gabled_roof("Grandpa house", Vector3(-8, 0, -12), Vector2(10.0, 8.0), 5.0, Color(0.105, 0.075, 0.07))
	_add_grandpa_house_exterior()
	_add_static_box("Grandpa table", Vector3(-6.3, 0.58, -12.4), Vector3(1.7, 0.16, 1.0), Color(0.24, 0.16, 0.105), false)
	_add_static_box("Grandpa chair", Vector3(-9.2, 0.48, -12.2), Vector3(0.7, 0.9, 0.7), Color(0.18, 0.13, 0.09))
	_add_static_box("Old wardrobe", Vector3(-11.0, 1.2, -11.9), Vector3(1.0, 2.4, 1.1), Color(0.12, 0.09, 0.07))
	_add_static_box("Old bed", Vector3(-5.4, 0.45, -14.3), Vector3(2.4, 0.8, 1.1), Color(0.2, 0.17, 0.14))
	_add_interior_furniture_detail(1)
	_add_point_light(Vector3(-8, 3.8, -12), Color(0.82, 0.58, 0.34), 0.32, 7.0)

	_add_building("Пустой дом", Vector3(14, 2.3, -25), Vector3(9, 4.6, 8), Color(0.19, 0.2, 0.18))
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
	var village_map_expansion := VillageMapExpansionScene.instantiate() as Node3D
	if village_map_expansion != null:
		village_map_expansion.name = "VillageMapExpansion"
		add_child(village_map_expansion)
		village_map_expansion.call("build")
	else:
		push_error("Could not instantiate the first-chapter village map expansion scene.")
	_add_ground_fog(Vector3(0, 0.55, 9), Vector3(9.0, 1.5, 5.2), Color(0.42, 0.50, 0.67), 0.10)
	_add_ground_fog(Vector3(3.0, 0.5, -8), Vector3(8.0, 1.3, 4.8), Color(0.36, 0.45, 0.62), 0.085)
	_add_ground_fog(Vector3(-1.5, 0.55, -26), Vector3(10.0, 1.8, 5.6), Color(0.34, 0.42, 0.61), 0.095)

	_add_interactable("inspect_sign", "Прочитать указатель «Тешевле»", Vector3(0, 0, 20), Color(0.55, 0.42, 0.2))
	_add_quest_trigger("enter_grandpa_house", Vector3(-8, 0, -9.2), Vector3(2.4, 2.4, 1.6), "Ты вошёл в дом деда. Внутри пахнет сыростью и старой бумагой.")
	_add_interactable("read_grandpa_note", "Прочитать записку на столе", Vector3(-6.3, 0, -12.4), Color(0.75, 0.68, 0.45))
	_add_interactable("hide_wardrobe_village", "Спрятаться в шкафу", Vector3(-11.0, 0, -10.35), Color(0.25, 0.38, 0.34))
	_add_old_yard_clues()
	_add_quest_trigger("search_old_yard", Vector3(11, 0, 10), Vector3(5.5, 2.6, 5.5), "Следы босых ног заканчиваются у забора. Кто-то недавно стоял здесь и слушал.")
	_add_interactable("noise_metal_can", "Пнуть жестяную банку", Vector3(4, 0, -4), Color(0.48, 0.5, 0.46))
	_add_interactable("noise_broken_glass", "Задеть разбитое стекло", Vector3(16, 0, 5), Color(0.42, 0.6, 0.64))
	_add_interactable("battery_village_1", "Поднять батарейку", Vector3(-17, 0, 9), Color(0.25, 0.65, 0.35))
	_add_interactable("battery_village_2", "Поднять батарейку", Vector3(21, 0, -29), Color(0.25, 0.65, 0.35))

	_add_yuzi_bicycle(Vector3(0, 0, -33))
	_add_quest_trigger("meet_yuzi", Vector3(0, 0, -30.8), Vector3(5.0, 2.8, 4.2), "Юзя замечает тебя у велосипеда «Ящер»: «Влад, живее! Нам нельзя здесь оставаться!»")

	var stepan := StepanScript.new()
	stepan.name = "Stepan"
	stepan.position = Vector3(18, 0, -1)
	stepan.active = GameState.objective_index >= 3
	add_child(stepan)

func _append_gable_vertex(surface: SurfaceTool, vertex: Vector3, uv: Vector2) -> void:
	surface.set_uv(uv)
	surface.add_vertex(vertex)


func _add_gable_panel(parent: Node3D, node_name: String, center: Vector3, width: float, height: float, depth: float, material: Material) -> MeshInstance3D:
	var front_left := Vector3(-width * 0.5, 0.0, depth * 0.5)
	var front_right := Vector3(width * 0.5, 0.0, depth * 0.5)
	var front_peak := Vector3(0.0, height, depth * 0.5)
	var back_left := Vector3(-width * 0.5, 0.0, -depth * 0.5)
	var back_right := Vector3(width * 0.5, 0.0, -depth * 0.5)
	var back_peak := Vector3(0.0, height, -depth * 0.5)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Front and back triangular faces.
	_append_gable_vertex(surface, front_left, Vector2(0.0, 0.0))
	_append_gable_vertex(surface, front_right, Vector2(1.0, 0.0))
	_append_gable_vertex(surface, front_peak, Vector2(0.5, 1.0))
	_append_gable_vertex(surface, back_right, Vector2(0.0, 0.0))
	_append_gable_vertex(surface, back_left, Vector2(1.0, 0.0))
	_append_gable_vertex(surface, back_peak, Vector2(0.5, 1.0))
	# Thin side faces close the gable without adding collision geometry.
	_append_gable_vertex(surface, back_left, Vector2(0.0, 0.0))
	_append_gable_vertex(surface, front_left, Vector2(0.0, 0.0))
	_append_gable_vertex(surface, front_peak, Vector2(0.5, 1.0))
	_append_gable_vertex(surface, back_left, Vector2(0.0, 1.0))
	_append_gable_vertex(surface, front_peak, Vector2(0.5, 1.0))
	_append_gable_vertex(surface, back_peak, Vector2(1.0, 0.7))
	_append_gable_vertex(surface, front_right, Vector2(1.0, 0.0))
	_append_gable_vertex(surface, back_right, Vector2(1.0, 0.0))
	_append_gable_vertex(surface, back_peak, Vector2(0.0, 0.7))
	_append_gable_vertex(surface, front_right, Vector2(1.0, 0.0))
	_append_gable_vertex(surface, back_peak, Vector2(0.0, 0.7))
	_append_gable_vertex(surface, front_peak, Vector2(0.5, 1.0))
	_append_gable_vertex(surface, front_left, Vector2(0.0, 0.0))
	_append_gable_vertex(surface, back_left, Vector2(0.0, 1.0))
	_append_gable_vertex(surface, back_right, Vector2(1.0, 1.0))
	_append_gable_vertex(surface, front_left, Vector2(0.0, 0.0))
	_append_gable_vertex(surface, back_right, Vector2(1.0, 1.0))
	_append_gable_vertex(surface, front_right, Vector2(1.0, 0.0))
	surface.generate_normals()
	var gable := MeshInstance3D.new()
	gable.name = node_name
	gable.mesh = surface.commit()
	gable.material_override = material
	gable.position = center
	parent.add_child(gable)
	return gable


func _add_roof_surface_details(parent: Node3D, node_name: String, center: Vector3, roof_width: float, roof_length: float, slope_degrees: float, material: Material) -> void:
	var roof_detail_root := Node3D.new()
	roof_detail_root.name = node_name
	roof_detail_root.position = center
	roof_detail_root.rotation.z = deg_to_rad(slope_degrees)
	parent.add_child(roof_detail_root)
	for row_index in range(7):
		var row_z := -roof_length * 0.5 + 0.28 + float(row_index) * ((roof_length - 0.56) / 6.0)
		_add_building_piece(roof_detail_root, "Roof_RaisedSeam_" + str(row_index), Vector3(0.0, 0.17, row_z), Vector3(roof_width - 0.12, 0.045, 0.065), material, false)
	for batten_index in range(4):
		var batten_x := -roof_width * 0.5 + 0.42 + float(batten_index) * ((roof_width - 0.84) / 3.0)
		_add_building_piece(roof_detail_root, "Roof_LongBatten_" + str(batten_index), Vector3(batten_x, 0.17, 0.0), Vector3(0.055, 0.04, roof_length - 0.10), material, false)


func _add_grandpa_house_exterior() -> void:
	var wall_material := _material(Color(0.25, 0.235, 0.205), 0.98)
	var timber_dark := _material(Color(0.075, 0.052, 0.038), 0.98)
	var timber_worn := _material(Color(0.19, 0.125, 0.075), 0.98)
	var stone := _material(Color(0.17, 0.18, 0.16), 0.99)
	var roof_detail := _material(Color(0.16, 0.115, 0.09), 0.97)
	var metal := _material(Color(0.12, 0.13, 0.13), 0.62, 0.58)

	# Real triangular gable ends connect the plaster walls to the pitched roof.
	_add_gable_panel(self, "GrandpaHouse_FrontGable", Vector3(-8.0, 5.0, -8.16), 10.0, 3.0, 0.30, wall_material)
	_add_gable_panel(self, "GrandpaHouse_BackGable", Vector3(-8.0, 5.0, -15.84), 10.0, 3.0, 0.30, wall_material)

	# Raised roof battens and cross seams make the roof read as layered, weathered roofing.
	_add_roof_surface_details(self, "GrandpaRoof_LeftDetails", Vector3(-10.7, 6.50, -12.0), 6.2, 8.8, 29.0, roof_detail)
	_add_roof_surface_details(self, "GrandpaRoof_RightDetails", Vector3(-5.3, 6.50, -12.0), 6.2, 8.8, -29.0, roof_detail)
	_add_static_box("GrandpaRoof_FrontEave", Vector3(-8.0, 5.02, -7.73), Vector3(10.25, 0.16, 0.22), timber_dark, false)
	_add_static_box("GrandpaRoof_BackEave", Vector3(-8.0, 5.02, -16.27), Vector3(10.25, 0.16, 0.22), timber_dark, false)

	# Corner timbers and horizontal siding break up the large, bare plaster surfaces.
	for corner_x in [-12.98, -3.02]:
		for corner_z in [-16.02, -7.98]:
			_add_static_box("GrandpaFacade_CornerPost_" + str(corner_x) + "_" + str(corner_z), Vector3(corner_x, 2.48, corner_z), Vector3(0.22, 4.96, 0.22), timber_dark, false)
	for row_index in range(7):
		var plank_y := 0.52 + float(row_index) * 0.64
		_add_static_box("GrandpaFacade_LeftSiding_" + str(row_index), Vector3(-12.98, plank_y, -12.0), Vector3(0.07, 0.075, 7.30), timber_worn, false)
		_add_static_box("GrandpaFacade_RightSiding_" + str(row_index), Vector3(-3.02, plank_y, -12.0), Vector3(0.07, 0.075, 7.30), timber_worn, false)
		_add_static_box("GrandpaFacade_BackSiding_" + str(row_index), Vector3(-8.0, plank_y, -16.02), Vector3(9.25, 0.075, 0.07), timber_worn, false)

	# Broken stone plinth stones are separated so the base is not one featureless slab.
	for stone_index in range(4):
		var left_x := -12.32 + float(stone_index) * 0.95
		var right_x := -6.66 + float(stone_index) * 0.95
		_add_static_box("GrandpaFoundation_FrontLeft_" + str(stone_index), Vector3(left_x, 0.19, -8.18), Vector3(0.82, 0.34, 0.38), stone, false)
		_add_static_box("GrandpaFoundation_FrontRight_" + str(stone_index), Vector3(right_x, 0.19, -8.18), Vector3(0.82, 0.34, 0.38), stone, false)

	# A proper transom closes the oversized gap above the front door while keeping the doorway clear.
	_add_static_box("GrandpaDoor_TransomFill", Vector3(-8.0, 3.47, -8.16), Vector3(1.96, 1.62, 0.30), wall_material, true)
	_add_static_box("GrandpaDoor_FrameLeft", Vector3(-9.04, 1.32, -7.86), Vector3(0.15, 2.66, 0.18), timber_dark, false)
	_add_static_box("GrandpaDoor_FrameRight", Vector3(-6.96, 1.32, -7.86), Vector3(0.15, 2.66, 0.18), timber_dark, false)
	_add_static_box("GrandpaDoor_FrameHeader", Vector3(-8.0, 2.68, -7.86), Vector3(2.22, 0.16, 0.18), timber_worn, false)
	_add_static_box("GrandpaDoor_TransomMoulding", Vector3(-8.0, 4.26, -7.91), Vector3(2.12, 0.10, 0.16), timber_dark, false)

	# Porch canopy, supports, drain pipe and a small warm entrance lantern.
	var porch_canopy := _add_static_box("GrandpaPorch_Canopy", Vector3(-8.0, 3.12, -7.12), Vector3(3.55, 0.16, 1.52), roof_detail, false)
	porch_canopy.rotation_degrees.x = 5.0
	_add_static_box("GrandpaPorch_Fascia", Vector3(-8.0, 3.03, -6.40), Vector3(3.65, 0.18, 0.12), timber_dark, false)
	_add_static_box("GrandpaPorch_Deck", Vector3(-8.0, 0.105, -6.78), Vector3(3.15, 0.18, 1.12), timber_worn, false)
	for deck_board in range(7):
		_add_static_box("GrandpaPorch_DeckBoard_" + str(deck_board), Vector3(-9.35 + float(deck_board) * 0.45, 0.205, -6.78), Vector3(0.035, 0.018, 1.02), timber_dark, false)
	_add_static_box("GrandpaPorch_PostLeft", Vector3(-9.48, 1.55, -6.47), Vector3(0.14, 2.92, 0.14), timber_dark, false)
	_add_static_box("GrandpaPorch_PostRight", Vector3(-6.52, 1.55, -6.47), Vector3(0.14, 2.92, 0.14), timber_dark, false)
	_add_static_box("GrandpaPorch_LanternBody", Vector3(-9.55, 2.72, -7.78), Vector3(0.20, 0.30, 0.16), metal, false)
	_add_static_box("GrandpaPorch_LanternGlass", Vector3(-9.55, 2.72, -7.88), Vector3(0.11, 0.19, 0.035), _material(Color(0.82, 0.43, 0.17, 0.85), 0.3), false)
	_add_point_light(Vector3(-9.55, 2.82, -7.48), Color(1.0, 0.58, 0.30), 0.78, 4.5)

	_add_static_box("GrandpaHouse_RainDownpipe", Vector3(-3.30, 2.42, -8.02), Vector3(0.09, 4.45, 0.09), metal, false)
	_add_static_box("GrandpaHouse_DownpipeElbow", Vector3(-3.42, 0.18, -7.92), Vector3(0.30, 0.09, 0.09), metal, false)
	_add_static_box("GrandpaHouse_Chimney", Vector3(-11.15, 6.36, -13.6), Vector3(0.78, 2.10, 0.78), stone, false)
	_add_static_box("GrandpaHouse_ChimneyCap", Vector3(-11.15, 7.48, -13.6), Vector3(0.96, 0.16, 0.96), timber_dark, false)

	# Interior ceiling framing is visible from the doorway and visually breaks up the dark roof plane.
	for beam_index in range(3):
		var beam_z := -14.45 + float(beam_index) * 2.45
		_add_static_box("GrandpaInterior_CeilingBeam_" + str(beam_index), Vector3(-8.0, 4.78, beam_z), Vector3(9.20, 0.17, 0.22), timber_dark, false)

	# Heavy, faded curtains frame both front windows without covering the glass completely.
	var curtain := _material(Color(0.12, 0.105, 0.085), 1.0)
	var curtain_rod := _material(Color(0.10, 0.085, 0.065), 0.74, 0.45)
	var curtain_window_positions: Array[float] = [-10.9, -5.1]
	for curtain_index in range(curtain_window_positions.size()):
		var window_x: float = curtain_window_positions[curtain_index]
		var curtain_suffix: String = str(curtain_index)
		_add_static_box("GrandpaInterior_CurtainRod_" + curtain_suffix, Vector3(window_x, 3.55, -7.86), Vector3(1.48, 0.055, 0.07), curtain_rod, false)
		_add_static_box("GrandpaInterior_CurtainLeft_" + curtain_suffix, Vector3(window_x - 0.49, 2.84, -7.86), Vector3(0.24, 1.12, 0.10), curtain, false)
		_add_static_box("GrandpaInterior_CurtainRight_" + curtain_suffix, Vector3(window_x + 0.49, 2.84, -7.86), Vector3(0.24, 1.12, 0.10), curtain, false)
		_add_static_box("GrandpaInterior_CurtainFoldLeft_" + curtain_suffix, Vector3(window_x - 0.49, 2.84, -7.79), Vector3(0.045, 1.02, 0.035), curtain_rod, false)
		_add_static_box("GrandpaInterior_CurtainFoldRight_" + curtain_suffix, Vector3(window_x + 0.49, 2.84, -7.79), Vector3(0.045, 1.02, 0.035), curtain_rod, false)

	# An old framed family portrait anchors the rear wall and gives the room a lived-in story.
	_add_static_box("GrandpaInterior_FamilyPhoto_Frame", Vector3(-8.0, 3.18, -15.62), Vector3(0.82, 0.96, 0.10), timber_dark, false)
	_add_static_box("GrandpaInterior_FamilyPhoto_Canvas", Vector3(-8.0, 3.18, -15.55), Vector3(0.66, 0.80, 0.035), _material(Color(0.29, 0.27, 0.22), 0.98), false)
	_add_static_box("GrandpaInterior_FamilyPhoto_Figure", Vector3(-8.0, 3.12, -15.52), Vector3(0.18, 0.48, 0.025), _material(Color(0.10, 0.095, 0.08), 0.98), false)
	_add_static_box("GrandpaInterior_FamilyPhoto_Head", Vector3(-8.0, 3.47, -15.51), Vector3(0.20, 0.20, 0.025), _material(Color(0.38, 0.32, 0.25), 0.98), false)

	# A single warm pendant light improves room readability; no realtime shadow is cast.
	_add_static_box("GrandpaInterior_LampCord", Vector3(-8.0, 4.48, -12.0), Vector3(0.035, 0.56, 0.035), curtain_rod, false)
	_add_static_box("GrandpaInterior_LampShade", Vector3(-8.0, 4.16, -12.0), Vector3(0.42, 0.18, 0.42), timber_dark, false)
	var lamp_bulb := _material(Color(0.95, 0.60, 0.28), 0.32)
	lamp_bulb.emission_enabled = true
	lamp_bulb.emission = Color(0.95, 0.43, 0.13)
	lamp_bulb.emission_energy_multiplier = 0.65
	_add_static_box("GrandpaInterior_LampBulb", Vector3(-8.0, 4.04, -12.0), Vector3(0.12, 0.12, 0.12), lamp_bulb, false)
	_add_point_light(Vector3(-8.0, 3.95, -12.0), Color(1.0, 0.69, 0.43), 0.58, 6.2)

	# Fine floorboard seams add scale without adding collision bodies.
	var floor_seam := _material(Color(0.055, 0.043, 0.032), 1.0)
	for seam_index in range(8):
		var seam_z := -15.25 + float(seam_index) * 0.88
		_add_static_box("GrandpaInterior_FloorSeam_" + str(seam_index), Vector3(-8.0, 0.018, seam_z), Vector3(9.15, 0.018, 0.025), floor_seam, false)


func _add_open_house(label: String, position: Vector3, size: Vector3, color: Color) -> void:
	var wall := color
	var dark_wood := Color(0.12, 0.085, 0.065)
	_add_static_box(label + " floor", position + Vector3(0, -2.65, 0), Vector3(size.x, 0.3, size.z), dark_wood)
	_add_static_box(label + " back wall", position + Vector3(0, 0, -size.z * 0.48), Vector3(size.x, size.y, 0.3), wall)
	_add_static_box(label + " left wall", position + Vector3(-size.x * 0.48, 0, 0), Vector3(0.3, size.y, size.z), wall)
	_add_static_box(label + " right wall", position + Vector3(size.x * 0.48, 0, 0), Vector3(0.3, size.y, size.z), wall)
	var front_z: float = size.z * 0.48
	# Split the front facade around two window openings and the entrance.
	for side in [-1.0, 1.0]:
		_add_static_box(label + " front outer wall " + str(side), position + Vector3(side * 4.25, 0.0, front_z), Vector3(1.1, size.y, 0.3), wall)
		_add_static_box(label + " front inner wall " + str(side), position + Vector3(side * 1.65, 0.0, front_z), Vector3(1.3, size.y, 0.3), wall)
		# Window opening is now a compact, proportionate 1.7 m aperture with a full frame.
		_add_static_box(label + " window lower wall " + str(side), position + Vector3(side * 2.9, -1.575, front_z), Vector3(1.5, 1.85, 0.3), wall)
		_add_static_box(label + " window upper wall " + str(side), position + Vector3(side * 2.9, 1.775, front_z), Vector3(1.5, 1.45, 0.3), wall)
		_add_static_box(label + " window dark recess " + str(side), position + Vector3(side * 2.9, 0.20, front_z + 0.17), Vector3(1.34, 1.62, 0.05), dark_wood, false)
		_add_static_box(label + " window glass " + str(side), position + Vector3(side * 2.9, 0.20, front_z + 0.21), Vector3(1.13, 1.43, 0.035), Color(0.018, 0.035, 0.045), false, 0.24, 0.08)
	_add_static_box(label + " entrance lintel", position + Vector3(0.0, 2.15, front_z), Vector3(2.1, 0.7, 0.3), wall)
	_add_static_box(label + " entrance left frame", position + Vector3(-1.05, -0.1, front_z + 0.18), Vector3(0.14, 2.7, 0.18), dark_wood, false)
	_add_static_box(label + " entrance right frame", position + Vector3(1.05, -0.1, front_z + 0.18), Vector3(0.14, 2.7, 0.18), dark_wood, false)
	_add_static_box(label + " entrance step", position + Vector3(0.0, -2.35, front_z + 0.38), Vector3(2.4, 0.2, 0.75), Color(0.18, 0.19, 0.17))

func _build_school() -> void:
	player_spawn = Vector3(0, 0, 17)
	_add_static_box("School courtyard", Vector3(0, -0.55, 0), Vector3(70, 1, 70), Color(0.12, 0.13, 0.14))
	_add_static_box("School floor", Vector3(0, -0.04, -15), Vector3(24, 0.25, 24), Color(0.17, 0.16, 0.14), true, 0.72, 0.04)
	# Leave a real passage in the rear wall; the exit trigger is beyond it.
	_add_static_box("School back wall left", Vector3(-6.875, 3.2, -27), Vector3(10.25, 6.5, 0.6), Color(0.25, 0.24, 0.22))
	_add_static_box("School back wall right", Vector3(6.875, 3.2, -27), Vector3(10.25, 6.5, 0.6), Color(0.25, 0.24, 0.22))
	_add_static_box("School rear doorway lintel", Vector3(0, 5.85, -27), Vector3(3.5, 1.2, 0.6), Color(0.19, 0.18, 0.17))
	_add_school_exit_frame()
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
	_add_ceiling_fixture(Vector3(0, 6.1, -15), Color(0.78, 0.82, 0.68), 1.15, 11.0)
	_add_ceiling_fixture(Vector3(-7, 5.95, -22), Color(0.58, 0.68, 0.82), 0.62, 8.0)
	_add_ceiling_fixture(Vector3(7, 5.95, -9), Color(0.73, 0.78, 0.67), 0.48, 7.0)
	_add_ground_fog(Vector3(0, 1.5, -15), Vector3(8.0, 3.2, 5.5), Color(0.48, 0.56, 0.60), 0.055)
	_add_school_visual_details()
	_add_interior_furniture_detail(2)

	_add_interactable("find_school_key", "Поднять ключ со стола", Vector3(5, 0, -12.0), Color(0.72, 0.62, 0.3))
	_add_interactable("hide_from_stepan", "Спрятаться в шкафу", Vector3(-6.5, 0, -18), Color(0.25, 0.48, 0.45))
	_add_quest_trigger("escape_school", Vector3(0, 0, -30.5), Vector3(4.4, 2.8, 2.5), "Ты выбрался из школы. Позади раздаётся скрежет закрывающейся двери.")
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
	_add_static_box("Hospital floor", Vector3(0, -0.55, 0), Vector3(38, 1, 75), Color(0.19, 0.2, 0.2), true, 0.28, 0.12)
	_add_static_box("Left corridor wall", Vector3(-7, 2.5, -5), Vector3(0.5, 5, 55), Color(0.3, 0.31, 0.3))
	_add_static_box("Right corridor wall", Vector3(7, 2.5, -5), Vector3(0.5, 5, 55), Color(0.3, 0.31, 0.3))
	_add_static_box("Hospital ceiling", Vector3(0, 5.1, -5), Vector3(14, 0.35, 55), Color(0.22, 0.23, 0.22))
	_add_static_box("Ward wall", Vector3(-2.5, 2, 12), Vector3(9, 4, 0.3), Color(0.28, 0.29, 0.28))
	_add_static_box("Archive left door jamb", Vector3(-1.45, 2, -29), Vector3(0.3, 4, 0.35), Color(0.2, 0.21, 0.2))
	_add_static_box("Archive right door jamb", Vector3(1.45, 2, -29), Vector3(0.3, 4, 0.35), Color(0.2, 0.21, 0.2))
	_add_static_box("Archive door header", Vector3(0, 3.85, -29), Vector3(3.2, 0.3, 0.35), Color(0.2, 0.21, 0.2))
	_add_static_box("Hospital bed", Vector3(-3.4, 0.55, 14), Vector3(2.2, 0.35, 3.5), Color(0.55, 0.57, 0.53))
	_add_static_box("Bed pillow", Vector3(-3.4, 0.82, 15.1), Vector3(1.5, 0.25, 0.8), Color(0.7, 0.7, 0.64))
	_add_static_box("Nurse station", Vector3(3.8, 0.7, -9), Vector3(2.2, 1.3, 1.0), Color(0.29, 0.28, 0.25))
	_add_static_box("Archive desk", Vector3(3.6, 0.65, -25), Vector3(2.5, 1.2, 1.3), Color(0.24, 0.18, 0.13))
	for z in [8.0, -2.0, -12.0, -22.0]:
		_add_ceiling_fixture(Vector3(0, 4.85, z), Color(0.66, 0.82, 0.76), 0.56, 8.5)
	_add_ground_fog(Vector3(0, 1.35, -4), Vector3(8.2, 2.8, 5.0), Color(0.42, 0.56, 0.52), 0.07)
	_add_ground_fog(Vector3(0, 1.25, -19), Vector3(8.0, 2.5, 5.0), Color(0.38, 0.51, 0.48), 0.065)
	_add_hospital_visual_details()
	_add_interior_furniture_detail(3)

	_add_quest_trigger("leave_ward", Vector3(3.2, 0, 10), Vector3(3.0, 2.8, 3.0), "Ты вышел из палаты. В коридоре мигает аварийная лампа.")
	_add_quest_trigger("follow_grandpa_phantom", Vector3(0, 0, -2), Vector3(4.2, 2.8, 4.2), "Фантом деда растворяется, оставляя после себя холодный след.")
	_add_interactable("find_pig_record", "Прочитать медицинскую запись", Vector3(3.6, 0, -25.0), Color(0.72, 0.68, 0.52))
	_add_quest_trigger("reach_yuzi_phantom", Vector3(3.2, 0, -16), Vector3(4.0, 2.8, 4.0), "Юзя шепчет: «Посмотри в архиве. Там всё началось».")
	_add_interactable("open_archive", "Открыть архив", Vector3(0, 0, -27.5), Color(0.32, 0.42, 0.36))
	_add_interactable("battery_hospital_1", "Поднять батарейку", Vector3(-4.5, 0, -7), Color(0.25, 0.65, 0.35))
	_add_interactable("battery_hospital_2", "Поднять батарейку", Vector3(4.5, 0, 1), Color(0.25, 0.65, 0.35))
	_add_hospital_photo()

	_add_phantom("Дед", "Влад, ты приехал не за историей. Ты приехал вспомнить.", Vector3(0, 0, -2))
	_add_phantom("Свинья", "Под полом есть записи. Не верь тому, что написано в карте.", Vector3(-3.8, 0, -11))
	_add_phantom("Бабушка Юзя", "Я довезла тебя до школы. Дальше ты пошёл сам.", Vector3(3.2, 0, -16))
	_add_phantom("Степан", "Тише... Я всё ещё слышу тебя.", Vector3(0, 0, -22))

func _add_building(label: String, position: Vector3, size: Vector3, color: Color) -> void:
	var house := Node3D.new()
	house.name = label
	house.position = Vector3(position.x, 0.0, position.z)
	add_child(house)

	var wall_material := _material(color, 0.94)
	var timber_material := _material(Color(0.105, 0.072, 0.052), 0.96)
	var glass_material := _material(Color(0.018, 0.032, 0.038), 0.22, 0.12)
	var stone_material := _material(Color(0.19, 0.20, 0.18), 0.98)
	var wall_height: float = size.y
	var half_x: float = size.x * 0.5
	var half_z: float = size.z * 0.5
	var front_z: float = half_z - 0.10
	var door_width: float = 1.8
	var side_width: float = (size.x - door_width) * 0.5

	_add_building_piece(house, "Foundation", Vector3(0.0, 0.18, 0.0), Vector3(size.x + 0.35, 0.36, size.z + 0.35), stone_material, true)
	_add_building_piece(house, "Floor", Vector3(0.0, 0.40, 0.0), Vector3(size.x - 0.25, 0.16, size.z - 0.25), timber_material, false)
	_add_building_piece(house, "BackWall", Vector3(0.0, 0.4 + wall_height * 0.5, -half_z), Vector3(size.x, wall_height, 0.22), wall_material, true)
	_add_building_piece(house, "LeftWall", Vector3(-half_x, 0.4 + wall_height * 0.5, 0.0), Vector3(0.22, wall_height, size.z), wall_material, true)
	_add_building_piece(house, "RightWall", Vector3(half_x, 0.4 + wall_height * 0.5, 0.0), Vector3(0.22, wall_height, size.z), wall_material, true)
	_add_building_piece(house, "FrontWallLeft", Vector3(-door_width * 0.5 - side_width * 0.5, 0.4 + wall_height * 0.5, front_z), Vector3(side_width, wall_height, 0.22), wall_material, true)
	_add_building_piece(house, "FrontWallRight", Vector3(door_width * 0.5 + side_width * 0.5, 0.4 + wall_height * 0.5, front_z), Vector3(side_width, wall_height, 0.22), wall_material, true)
	_add_building_piece(house, "FrontLintel", Vector3(0.0, wall_height - 0.05, front_z), Vector3(door_width + 0.1, 0.72, 0.22), wall_material, true)

	# Open, recessed doorway with visible plank door left ajar.
	_add_building_piece(house, "DoorRecess", Vector3(0.0, 1.45, front_z - 0.12), Vector3(1.62, 2.45, 0.04), timber_material, false)
	var door := _add_building_piece(house, "DoorLeaf", Vector3(-0.43, 1.48, front_z - 0.22), Vector3(0.82, 2.22, 0.10), _material(Color(0.17, 0.105, 0.065), 0.95), false)
	door.rotation.y = -0.22
	_add_building_piece(house, "DoorFrameLeft", Vector3(-door_width * 0.5, 1.65, front_z + 0.05), Vector3(0.14, 2.65, 0.16), timber_material, false)
	_add_building_piece(house, "DoorFrameRight", Vector3(door_width * 0.5, 1.65, front_z + 0.05), Vector3(0.14, 2.65, 0.16), timber_material, false)
	_add_building_piece(house, "DoorFrameTop", Vector3(0.0, 2.95, front_z + 0.05), Vector3(2.0, 0.14, 0.16), timber_material, false)
	_add_building_piece(house, "DoorStep", Vector3(0.0, 0.48, half_z + 0.32), Vector3(2.1, 0.18, 0.72), stone_material, true)

	# Deep windows, frames and crossbars on the front facade.
	for window_x in [-half_x * 0.53, half_x * 0.53]:
		_add_building_piece(house, "WindowDark_" + str(window_x), Vector3(window_x, 2.35, front_z - 0.11), Vector3(1.28, 1.08, 0.05), timber_material, false)
		_add_building_piece(house, "WindowGlass_" + str(window_x), Vector3(window_x, 2.35, front_z - 0.15), Vector3(1.02, 0.82, 0.025), glass_material, false)
		_add_building_piece(house, "WindowSill_" + str(window_x), Vector3(window_x, 1.78, front_z + 0.02), Vector3(1.48, 0.12, 0.24), timber_material, false)
		_add_building_piece(house, "WindowTop_" + str(window_x), Vector3(window_x, 2.93, front_z + 0.02), Vector3(1.48, 0.12, 0.18), timber_material, false)
		_add_building_piece(house, "WindowMullion_" + str(window_x), Vector3(window_x, 2.35, front_z - 0.18), Vector3(0.06, 0.84, 0.04), timber_material, false)

	_add_gabled_roof(label, house.position, Vector2(size.x, size.z), wall_height + 0.4, Color(0.085, 0.065, 0.06), house)
	_add_secondary_house_exterior(house, label, size, wall_height, half_x, half_z, front_z, timber_material, wall_material, stone_material)
	_add_building_piece(house, "PorchCanopy", Vector3(0.0, 3.05, half_z + 0.82), Vector3(3.0, 0.16, 1.65), timber_material, false)
	_add_building_piece(house, "PorchPostLeft", Vector3(-1.28, 1.72, half_z + 1.42), Vector3(0.12, 2.8, 0.12), timber_material, false)
	_add_building_piece(house, "PorchPostRight", Vector3(1.28, 1.72, half_z + 1.42), Vector3(0.12, 2.8, 0.12), timber_material, false)
	_add_building_piece(house, "Chimney", Vector3(-half_x * 0.55, wall_height + 1.1, -half_z * 0.25), Vector3(0.62, 1.8, 0.62), stone_material, false)
	_add_building_piece(house, "ChimneyCap", Vector3(-half_x * 0.55, wall_height + 2.05, -half_z * 0.25), Vector3(0.82, 0.16, 0.82), timber_material, false)

	# Give both secondary buildings usable interiors rather than hollow shells.
	if label == "Пустой дом":
		_add_building_piece(house, "Interior_DustyRug", Vector3(0.15, 0.50, -0.55), Vector3(2.8, 0.035, 2.1), _material(Color(0.16, 0.105, 0.075), 1.0), false)
		_add_building_piece(house, "Interior_BedFrame", Vector3(2.65, 0.78, -1.35), Vector3(1.55, 0.55, 2.45), timber_material, true)
		_add_building_piece(house, "Interior_BedMattress", Vector3(2.65, 1.10, -1.35), Vector3(1.42, 0.16, 2.3), _material(Color(0.24, 0.22, 0.19), 1.0), false)
		_add_building_piece(house, "Interior_BedPillow", Vector3(2.65, 1.22, -2.2), Vector3(0.78, 0.12, 0.46), _material(Color(0.31, 0.29, 0.25), 1.0), false)
		_add_building_piece(house, "Interior_Wardrobe", Vector3(-3.05, 1.55, -1.55), Vector3(0.72, 2.3, 1.45), timber_material, true)
		_add_building_piece(house, "Interior_WardrobeDoor", Vector3(-2.62, 1.55, -1.55), Vector3(0.08, 2.12, 1.28), wall_material, false)
		_add_building_piece(house, "Interior_Desk", Vector3(-1.85, 0.95, 1.25), Vector3(1.65, 0.14, 0.82), timber_material, true)
		_add_building_piece(house, "Interior_DeskLegLeft", Vector3(-2.48, 0.66, 1.25), Vector3(0.12, 0.62, 0.68), timber_material, true)
		_add_building_piece(house, "Interior_DeskLegRight", Vector3(-1.22, 0.66, 1.25), Vector3(0.12, 0.62, 0.68), timber_material, true)
		_add_building_piece(house, "Interior_OpenBook", Vector3(-1.85, 1.05, 1.22), Vector3(0.48, 0.045, 0.34), stone_material, false)
		_add_building_piece(house, "Interior_FallenChair", Vector3(0.0, 0.55, 2.05), Vector3(0.72, 0.14, 0.72), timber_material, false)
		_add_building_piece(house, "Interior_CeilingBeam", Vector3(0.0, wall_height - 0.25, 0.0), Vector3(size.x - 0.5, 0.16, 0.18), timber_material, false)
	else:
		_add_building_piece(house, "Barn_Workbench", Vector3(-2.55, 0.92, -1.85), Vector3(2.2, 0.16, 0.9), timber_material, true)
		_add_building_piece(house, "Barn_WorkbenchLegA", Vector3(-3.35, 0.55, -1.85), Vector3(0.14, 0.72, 0.72), timber_material, true)
		_add_building_piece(house, "Barn_WorkbenchLegB", Vector3(-1.75, 0.55, -1.85), Vector3(0.14, 0.72, 0.72), timber_material, true)
		_add_building_piece(house, "Barn_StorageShelf", Vector3(3.35, 1.45, -1.2), Vector3(0.48, 2.45, 2.5), timber_material, true)
		for shelf_y in [0.72, 1.48, 2.24]:
			_add_building_piece(house, "Barn_ShelfBoard_" + str(shelf_y), Vector3(3.05, shelf_y, -1.2), Vector3(0.08, 0.09, 2.35), timber_material, false)
		for bale_index in range(3):
			var bale_z := -0.2 + float(bale_index) * 1.15
			_add_building_piece(house, "Barn_HayBale_" + str(bale_index), Vector3(-2.9, 0.62, bale_z), Vector3(1.05, 0.9, 0.85), _material(Color(0.29, 0.23, 0.12), 1.0), true)
		_add_building_piece(house, "Barn_ToolRack", Vector3(0.0, 1.65, -4.15), Vector3(3.2, 0.12, 0.12), timber_material, false)
		for tool_index in range(3):
			var tool_x := -1.0 + float(tool_index) * 1.0
			_add_building_piece(house, "Barn_HangingTool_" + str(tool_index), Vector3(tool_x, 1.05, -4.1), Vector3(0.09, 1.1, 0.08), stone_material, false)


func _add_secondary_house_exterior(house: Node3D, label: String, size: Vector3, wall_height: float, half_x: float, half_z: float, front_z: float, timber: Material, wall: Material, stone: Material) -> void:
	var gable_y := 0.4 + wall_height
	var gable_height: float = size.x * 0.30
	_add_gable_panel(house, label + "_FrontGable", Vector3(0.0, gable_y, front_z), size.x, gable_height, 0.24, wall)
	_add_gable_panel(house, label + "_BackGable", Vector3(0.0, gable_y, -half_z), size.x, gable_height, 0.24, wall)
	var roof_center_y: float = gable_y + size.x * 0.31 * sin(deg_to_rad(29.0))
	var roof_half_width := size.x * 0.27
	var roof_detail := _material(Color(0.15, 0.105, 0.085), 0.97)
	_add_roof_surface_details(house, label + "_RoofLeftDetails", Vector3(-roof_half_width, roof_center_y, 0.0), size.x * 0.62, size.z + 0.8, 29.0, roof_detail)
	_add_roof_surface_details(house, label + "_RoofRightDetails", Vector3(roof_half_width, roof_center_y, 0.0), size.x * 0.62, size.z + 0.8, -29.0, roof_detail)

	# Timber corner posts, foundation bands and uneven side-wall boards.
	for x_sign in [-1.0, 1.0]:
		for z_sign in [-1.0, 1.0]:
			var corner_z := front_z + 0.13 if z_sign > 0.0 else -half_z - 0.13
			_add_building_piece(house, label + "_CornerTimber_" + str(x_sign) + "_" + str(z_sign), Vector3(x_sign * (half_x + 0.05), 0.4 + wall_height * 0.5, corner_z), Vector3(0.17, wall_height, 0.17), timber, false)
	for row_index in range(6):
		var plank_y := 0.58 + float(row_index) * ((wall_height - 0.90) / 5.0)
		_add_building_piece(house, label + "_LeftWallBoard_" + str(row_index), Vector3(-half_x - 0.13, plank_y, 0.0), Vector3(0.055, 0.075, size.z - 0.55), timber, false)
		_add_building_piece(house, label + "_RightWallBoard_" + str(row_index), Vector3(half_x + 0.13, plank_y, 0.0), Vector3(0.055, 0.075, size.z - 0.55), timber, false)
		_add_building_piece(house, label + "_BackWallBoard_" + str(row_index), Vector3(0.0, plank_y, -half_z - 0.13), Vector3(size.x - 0.55, 0.075, 0.055), timber, false)

	var side_width := (size.x - 1.8) * 0.5
	_add_building_piece(house, label + "_FoundationFrontLeft", Vector3(-(half_x + 0.9) * 0.5, 0.40, front_z + 0.15), Vector3(side_width, 0.30, 0.28), stone, false)
	_add_building_piece(house, label + "_FoundationFrontRight", Vector3((half_x + 0.9) * 0.5, 0.40, front_z + 0.15), Vector3(side_width, 0.30, 0.28), stone, false)
	_add_building_piece(house, label + "_FrontEaveBeam", Vector3(0.0, wall_height + 0.39, front_z + 0.14), Vector3(size.x - 0.2, 0.16, 0.16), timber, false)
	_add_building_piece(house, label + "_BackEaveBeam", Vector3(0.0, wall_height + 0.39, -half_z - 0.14), Vector3(size.x - 0.2, 0.16, 0.16), timber, false)

	# Thick outer window jambs and old iron hinges add readable depth.
	for window_x in [-half_x * 0.53, half_x * 0.53]:
		_add_building_piece(house, label + "_WindowFrameLeft_" + str(window_x), Vector3(window_x - 0.68, 2.35, front_z + 0.18), Vector3(0.11, 1.28, 0.16), timber, false)
		_add_building_piece(house, label + "_WindowFrameRight_" + str(window_x), Vector3(window_x + 0.68, 2.35, front_z + 0.18), Vector3(0.11, 1.28, 0.16), timber, false)
		_add_building_piece(house, label + "_WindowLatch_" + str(window_x), Vector3(window_x + 0.06, 2.35, front_z + 0.24), Vector3(0.045, 0.18, 0.035), _material(Color(0.13, 0.14, 0.13), 0.58, 0.62), false)

	# A visible drain pipe and a crooked repair board distinguish the two secondary buildings.
	_add_building_piece(house, label + "_RainDownpipe", Vector3(half_x + 0.14, 2.20, half_z - 0.55), Vector3(0.075, 4.15, 0.075), _material(Color(0.11, 0.12, 0.12), 0.62, 0.58), false)
	if label == "Пустой дом":
		var broken_shutter := _add_building_piece(house, "Cottage_BrokenShutter", Vector3(-half_x * 0.53 - 0.92, 2.25, front_z + 0.12), Vector3(0.35, 1.05, 0.12), timber, false)
		broken_shutter.rotation_degrees.z = 13.0
	else:
		for board_index in range(3):
			var boarded_window := _add_building_piece(house, "Barn_BoardedWindow_" + str(board_index), Vector3(half_x * 0.53 - 0.32 + float(board_index) * 0.30, 2.30, front_z + 0.12), Vector3(0.07, 1.02, 0.075), timber, false)
			boarded_window.rotation_degrees.z = -4.0


func _add_gabled_roof(label: String, origin: Vector3, footprint: Vector2, wall_top: float, roof_color: Color, parent: Node3D = null) -> void:
	var roof_parent: Node3D = parent if parent != null else self
	var roof_origin: Vector3 = Vector3.ZERO if parent != null else origin
	var roof_material := _material(roof_color, 0.92)
	var half_width: float = footprint.x * 0.27
	var roof_length: float = footprint.y + 0.8
	# Derive ridge and eaves from the exact roof plane width so they meet the gable and wall top.
	var roof_angle := deg_to_rad(29.0)
	var roof_rise: float = footprint.x * 0.31 * sin(roof_angle)
	var roof_y: float = wall_top + roof_rise
	var left := _add_building_piece(roof_parent, label + " Roof Left", roof_origin + Vector3(0.0, roof_y, 0.0), Vector3(footprint.x * 0.62, 0.22, roof_length), roof_material, false)
	left.position.x -= half_width
	left.rotation.z = roof_angle
	var right := _add_building_piece(roof_parent, label + " Roof Right", roof_origin + Vector3(0.0, roof_y, 0.0), Vector3(footprint.x * 0.62, 0.22, roof_length), roof_material, false)
	right.position.x += half_width
	right.rotation.z = -roof_angle
	_add_building_piece(roof_parent, label + " Roof Ridge", roof_origin + Vector3(0.0, wall_top + footprint.x * 0.30, 0.0), Vector3(0.26, 0.24, roof_length + 0.18), _material(Color(0.055, 0.043, 0.038), 0.98), false)


func _add_building_piece(parent: Node3D, label: String, local_position: Vector3, size: Vector3, material: Material, solid: bool) -> MeshInstance3D:
	var root: Node3D = StaticBody3D.new() if solid else Node3D.new()
	root.name = label
	root.position = local_position
	parent.add_child(root)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = material
	root.add_child(mesh)
	if solid:
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		collision.shape = shape
		root.add_child(collision)
	return mesh


func _add_static_box(label: String, position: Vector3, size: Vector3, material_or_color: Variant, solid: bool = true, roughness: float = 0.92, metallic: float = 0.0) -> Node3D:
	var root: Node3D = StaticBody3D.new() if solid else Node3D.new()
	root.name = label
	root.position = position
	add_child(root)

	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box

	# House detailing can pass either a reusable Material or a plain Color.
	# Resolve both forms here so existing colour-based builders remain compatible.
	var resolved_material: Material = null
	if typeof(material_or_color) == TYPE_OBJECT:
		resolved_material = material_or_color as Material
	elif typeof(material_or_color) == TYPE_COLOR:
		var base_color: Color = material_or_color
		resolved_material = _material(base_color, roughness, metallic)
	if resolved_material == null:
		push_error("Static box '%s' received an unsupported material value." % label)
		resolved_material = _material(Color.MAGENTA)
	mesh.material_override = resolved_material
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
	item.collision_layer = 1
	item.collision_mask = 0
	add_child(item)

	# The box is an invisible raycast target. The visible object is built separately.
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.25, 1.8, 1.25)
	collision.shape = shape
	collision.position.y = 0.9
	if action_id == "inspect_sign":
		shape.size = Vector3(2.6, 2.0, 0.65)
		collision.position = Vector3(0, 2.25, 1.5)
	item.add_child(collision)
	_build_interactable_prop(item, action_id, color)

func _add_quest_trigger(action_id: String, position: Vector3, size: Vector3, message: String) -> void:
	var trigger := Area3D.new()
	trigger.name = action_id
	trigger.position = position
	# Quest triggers live on their own layer; they detect the player (layer 1)
	# without becoming targets for the first-person interaction ray.
	trigger.collision_layer = 2
	trigger.collision_mask = 1
	trigger.monitoring = true
	trigger.monitorable = true
	trigger.set_meta("quest_action", action_id)
	trigger.set_meta("quest_message", message)
	_quest_triggers.append(trigger)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	trigger.add_child(collision)
	trigger.body_entered.connect(_on_quest_trigger_body_entered.bind(trigger, action_id, message))
	add_child(trigger)

func _on_quest_trigger_body_entered(body: Node3D, trigger: Area3D, action_id: String, message: String) -> void:
	activate_quest_trigger(action_id, body, trigger, message)

func _scan_quest_triggers() -> void:
	for trigger in _quest_triggers:
		if not is_instance_valid(trigger) or not trigger.monitoring:
			continue
		var action_id := str(trigger.get_meta("quest_action", ""))
		if action_id.is_empty() or GameState.current_objective_id() != action_id:
			continue
		var message := str(trigger.get_meta("quest_message", ""))
		for body in trigger.get_overlapping_bodies():
			if body.is_in_group("player"):
				activate_quest_trigger(action_id, body, trigger, message)
				break

func activate_quest_trigger(action_id: String, actor: Node, trigger: Area3D, message: String) -> bool:
	if actor == null or not actor.is_in_group("player"):
		return false
	if trigger != null and bool(trigger.get_meta("used", false)):
		return false
	if GameState.current_objective_id() != action_id:
		return false
	if trigger != null:
		trigger.set_meta("used", true)
		trigger.set_deferred("monitoring", false)
	match action_id:
		"enter_grandpa_house":
			GameState.collect_note("Фотография деда", "На снимке дед стоит у дома в Тешевле. На обороте дата и короткая надпись: «Я обещал вернуться».")
		"search_old_yard":
			GameState.collect_note("Следы во дворе", "Следы босых ног обрываются у забора. Рядом валяется раздавленная жестяная банка.")
		"meet_yuzi":
			GameState.collect_note("Бабушка Юзя", "Юзя узнала тебя сразу. Она уверена, что дед ждал именно этого дня.")
		_:
			pass
	GameState.complete_action(action_id)
	if not message.is_empty():
		GameState.show_message(message)
	return true

func _build_interactable_prop(item: Node3D, action_id: String, color: Color) -> void:
	var prop := Node3D.new()
	prop.name = "PropVisuals"
	item.add_child(prop)
	var wood := _material(Color(0.16, 0.105, 0.068), 0.96)
	var dark := _material(Color(0.045, 0.038, 0.035), 0.9)
	var metal := _material(Color(0.32, 0.34, 0.34), 0.58, 0.68)
	var paper := _material(Color(0.72, 0.68, 0.55), 0.98)
	var ink := _material(Color(0.12, 0.1, 0.085), 0.98)
	var accent := _material(color, 0.75, 0.15)

	match action_id:
		"inspect_sign":
			var sign_text := Label3D.new()
			sign_text.name = "Village sign lettering"
			sign_text.text = "ТЕШЕВЛЕ"
			sign_text.position = Vector3(0, 2.25, 1.6)
			sign_text.font_size = 54
			sign_text.pixel_size = 0.009
			sign_text.modulate = Color(0.78, 0.68, 0.48)
			prop.add_child(sign_text)
		"read_grandpa_note":
			_add_box_mesh(prop, "Grandpa note paper", Vector3(0, 0.72, 0), Vector3(0.54, 0.025, 0.68), paper)
			_add_box_mesh(prop, "Note folded corner", Vector3(0.2, 0.735, -0.27), Vector3(0.12, 0.018, 0.12), wood)
			for line_index in range(5):
				_add_box_mesh(prop, "Handwritten note line " + str(line_index), Vector3(-0.02, 0.744, -0.2 + float(line_index) * 0.09), Vector3(0.34 - float(line_index % 2) * 0.06, 0.008, 0.012), ink)
		"hide_wardrobe_village":
			_add_box_mesh(prop, "Wardrobe left door", Vector3(-0.25, 1.2, -0.98), Vector3(0.47, 2.22, 0.075), wood)
			_add_box_mesh(prop, "Wardrobe right door", Vector3(0.25, 1.2, -0.98), Vector3(0.47, 2.22, 0.075), wood)
			_add_box_mesh(prop, "Wardrobe left handle", Vector3(-0.06, 1.2, -1.045), Vector3(0.035, 0.24, 0.045), metal)
			_add_box_mesh(prop, "Wardrobe right handle", Vector3(0.06, 1.2, -1.045), Vector3(0.035, 0.24, 0.045), metal)
			for vent_index in range(3):
				_add_box_mesh(prop, "Wardrobe vent " + str(vent_index), Vector3(0, 2.0 + float(vent_index) * 0.07, -1.035), Vector3(0.26, 0.018, 0.018), dark)
		"hide_from_stepan":
			_add_box_mesh(prop, "School locker body", Vector3(0, 1.12, -0.12), Vector3(0.9, 2.25, 0.24), dark)
			_add_box_mesh(prop, "School locker door", Vector3(0, 1.12, -0.26), Vector3(0.82, 2.15, 0.045), _material(Color(0.13, 0.22, 0.21), 0.78, 0.4))
			_add_box_mesh(prop, "Locker handle", Vector3(0.28, 1.12, -0.31), Vector3(0.045, 0.24, 0.035), metal)
			for vent_index in range(4):
				_add_box_mesh(prop, "Locker vent " + str(vent_index), Vector3(0, 1.78 + float(vent_index) * 0.075, -0.296), Vector3(0.34, 0.018, 0.02), metal)
		"noise_metal_can":
			var can_material := _material(Color(0.23, 0.18, 0.12), 0.62, 0.55)
			var can := MeshInstance3D.new()
			can.name = "Metal can body"
			var can_mesh := CylinderMesh.new()
			can_mesh.top_radius = 0.12
			can_mesh.bottom_radius = 0.12
			can_mesh.height = 0.34
			can.mesh = can_mesh
			can.material_override = can_material
			can.position = Vector3(0, 0.17, 0)
			can.rotation_degrees = Vector3(78, 0, 24)
			prop.add_child(can)
			_add_rod(prop, Vector3(-0.07, 0.29, -0.03), Vector3(0.07, 0.29, 0.03), 0.012, metal)
		"noise_broken_glass":
			var glass := _material(Color(0.28, 0.42, 0.46, 0.7), 0.18, 0.22)
			glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_add_box_mesh(prop, "Glass shard one", Vector3(-0.25, 0.055, 0), Vector3(0.42, 0.025, 0.12), glass).rotation.y = -0.35
			_add_box_mesh(prop, "Glass shard two", Vector3(0.12, 0.045, -0.12), Vector3(0.3, 0.025, 0.1), glass).rotation.y = 0.65
			_add_box_mesh(prop, "Glass shard three", Vector3(0.3, 0.035, 0.16), Vector3(0.22, 0.02, 0.08), glass).rotation.y = -0.8
			_add_box_mesh(prop, "Glass shard four", Vector3(-0.1, 0.035, 0.2), Vector3(0.18, 0.018, 0.07), glass).rotation.y = 0.25
		"find_school_key":
			var key_ring := MeshInstance3D.new()
			key_ring.name = "Old school key ring"
			var ring_mesh := TorusMesh.new()
			ring_mesh.inner_radius = 0.07
			ring_mesh.outer_radius = 0.095
			key_ring.mesh = ring_mesh
			key_ring.position = Vector3(-0.13, 1.3, 0)
			key_ring.rotation_degrees = Vector3(90, 0, 0)
			key_ring.material_override = metal
			prop.add_child(key_ring)
			_add_rod(prop, Vector3(-0.04, 1.3, 0), Vector3(0.28, 1.3, 0), 0.035, metal)
			_add_box_mesh(prop, "Key tooth one", Vector3(0.19, 1.25, 0), Vector3(0.07, 0.08, 0.05), metal)
			_add_box_mesh(prop, "Key tooth two", Vector3(0.27, 1.25, 0), Vector3(0.07, 0.08, 0.05), metal)
		"battery_village_1", "battery_village_2", "battery_school_1", "battery_school_2", "battery_hospital_1", "battery_hospital_2":
			var battery_body := MeshInstance3D.new()
			battery_body.name = "Battery cell"
			var battery_mesh := CylinderMesh.new()
			battery_mesh.top_radius = 0.085
			battery_mesh.bottom_radius = 0.085
			battery_mesh.height = 0.38
			battery_body.mesh = battery_mesh
			battery_body.material_override = dark
			battery_body.position = Vector3(0, 0.23, 0)
			battery_body.rotation_degrees = Vector3(90, 0, 22)
			prop.add_child(battery_body)
			_add_rod(prop, Vector3(-0.2, 0.23, 0.08), Vector3(-0.15, 0.23, 0.1), 0.045, metal)
			_add_rod(prop, Vector3(0.15, 0.23, -0.1), Vector3(0.2, 0.23, -0.08), 0.045, metal)
			var battery_band := _material(Color(0.19, 0.42, 0.27), 0.72, 0.15)
			_add_box_mesh(prop, "Battery green label", Vector3(0, 0.23, 0.09), Vector3(0.16, 0.08, 0.02), battery_band)
		"find_pig_record":
			_add_box_mesh(prop, "Pig record folder", Vector3(0, 1.32, 0), Vector3(0.72, 0.08, 0.88), _material(Color(0.42, 0.28, 0.16), 0.96))
			_add_box_mesh(prop, "Pig record paper", Vector3(0, 1.375, -0.02), Vector3(0.62, 0.018, 0.76), paper)
			_add_box_mesh(prop, "Red file tab", Vector3(0.22, 1.4, -0.34), Vector3(0.18, 0.025, 0.1), accent)
			for line_index in range(6):
				_add_box_mesh(prop, "Medical record line " + str(line_index), Vector3(-0.015, 1.39, -0.27 + float(line_index) * 0.1), Vector3(0.42, 0.006, 0.012), ink)
		"open_archive":
			var archive_pivot := AnimatableBody3D.new()
			archive_pivot.name = "ArchiveDoorPivot"
			archive_pivot.position = Vector3(-1.0, 0, -1.45)
			var archive_collision := CollisionShape3D.new()
			var archive_shape := BoxShape3D.new()
			archive_shape.size = Vector3(2.0, 2.7, 0.16)
			archive_collision.shape = archive_shape
			archive_collision.position = Vector3(1.0, 1.35, 0)
			archive_pivot.add_child(archive_collision)
			prop.add_child(archive_pivot)
			_add_box_mesh(archive_pivot, "Archive heavy door", Vector3(1.0, 1.35, 0), Vector3(2.0, 2.7, 0.16), _material(Color(0.11, 0.13, 0.13), 0.72, 0.55))
			_add_box_mesh(archive_pivot, "Archive door reinforcement", Vector3(1.0, 1.35, -0.095), Vector3(1.65, 2.38, 0.035), dark)
			_add_rod(archive_pivot, Vector3(1.75, 1.3, -0.15), Vector3(1.82, 1.3, -0.15), 0.07, metal)
		_:
			_add_box_mesh(prop, "Interactable object", Vector3.ZERO, Vector3(0.4, 0.4, 0.4), accent)

func _add_old_yard_clues() -> void:
	var mud := _material(Color(0.18, 0.15, 0.12), 1.0)
	var dark := _material(Color(0.045, 0.035, 0.03), 1.0)
	var cloth := _material(Color(0.19, 0.22, 0.17), 0.98)
	for index in range(5):
		var x_offset: float = -0.32 + float(index) * 0.16
		_add_box_mesh(self, "Bare footprint " + str(index), Vector3(10.1 + x_offset, 0.035, 9.2 - float(index) * 0.58), Vector3(0.1, 0.018, 0.23), dark)
	_add_box_mesh(self, "Torn cloth in yard", Vector3(11.25, 0.09, 10.1), Vector3(0.48, 0.08, 0.34), cloth)
	_add_box_mesh(self, "Mud scuff", Vector3(10.45, 0.025, 10.25), Vector3(0.7, 0.025, 0.16), mud)

func _add_school_exit_frame() -> void:
	var frame_material := _material(Color(0.13, 0.105, 0.08), 0.92)
	_add_box_mesh(self, "Rear exit left frame", Vector3(-1.82, 2.0, -26.65), Vector3(0.18, 4.0, 0.28), frame_material)
	_add_box_mesh(self, "Rear exit right frame", Vector3(1.82, 2.0, -26.65), Vector3(0.18, 4.0, 0.28), frame_material)
	_add_box_mesh(self, "Rear exit header", Vector3(0, 3.95, -26.65), Vector3(3.8, 0.18, 0.28), frame_material)

	# The rear door blocks the opening until Fiona tells the player to leave.
	var door_pivot := AnimatableBody3D.new()
	door_pivot.name = "SchoolExitDoorPivot"
	door_pivot.position = Vector3(-1.75, 0, -26.65)
	var door_collision := CollisionShape3D.new()
	var door_shape := BoxShape3D.new()
	door_shape.size = Vector3(3.5, 3.8, 0.14)
	door_collision.shape = door_shape
	door_collision.position = Vector3(1.75, 1.9, 0)
	door_pivot.add_child(door_collision)
	self.add_child(door_pivot)
	_add_box_mesh(door_pivot, "Rear exit heavy door", Vector3(1.75, 1.9, 0), Vector3(3.5, 3.8, 0.14), _material(Color(0.12, 0.09, 0.07), 0.94))
	_add_box_mesh(door_pivot, "Rear exit metal handle", Vector3(3.18, 1.85, -0.09), Vector3(0.08, 0.28, 0.06), _material(Color(0.32, 0.29, 0.22), 0.5, 0.6))

	var exit_label := Label3D.new()
	exit_label.name = "Rear exit sign"
	exit_label.text = "ВЫХОД"
	exit_label.position = Vector3(0, 4.35, -26.48)
	exit_label.font_size = 34
	exit_label.pixel_size = 0.008
	exit_label.modulate = Color(0.7, 0.16, 0.12)
	self.add_child(exit_label)

func _add_school_visual_details() -> void:
	var frame := _material(Color(0.12, 0.075, 0.045), 0.88)
	var chalkboard := _material(Color(0.035, 0.105, 0.09), 0.96)
	var chalk := _material(Color(0.68, 0.67, 0.57), 0.82)
	var grime := _material(Color(0.075, 0.065, 0.055), 0.98)

	# A framed chalkboard and a stopped school clock break up the bare wall blocks.
	_add_box_mesh(self, "Classroom chalkboard", Vector3(-11.63, 2.65, -12.0), Vector3(0.09, 1.65, 4.2), chalkboard)
	_add_box_mesh(self, "Chalkboard top frame", Vector3(-11.55, 3.52, -12.0), Vector3(0.12, 0.12, 4.4), frame)
	_add_box_mesh(self, "Chalkboard lower frame", Vector3(-11.55, 1.78, -12.0), Vector3(0.12, 0.12, 4.4), frame)
	_add_box_mesh(self, "Chalk tray", Vector3(-11.42, 1.82, -12.0), Vector3(0.18, 0.055, 4.0), frame)
	_add_box_mesh(self, "Old chalk writing", Vector3(-11.565, 2.82, -12.2), Vector3(0.018, 0.025, 1.65), chalk)
	_add_box_mesh(self, "Old chalk underline", Vector3(-11.565, 2.52, -11.75), Vector3(0.018, 0.018, 2.2), chalk)

	var clock_ring := MeshInstance3D.new()
	clock_ring.name = "Stopped classroom clock"
	var ring := TorusMesh.new()
	ring.inner_radius = 0.27
	ring.outer_radius = 0.32
	clock_ring.mesh = ring
	clock_ring.position = Vector3(-11.58, 4.25, -5.2)
	clock_ring.rotation.y = PI * 0.5
	clock_ring.material_override = frame
	add_child(clock_ring)
	_add_rod(self, Vector3(-11.54, 4.25, -5.2), Vector3(-11.54, 4.42, -5.2), 0.018, chalk)
	_add_rod(self, Vector3(-11.54, 4.25, -5.2), Vector3(-11.54, 4.25, -5.36), 0.012, chalk)

	# Grime streaks and cracked plaster are modeled as shallow surface geometry.
	for index in range(7):
		var z_position: float = -24.0 + float(index) * 3.1
		var streak_height: float = 0.35 + float(index % 3) * 0.22
		_add_box_mesh(self, "School plaster damp stain " + str(index), Vector3(-11.67, 2.1 + streak_height * 0.5, z_position), Vector3(0.018, streak_height, 0.12 + float(index % 2) * 0.1), grime)
	_add_rod(self, Vector3(11.66, 3.9, -18.0), Vector3(11.66, 3.25, -17.65), 0.018, grime)
	_add_rod(self, Vector3(11.66, 3.25, -17.65), Vector3(11.66, 2.95, -18.0), 0.014, grime)

	# Separate desk legs make the furniture read as furniture, not a single cube.
	for desk_z in [-18.2, -20.5]:
		for desk_x in [3.9, 6.1]:
			_add_box_mesh(self, "Classroom desk leg", Vector3(desk_x, 0.26, desk_z), Vector3(0.075, 0.52, 0.075), frame)
		_add_box_mesh(self, "Classroom chair seat", Vector3(4.95, 0.55, desk_z - 1.0), Vector3(0.75, 0.1, 0.68), frame)
		_add_box_mesh(self, "Classroom chair back", Vector3(4.95, 0.92, desk_z - 1.28), Vector3(0.75, 0.72, 0.08), frame)

func _add_hospital_visual_details() -> void:
	var enamel := _material(Color(0.42, 0.45, 0.42), 0.42, 0.38)
	var steel := _material(Color(0.19, 0.22, 0.22), 0.34, 0.72)
	var glass := _material(Color(0.20, 0.31, 0.31, 0.78), 0.24, 0.25)
	var dark := _material(Color(0.045, 0.055, 0.06), 0.9)
	var warning := _material(Color(0.48, 0.025, 0.025), 0.48)
	warning.emission_enabled = true
	warning.emission = Color(0.42, 0.008, 0.006)
	warning.emission_energy_multiplier = 1.1

	# Bed rails, frame and an IV stand add recognizable hospital silhouettes.
	_add_rod(self, Vector3(-4.45, 0.9, 12.35), Vector3(-4.45, 1.25, 12.35), 0.035, steel)
	_add_rod(self, Vector3(-2.35, 0.9, 12.35), Vector3(-2.35, 1.25, 12.35), 0.035, steel)
	_add_rod(self, Vector3(-4.45, 1.25, 12.35), Vector3(-2.35, 1.25, 12.35), 0.035, steel)
	_add_rod(self, Vector3(-4.45, 0.9, 15.55), Vector3(-4.45, 1.25, 15.55), 0.035, steel)
	_add_rod(self, Vector3(-2.35, 0.9, 15.55), Vector3(-2.35, 1.25, 15.55), 0.035, steel)
	_add_rod(self, Vector3(-4.45, 1.25, 15.55), Vector3(-2.35, 1.25, 15.55), 0.035, steel)
	_add_box_mesh(self, "Bed frame apron", Vector3(-3.4, 0.35, 14), Vector3(2.15, 0.12, 3.25), enamel)

	_add_rod(self, Vector3(-5.1, 0.0, 13.1), Vector3(-5.1, 2.4, 13.1), 0.035, steel)
	_add_rod(self, Vector3(-5.55, 2.4, 13.1), Vector3(-4.65, 2.4, 13.1), 0.035, steel)
	_add_box_mesh(self, "IV fluid bag", Vector3(-4.9, 2.08, 13.1), Vector3(0.34, 0.48, 0.13), glass)
	_add_rod(self, Vector3(-4.9, 1.82, 13.1), Vector3(-4.9, 1.05, 13.1), 0.012, glass)

	# A dark monitor with a pale ECG trace makes the nurse station recognizable.
	_add_box_mesh(self, "Nurse station monitor", Vector3(3.8, 1.55, -9.48), Vector3(1.0, 0.72, 0.14), dark)
	_add_box_mesh(self, "Monitor screen glass", Vector3(3.8, 1.55, -9.39), Vector3(0.88, 0.58, 0.025), glass)
	_add_rod(self, Vector3(3.45, 1.62, -9.365), Vector3(3.62, 1.62, -9.365), 0.012, warning)
	_add_rod(self, Vector3(3.62, 1.62, -9.365), Vector3(3.74, 1.75, -9.365), 0.012, warning)
	_add_rod(self, Vector3(3.74, 1.75, -9.365), Vector3(3.9, 1.42, -9.365), 0.012, warning)
	_add_rod(self, Vector3(3.9, 1.42, -9.365), Vector3(4.08, 1.62, -9.365), 0.012, warning)

	# Wall labels, water damage and cracked paint guide the eye down the corridor.
	var sign_material := _material(Color(0.58, 0.61, 0.55), 0.88)
	_add_box_mesh(self, "Ward 06 sign", Vector3(-6.68, 3.45, 8.0), Vector3(0.06, 0.48, 1.45), sign_material)
	var sign_text := Label3D.new()
	sign_text.text = "ПАЛАТА 06"
	sign_text.position = Vector3(-6.63, 3.45, 8.0)
	sign_text.rotation.y = PI * 0.5
	sign_text.font_size = 24
	sign_text.pixel_size = 0.006
	sign_text.modulate = Color(0.11, 0.15, 0.13)
	add_child(sign_text)
	for index in range(8):
		var z_position: float = 10.0 - float(index) * 5.2
		var stain_height: float = 0.45 + float(index % 3) * 0.24
		_add_box_mesh(self, "Hospital water stain " + str(index), Vector3(6.72, 2.1 + stain_height * 0.5, z_position), Vector3(0.018, stain_height, 0.16 + float(index % 2) * 0.11), dark)
	_add_point_light(Vector3(6.2, 3.4, -26.0), Color(0.85, 0.025, 0.015), 0.28, 4.2)
	_add_box_mesh(self, "Archive warning lamp lens", Vector3(6.66, 3.4, -26.0), Vector3(0.12, 0.18, 0.18), warning)

func _add_hospital_photo() -> void:
	var frame := _material(Color(0.16, 0.12, 0.08), 0.85, 0.12)
	var photograph := _material(Color(0.36, 0.38, 0.34), 0.98)
	var dark := _material(Color(0.045, 0.038, 0.035), 0.9)
	_add_box_mesh(self, "Grandpa hospital photograph frame", Vector3(2.35, 2.0, -3.2), Vector3(1.2, 0.95, 0.12), frame)
	_add_box_mesh(self, "Grandpa hospital photograph", Vector3(2.35, 2.0, -3.12), Vector3(1.02, 0.77, 0.035), photograph)
	_add_box_mesh(self, "Photograph silhouette", Vector3(2.35, 1.98, -3.09), Vector3(0.22, 0.56, 0.018), dark)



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

func _add_ground_fog(position: Vector3, size: Vector3, tint: Color, density: float) -> void:
	var fog_volume := FogVolume.new()
	fog_volume.name = "Localized ground mist"
	fog_volume.position = position
	fog_volume.shape = RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
	fog_volume.size = size
	var fog_material := FogMaterial.new()
	fog_material.albedo = tint
	fog_material.density = density
	fog_material.height_falloff = 1.65
	fog_material.edge_fade = 0.92
	fog_volume.material = fog_material
	fog_volume.add_to_group("localized_fog")
	add_child(fog_volume)

func _add_point_light(position: Vector3, color: Color, energy: float, radius: float) -> void:
	var light := OmniLight3D.new()
	light.position = position
	light.light_color = color
	light.light_energy = energy
	light.omni_range = radius
	light.shadow_enabled = energy >= 1.0
	light.shadow_blur = 1.4
	light.light_volumetric_fog_energy = 0.28
	add_child(light)

func _add_ceiling_fixture(position: Vector3, color: Color, energy: float, radius: float) -> void:
	var fixture := Node3D.new()
	fixture.name = "Old fluorescent ceiling fixture"
	fixture.position = position
	add_child(fixture)
	var housing := _material(Color(0.075, 0.085, 0.085), 0.72, 0.48)
	var diffuser := _material(Color(0.72, 0.77, 0.69), 0.36)
	diffuser.emission_enabled = true
	diffuser.emission = color
	diffuser.emission_energy_multiplier = 1.45
	_add_box_mesh(fixture, "Fluorescent metal housing", Vector3.ZERO, Vector3(1.25, 0.12, 0.44), housing)
	_add_box_mesh(fixture, "Fluorescent glowing diffuser", Vector3(0, -0.075, 0), Vector3(1.08, 0.025, 0.31), diffuser)
	var light := OmniLight3D.new()
	light.position = Vector3(0, -0.16, 0)
	light.light_color = color
	light.light_energy = energy
	light.omni_range = radius
	light.shadow_enabled = false
	light.light_volumetric_fog_energy = 0.55
	fixture.add_child(light)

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

func _add_box_mesh(parent: Node3D, label: String, position: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = label
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.position = position
	mesh.material_override = material
	parent.add_child(mesh)
	return mesh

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

	# The front door opens as the player approaches; the quest zone sits inside.
	_add_grandpa_front_door(wood_dark, wood_mid)
	var door_pivot := get_node_or_null("GrandpaFrontDoorPivot") as Node3D
	if door_pivot != null:
		for plank_index in range(7):
			var plank_x := 0.135 + float(plank_index) * 0.27
			_add_box_mesh(door_pivot, "Grandfather door vertical plank " + str(plank_index), Vector3(plank_x, 1.25, 0.073), Vector3(0.255, 2.34, 0.025), wood_mid)
		var door_iron := _material(Color(0.13, 0.105, 0.075), 0.62, 0.68)
		_add_box_mesh(door_pivot, "Grandfather door lower iron strap", Vector3(0.95, 0.48, 0.099), Vector3(1.78, 0.075, 0.035), door_iron)
		_add_box_mesh(door_pivot, "Grandfather door upper iron strap", Vector3(0.95, 2.02, 0.099), Vector3(1.78, 0.075, 0.035), door_iron)

	# Sparse lit window in the empty cottage, a disturbing sign that someone is home.
	_add_box_mesh(self, "Cottage distant window", Vector3(14, 2.7, -20.83), Vector3(1.15, 1.0, 0.06), window_glow)
	_add_box_mesh(self, "Cottage window divider", Vector3(14, 2.7, -20.76), Vector3(0.05, 1.0, 0.05), wood_dark)
	_add_box_mesh(self, "Cottage window sill", Vector3(14, 2.17, -20.75), Vector3(1.35, 0.08, 0.15), wood_dark)

	# A rusty warning sign hangs crookedly beside the lane.
	_add_rod(self, Vector3(2.5, 3.2, 9.0), Vector3(2.5, 2.4, 9.0), 0.045, wood_dark)
	_add_box_mesh(self, "Crooked warning plank", Vector3(2.55, 2.65, 8.95), Vector3(1.4, 0.42, 0.11), wood_mid)


func _add_grandpa_front_door(wood_dark: Material, wood_mid: Material) -> void:
	# The leaf now fills the actual 2 m doorway instead of leaving large side gaps.
	var door := AnimatableBody3D.new()
	door.name = "GrandpaFrontDoorPivot"
	door.position = Vector3(-8.97, 0.0, -8.05)
	door.sync_to_physics = true
	door.collision_layer = 1
	door.collision_mask = 1
	var collision := CollisionShape3D.new()
	collision.name = "GrandpaFrontDoorCollision"
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.90, 2.50, 0.12)
	collision.shape = shape
	collision.position = Vector3(0.95, 1.25, 0.0)
	door.add_child(collision)
	add_child(door)
	_add_box_mesh(door, "Grandfather door panel", Vector3(0.95, 1.25, 0.0), Vector3(1.90, 2.50, 0.12), wood_dark)
	var diagonal_brace := _add_box_mesh(door, "Door diagonal brace", Vector3(0.95, 1.27, 0.088), Vector3(1.72, 0.105, 0.035), wood_mid)
	diagonal_brace.rotation_degrees.z = -8.0
	_add_ellipsoid_to(door, "Rusty door knob", Vector3(1.72, 1.22, 0.13), Vector3(0.075, 0.075, 0.065), _material(Color(0.31, 0.13, 0.045), 0.55, 0.65))

	var sensor := Area3D.new()
	sensor.name = "GrandpaDoorApproachSensor"
	sensor.position = Vector3(-8.0, 0, -5.0)
	sensor.collision_layer = 0
	sensor.collision_mask = 1
	sensor.monitoring = true
	sensor.monitorable = false
	var sensor_collision := CollisionShape3D.new()
	var sensor_shape := BoxShape3D.new()
	sensor_shape.size = Vector3(2.4, 2.8, 2.2)
	sensor_collision.shape = sensor_shape
	sensor.add_child(sensor_collision)
	sensor.body_entered.connect(_on_grandpa_door_sensor_entered.bind(door))
	add_child(sensor)

func _on_grandpa_door_sensor_entered(body: Node3D, door: AnimatableBody3D) -> void:
	if not body.is_in_group("player") or bool(door.get_meta("opening", false)):
		return
	door.set_meta("opening", true)
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# Swing outward, away from the interior quest trigger and clear of the doorway.
	tween.tween_property(door, "rotation:y", -PI * 0.5, 0.55)
	GameState.show_message("Старая дверь медленно отходит от косяка.")

func _add_weathered_window(side: float, wood_dark: Material, wood_mid: Material, glass: Material) -> void:
	# Match the real wall opening exactly; all trim touches the facade instead of floating in front of it.
	var window_x: float = -8.0 + side * 2.9
	_add_box_mesh(self, "Grandpa window dark glass", Vector3(window_x, 2.70, -7.99), Vector3(1.32, 1.60, 0.045), wood_dark)
	_add_box_mesh(self, "Grandpa window glass", Vector3(window_x, 2.70, -7.94), Vector3(1.12, 1.42, 0.025), glass)
	_add_box_mesh(self, "Grandpa window frame top", Vector3(window_x, 3.58, -7.90), Vector3(1.50, 0.13, 0.17), wood_dark)
	_add_box_mesh(self, "Grandpa window frame bottom", Vector3(window_x, 1.82, -7.90), Vector3(1.50, 0.13, 0.17), wood_dark)
	_add_box_mesh(self, "Grandpa window outer sill", Vector3(window_x, 1.76, -7.89), Vector3(1.66, 0.10, 0.30), wood_mid)
	_add_box_mesh(self, "Grandpa window drip edge", Vector3(window_x, 1.70, -7.85), Vector3(1.58, 0.045, 0.22), wood_dark)
	_add_box_mesh(self, "Grandpa window frame left", Vector3(window_x - 0.68, 2.70, -7.90), Vector3(0.13, 1.82, 0.17), wood_dark)
	_add_box_mesh(self, "Grandpa window frame right", Vector3(window_x + 0.68, 2.70, -7.90), Vector3(0.13, 1.82, 0.17), wood_dark)
	_add_box_mesh(self, "Grandpa window vertical mullion", Vector3(window_x, 2.70, -7.865), Vector3(0.055, 1.58, 0.06), wood_mid)
	_add_box_mesh(self, "Grandpa window horizontal mullion", Vector3(window_x, 2.70, -7.86), Vector3(1.20, 0.055, 0.06), wood_mid)

	# Stable left/right names keep smoke tests and scene lookups independent of float formatting.
	var window_suffix: String = "Left" if side < 0.0 else "Right"
	for shutter_index in range(2):
		var shutter_side: float = -1.0 if shutter_index == 0 else 1.0
		var shutter_suffix: String = "Left" if shutter_index == 0 else "Right"
		var shutter_x: float = window_x + shutter_side * 0.88
		var shutter := _add_box_mesh(self, "Grandpa window shutter " + window_suffix + " " + shutter_suffix, Vector3(shutter_x, 2.70, -7.875), Vector3(0.30, 1.48, 0.11), wood_dark)
		shutter.rotation_degrees.z = 4.0 * shutter_side
		for slat_index in range(5):
			var slat_y: float = 2.13 + float(slat_index) * 0.285
			_add_box_mesh(self, "Grandpa shutter slat " + window_suffix + "_" + shutter_suffix + "_" + str(slat_index), Vector3(shutter_x, slat_y, -7.79), Vector3(0.33, 0.055, 0.045), wood_mid)

func _add_weathered_plank(plank_index: int, wood_mid: Material) -> void:
	# Timber battens are distributed across the solid facade sections, never over the door or glass.
	var facade_x_positions: Array[float] = [-12.52, -12.05, -9.88, -9.35, -6.65, -6.12, -3.95, -3.48, -12.28]
	var plank_x: float = facade_x_positions[plank_index % facade_x_positions.size()]
	var plank_height: float = 4.62 if plank_index != 8 else 3.75
	var plank_y: float = 2.48 if plank_index != 8 else 1.92
	var board := _add_box_mesh(self, "Warped exterior board " + str(plank_index), Vector3(plank_x, plank_y, -7.98), Vector3(0.085, plank_height, 0.055), wood_mid)
	board.rotation_degrees.z = float((plank_index % 3) - 1) * 1.2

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
	var selected_texture: Texture2D = _grunge_texture
	var texture_scale := Vector3(2.8, 2.8, 2.8)
	if metallic >= 0.3 and _metal_texture != null:
		selected_texture = _metal_texture
		texture_scale = Vector3(1.2, 1.2, 1.2)
	elif roughness >= 0.9:
		if color.r > color.g * 1.18 and color.g > color.b * 1.12 and _wood_texture != null:
			selected_texture = _wood_texture
			texture_scale = Vector3(1.65, 1.65, 1.65)
		elif color.get_luminance() < 0.20 and _floor_texture != null:
			selected_texture = _floor_texture
			texture_scale = Vector3(2.2, 2.2, 2.2)
		elif _wall_texture != null:
			selected_texture = _wall_texture
			texture_scale = Vector3(2.8, 2.8, 2.8)
	if selected_texture != null:
		material.albedo_texture = selected_texture
		material.uv1_scale = texture_scale
	if _surface_normal_texture != null and roughness >= 0.88:
		material.normal_enabled = true
		material.normal_texture = _surface_normal_texture
		material.normal_scale = 0.18 if metallic >= 0.3 else 0.24
	return material
