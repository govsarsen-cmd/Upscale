extends Node
class_name TeshevleAnimationPack

## Lightweight procedural animation set shared by first-person hands and character rigs.
## It animates existing Node3D pivots only; no skeletons, imported clips or per-frame allocations are required.

var _viewmodel_root: Node3D
var _viewmodel_base_position := Vector3.ZERO
var _viewmodel_base_rotation := Vector3.ZERO
var _viewmodel_sway := Vector2.ZERO
var _viewmodel_phase := 0.0

var _torso: Node3D
var _head: Node3D
var _left_arm: Node3D
var _right_arm: Node3D
var _left_leg: Node3D
var _right_leg: Node3D
var _torso_base_position := Vector3.ZERO
var _torso_base_rotation := Vector3.ZERO
var _head_base_position := Vector3.ZERO
var _head_base_rotation := Vector3.ZERO
var _left_arm_base_rotation := Vector3.ZERO
var _right_arm_base_rotation := Vector3.ZERO
var _left_leg_base_rotation := Vector3.ZERO
var _right_leg_base_rotation := Vector3.ZERO
var _character_phase := 0.0

var _floating_root: Node3D
var _floating_base_position := Vector3.ZERO
var _floating_base_rotation := Vector3.ZERO
var _floating_phase := 0.0

var _motion: StringName = &"idle"
var _strength := 1.0
var _time := 0.0
var _action: StringName = &""
var _action_duration := 0.0
var _action_remaining := 0.0


func configure_viewmodel(root: Node3D, base_position: Vector3, base_rotation: Vector3) -> void:
	_viewmodel_root = root
	_viewmodel_base_position = base_position
	_viewmodel_base_rotation = base_rotation
	if is_instance_valid(_viewmodel_root):
		_viewmodel_root.position = base_position
		_viewmodel_root.rotation = base_rotation


func configure_character(torso: Node3D, head: Node3D = null, left_arm: Node3D = null, right_arm: Node3D = null, left_leg: Node3D = null, right_leg: Node3D = null) -> void:
	_torso = torso
	_head = head
	_left_arm = left_arm
	_right_arm = right_arm
	_left_leg = left_leg
	_right_leg = right_leg

	if is_instance_valid(_torso):
		_torso_base_position = _torso.position
		_torso_base_rotation = _torso.rotation
	if is_instance_valid(_head):
		_head_base_position = _head.position
		_head_base_rotation = _head.rotation
	if is_instance_valid(_left_arm):
		_left_arm_base_rotation = _left_arm.rotation
	if is_instance_valid(_right_arm):
		_right_arm_base_rotation = _right_arm.rotation
	if is_instance_valid(_left_leg):
		_left_leg_base_rotation = _left_leg.rotation
	if is_instance_valid(_right_leg):
		_right_leg_base_rotation = _right_leg.rotation


func configure_floating(root: Node3D) -> void:
	_floating_root = root
	if is_instance_valid(_floating_root):
		_floating_base_position = _floating_root.position
		_floating_base_rotation = _floating_root.rotation


func set_motion(state: StringName, strength: float = 1.0) -> void:
	_motion = state
	_strength = clampf(strength, 0.0, 1.5)


func play_action(action: StringName, duration: float = 0.55) -> void:
	_action = action
	_action_duration = maxf(duration, 0.05)
	_action_remaining = _action_duration


func add_viewmodel_sway(mouse_delta: Vector2) -> void:
	_viewmodel_sway.x = clampf(_viewmodel_sway.x - mouse_delta.x * 0.0007, -0.035, 0.035)
	_viewmodel_sway.y = clampf(_viewmodel_sway.y - mouse_delta.y * 0.00055, -0.03, 0.03)


func _process(delta: float) -> void:
	_time += delta
	if _action_remaining > 0.0:
		_action_remaining = maxf(0.0, _action_remaining - delta)
		if _action_remaining <= 0.0:
			_action = &""
	if is_instance_valid(_viewmodel_root):
		_update_viewmodel(delta)
	if is_instance_valid(_torso):
		_update_character(delta)
	if is_instance_valid(_floating_root):
		_update_floating(delta)


func _action_progress() -> float:
	if _action_duration <= 0.0:
		return 0.0
	return clampf(1.0 - _action_remaining / _action_duration, 0.0, 1.0)


func _action_envelope() -> float:
	return sin(_action_progress() * PI)


func _update_viewmodel(delta: float) -> void:
	var target_position := _viewmodel_base_position
	var target_rotation := _viewmodel_base_rotation
	var bob_rate := 0.0
	var bob_amount := 0.0

	match _motion:
		&"walk":
			bob_rate = 7.8
			bob_amount = 0.010
		&"run":
			bob_rate = 12.0
			bob_amount = 0.024
		&"crouch":
			bob_rate = 5.2
			bob_amount = 0.0045
		&"idle":
			bob_rate = 1.2
			bob_amount = 0.0018
		&"jump":
			target_position.y += 0.045
			target_rotation.x -= 0.035
		&"fall":
			target_position.y -= 0.028
			target_rotation.x += 0.045

	if bob_rate > 0.0:
		_viewmodel_phase += delta * bob_rate
		var stride := sin(_viewmodel_phase)
		var vertical_bob := absf(cos(_viewmodel_phase * 2.0)) * bob_amount
		target_position += Vector3(stride * bob_amount * 0.58, vertical_bob, sin(_viewmodel_phase * 0.5) * bob_amount * 0.10)
		target_rotation += Vector3(stride * bob_amount * 1.4, sin(_viewmodel_phase * 0.5) * 0.012, stride * (0.045 if _motion == &"run" else 0.018))

	if _motion == &"crouch":
		target_position.y -= 0.055
		target_rotation.z += 0.035
	elif _motion == &"idle":
		target_position.y += sin(_time * 1.3) * 0.002

	var envelope := _action_envelope()
	match _action:
		&"jump":
			target_position.y += envelope * 0.075
			target_rotation.x -= envelope * 0.10
		&"land":
			target_position.y -= envelope * 0.065
			target_rotation.x += envelope * 0.09
			target_rotation.z += sin(_action_progress() * PI * 2.0) * 0.025
		&"interact":
			target_position.z -= envelope * 0.055
			target_rotation.x -= envelope * 0.08
		&"toggle":
			target_rotation.z -= envelope * 0.14
			target_position.y += envelope * 0.025

	_viewmodel_sway = _viewmodel_sway.lerp(Vector2.ZERO, 1.0 - exp(-delta * 7.0))
	target_position += Vector3(_viewmodel_sway.x, -_viewmodel_sway.y, 0.0)
	target_rotation += Vector3(_viewmodel_sway.y * 0.7, _viewmodel_sway.x * 0.7, -_viewmodel_sway.x * 0.55)
	var blend := 1.0 - exp(-delta * (17.0 if _motion == &"run" else 11.0))
	_viewmodel_root.position = _viewmodel_root.position.lerp(target_position, blend)
	_viewmodel_root.rotation = _viewmodel_root.rotation.lerp(target_rotation, blend)


func _update_character(delta: float) -> void:
	var torso_position := _torso_base_position
	var torso_rotation := _torso_base_rotation
	var head_position := _head_base_position
	var head_rotation := _head_base_rotation
	var left_arm_rotation := _left_arm_base_rotation
	var right_arm_rotation := _right_arm_base_rotation
	var left_leg_rotation := _left_leg_base_rotation
	var right_leg_rotation := _right_leg_base_rotation

	var rate := 0.0
	var stride := 0.0
	var intensity := _strength
	match _motion:
		&"walk":
			rate = 5.8
			intensity *= 0.72
		&"run":
			rate = 9.4
			intensity = maxf(intensity, 0.9)
		&"crouch":
			torso_position.y -= 0.14
			torso_rotation.x += 0.12
			left_arm_rotation.x -= 0.28
			right_arm_rotation.x -= 0.28
			left_leg_rotation.x += 0.12
			right_leg_rotation.x += 0.12
		&"jump":
			torso_rotation.x -= 0.13
			left_arm_rotation.z -= 0.32
			right_arm_rotation.z += 0.32
		&"fall":
			torso_rotation.x += 0.12
			left_arm_rotation.z -= 0.42
			right_arm_rotation.z += 0.42
		&"float":
			torso_position.y += sin(_time * 1.35) * 0.055
			torso_rotation.z += sin(_time * 0.58) * 0.025
		&"drive":
			torso_position.y += sin(_time * 7.0) * 0.006
			torso_rotation.z += sin(_time * 2.6) * 0.018
			head_rotation.y += sin(_time * 0.62) * 0.035
			left_arm_rotation.z += sin(_time * 2.0) * 0.012
			right_arm_rotation.z += sin(_time * 2.0 + 0.3) * 0.012
			head_rotation.x += sin(_time * 0.9) * 0.012
		&"help":
			head_rotation.x += sin(_time * 2.8) * 0.045
			torso_rotation.z += sin(_time * 1.6) * 0.018
		&"idle":
			torso_position.y += sin(_time * 1.7) * 0.012
			torso_rotation.z += sin(_time * 0.43) * 0.012
			head_rotation.y += sin(_time * 0.31) * 0.045

	if rate > 0.0:
		_character_phase += delta * rate
		stride = sin(_character_phase)
		var bounce := absf(cos(_character_phase * 2.0)) * (0.045 if _motion == &"run" else 0.022) * intensity
		torso_position.y += bounce
		torso_rotation.x += (0.055 if _motion == &"run" else 0.028) * absf(stride) * intensity
		torso_rotation.z += sin(_character_phase * 0.5) * 0.035 * intensity
		head_rotation.x += sin(_character_phase * 0.5) * 0.035
		head_rotation.y += sin(_character_phase * 0.32) * 0.045
		left_arm_rotation.x += stride * 0.30 * intensity
		right_arm_rotation.x -= stride * 0.30 * intensity
		left_arm_rotation.z -= 0.08 + absf(stride) * 0.045
		right_arm_rotation.z += 0.08 + absf(stride) * 0.045
		left_leg_rotation.x -= stride * (0.38 if _motion == &"run" else 0.26) * intensity
		right_leg_rotation.x += stride * (0.38 if _motion == &"run" else 0.26) * intensity

	var action_weight := _action_envelope()
	match _action:
		&"attack":
			torso_rotation.x -= 0.30 * action_weight
			torso_position.y -= 0.035 * action_weight
			head_rotation.x -= 0.24 * action_weight
			left_arm_rotation.x -= 0.42 * action_weight
			right_arm_rotation.x -= 0.42 * action_weight
			left_arm_rotation.z -= 0.72 * action_weight
			right_arm_rotation.z += 0.72 * action_weight
			left_leg_rotation.x -= 0.14 * action_weight
			right_leg_rotation.x -= 0.14 * action_weight
		&"scream":
			torso_rotation.x -= 0.15 * action_weight
			torso_rotation.z += 0.10 * action_weight
			head_rotation.x -= 0.36 * action_weight
			head_rotation.z += sin(_action_progress() * PI * 5.0) * 0.10 * action_weight
			left_arm_rotation.x -= 0.65 * action_weight
			right_arm_rotation.x -= 0.65 * action_weight
			left_arm_rotation.z -= 0.82 * action_weight
			right_arm_rotation.z += 0.82 * action_weight
		&"hit":
			torso_rotation.x += 0.25 * action_weight
			head_rotation.x += 0.35 * action_weight
			left_arm_rotation.z -= 0.55 * action_weight
			right_arm_rotation.z += 0.55 * action_weight
		&"land":
			torso_position.y -= 0.10 * action_weight
			torso_rotation.x += 0.18 * action_weight

	var blend := 1.0 - exp(-delta * 10.0)
	_torso.position = _torso.position.lerp(torso_position, blend)
	_torso.rotation = _torso.rotation.lerp(torso_rotation, blend)
	if is_instance_valid(_head):
		_head.position = _head.position.lerp(head_position, blend)
		_head.rotation = _head.rotation.lerp(head_rotation, blend)
	if is_instance_valid(_left_arm):
		_left_arm.rotation = _left_arm.rotation.lerp(left_arm_rotation, blend)
	if is_instance_valid(_right_arm):
		_right_arm.rotation = _right_arm.rotation.lerp(right_arm_rotation, blend)
	if is_instance_valid(_left_leg):
		_left_leg.rotation = _left_leg.rotation.lerp(left_leg_rotation, blend)
	if is_instance_valid(_right_leg):
		_right_leg.rotation = _right_leg.rotation.lerp(right_leg_rotation, blend)


func _update_floating(delta: float) -> void:
	_floating_phase += delta
	var target_position := _floating_base_position
	var target_rotation := _floating_base_rotation
	target_position.y += sin(_floating_phase * 1.35) * 0.075
	target_rotation.x += sin(_floating_phase * 0.85) * 0.018
	target_rotation.z += sin(_floating_phase * 0.62) * 0.025
	_floating_root.position = _floating_root.position.lerp(target_position, 1.0 - exp(-delta * 5.5))
	_floating_root.rotation = _floating_root.rotation.lerp(target_rotation, 1.0 - exp(-delta * 4.0))
