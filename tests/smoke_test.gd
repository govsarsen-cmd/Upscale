extends SceneTree

const SCRIPT_PATHS := [
	"res://scripts/game_state.gd",
	"res://scripts/player.gd",
	"res://scripts/interactable.gd",
	"res://scripts/stepan.gd",
	"res://scripts/fiona.gd",
	"res://scripts/phantom.gd",
	"res://scripts/world_builder.gd",
	"res://scripts/ambient_music.gd",
	"res://scripts/main.gd"
]

func _initialize() -> void:
	call_deferred("_run_smoke_test")

func _run_smoke_test() -> void:
	for path in SCRIPT_PATHS:
		var script_resource = load(path)
		if script_resource == null:
			push_error("Script failed to load: " + path)
			quit(1)
			return

	var packed_scene := load("res://scenes/main.tscn") as PackedScene
	if packed_scene == null:
		push_error("Main scene failed to load.")
		quit(1)
		return

	var game = packed_scene.instantiate()
	root.add_child(game)
	await process_frame
	game.call("_start_chapter_one")
	await process_frame
	await process_frame

	var world = game.get("world")
	var player = game.get("player")
	if world == null or player == null:
		push_error("Chapter one did not create its world and player.")
		quit(1)
		return

	var required_nodes := [
		"inspect_sign",
		"enter_grandpa_house",
		"read_grandpa_note",
		"hide_wardrobe_village",
		"search_old_yard",
		"noise_metal_can",
		"noise_broken_glass",
		"meet_yuzi"
	]
	for node_name in required_nodes:
		if world.get_node_or_null(node_name) == null:
			push_error("Missing chapter one interactable: " + node_name)
			quit(1)
			return

	world.get_node("hide_wardrobe_village").call("interact", player)
	if not bool(player.get("is_hidden")):
		push_error("The wardrobe does not hide the player.")
		quit(1)
		return
	player.call("leave_hiding")

	for action_id in ["inspect_sign", "enter_grandpa_house", "read_grandpa_note", "search_old_yard"]:
		world.get_node(action_id).call("interact", player)

	if GameState.current_objective_id() != "meet_yuzi":
		push_error("Chapter one objective chain did not reach the rescue.")
		quit(1)
		return

	game.queue_free()
	await process_frame
	print("TESHEVLE_SMOKE_TEST_OK")
	quit(0)
