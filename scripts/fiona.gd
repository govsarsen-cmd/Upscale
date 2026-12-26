extends CharacterBody3D
class_name Fiona

const AnimationPackScript = preload("res://scripts/components/animation_pack.gd")

const VEHICLE_MAX_SPEED := 5.4
const VEHICLE_TURN_RATE := 3.6
const VEHICLE_ACCELERATION := 6.5
const VEHICLE_BRAKING := 9.0
const WHEEL_RADIUS := 0.36

var target: Node3D
var speed := VEHICLE_MAX_SPEED
var _patrol_angle := 0.0
var _helped_player := false
var _scare_cooldown := 0.0
var _animation_pack: TeshevleAnimationPack

var _vehicle_root: Node3D
var _vehicle_body_pivot: Node3D
var _steering_wheel: Node3D
var _body_pivot: Node3D
var _head_pivot: Node3D
var _left_arm_pivot: Node3D
var _right_arm_pivot: Node3D
var _left_leg_pivot: Node3D
var _right_leg_pivot: Node3D
var _wheel_pivots: Array[Node3D] = []
var _front_wheel_pivots: Array[Node3D] = []
var _wheel_spin := 0.0
var _steering_angle := 0.0
var _target_steering := 0.0
var _vehicle_time := 0.0
var _vehicle_body_base_position := Vector3.ZERO
var prompt_text := "Поговорить с Фионой"


func interact(_actor: Node = null) -> void:
	if GameState.chapter != 2 or GameState.current_objective_id() != "meet_fiona":
		GameState.show_message("Фиона не сводит с тебя глаз из-за запотевшего стекла BMW.")
		return
	_helped_player = true
	velocity = Vector3.ZERO
	if _animation_pack != null:
		_animation_pack.set_motion(&"drive", 0.0)
		_animation_pack.play_action(&"interact", 0.85)
	GameState.collect_note("Фиона", "Фиона сидела за рулём старой BMW. Она говорит, что машина привезла её сюда сама. На руле выгравирован номер палаты из больницы.")
	var game := get_tree().get_first_node_in_group("game")
	if game != null:
		var world := game.get_node_or_null("World")
		if world != null and world.has_method("open_school_exit"):
			world.call("open_school_exit")
	GameState.complete_action("meet_fiona")
	GameState.show_message("Фиона крепче сжимает руль: «Я открыла заднюю дверь. Не оглядывайся».")


func _ready() -> void:
	add_to_group("fiona")
	_build_bmw_and_driver()
	_create_vehicle_collision()

	_animation_pack = AnimationPackScript.new() as TeshevleAnimationPack
	_animation_pack.name = "AnimationPack"
	add_child(_animation_pack)
	_animation_pack.configure_character(_body_pivot, _head_pivot, _left_arm_pivot, _right_arm_pivot, _left_leg_pivot, _right_leg_pivot)
	_animation_pack.set_motion(&"drive", 0.0)


func _process(delta: float) -> void:
	_vehicle_time += delta
	var local_velocity := global_transform.basis.inverse() * velocity
	var forward_speed := -local_velocity.z
	_wheel_spin = fposmod(_wheel_spin + (forward_speed / WHEEL_RADIUS) * delta, TAU)
	_steering_angle = move_toward(_steering_angle, _target_steering, delta * 3.8)

	for wheel_index in range(_wheel_pivots.size()):
		var wheel_pivot := _wheel_pivots[wheel_index]
		wheel_pivot.rotation.x = _wheel_spin
		wheel_pivot.rotation.y = _steering_angle if _front_wheel_pivots.has(wheel_pivot) else 0.0

	if _steering_wheel != null:
		_steering_wheel.rotation.z = -_steering_angle * 1.8 + sin(_vehicle_time * 5.0) * 0.008

	var driving_intensity: float = clampf(absf(forward_speed) / VEHICLE_MAX_SPEED, 0.0, 1.0)
	if _vehicle_body_pivot != null:
		var suspension_bob: float = sin(_vehicle_time * 11.0) * 0.009 * driving_intensity
		_vehicle_body_pivot.position.y = _vehicle_body_base_position.y + suspension_bob
		_vehicle_body_pivot.rotation.z = -_steering_angle * 0.12 * driving_intensity
		_vehicle_body_pivot.rotation.x = sin(_vehicle_time * 6.0) * 0.006 * driving_intensity

	if _animation_pack != null:
		_animation_pack.set_motion(&"drive", driving_intensity)


func _physics_process(delta: float) -> void:
	if _scare_cooldown > 0.0:
		_scare_cooldown = maxf(0.0, _scare_cooldown - delta)

	if target == null:
		target = get_tree().get_first_node_in_group("player") as Node3D

	var desired_direction := Vector3.ZERO
	var desired_speed := 0.0
	var distance := INF

	if not _helped_player and GameState.chapter == 2 and GameState.objective_index >= 2 and target != null:
		if not bool(target.get("is_hidden")):
			distance = global_position.distance_to(target.global_position)
			if distance < 18.0:
				desired_direction = target.global_position - global_position
				desired_direction.y = 0.0
				if desired_direction.length() > 0.05:
					desired_direction = desired_direction.normalized()
					var approach_factor := clampf((distance - 2.85) / 3.8, 0.0, 1.0)
					desired_speed = VEHICLE_MAX_SPEED * approach_factor
			else:
				_patrol_angle += delta * 0.22
				desired_direction = Vector3(cos(_patrol_angle), 0.0, sin(_patrol_angle))
				desired_speed = 1.35

	if desired_direction.length_squared() > 0.001:
		var desired_yaw := atan2(desired_direction.x, desired_direction.z) + PI
		var heading_error := wrapf(desired_yaw - rotation.y, -PI, PI)
		_target_steering = clampf(heading_error * 1.35, -0.48, 0.48)
		rotation.y = lerp_angle(rotation.y, desired_yaw, clampf(delta * VEHICLE_TURN_RATE, 0.0, 1.0))
	else:
		_target_steering = 0.0

	var desired_velocity := desired_direction * desired_speed
	var acceleration := VEHICLE_ACCELERATION if desired_speed > Vector2(velocity.x, velocity.z).length() else VEHICLE_BRAKING
	velocity.x = move_toward(velocity.x, desired_velocity.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, desired_velocity.z, acceleration * delta)

	if not is_on_floor():
		velocity.y -= 9.8 * delta
	else:
		velocity.y = 0.0
	move_and_slide()

	if target != null and GameState.chapter == 2 and GameState.objective_index >= 2 and not bool(target.get("is_hidden")):
		distance = global_position.distance_to(target.global_position)
		if distance < 3.6 and _scare_cooldown <= 0.0:
			_start_fiona_scare()
			if target.has_method("on_caught"):
				target.call("on_caught")


func _start_fiona_scare() -> void:
	if _scare_cooldown > 0.0:
		return
	_scare_cooldown = 4.5
	velocity = Vector3.ZERO
	_target_steering = 0.0
	if _animation_pack != null:
		_animation_pack.set_motion(&"drive", 0.0)
		_animation_pack.play_action(&"scream", 0.78)
	GameState.show_message("ФИОНА ВНЕЗАПНО ОКАЗАЛАСЬ ЗА РУЛЁМ ПРЯМО ПЕРЕД ТОБОЙ!")
	var sound_director := get_tree().get_first_node_in_group("sound_director")
	if sound_director != null:
		sound_director.call("play_fiona_screamer", global_position)
	var game := get_tree().get_first_node_in_group("game")
	if game != null and game.has_method("trigger_scare_flash"):
		game.call("trigger_scare_flash", Color(0.18, 0.015, 0.12))


func _create_vehicle_collision() -> void:
	var car_collision := CollisionShape3D.new()
	car_collision.name = "BMWBodyCollision"
	var car_shape := BoxShape3D.new()
	car_shape.size = Vector3(1.98, 1.34, 4.42)
	car_collision.shape = car_shape
	car_collision.position = Vector3(0.0, 0.72, 0.0)
	add_child(car_collision)

	# A second, smaller collider keeps Fiona interactable through the windshield.
	var driver_collision := CollisionShape3D.new()
	driver_collision.name = "CollisionShape3D"
	var driver_shape := CapsuleShape3D.new()
	driver_shape.radius = 0.30
	driver_shape.height = 2.0
	driver_collision.shape = driver_shape
	driver_collision.position = Vector3(0.0, 1.0, 0.12)
	add_child(driver_collision)


func _build_bmw_and_driver() -> void:
	_vehicle_root = Node3D.new()
	_vehicle_root.name = "FionaBMWVehicle"
	add_child(_vehicle_root)

	_vehicle_body_pivot = Node3D.new()
	_vehicle_body_pivot.name = "BMWBodySuspensionPivot"
	_vehicle_root.add_child(_vehicle_body_pivot)
	_vehicle_body_base_position = _vehicle_body_pivot.position

	var paint := _mat(Color(0.075, 0.085, 0.10), 0.34)
	var paint_highlight := _mat(Color(0.15, 0.17, 0.19), 0.30)
	var rubber := _mat(Color(0.018, 0.019, 0.022), 0.96)
	var rim := _mat(Color(0.40, 0.43, 0.46), 0.28)
	var chrome := _mat(Color(0.52, 0.56, 0.59), 0.24)
	var black := _mat(Color(0.012, 0.016, 0.020), 0.72)
	var interior := _mat(Color(0.035, 0.030, 0.028), 0.96)
	var leather := _mat(Color(0.12, 0.085, 0.065), 0.91)
	var skin := _mat(Color(0.66, 0.48, 0.39), 0.88)
	var hair := _mat(Color(0.055, 0.025, 0.018), 0.92)
	var dress := _mat(Color(0.20, 0.12, 0.17), 0.92)
	var white := _mat(Color(0.88, 0.82, 0.69), 0.78)
	var window_glass := _mat(Color(0.10, 0.17, 0.20, 0.38), 0.24)
	window_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	window_glass.metallic = 0.12

	# Four-door BMW-like sedan body, with the front of the car facing local -Z.
	_add_box_to(_vehicle_body_pivot, "BMW lower chassis", Vector3(0.0, 0.48, 0.0), Vector3(1.88, 0.34, 4.32), paint)
	_add_box_to(_vehicle_body_pivot, "BMW cabin floor", Vector3(0.0, 0.70, 0.10), Vector3(1.66, 0.16, 2.30), interior)
	_add_box_to(_vehicle_body_pivot, "BMW hood", Vector3(0.0, 0.84, -1.42), Vector3(1.82, 0.22, 1.28), paint)
	_add_box_to(_vehicle_body_pivot, "BMW hood raised centre", Vector3(0.0, 0.96, -1.42), Vector3(0.56, 0.025, 1.05), paint_highlight)
	_add_box_to(_vehicle_body_pivot, "BMW rear trunk", Vector3(0.0, 0.84, 1.56), Vector3(1.82, 0.22, 0.70), paint)

	# Cabin, doors and glass are separated so the driver remains visible.
	_add_box_to(_vehicle_body_pivot, "BMW roof", Vector3(0.0, 1.88, 0.12), Vector3(1.48, 0.14, 2.05), paint)
	_add_box_to(_vehicle_body_pivot, "BMW left door skin", Vector3(-0.88, 0.96, 0.10), Vector3(0.12, 0.56, 1.92), paint)
	_add_box_to(_vehicle_body_pivot, "BMW right door skin", Vector3(0.88, 0.96, 0.10), Vector3(0.12, 0.56, 1.92), paint)
	var front_windshield := _add_box_to(_vehicle_body_pivot, "BMW windshield", Vector3(0.0, 1.40, -0.83), Vector3(1.39, 0.76, 0.055), window_glass)
	front_windshield.rotation_degrees.x = -12.0
	var rear_windshield := _add_box_to(_vehicle_body_pivot, "BMW rear windshield", Vector3(0.0, 1.40, 1.08), Vector3(1.34, 0.70, 0.05), window_glass)
	rear_windshield.rotation_degrees.x = 12.0
	for side in [-1.0, 1.0]:
		_add_box_to(_vehicle_body_pivot, "BMW side window " + str(side), Vector3(side * 0.765, 1.43, 0.12), Vector3(0.045, 0.70, 1.64), window_glass)
		_add_box_to(_vehicle_body_pivot, "BMW A pillar " + str(side), Vector3(side * 0.72, 1.42, -0.82), Vector3(0.10, 0.84, 0.13), paint)
		_add_box_to(_vehicle_body_pivot, "BMW B pillar " + str(side), Vector3(side * 0.76, 1.42, 0.24), Vector3(0.11, 0.84, 0.14), paint)
		_add_box_to(_vehicle_body_pivot, "BMW C pillar " + str(side), Vector3(side * 0.72, 1.42, 1.07), Vector3(0.10, 0.82, 0.13), paint)
		_add_box_to(_vehicle_body_pivot, "BMW side mirror " + str(side), Vector3(side * 1.00, 1.39, -0.75), Vector3(0.22, 0.15, 0.28), paint_highlight)
		_add_box_to(_vehicle_body_pivot, "BMW door handle " + str(side), Vector3(side * 0.955, 1.02, 0.28), Vector3(0.035, 0.055, 0.22), chrome)

	# Front and rear bumpers, kidney grille, lamps and rear lights.
	_add_box_to(_vehicle_body_pivot, "BMW front bumper", Vector3(0.0, 0.53, -2.19), Vector3(1.98, 0.20, 0.18), paint_highlight)
	_add_box_to(_vehicle_body_pivot, "BMW front lower intake", Vector3(0.0, 0.58, -2.286), Vector3(0.70, 0.14, 0.025), black)
	_add_box_to(_vehicle_body_pivot, "BMW kidney grille left chrome", Vector3(-0.19, 0.82, -2.20), Vector3(0.22, 0.39, 0.07), chrome)
	_add_box_to(_vehicle_body_pivot, "BMW kidney grille right chrome", Vector3(0.19, 0.82, -2.20), Vector3(0.22, 0.39, 0.07), chrome)
	_add_box_to(_vehicle_body_pivot, "BMW kidney grille left insert", Vector3(-0.19, 0.82, -2.244), Vector3(0.15, 0.32, 0.025), black)
	_add_box_to(_vehicle_body_pivot, "BMW kidney grille right insert", Vector3(0.19, 0.82, -2.244), Vector3(0.15, 0.32, 0.025), black)
	_add_box_to(_vehicle_body_pivot, "BMW roundel chrome", Vector3(0.0, 1.10, -2.20), Vector3(0.18, 0.18, 0.045), chrome)
	_add_box_to(_vehicle_body_pivot, "BMW rear bumper", Vector3(0.0, 0.53, 2.20), Vector3(1.98, 0.20, 0.18), paint_highlight)
	_add_box_to(_vehicle_body_pivot, "BMW rear plate", Vector3(0.0, 0.77, 2.205), Vector3(0.62, 0.15, 0.025), chrome)
	for side in [-1.0, 1.0]:
		_add_box_to(_vehicle_body_pivot, "BMW headlight " + str(side), Vector3(side * 0.66, 0.88, -2.18), Vector3(0.42, 0.18, 0.07), white)
		_add_box_to(_vehicle_body_pivot, "BMW taillight " + str(side), Vector3(side * 0.66, 0.88, 2.18), Vector3(0.40, 0.18, 0.07), _mat(Color(0.42, 0.025, 0.025), 0.55))
		_add_box_to(_vehicle_body_pivot, "BMW side skirt " + str(side), Vector3(side * 0.91, 0.49, 0.0), Vector3(0.08, 0.18, 2.55), black)

	# Four independent wheel pivots spin with vehicle speed; front wheels also steer.
	_add_vehicle_wheel("BMW_FrontLeftWheelPivot", Vector3(-0.94, WHEEL_RADIUS, -1.38), rubber, rim, true)
	_add_vehicle_wheel("BMW_FrontRightWheelPivot", Vector3(0.94, WHEEL_RADIUS, -1.38), rubber, rim, true)
	_add_vehicle_wheel("BMW_RearLeftWheelPivot", Vector3(-0.94, WHEEL_RADIUS, 1.38), rubber, rim, false)
	_add_vehicle_wheel("BMW_RearRightWheelPivot", Vector3(0.94, WHEEL_RADIUS, 1.38), rubber, rim, false)

	# Dashboard, bucket seats, handbrake, steering column and steering wheel.
	_add_box_to(_vehicle_body_pivot, "BMW dashboard", Vector3(0.0, 1.09, -0.78), Vector3(1.54, 0.30, 0.30), interior)
	_add_box_to(_vehicle_body_pivot, "BMW driver seat cushion", Vector3(-0.32, 0.83, 0.38), Vector3(0.55, 0.17, 0.58), leather)
	_add_box_to(_vehicle_body_pivot, "BMW driver seat back", Vector3(-0.32, 1.14, 0.68), Vector3(0.55, 0.58, 0.17), leather)
	_add_box_to(_vehicle_body_pivot, "BMW passenger seat cushion", Vector3(0.32, 0.83, 0.38), Vector3(0.55, 0.17, 0.58), leather)
	_add_box_to(_vehicle_body_pivot, "BMW passenger seat back", Vector3(0.32, 1.14, 0.68), Vector3(0.55, 0.58, 0.17), leather)
	_add_box_to(_vehicle_body_pivot, "BMW centre console", Vector3(0.0, 0.94, -0.08), Vector3(0.28, 0.23, 0.74), black)

	var steering_column := MeshInstance3D.new()
	steering_column.name = "BMW steering column"
	var column_mesh := CylinderMesh.new()
	column_mesh.top_radius = 0.045
	column_mesh.bottom_radius = 0.045
	column_mesh.height = 0.38
	steering_column.mesh = column_mesh
	steering_column.material_override = chrome
	steering_column.position = Vector3(-0.02, 1.19, -0.53)
	steering_column.rotation.x = PI / 2.0
	_vehicle_body_pivot.add_child(steering_column)

	var steering_root := Node3D.new()
	steering_root.name = "BMW_SteeringWheel"
	steering_root.position = Vector3(-0.02, 1.35, -0.69)
	_vehicle_body_pivot.add_child(steering_root)
	var steering_mesh := TorusMesh.new()
	steering_mesh.inner_radius = 0.145
	steering_mesh.outer_radius = 0.18
	steering_mesh.rings = 8
	steering_mesh.ring_segments = 16
	var steering_ring := MeshInstance3D.new()
	steering_ring.name = "BMW steering wheel ring"
	steering_ring.mesh = steering_mesh
	steering_ring.material_override = black
	steering_root.add_child(steering_ring)
	_add_box_to(steering_root, "BMW steering wheel centre", Vector3.ZERO, Vector3(0.10, 0.10, 0.06), chrome)
	_add_box_to(steering_root, "BMW steering wheel spoke left", Vector3(-0.07, -0.025, 0.0), Vector3(0.12, 0.025, 0.025), chrome)
	_add_box_to(steering_root, "BMW steering wheel spoke right", Vector3(0.07, -0.025, 0.0), Vector3(0.12, 0.025, 0.025), chrome)
	_steering_wheel = steering_root

	# Fiona is seated inside the cabin. Her hands rest on the wheel and her legs extend into the footwell.
	_body_pivot = Node3D.new()
	_body_pivot.name = "FionaBodyPivot"
	_body_pivot.position = Vector3(0.0, 0.99, 0.18)
	_vehicle_body_pivot.add_child(_body_pivot)
	_add_capsule_to(_body_pivot, "Fiona seated torso", Vector3(0.0, 0.0, 0.0), 0.23, 0.60, dress)

	_head_pivot = Node3D.new()
	_head_pivot.name = "FionaHeadPivot"
	_head_pivot.position = Vector3(0.0, 1.47, 0.12)
	_vehicle_body_pivot.add_child(_head_pivot)
	_add_capsule_to(_head_pivot, "Fiona face", Vector3.ZERO, 0.19, 0.48, skin)
	_add_capsule_to(_head_pivot, "Fiona hair", Vector3(0.0, 0.10, 0.17), 0.25, 0.72, hair)
	_add_capsule_to(_head_pivot, "Fiona left hair lock", Vector3(-0.20, -0.06, 0.06), 0.075, 0.54, hair)
	_add_capsule_to(_head_pivot, "Fiona right hair lock", Vector3(0.20, -0.06, 0.06), 0.075, 0.54, hair)
	for side in [-1.0, 1.0]:
		_add_sphere_to(_head_pivot, "Fiona eye", Vector3(side * 0.075, 0.045, -0.175), 0.038, white)
		_add_sphere_to(_head_pivot, "Fiona pupil", Vector3(side * 0.075, 0.045, -0.209), 0.018, black)

	_left_arm_pivot = Node3D.new()
	_left_arm_pivot.name = "FionaLeftArmPivot"
	_left_arm_pivot.position = Vector3(-0.30, 1.30, -0.19)
	_left_arm_pivot.rotation.x = PI / 2.0
	_left_arm_pivot.rotation.z = -0.12
	_vehicle_body_pivot.add_child(_left_arm_pivot)
	_add_capsule_to(_left_arm_pivot, "Fiona left upper arm", Vector3(0.0, -0.13, 0.0), 0.060, 0.34, skin)
	_add_capsule_to(_left_arm_pivot, "Fiona left forearm", Vector3(0.0, -0.38, 0.0), 0.047, 0.30, skin)
	_add_sphere_to(_left_arm_pivot, "Fiona left hand", Vector3(0.0, -0.56, 0.0), 0.055, skin)

	_right_arm_pivot = Node3D.new()
	_right_arm_pivot.name = "FionaRightArmPivot"
	_right_arm_pivot.position = Vector3(0.30, 1.30, -0.19)
	_right_arm_pivot.rotation.x = PI / 2.0
	_right_arm_pivot.rotation.z = 0.12
	_vehicle_body_pivot.add_child(_right_arm_pivot)
	_add_capsule_to(_right_arm_pivot, "Fiona right upper arm", Vector3(0.0, -0.13, 0.0), 0.060, 0.34, skin)
	_add_capsule_to(_right_arm_pivot, "Fiona right forearm", Vector3(0.0, -0.38, 0.0), 0.047, 0.30, skin)
	_add_sphere_to(_right_arm_pivot, "Fiona right hand", Vector3(0.0, -0.56, 0.0), 0.055, skin)

	_left_leg_pivot = Node3D.new()
	_left_leg_pivot.name = "FionaLeftLegPivot"
	_left_leg_pivot.position = Vector3(-0.15, 0.82, 0.35)
	_left_leg_pivot.rotation.x = PI / 2.0
	_vehicle_body_pivot.add_child(_left_leg_pivot)
	_add_capsule_to(_left_leg_pivot, "Fiona left thigh", Vector3(0.0, -0.12, 0.0), 0.075, 0.46, dress)
	_add_capsule_to(_left_leg_pivot, "Fiona left shin", Vector3(0.0, -0.40, -0.04), 0.055, 0.34, dress)
	_add_sphere_to(_left_leg_pivot, "Fiona left shoe", Vector3(0.0, -0.56, -0.10), 0.07, black)

	_right_leg_pivot = Node3D.new()
	_right_leg_pivot.name = "FionaRightLegPivot"
	_right_leg_pivot.position = Vector3(0.15, 0.82, 0.35)
	_right_leg_pivot.rotation.x = PI / 2.0
	_vehicle_body_pivot.add_child(_right_leg_pivot)
	_add_capsule_to(_right_leg_pivot, "Fiona right thigh", Vector3(0.0, -0.12, 0.0), 0.075, 0.46, dress)
	_add_capsule_to(_right_leg_pivot, "Fiona right shin", Vector3(0.0, -0.40, -0.04), 0.055, 0.34, dress)
	_add_sphere_to(_right_leg_pivot, "Fiona right shoe", Vector3(0.0, -0.56, -0.10), 0.07, black)


func _add_vehicle_wheel(wheel_name: String, local_position: Vector3, tire_material: Material, rim_material: Material, front_wheel: bool) -> void:
	var wheel_pivot := Node3D.new()
	wheel_pivot.name = wheel_name
	wheel_pivot.position = local_position
	_vehicle_root.add_child(wheel_pivot)
	_wheel_pivots.append(wheel_pivot)
	if front_wheel:
		_front_wheel_pivots.append(wheel_pivot)

	var tire := MeshInstance3D.new()
	tire.name = "BMW tire"
	var tire_mesh := CylinderMesh.new()
	tire_mesh.top_radius = WHEEL_RADIUS
	tire_mesh.bottom_radius = WHEEL_RADIUS
	tire_mesh.height = 0.23
	tire_mesh.radial_segments = 20
	tire.mesh = tire_mesh
	tire.material_override = tire_material
	tire.rotation.z = PI / 2.0
	wheel_pivot.add_child(tire)

	var rim := MeshInstance3D.new()
	rim.name = "BMW alloy rim"
	var rim_mesh := CylinderMesh.new()
	rim_mesh.top_radius = 0.205
	rim_mesh.bottom_radius = 0.205
	rim_mesh.height = 0.245
	rim_mesh.radial_segments = 16
	rim.mesh = rim_mesh
	rim.material_override = rim_material
	rim.rotation.z = PI / 2.0
	wheel_pivot.add_child(rim)

	var hub := MeshInstance3D.new()
	hub.name = "BMW wheel hub"
	var hub_mesh := CylinderMesh.new()
	hub_mesh.top_radius = 0.07
	hub_mesh.bottom_radius = 0.07
	hub_mesh.height = 0.255
	hub_mesh.radial_segments = 12
	hub.mesh = hub_mesh
	hub.material_override = tire_material
	hub.rotation.z = PI / 2.0
	wheel_pivot.add_child(hub)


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


func _add_capsule_to(parent: Node3D, label: String, position: Vector3, radius: float, height: float, material: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = label
	var capsule := CapsuleMesh.new()
	capsule.radius = radius
	capsule.height = height
	capsule.radial_segments = 12
	capsule.rings = 4
	mesh.mesh = capsule
	mesh.material_override = material
	mesh.position = position
	parent.add_child(mesh)
	return mesh


func _add_sphere_to(parent: Node3D, label: String, position: Vector3, radius: float, material: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = label
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	sphere.radial_segments = 12
	sphere.rings = 8
	mesh.mesh = sphere
	mesh.material_override = material
	mesh.position = position
	parent.add_child(mesh)
	return mesh


func _mat(color: Color, roughness: float = 0.85) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material
