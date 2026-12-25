extends Node3D
class_name HospitalPhantom

@export var phantom_name := "Фантом"
@export_multiline var dialogue := "Ты должен вспомнить."
var trigger_distance := 3.2
var triggered := false

func _ready() -> void:
	_build_silhouette()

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

	var body := MeshInstance3D.new()
	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.3
	body_mesh.height = 1.45
	body.mesh = body_mesh
	body.material_override = ghost_material
	body.position.y = 0.95
	add_child(body)

	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.29
	head_mesh.height = 0.58
	head.mesh = head_mesh
	head.material_override = ghost_material
	head.position.y = 1.82
	add_child(head)
