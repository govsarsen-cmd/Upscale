extends Node3D
class_name HospitalPhantom

const AnimationPackScript = preload("res://scripts/components/animation_pack.gd")

@export var phantom_name := "Фантом"
@export_multiline var dialogue := "Ты должен вспомнить."
var trigger_distance := 3.2
var triggered := false
var _animation_pack: TeshevleAnimationPack
var _ghost_body: Node3D
var _ghost_head: Node3D

func _ready() -> void:
	add_to_group("hospital_phantoms")
	_build_silhouette()
	_animation_pack = AnimationPackScript.new() as TeshevleAnimationPack
	_animation_pack.name = "AnimationPack"
	add_child(_animation_pack)
	if phantom_name == "Свинья":
		_animation_pack.configure_floating(self)
	else:
		_animation_pack.configure_character(_ghost_body, _ghost_head)
		_animation_pack.set_motion(&"float", 1.0)

func _process(_delta: float) -> void:
	if triggered:
		return
	var player = get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	if global_position.distance_to(player.global_position) <= trigger_distance:
		triggered = true
		GameState.show_message(phantom_name + ": " + dialogue)
		var tween := create_tween()
		tween.tween_property(self, "scale", Vector3(0.02, 0.02, 0.02), 2.4)
		tween.finished.connect(queue_free)

func _build_silhouette() -> void:
	var ghost_material := StandardMaterial3D.new()
	ghost_material.albedo_color = Color(0.68, 0.78, 0.9, 0.42)
	ghost_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ghost_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ghost_material.emission_enabled = true
	ghost_material.emission = Color(0.15, 0.2, 0.3)

	if phantom_name == "Свинья":
		_build_pig_ghost(ghost_material)
		return

	var body := MeshInstance3D.new()
	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.3
	body_mesh.height = 1.45
	body.name = "PhantomBody"
	body.mesh = body_mesh
	body.material_override = ghost_material
	body.position.y = 0.95
	add_child(body)
	_ghost_body = body

	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.29
	head_mesh.height = 0.58
	head.name = "PhantomHead"
	head.mesh = head_mesh
	head.material_override = ghost_material
	head.position.y = 1.82
	add_child(head)
	_ghost_head = head

func _build_pig_ghost(material: Material) -> void:
	var body := MeshInstance3D.new()
	var body_mesh := SphereMesh.new()
	body_mesh.radius = 0.58
	body_mesh.height = 1.16
	body.mesh = body_mesh
	body.scale = Vector3(1.25, 0.78, 1.55)
	body.material_override = material
	body.position = Vector3(0, 0.72, 0)
	add_child(body)

	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.34
	head_mesh.height = 0.68
	head.mesh = head_mesh
	head.scale = Vector3(1.0, 0.9, 0.85)
	head.material_override = material
	head.position = Vector3(0, 0.9, -0.78)
	add_child(head)

	var snout := MeshInstance3D.new()
	var snout_mesh := BoxMesh.new()
	snout_mesh.size = Vector3(0.38, 0.24, 0.28)
	snout.mesh = snout_mesh
	snout.material_override = material
	snout.position = Vector3(0, 0.78, -1.08)
	add_child(snout)

	for side in [-1.0, 1.0]:
		var ear := MeshInstance3D.new()
		var ear_mesh := SphereMesh.new()
		ear_mesh.radius = 0.16
		ear_mesh.height = 0.32
		ear.mesh = ear_mesh
		ear.scale = Vector3(0.7, 1.5, 0.45)
		ear.material_override = material
		ear.position = Vector3(side * 0.27, 1.19, -0.73)
		add_child(ear)

		var leg := MeshInstance3D.new()
		var leg_mesh := CapsuleMesh.new()
		leg_mesh.radius = 0.11
		leg_mesh.height = 0.48
		leg.mesh = leg_mesh
		leg.material_override = material
		leg.position = Vector3(side * 0.3, 0.23, -0.32)
		add_child(leg)
		var rear_leg := leg.duplicate() as MeshInstance3D
		rear_leg.position.z = 0.45
		add_child(rear_leg)
