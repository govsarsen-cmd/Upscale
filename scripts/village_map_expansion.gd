extends Node3D
class_name TeshevleVillageMapExpansion

const InteractableScript = preload("res://scripts/interactable.gd")

var _path_material: StandardMaterial3D
var _path_edge_material: StandardMaterial3D
var _stone_material: StandardMaterial3D
var _wood_material: StandardMaterial3D
var _wood_dark_material: StandardMaterial3D
var _roof_material: StandardMaterial3D
var _wall_material_a: StandardMaterial3D
var _wall_material_b: StandardMaterial3D
var _glass_material: StandardMaterial3D
var _metal_material: StandardMaterial3D
var _ditch_material: StandardMaterial3D

func build() -> void:
	add_to_group("chapter_one_map_expansion")
	_create_materials()
	_build_path_network()
	_build_road_details()
	_build_bus_stop()
	_build_village_well()
	_build_outskirts_houses()
	_build_farm_yard()
	_build_forest_boundary()
	_build_surface_microdetails()


func _create_materials() -> void:
	_path_material = _material(Color(0.19, 0.155, 0.115), 1.0)
	_path_edge_material = _material(Color(0.115, 0.105, 0.082), 1.0)
	_stone_material = _material(Color(0.22, 0.23, 0.21), 0.98)
	_wood_material = _material(Color(0.19, 0.125, 0.075), 0.98)
	_wood_dark_material = _material(Color(0.07, 0.055, 0.045), 0.98)
	_roof_material = _material(Color(0.095, 0.075, 0.068), 0.96)
	_wall_material_a = _material(Color(0.21, 0.205, 0.17), 0.98)
	_wall_material_b = _material(Color(0.16, 0.18, 0.17), 0.98)
	_glass_material = _material(Color(0.025, 0.045, 0.06), 0.44, 0.12)
	_metal_material = _material(Color(0.08, 0.095, 0.10), 0.58, 0.68)
	_ditch_material = _material(Color(0.045, 0.055, 0.05), 1.0)


func _build_path_network() -> void:
	# The paths connect the existing objectives without moving their trigger volumes.
	_add_path_segment("Path_To_GrandpaHouse", Vector3(-1.5, 0.0, -7.5), Vector3(-7.8, 0.0, -8.0), 2.25)
	_add_path_segment("Path_To_OldYard", Vector3(1.0, 0.0, 12.5), Vector3(10.7, 0.0, 10.1), 2.55)
	_add_path_segment("Path_To_BatteryCache", Vector3(-1.0, 0.0, 9.0), Vector3(-16.4, 0.0, 9.0), 1.75)
	_add_path_segment("Path_To_AbandonedWell", Vector3(-16.4, 0.0, 9.0), Vector3(-18.8, 0.0, -2.0), 1.55)
	_add_path_segment("Path_To_EmptyCottage", Vector3(0.7, 0.0, -19.5), Vector3(13.0, 0.0, -19.5), 1.9)
	_add_path_segment("Path_To_CottagePorch", Vector3(13.0, 0.0, -19.5), Vector3(14.0, 0.0, -18.0), 1.65)
	_add_path_segment("Path_To_Barn", Vector3(1.8, 0.0, 0.0), Vector3(9.5, 0.0, 9.0), 1.9)
	_add_path_segment("Path_To_BarnFront", Vector3(9.5, 0.0, 9.0), Vector3(17.0, 0.0, 9.0), 1.9)
	_add_path_segment("Path_BarnLane", Vector3(17.0, 0.0, 9.0), Vector3(22.3, 0.0, 9.0), 1.6)
	_add_path_segment("Path_To_YuziBicycle", Vector3(0.0, 0.0, -26.0), Vector3(0.0, 0.0, -33.0), 1.7)
	_add_path_segment("Path_To_BusStop", Vector3(1.0, 0.0, 18.0), Vector3(6.0, 0.0, 18.0), 1.6)
	_add_path_segment("Path_To_WestHouse", Vector3(-2.0, 0.0, -19.2), Vector3(-27.0, 0.0, -20.0), 1.55)
	_add_path_segment("Path_To_EastHouse", Vector3(2.0, 0.0, -9.2), Vector3(28.0, 0.0, -9.2), 1.65)
	_add_path_segment("Path_To_SouthHouse", Vector3(-1.0, 0.0, 24.0), Vector3(-27.0, 0.0, 27.8), 1.5)
	_add_path_segment("Path_To_FarmYard", Vector3(22.3, 0.0, 9.0), Vector3(25.5, 0.0, 14.5), 1.5)


func _add_path_segment(path_name: String, start: Vector3, finish: Vector3, width: float) -> void:
	var direction := finish - start
	var path_length := Vector2(direction.x, direction.z).length()
	if path_length < 0.5:
		return
	var midpoint := (start + finish) * 0.5
	var path := _box(path_name, Vector3(midpoint.x, -0.012, midpoint.z), Vector3(width, 0.035, path_length + 0.2), _path_material)
	path.rotation.y = atan2(direction.x, direction.z)
	path.add_to_group("chapter_one_map_route")

	var side_direction := Vector3(direction.z, 0.0, -direction.x).normalized() * width * 0.5
	var left_edge := _box(path_name + "_left_worn_edge", Vector3(midpoint.x, 0.008, midpoint.z) - side_direction, Vector3(0.10, 0.018, path_length), _path_edge_material)
	var right_edge := _box(path_name + "_right_worn_edge", Vector3(midpoint.x, 0.008, midpoint.z) + side_direction, Vector3(0.10, 0.018, path_length), _path_edge_material)
	left_edge.rotation.y = path.rotation.y
	right_edge.rotation.y = path.rotation.y

	var stone_count: int = int(path_length / 2.8)
	for stone_index in range(stone_count):
		var along := (float(stone_index) + 0.5) / maxf(float(stone_count), 1.0)
		var side := -1.0 if stone_index % 2 == 0 else 1.0
		var stone_position := start.lerp(finish, along) + Vector3(direction.z, 0.0, -direction.x).normalized() * (side * width * 0.22) + Vector3(0.0, 0.035, 0.0)
		var stone := _ellipsoid(path_name + "_gravel_" + str(stone_index), stone_position, Vector3(0.13, 0.035, 0.19), _stone_material)
		stone.rotation.y = float(stone_index) * 0.73


func _build_road_details() -> void:
	# Worn wheel tracks and a few patches break up the large flat road surface.
	_box("Road_WheelTrack_Left", Vector3(-1.22, 0.087, -1.0), Vector3(0.12, 0.012, 76.0), _path_edge_material)
	_box("Road_WheelTrack_Right", Vector3(1.22, 0.087, -1.0), Vector3(0.12, 0.012, 76.0), _path_edge_material)
	_box("Road_Repair_Patch_01", Vector3(-0.45, 0.091, 13.0), Vector3(1.15, 0.014, 2.2), _path_edge_material, Vector3(0.0, -0.08, 0.0))
	_box("Road_Repair_Patch_02", Vector3(0.85, 0.091, -16.0), Vector3(1.35, 0.014, 1.7), _path_edge_material, Vector3(0.0, 0.11, 0.0))
	_box("Roadside_Drain_East", Vector3(3.7, -0.012, -1.0), Vector3(0.42, 0.025, 79.0), _ditch_material)
	_box("Roadside_Drain_West", Vector3(-3.7, -0.012, -1.0), Vector3(0.34, 0.025, 74.0), _ditch_material)
	for marker_index in range(7):
		var z_position := 34.0 - float(marker_index) * 11.0
		_cylinder("Roadside_ReflectorPost_" + str(marker_index), Vector3(3.15, 0.22, z_position), 0.035, 0.045, 0.54, _wood_dark_material)
		_cylinder("Roadside_ReflectorPost_West_" + str(marker_index), Vector3(-3.15, 0.22, z_position - 3.0), 0.035, 0.045, 0.54, _wood_dark_material)
		_box("Roadside_Reflector_" + str(marker_index), Vector3(3.15, 0.42, z_position), Vector3(0.12, 0.17, 0.09), _metal_material)
		_box("Roadside_Reflector_West_" + str(marker_index), Vector3(-3.15, 0.42, z_position - 3.0), Vector3(0.12, 0.17, 0.09), _metal_material)
	# Broken asphalt shoulders, drainage grates and scattered roadside gravel.
	for grate_index in range(6):
		var grate_z := 31.0 - float(grate_index) * 12.0
		_box("Road_DrainGrate_" + str(grate_index), Vector3(3.55, 0.012, grate_z), Vector3(0.48, 0.035, 0.72), _metal_material)
		for bar_index in range(4):
			_box("Road_DrainBar_" + str(grate_index) + "_" + str(bar_index), Vector3(3.55, 0.035, grate_z - 0.25 + float(bar_index) * 0.16), Vector3(0.42, 0.018, 0.035), _wood_dark_material)
	for debris_index in range(32):
		var side := -1.0 if debris_index % 2 == 0 else 1.0
		var z_debris := -35.0 + float(debris_index) * 2.2
		var x_debris := side * (3.0 + float(debris_index % 4) * 0.22)
		var pebble := _ellipsoid("Roadside_Pebble_" + str(debris_index), Vector3(x_debris, 0.035, z_debris), Vector3(0.10 + float(debris_index % 3) * 0.035, 0.045, 0.13), _stone_material)
		pebble.rotation.y = float(debris_index) * 0.61


func _build_bus_stop() -> void:
	var stop := StaticBody3D.new()
	stop.name = "AbandonedBusStop"
	stop.position = Vector3(8.1, 0.0, 18.0)
	stop.add_to_group("chapter_one_map_landmark")
	add_child(stop)

	var post_index: int = 0
	for post_position in [Vector3(-1.55, 1.2, -0.7), Vector3(1.55, 1.2, -0.7), Vector3(-1.55, 1.2, 0.7), Vector3(1.55, 1.2, 0.7)]:
		_cylinder_on(stop, "BusStop_RustedPost_" + str(post_index), post_position, 0.055, 0.07, 2.4, _metal_material)
		_add_cylinder_collision(stop, "BusStop_PostCollision_" + str(post_index), post_position, 0.07, 2.4)
		post_index += 1
	_box_on(stop, "BusStop_Roof", Vector3(0.0, 2.48, 0.0), Vector3(3.6, 0.18, 1.85), _roof_material)
	_box_on(stop, "BusStop_BackBoard", Vector3(0.0, 1.42, -0.72), Vector3(3.15, 1.95, 0.10), _wood_dark_material)
	_box_on(stop, "BusStop_BenchSeat", Vector3(0.0, 0.58, -0.15), Vector3(2.55, 0.12, 0.52), _wood_material)
	_box_on(stop, "BusStop_BenchLegLeft", Vector3(-0.95, 0.28, -0.15), Vector3(0.10, 0.56, 0.10), _metal_material)
	_box_on(stop, "BusStop_BenchLegRight", Vector3(0.95, 0.28, -0.15), Vector3(0.10, 0.56, 0.10), _metal_material)
	_box_on(stop, "BusStop_RouteSign", Vector3(1.85, 1.65, 0.0), Vector3(0.10, 1.25, 0.72), _wood_material)
	_add_box_collision(stop, "BusStop_BackBoardCollision", Vector3(0.0, 1.42, -0.72), Vector3(3.15, 1.95, 0.12))
	_add_box_collision(stop, "BusStop_BenchCollision", Vector3(0.0, 0.58, -0.15), Vector3(2.55, 0.20, 0.52))
	_label_on(stop, "BusStop_Label", "ОСТАНОВКА\nАВТОБУС НЕ ХОДИТ", Vector3(0.0, 1.62, -0.645), 25, Color(0.62, 0.56, 0.43))


func _build_village_well() -> void:
	var well := StaticBody3D.new()
	well.name = "OldVillageWell"
	well.position = Vector3(-20.0, 0.0, -2.0)
	well.add_to_group("chapter_one_map_landmark")
	add_child(well)

	_add_cylinder_collision(well, "WellBasinCollision", Vector3(0.0, 0.42, 0.0), 0.92, 0.95)
	_cylinder_on(well, "Well_DarkWater", Vector3(0.0, 0.25, 0.0), 0.58, 0.68, 0.08, _ditch_material)
	for stone_index in range(10):
		var angle := TAU * float(stone_index) / 10.0
		var stone_position := Vector3(cos(angle) * 0.68, 0.22, sin(angle) * 0.68)
		var stone := _box_on(well, "Well_Stone_" + str(stone_index), stone_position, Vector3(0.48, 0.48, 0.30), _stone_material)
		stone.rotation.y = angle
	_cylinder_on(well, "Well_LeftSupport", Vector3(-0.78, 1.35, 0.0), 0.08, 0.08, 1.65, _wood_dark_material)
	_cylinder_on(well, "Well_RightSupport", Vector3(0.78, 1.35, 0.0), 0.08, 0.08, 1.65, _wood_dark_material)
	_box_on(well, "Well_Roof", Vector3(0.0, 2.25, 0.0), Vector3(2.0, 0.16, 1.6), _roof_material)
	var winch := _cylinder_on(well, "Well_Winch", Vector3(0.0, 1.55, 0.0), 0.055, 0.055, 1.9, _metal_material)
	winch.rotation_degrees.z = 90.0
	_add_well_rope(well)
	# Aged timber frame, pulley, hanging bucket and mossy stone details.
	_box_on(well, "Well_Roof_LeftSlope", Vector3(-0.48, 2.56, 0.0), Vector3(1.12, 0.12, 1.72), _wood_dark_material, Vector3(0.0, 0.0, 28.0))
	_box_on(well, "Well_Roof_RightSlope", Vector3(0.48, 2.56, 0.0), Vector3(1.12, 0.12, 1.72), _wood_dark_material, Vector3(0.0, 0.0, -28.0))
	_cylinder_on(well, "Well_AxleHandle", Vector3(1.12, 1.55, 0.0), 0.045, 0.045, 0.48, _wood_material)
	_cylinder_on(well, "Well_Bucket", Vector3(0.0, 0.55, 0.18), 0.16, 0.19, 0.30, _wood_material)
	_box_on(well, "Well_BucketHandle", Vector3(0.0, 0.73, 0.18), Vector3(0.32, 0.035, 0.035), _metal_material)
	for moss_index in range(8):
		var moss_angle := TAU * float(moss_index) / 8.0
		_ellipsoid("Well_Moss_" + str(moss_index), Vector3(-20.0 + cos(moss_angle) * 0.94, 0.32, -2.0 + sin(moss_angle) * 0.94), Vector3(0.20, 0.055, 0.12), _material(Color(0.075, 0.105, 0.055), 1.0))



func _add_well_rope(parent: Node3D) -> void:
	var rope_material := _material(Color(0.22, 0.18, 0.12), 1.0)
	_cylinder_on(parent, "Well_Rope", Vector3(0.0, 0.95, 0.0), 0.018, 0.018, 1.05, rope_material)


func _build_outskirts_houses() -> void:
	_build_distant_house("West_AbandonedHouse", Vector3(-28.5, 0.0, -25.0), _wall_material_a, _roof_material, "ДОМ № 4")
	_build_distant_house("East_AbandonedHouse", Vector3(29.0, 0.0, -13.5), _wall_material_b, _roof_material, "НЕ ЗВОНИ")
	_build_distant_house("South_AbandonedHouse", Vector3(-27.0, 0.0, 23.0), _wall_material_b, _roof_material, "")


func _append_house_gable_vertex(surface: SurfaceTool, vertex: Vector3, uv: Vector2) -> void:
	surface.set_uv(uv)
	surface.add_vertex(vertex)


func _add_house_gable(parent: Node3D, node_name: String, center: Vector3, width: float, height: float, depth: float, material: Material) -> MeshInstance3D:
	var front_left := Vector3(-width * 0.5, 0.0, depth * 0.5)
	var front_right := Vector3(width * 0.5, 0.0, depth * 0.5)
	var front_peak := Vector3(0.0, height, depth * 0.5)
	var back_left := Vector3(-width * 0.5, 0.0, -depth * 0.5)
	var back_right := Vector3(width * 0.5, 0.0, -depth * 0.5)
	var back_peak := Vector3(0.0, height, -depth * 0.5)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_house_gable_vertex(surface, front_left, Vector2(0.0, 0.0))
	_append_house_gable_vertex(surface, front_right, Vector2(1.0, 0.0))
	_append_house_gable_vertex(surface, front_peak, Vector2(0.5, 1.0))
	_append_house_gable_vertex(surface, back_right, Vector2(0.0, 0.0))
	_append_house_gable_vertex(surface, back_left, Vector2(1.0, 0.0))
	_append_house_gable_vertex(surface, back_peak, Vector2(0.5, 1.0))
	_append_house_gable_vertex(surface, back_left, Vector2(0.0, 0.0))
	_append_house_gable_vertex(surface, front_left, Vector2(0.0, 0.0))
	_append_house_gable_vertex(surface, front_peak, Vector2(0.5, 1.0))
	_append_house_gable_vertex(surface, back_left, Vector2(0.0, 1.0))
	_append_house_gable_vertex(surface, front_peak, Vector2(0.5, 1.0))
	_append_house_gable_vertex(surface, back_peak, Vector2(1.0, 0.7))
	_append_house_gable_vertex(surface, front_right, Vector2(1.0, 0.0))
	_append_house_gable_vertex(surface, back_right, Vector2(1.0, 0.0))
	_append_house_gable_vertex(surface, back_peak, Vector2(0.0, 0.7))
	_append_house_gable_vertex(surface, front_right, Vector2(1.0, 0.0))
	_append_house_gable_vertex(surface, back_peak, Vector2(0.0, 0.7))
	_append_house_gable_vertex(surface, front_peak, Vector2(0.5, 1.0))
	_append_house_gable_vertex(surface, front_left, Vector2(0.0, 0.0))
	_append_house_gable_vertex(surface, back_left, Vector2(0.0, 1.0))
	_append_house_gable_vertex(surface, back_right, Vector2(1.0, 1.0))
	_append_house_gable_vertex(surface, front_left, Vector2(0.0, 0.0))
	_append_house_gable_vertex(surface, back_right, Vector2(1.0, 1.0))
	_append_house_gable_vertex(surface, front_right, Vector2(1.0, 0.0))
	surface.generate_normals()
	var gable := MeshInstance3D.new()
	gable.name = node_name
	gable.mesh = surface.commit()
	gable.material_override = material
	gable.position = center
	parent.add_child(gable)
	return gable


func _add_house_roof_details(parent: Node3D, node_name: String, center: Vector3, width: float, length: float, slope_degrees: float, material: Material) -> void:
	var details := Node3D.new()
	details.name = node_name
	details.position = center
	details.rotation.z = deg_to_rad(slope_degrees)
	parent.add_child(details)
	for row_index in range(6):
		var row_z := -length * 0.5 + 0.30 + float(row_index) * ((length - 0.60) / 5.0)
		_box_on(details, "Roof_WeatherSeam_" + str(row_index), Vector3(0.0, 0.16, row_z), Vector3(width - 0.10, 0.045, 0.07), material)
	for batten_index in range(4):
		var batten_x := -width * 0.5 + 0.38 + float(batten_index) * ((width - 0.76) / 3.0)
		_box_on(details, "Roof_WoodBatten_" + str(batten_index), Vector3(batten_x, 0.16, 0.0), Vector3(0.06, 0.04, length - 0.1), material)


func _build_distant_house(house_name: String, origin: Vector3, wall_material: Material, roof_material: Material, sign_text: String) -> void:
	var house := StaticBody3D.new()
	house.name = house_name
	house.position = origin
	house.add_to_group("chapter_one_map_landmark")
	add_child(house)

	# Raised stone foundation and four separate wall sections leave a real doorway and windows.
	_box_on(house, "House_Foundation", Vector3(0.0, 0.18, 0.0), Vector3(7.8, 0.36, 6.8), _stone_material)
	_add_box_collision(house, "House_FoundationCollision", Vector3(0.0, 0.18, 0.0), Vector3(7.8, 0.36, 6.8))
	var wall_height := 3.45
	var wall_y := 0.36 + wall_height * 0.5
	var front_z := 3.22
	var side_width := 2.45
	_box_on(house, "House_BackWall", Vector3(0.0, wall_y, -3.22), Vector3(7.4, wall_height, 0.22), wall_material)
	_box_on(house, "House_LeftWall", Vector3(-3.62, wall_y, 0.0), Vector3(0.22, wall_height, 6.5), wall_material)
	_box_on(house, "House_RightWall", Vector3(3.62, wall_y, 0.0), Vector3(0.22, wall_height, 6.5), wall_material)
	# Split facade into solid wall strips, leaving genuine holes for the door and two windows.
	for side in [-1.0, 1.0]:
		_box_on(house, "House_FrontOuter_" + str(side), Vector3(side * 3.30, wall_y, front_z), Vector3(0.80, wall_height, 0.22), wall_material)
		_box_on(house, "House_FrontInner_" + str(side), Vector3(side * 1.25, wall_y, front_z), Vector3(0.90, wall_height, 0.22), wall_material)
		_box_on(house, "House_FrontWindowLower_" + str(side), Vector3(side * 2.25, 0.94, front_z), Vector3(1.50, 1.12, 0.22), wall_material)
		_box_on(house, "House_FrontWindowUpper_" + str(side), Vector3(side * 2.25, 3.30, front_z), Vector3(1.50, 0.78, 0.22), wall_material)
		_add_box_collision(house, "House_FrontOuterCollision_" + str(side), Vector3(side * 3.30, wall_y, front_z), Vector3(0.80, wall_height, 0.22))
		_add_box_collision(house, "House_FrontInnerCollision_" + str(side), Vector3(side * 1.25, wall_y, front_z), Vector3(0.90, wall_height, 0.22))
		_add_box_collision(house, "House_FrontWindowLowerCollision_" + str(side), Vector3(side * 2.25, 0.94, front_z), Vector3(1.50, 1.12, 0.22))
		_add_box_collision(house, "House_FrontWindowUpperCollision_" + str(side), Vector3(side * 2.25, 3.30, front_z), Vector3(1.50, 0.78, 0.22))
	_box_on(house, "House_FrontLintel", Vector3(0.0, 3.12, front_z), Vector3(2.5, 0.52, 0.22), wall_material)

	# Physical wall sections match the visible openings; the doorway remains traversable.
	_add_box_collision(house, "House_BackCollision", Vector3(0.0, wall_y, -3.22), Vector3(7.4, wall_height, 0.22))
	_add_box_collision(house, "House_LeftCollision", Vector3(-3.62, wall_y, 0.0), Vector3(0.22, wall_height, 6.5))
	_add_box_collision(house, "House_RightCollision", Vector3(3.62, wall_y, 0.0), Vector3(0.22, wall_height, 6.5))
	_add_box_collision(house, "House_FrontLintelCollision", Vector3(0.0, 3.12, front_z), Vector3(2.5, 0.52, 0.22))

	# Recessed entrance, frame, threshold and a visibly warped plank door.
	_box_on(house, "House_DoorShadow", Vector3(0.0, 1.48, 3.105), Vector3(1.48, 2.48, 0.035), _wood_dark_material)
	_add_hinged_door(house, "HouseFrontDoor", Vector3(-0.59, 0.36, 3.02), 1.18, 2.28, 0.10, _wood_material, 102.0)
	_box_on(house, "House_DoorFrame_Left", Vector3(-0.72, 1.5, 3.28), Vector3(0.14, 2.55, 0.16), _wood_dark_material)
	_box_on(house, "House_DoorFrame_Right", Vector3(0.72, 1.5, 3.28), Vector3(0.14, 2.55, 0.16), _wood_dark_material)
	_box_on(house, "House_DoorFrame_Top", Vector3(0.0, 2.78, 3.28), Vector3(1.58, 0.14, 0.16), _wood_dark_material)
	_box_on(house, "House_Threshold", Vector3(0.0, 0.39, 3.42), Vector3(1.65, 0.14, 0.42), _stone_material)

	# Window recesses are dark, with deep wooden frames and crossbars.
	for window_x in [-2.25, 2.25]:
		_box_on(house, "House_WindowRecess_" + str(window_x), Vector3(window_x, 2.25, 3.105), Vector3(1.25, 1.05, 0.035), _wood_dark_material)
		_box_on(house, "House_WindowGlass_" + str(window_x), Vector3(window_x, 2.25, 3.075), Vector3(0.96, 0.76, 0.025), _glass_material)
		_box_on(house, "House_WindowFrame_Top_" + str(window_x), Vector3(window_x, 2.82, 3.25), Vector3(1.42, 0.12, 0.18), _wood_dark_material)
		_box_on(house, "House_WindowFrame_Bottom_" + str(window_x), Vector3(window_x, 1.68, 3.25), Vector3(1.42, 0.12, 0.18), _wood_dark_material)
		_box_on(house, "House_WindowFrame_Left_" + str(window_x), Vector3(window_x - 0.65, 2.25, 3.25), Vector3(0.12, 1.22, 0.18), _wood_dark_material)
		_box_on(house, "House_WindowFrame_Right_" + str(window_x), Vector3(window_x + 0.65, 2.25, 3.25), Vector3(0.12, 1.22, 0.18), _wood_dark_material)
		_box_on(house, "House_WindowCross_" + str(window_x), Vector3(window_x, 2.25, 3.03), Vector3(0.055, 0.82, 0.035), _wood_material)
		_box_on(house, "House_WindowSill_" + str(window_x), Vector3(window_x, 1.61, 3.34), Vector3(1.55, 0.12, 0.28), _wood_material)

	# Two sloped roof planes form a readable pitched roof instead of a flat slab.
	var left_roof := _box_on(house, "House_Roof_Left", Vector3(-1.82, 4.86, 0.0), Vector3(4.35, 0.24, 7.25), roof_material)
	left_roof.rotation_degrees.z = 29.0
	var right_roof := _box_on(house, "House_Roof_Right", Vector3(1.82, 4.86, 0.0), Vector3(4.35, 0.24, 7.25), roof_material)
	right_roof.rotation_degrees.z = -29.0
	_box_on(house, "House_RidgeBeam", Vector3(0.0, 5.91, 0.0), Vector3(0.22, 0.22, 7.35), _wood_dark_material)
	# Triangular gable walls remove the empty dark gap beneath the raised roof.
	_add_house_gable(house, "House_FrontGable", Vector3(0.0, 3.81, 3.22), 7.4, 2.10, 0.22, wall_material)
	_add_house_gable(house, "House_BackGable", Vector3(0.0, 3.81, -3.22), 7.4, 2.10, 0.22, wall_material)
	_add_house_roof_details(house, "House_RoofLeftDetails", Vector3(-1.82, 4.86, 0.0), 4.35, 7.25, 29.0, _wood_dark_material)
	_add_house_roof_details(house, "House_RoofRightDetails", Vector3(1.82, 4.86, 0.0), 4.35, 7.25, -29.0, _wood_dark_material)

	# Exposed timber framing and weathered siding give the three cottages different depth from a plain box.
	for x_sign in [-1.0, 1.0]:
		for z_sign in [-1.0, 1.0]:
			var corner_z := 3.37 if z_sign > 0.0 else -3.37
			_box_on(house, "House_CornerTimber_" + str(x_sign) + "_" + str(z_sign), Vector3(x_sign * 3.76, 2.08, corner_z), Vector3(0.18, 3.42, 0.18), _wood_dark_material)
	for siding_index in range(6):
		var siding_y := 0.68 + float(siding_index) * 0.61
		_box_on(house, "House_LeftSiding_" + str(siding_index), Vector3(-3.76, siding_y, 0.0), Vector3(0.07, 0.075, 6.20), _wood_material)
		_box_on(house, "House_RightSiding_" + str(siding_index), Vector3(3.76, siding_y, 0.0), Vector3(0.07, 0.075, 6.20), _wood_material)
		_box_on(house, "House_BackSiding_" + str(siding_index), Vector3(0.0, siding_y, -3.37), Vector3(7.10, 0.075, 0.07), _wood_material)
	_box_on(house, "House_FrontEaveTrim", Vector3(0.0, 3.78, 3.37), Vector3(7.55, 0.15, 0.18), _wood_dark_material)
	_box_on(house, "House_BackEaveTrim", Vector3(0.0, 3.78, -3.37), Vector3(7.55, 0.15, 0.18), _wood_dark_material)
	_box_on(house, "House_FrontFoundationLeft", Vector3(-2.70, 0.39, 3.36), Vector3(3.55, 0.28, 0.24), _stone_material)
	_box_on(house, "House_FrontFoundationRight", Vector3(2.70, 0.39, 3.36), Vector3(3.55, 0.28, 0.24), _stone_material)
	for beam_index in range(5):
		var z := -2.8 + float(beam_index) * 1.4
		var left_beam := _box_on(house, "House_RoofBeam_Left_" + str(beam_index), Vector3(-1.82, 4.88, z), Vector3(4.35, 0.08, 0.09), _wood_dark_material)
		left_beam.rotation_degrees.z = 29.0
		var right_beam := _box_on(house, "House_RoofBeam_Right_" + str(beam_index), Vector3(1.82, 4.88, z), Vector3(4.35, 0.08, 0.09), _wood_dark_material)
		right_beam.rotation_degrees.z = -29.0

	# Porch, warped support posts, broken shutter and chimney add a lived-in silhouette.
	_box_on(house, "House_PorchCanopy", Vector3(0.0, 2.86, 4.05), Vector3(3.0, 0.16, 1.55), _roof_material, Vector3(0.0, 0.0, -3.0))
	_cylinder_on(house, "House_PorchPost_Left", Vector3(-1.28, 1.52, 4.58), 0.07, 0.09, 2.9, _wood_dark_material)
	_cylinder_on(house, "House_PorchPost_Right", Vector3(1.28, 1.52, 4.58), 0.07, 0.09, 2.9, _wood_dark_material)
	_box_on(house, "House_PorchStep", Vector3(0.0, 0.42, 4.35), Vector3(2.2, 0.18, 0.62), _stone_material)
	_box_on(house, "House_Shutter_Left", Vector3(-2.95, 2.22, 3.36), Vector3(0.34, 0.88, 0.12), _wood_material, Vector3(0.0, 0.0, 12.0))
	_box_on(house, "House_Chimney", Vector3(-2.45, 5.34, -1.7), Vector3(0.5, 1.82, 0.55), _stone_material)
	_box_on(house, "House_ChimneyCap", Vector3(-2.45, 6.29, -1.7), Vector3(0.72, 0.12, 0.72), _wood_dark_material)
	_box_on(house, "House_ChimneyDarkMouth", Vector3(-2.45, 6.36, -1.7), Vector3(0.40, 0.025, 0.40), _ditch_material)
	if not sign_text.is_empty():
		_label_on(house, "House_NumberPlate", sign_text, Vector3(0.0, 2.95, 3.40), 24, Color(0.55, 0.50, 0.40))

	# Furnished interior: floor coverings, table, bed, storage and scattered belongings.
	_box_on(house, "Interior_Rug", Vector3(-0.15, 0.405, -0.55), Vector3(2.65, 0.025, 2.0), _wood_dark_material)
	_box_on(house, "Interior_Rug_WornPatch", Vector3(0.25, 0.422, -0.35), Vector3(0.72, 0.012, 0.55), _wood_material)
	_box_on(house, "Interior_TableTop", Vector3(-2.25, 1.02, -1.65), Vector3(1.65, 0.13, 0.88), _wood_material)
	for leg_x in [-2.92, -1.58]:
		for leg_z in [-1.98, -1.32]:
			_box_on(house, "Interior_TableLeg_" + str(leg_x) + "_" + str(leg_z), Vector3(leg_x, 0.70, leg_z), Vector3(0.12, 0.62, 0.12), _wood_dark_material)
			_add_box_collision(house, "Interior_TableLegCollision_" + str(leg_x) + "_" + str(leg_z), Vector3(leg_x, 0.70, leg_z), Vector3(0.12, 0.62, 0.12))
	_box_on(house, "Interior_TableDrawer", Vector3(-2.25, 0.87, -1.65), Vector3(0.85, 0.18, 0.72), _wood_dark_material)
	_box_on(house, "Interior_Cup", Vector3(-2.55, 1.105, -1.55), Vector3(0.13, 0.16, 0.13), _stone_material)
	_box_on(house, "Interior_AbandonedBook", Vector3(-1.95, 1.105, -1.72), Vector3(0.34, 0.055, 0.25), _wood_dark_material)
	_box_on(house, "Interior_BedFrame", Vector3(2.05, 0.62, -1.45), Vector3(1.55, 0.38, 2.55), _wood_dark_material)
	_add_box_collision(house, "Interior_BedCollision", Vector3(2.05, 0.62, -1.45), Vector3(1.55, 0.38, 2.55))
	_box_on(house, "Interior_Mattress", Vector3(2.05, 0.86, -1.45), Vector3(1.42, 0.16, 2.38), _stone_material)
	_box_on(house, "Interior_Pillow", Vector3(2.05, 0.98, -2.32), Vector3(0.78, 0.12, 0.48), _wood_material)
	_box_on(house, "Interior_Cabinet", Vector3(2.92, 1.32, 1.35), Vector3(0.48, 1.85, 1.25), _wood_dark_material)
	_add_box_collision(house, "Interior_CabinetCollision", Vector3(2.92, 1.32, 1.35), Vector3(0.48, 1.85, 1.25))
	# Two independent cupboard leaves swing outward from the front face.
	_add_hinged_door(house, "CabinetDoorLeft", Vector3(2.66, 0.40, 0.725), 0.625, 1.78, 0.065, _wood_material, 92.0, PI * 0.5)
	_add_hinged_door(house, "CabinetDoorRight", Vector3(2.66, 0.40, 1.35), 0.625, 1.78, 0.065, _wood_material, -92.0, PI * 0.5)
	for shelf_y in [0.72, 1.32, 1.92]:
		_box_on(house, "Interior_CabinetShelf_" + str(shelf_y), Vector3(2.66, shelf_y, 1.35), Vector3(0.05, 0.055, 1.12), _wood_material)
	_box_on(house, "Interior_OverturnedChairSeat", Vector3(-2.65, 0.58, 0.55), Vector3(0.72, 0.14, 0.72), _wood_material, Vector3(0.0, 0.0, 18.0))
	_box_on(house, "Interior_ChairBack", Vector3(-2.9, 0.92, 0.55), Vector3(0.12, 0.78, 0.72), _wood_dark_material, Vector3(0.0, 0.0, -18.0))
	_box_on(house, "Interior_Crate", Vector3(-1.65, 0.68, 1.45), Vector3(0.72, 0.58, 0.72), _wood_material)
	_add_box_collision(house, "Interior_CrateCollision", Vector3(-1.65, 0.68, 1.45), Vector3(0.72, 0.58, 0.72))
	_box_on(house, "Interior_CrateLid", Vector3(-1.65, 0.99, 1.45), Vector3(0.78, 0.08, 0.78), _wood_dark_material)
	# Scratches and loose boards make the rooms feel abandoned without blocking the entrance.
	for board_index in range(4):
		var board_x := -0.95 + float(board_index) * 0.48
		_box_on(house, "Interior_LooseBoard_" + str(board_index), Vector3(board_x, 0.43, 2.05 - float(board_index) * 0.16), Vector3(0.72, 0.055, 0.13), _wood_material, Vector3(0.0, 0.0, float(board_index % 2) * 7.0))
	# Exterior debris: split logs, a tipped bucket and weeds near the porch.
	for log_index in range(3):
		var log_x := -2.15 + float(log_index) * 0.48
		_cylinder_on(house, "Porch_Firewood_" + str(log_index), Vector3(log_x, 0.32, 4.95), 0.11, 0.11, 0.72, _wood_dark_material)
	_box_on(house, "Porch_TippedBucket", Vector3(2.0, 0.30, 4.85), Vector3(0.42, 0.48, 0.42), _stone_material, Vector3(0.0, 0.0, 68.0))

	# Optional lore pickups: these enrich exploration without advancing or blocking the main quest.
	match house_name:
		"West_AbandonedHouse":
			_add_house_note(house, "read_house_diary_west", "Дневник жильца", "В дневнике несколько страниц вырваны. На последней осталось: «По ночам кто-то ходит вокруг колодца. Следы всегда заканчиваются у нашей двери».", Vector3(-2.2, 1.12, -1.65))
		"East_AbandonedHouse":
			_add_house_note(house, "read_house_warning_east", "Записка на двери", "«Если услышишь стук изнутри стены — не открывай шкаф. Мы заложили проход досками, но оно всё равно стучит».", Vector3(2.1, 1.02, -1.45))
		"South_AbandonedHouse":
			_add_house_note(house, "read_house_letter_south", "Письмо без адреса", "«Автобус больше не приходит. Дорога есть на карте, но никто не помнит, куда она ведёт. Я оставил ключ там, где сушат дрова».", Vector3(-1.7, 1.08, 1.4))


func _add_hinged_door(house: StaticBody3D, door_name: String, hinge_position: Vector3, width: float, height: float, depth: float, material: Material, open_angle: float, base_yaw: float = 0.0) -> void:
	var pivot := AnimatableBody3D.new()
	pivot.name = door_name + "Pivot"
	pivot.position = hinge_position
	pivot.rotation.y = base_yaw
	pivot.sync_to_physics = true
	pivot.collision_layer = 1
	pivot.collision_mask = 1
	house.add_child(pivot)
	var panel := MeshInstance3D.new()
	panel.name = door_name + "Panel"
	var panel_mesh := BoxMesh.new()
	panel_mesh.size = Vector3(width, height, depth)
	panel.mesh = panel_mesh
	panel.material_override = material
	panel.position = Vector3(width * 0.5, height * 0.5, 0.0)
	pivot.add_child(panel)
	var panel_collision := CollisionShape3D.new()
	panel_collision.name = "DoorCollisionShape"
	var panel_shape := BoxShape3D.new()
	panel_shape.size = panel_mesh.size
	panel_collision.shape = panel_shape
	panel_collision.position = panel.position
	pivot.add_child(panel_collision)
	var interaction := InteractableScript.new() as Area3D
	interaction.name = door_name + "Interaction"
	interaction.action_id = "toggle_hinged_door"
	interaction.prompt_text = "Открыть / закрыть"
	interaction.target_path = NodePath("../" + pivot.name)
	interaction.open_angle_degrees = open_angle
	interaction.position = hinge_position + Vector3(width * 0.5, height * 0.5, 0.0) if is_zero_approx(base_yaw) else hinge_position + Vector3(0.0, height * 0.5, width * 0.5)
	interaction.collision_layer = 1
	interaction.collision_mask = 0
	house.add_child(interaction)
	var trigger_shape := CollisionShape3D.new()
	var trigger := SphereShape3D.new()
	trigger.radius = maxf(0.9, width * 0.8)
	trigger_shape.shape = trigger
	interaction.add_child(trigger_shape)


func _add_house_note(house: StaticBody3D, action_id: String, title: String, body_text: String, local_position: Vector3) -> void:
	var item := InteractableScript.new() as Area3D
	item.name = action_id
	item.action_id = "read_house_note"
	item.prompt_text = title
	item.note_text = body_text
	item.position = local_position
	item.collision_layer = 1
	item.collision_mask = 0
	house.add_child(item)
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.62
	collision.shape = shape
	item.add_child(collision)
	_box_on(item, "FoldedNote", Vector3.ZERO, Vector3(0.34, 0.035, 0.25), _material(Color(0.64, 0.59, 0.46), 1.0))
	_box_on(item, "InkLine_One", Vector3(0.0, 0.021, -0.065), Vector3(0.23, 0.008, 0.012), _material(Color(0.13, 0.11, 0.09), 1.0))
	_box_on(item, "InkLine_Two", Vector3(0.0, 0.022, -0.015), Vector3(0.19, 0.008, 0.012), _material(Color(0.13, 0.11, 0.09), 1.0))
	_box_on(item, "InkLine_Three", Vector3(0.0, 0.023, 0.035), Vector3(0.21, 0.008, 0.012), _material(Color(0.13, 0.11, 0.09), 1.0))



func _build_farm_yard() -> void:
	var yard := Node3D.new()
	yard.name = "OldFarmYard"
	yard.position = Vector3(25.5, 0.0, 14.5)
	yard.add_to_group("chapter_one_map_landmark")
	add_child(yard)
	var prop_collision := StaticBody3D.new()
	prop_collision.name = "FarmPropsCollision"
	yard.add_child(prop_collision)
	_add_box_collision(prop_collision, "WoodpileCollision", Vector3(-1.2, 0.58, -0.55), Vector3(1.55, 1.15, 1.95))
	_add_box_collision(prop_collision, "HandcartCollision", Vector3(0.0, 0.52, 1.2), Vector3(1.9, 0.85, 2.15))

	# Leaning woodpile and a broken handcart give the barn a readable silhouette.
	for log_index in range(5):
		var log := _cylinder_on(yard, "Firewood_Log_" + str(log_index), Vector3(-1.25 + float(log_index % 2) * 0.12, 0.28 + (float(log_index) / 2.0) * 0.22, -0.65 + float(log_index % 3) * 0.20), 0.11, 0.14, 1.85, _wood_material)
		log.rotation_degrees = Vector3(90.0, 0.0, float(log_index) * 4.0)
	_box_on(yard, "Handcart_Bed", Vector3(0.0, 0.48, 0.95), Vector3(1.45, 0.14, 1.9), _wood_dark_material)
	_box_on(yard, "Handcart_Handle_Left", Vector3(-0.48, 0.45, 2.15), Vector3(0.08, 0.08, 1.2), _wood_material)
	_box_on(yard, "Handcart_Handle_Right", Vector3(0.48, 0.45, 2.15), Vector3(0.08, 0.08, 1.2), _wood_material)
	var cart_wheel_left := _cylinder_on(yard, "Handcart_Wheel_Left", Vector3(-0.82, 0.40, 0.85), 0.42, 0.42, 0.12, _metal_material)
	cart_wheel_left.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	var cart_wheel_right := _cylinder_on(yard, "Handcart_Wheel_Right", Vector3(0.82, 0.40, 0.85), 0.42, 0.42, 0.12, _metal_material)
	cart_wheel_right.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	_box_on(yard, "BrokenCrate", Vector3(1.65, 0.28, -0.4), Vector3(0.75, 0.55, 0.65), _wood_material)
	_box_on(yard, "BrokenCrate_Lid", Vector3(1.72, 0.59, -0.45), Vector3(0.9, 0.08, 0.72), _wood_dark_material, Vector3(0.0, 0.0, 11.0))

	for fence_index in range(4):
		var fence_x := -3.2 + float(fence_index) * 2.0
		_cylinder_on(yard, "YardFencePost_" + str(fence_index), Vector3(fence_x, 0.72, 2.9), 0.065, 0.09, 1.45, _wood_dark_material)
	_box_on(yard, "YardFenceRail_Top", Vector3(0.0, 1.12, 2.9), Vector3(7.0, 0.12, 0.12), _wood_material)
	_box_on(yard, "YardFenceRail_Bottom", Vector3(0.0, 0.48, 2.9), Vector3(6.6, 0.10, 0.12), _wood_material)
	# Farmyard clutter: rain barrel, water trough, wheel ruts and scattered straw.
	_cylinder_on(yard, "Yard_RainBarrel", Vector3(2.35, 0.58, -1.95), 0.42, 0.46, 1.15, _wood_dark_material)
	_cylinder_on(yard, "Yard_BarrelHoopTop", Vector3(2.35, 1.02, -1.95), 0.44, 0.44, 0.07, _metal_material)
	_cylinder_on(yard, "Yard_BarrelHoopBottom", Vector3(2.35, 0.20, -1.95), 0.44, 0.44, 0.07, _metal_material)
	_box_on(yard, "Yard_WaterTrough", Vector3(-2.75, 0.38, 0.95), Vector3(1.15, 0.52, 0.68), _wood_material)
	_box_on(yard, "Yard_TroughWater", Vector3(-2.75, 0.65, 0.95), Vector3(0.96, 0.025, 0.48), _ditch_material)
	_box_on(yard, "Yard_BrokenFenceRail", Vector3(2.6, 0.75, 2.9), Vector3(1.25, 0.10, 0.13), _wood_dark_material, Vector3(0.0, 0.0, 14.0))
	for straw_index in range(18):
		var straw_x := -3.2 + float(straw_index % 6) * 1.05
		var straw_z := -2.6 + float(straw_index / 6) * 0.72
		_box_on(yard, "Yard_Straw_" + str(straw_index), Vector3(straw_x, 0.055, straw_z), Vector3(0.34, 0.025, 0.045), _material(Color(0.30, 0.24, 0.12), 1.0), Vector3(0.0, float(straw_index) * 0.7, 0.0))
	for weed_index in range(12):
		var weed_x := -4.0 + float(weed_index % 6) * 1.5
		var weed_z := -3.4 + float(weed_index / 6) * 6.4
		_ellipsoid("Yard_Weed_" + str(weed_index), Vector3(weed_x, 0.20, weed_z), Vector3(0.12, 0.32, 0.11), _material(Color(0.07, 0.12, 0.055), 1.0))


func _build_forest_boundary() -> void:
	# Repeated low-poly silhouettes frame the playable area without adding physics bodies.
	var tree_positions: Array[Vector3] = [
		Vector3(-39.0, 0.0, -39.0), Vector3(-36.0, 0.0, -28.0),
		Vector3(-41.0, 0.0, -15.0), Vector3(-37.0, 0.0, -2.0),
		Vector3(-40.0, 0.0, 12.0), Vector3(-36.5, 0.0, 27.0),
		Vector3(-40.0, 0.0, 40.0), Vector3(38.0, 0.0, -40.0),
		Vector3(41.0, 0.0, -27.0), Vector3(37.0, 0.0, -13.0),
		Vector3(41.0, 0.0, 1.0), Vector3(37.0, 0.0, 15.0),
		Vector3(40.0, 0.0, 29.0), Vector3(37.0, 0.0, 41.0)
	]
	var bark_material := _material(Color(0.055, 0.046, 0.039), 0.99)
	var canopy_material := _material(Color(0.018, 0.035, 0.029), 1.0)
	var canopy_alt_material := _material(Color(0.045, 0.052, 0.041), 1.0)
	for tree_index in range(tree_positions.size()):
		var tree_position := tree_positions[tree_index]
		var trunk_height := 4.2 + float(tree_index % 3) * 0.55
		var trunk := _cylinder("ForestBoundary_Trunk_" + str(tree_index), tree_position + Vector3(0.0, trunk_height * 0.5, 0.0), 0.12, 0.27, trunk_height, bark_material)
		trunk.rotation.z = sin(float(tree_index) * 1.7) * 0.09
		_ellipsoid("ForestBoundary_Canopy_" + str(tree_index), tree_position + Vector3(0.0, trunk_height + 0.35, 0.0), Vector3(1.25, 1.9, 1.3), canopy_material if tree_index % 3 != 0 else canopy_alt_material)
		_ellipsoid("ForestBoundary_CanopySide_" + str(tree_index), tree_position + Vector3(0.72, trunk_height + 0.05, 0.10), Vector3(0.9, 1.2, 1.05), canopy_material)
		# Secondary trunks and low dead branches create depth between the tree silhouettes.
		if tree_index % 2 == 0:
			var side_trunk := _cylinder("ForestBoundary_SecondaryTrunk_" + str(tree_index), tree_position + Vector3(1.9, 1.55, -0.8), 0.08, 0.17, 3.1, bark_material)
			side_trunk.rotation.z = -0.12
			_ellipsoid("ForestBoundary_SecondaryCanopy_" + str(tree_index), tree_position + Vector3(1.9, 3.45, -0.8), Vector3(1.05, 1.55, 1.1), canopy_alt_material)
		for root_index in range(3):
			var root_angle := float(root_index) * TAU / 3.0
			var root := _cylinder("ForestBoundary_Root_" + str(tree_index) + "_" + str(root_index), tree_position + Vector3(cos(root_angle) * 0.42, 0.10, sin(root_angle) * 0.42), 0.045, 0.12, 0.85, bark_material)
			root.rotation.z = cos(root_angle) * 0.55
	# Foreground brush and dead saplings soften the hard map boundary.
	var brush_material := _material(Color(0.055, 0.085, 0.045), 1.0)
	var dead_branch_material := _material(Color(0.075, 0.062, 0.048), 1.0)
	for brush_index in range(28):
		var x := -34.0 + float(brush_index % 14) * 5.2
		var z := -31.0 if brush_index < 14 else 34.0
		_ellipsoid("ForestBrush_" + str(brush_index), Vector3(x, 0.34, z), Vector3(0.72, 0.52, 0.78), brush_material)
		if brush_index % 3 == 0:
			var sapling := _cylinder("DeadSapling_" + str(brush_index), Vector3(x + 0.45, 0.72, z - 0.35), 0.025, 0.06, 1.4, dead_branch_material)
			sapling.rotation.z = 0.18


func _build_surface_microdetails() -> void:
	# Reusable, restrained material variation gives timber, stone and metal more depth.
	var timber_light := _material(Color(0.25, 0.17, 0.105), 0.96)
	var timber_dark := _material(Color(0.075, 0.058, 0.043), 0.99)
	var stone_chip := _material(Color(0.105, 0.115, 0.105), 0.98)
	var rust := _material(Color(0.16, 0.075, 0.035), 0.72, 0.38)
	# Thin facade battens and exposed framing break up the primitive wall silhouettes.
	for house_name in ["West_AbandonedHouse", "East_AbandonedHouse", "South_AbandonedHouse"]:
		var house := get_node_or_null(house_name) as Node3D
		if house == null:
			continue
		for plank_index in range(9):
			var plank_x := -3.0 + float(plank_index) * 0.75
			var plank := _box_on(house, "Facade_WornBatten_" + str(plank_index), Vector3(plank_x, 1.95, 3.345), Vector3(0.045, 2.75, 0.035), timber_dark if plank_index % 3 == 0 else timber_light)
			plank.rotation.z = float((plank_index % 3) - 1) * 0.012
		_box_on(house, "Facade_CornerBrace_Left", Vector3(-3.48, 1.95, 3.37), Vector3(0.13, 3.0, 0.08), timber_dark, Vector3(0.0, 0.0, -2.0))
		_box_on(house, "Facade_CornerBrace_Right", Vector3(3.48, 1.95, 3.37), Vector3(0.13, 3.0, 0.08), timber_dark, Vector3(0.0, 0.0, 2.0))
		# Roof seams are narrow strips, not extra collision geometry.
		for seam_index in range(7):
			var seam_z := -3.0 + float(seam_index) * 1.0
			var left_seam := _box_on(house, "Roof_WornSeam_L_" + str(seam_index), Vector3(-1.82, 4.22, seam_z), Vector3(4.05, 0.025, 0.035), timber_dark)
			left_seam.rotation.z = deg_to_rad(29.0)
			var right_seam := _box_on(house, "Roof_WornSeam_R_" + str(seam_index), Vector3(1.82, 4.22, seam_z), Vector3(4.05, 0.025, 0.035), timber_dark)
			right_seam.rotation.z = deg_to_rad(-29.0)
	# Small stone chips and rusty fasteners add readable scale to the well and roadside props.
	var well := get_node_or_null("OldVillageWell") as Node3D
	if well != null:
		for chip_index in range(10):
			var angle := TAU * float(chip_index) / 10.0
			var chip := _ellipsoid("Well_StoneChip_" + str(chip_index), Vector3(-20.0 + cos(angle) * 0.86, 0.47 + float(chip_index % 2) * 0.04, -2.0 + sin(angle) * 0.86), Vector3(0.075, 0.035, 0.045), stone_chip)
			chip.rotation.y = angle
	for post_index in range(7):
		var z_pos := 34.0 - float(post_index) * 11.0
		_cylinder("Road_ReflectorRustBolt_" + str(post_index), Vector3(3.15, 0.43, z_pos), 0.045, 0.045, 0.025, rust)


func _add_box_collision(parent: StaticBody3D, node_name: String, position: Vector3, size: Vector3) -> void:
	var collision := CollisionShape3D.new()
	collision.name = node_name
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	collision.position = position
	parent.add_child(collision)


func _add_cylinder_collision(parent: StaticBody3D, node_name: String, position: Vector3, radius: float, height: float) -> void:
	var collision := CollisionShape3D.new()
	collision.name = node_name
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	collision.shape = shape
	collision.position = position
	parent.add_child(collision)


func _box(node_name: String, position: Vector3, size: Vector3, material: Material, rotation_degrees: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	mesh_instance.mesh = box_mesh
	mesh_instance.material_override = material
	mesh_instance.position = position
	mesh_instance.rotation_degrees = rotation_degrees
	add_child(mesh_instance)
	return mesh_instance


func _box_on(parent: Node3D, node_name: String, position: Vector3, size: Vector3, material: Material, rotation_degrees: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	mesh_instance.mesh = box_mesh
	mesh_instance.material_override = material
	mesh_instance.position = position
	mesh_instance.rotation_degrees = rotation_degrees
	parent.add_child(mesh_instance)
	return mesh_instance


func _cylinder(node_name: String, position: Vector3, top_radius: float, bottom_radius: float, height: float, material: Material) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	var cylinder_mesh := CylinderMesh.new()
	cylinder_mesh.top_radius = top_radius
	cylinder_mesh.bottom_radius = bottom_radius
	cylinder_mesh.height = height
	cylinder_mesh.radial_segments = 12
	mesh_instance.mesh = cylinder_mesh
	mesh_instance.material_override = material
	mesh_instance.position = position
	add_child(mesh_instance)
	return mesh_instance


func _cylinder_on(parent: Node3D, node_name: String, position: Vector3, top_radius: float, bottom_radius: float, height: float, material: Material) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	var cylinder_mesh := CylinderMesh.new()
	cylinder_mesh.top_radius = top_radius
	cylinder_mesh.bottom_radius = bottom_radius
	cylinder_mesh.height = height
	cylinder_mesh.radial_segments = 12
	mesh_instance.mesh = cylinder_mesh
	mesh_instance.material_override = material
	mesh_instance.position = position
	parent.add_child(mesh_instance)
	return mesh_instance


func _ellipsoid(node_name: String, position: Vector3, scale_value: Vector3, material: Material) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	var sphere_mesh := SphereMesh.new()
	sphere_mesh.radius = 1.0
	sphere_mesh.height = 2.0
	sphere_mesh.radial_segments = 12
	sphere_mesh.rings = 6
	mesh_instance.mesh = sphere_mesh
	mesh_instance.material_override = material
	mesh_instance.position = position
	mesh_instance.scale = scale_value
	add_child(mesh_instance)
	return mesh_instance


func _label_on(parent: Node3D, node_name: String, text_value: String, position: Vector3, size: int, tint: Color) -> void:
	var label := Label3D.new()
	label.name = node_name
	label.text = text_value
	label.position = position
	label.font_size = size
	label.pixel_size = 0.008
	label.modulate = tint
	label.outline_size = 6
	label.outline_modulate = Color(0.025, 0.022, 0.018)
	parent.add_child(label)


func _material(color: Color, roughness: float = 0.92, metallic: float = 0.0) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.roughness = roughness
	result.metallic = metallic
	return result
