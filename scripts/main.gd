extends Node3D

const WorldScript = preload("res://scripts/world_builder.gd")
const PlayerScript = preload("res://scripts/player.gd")
const AmbientMusicScript = preload("res://scripts/ambient_music.gd")
const SoundDirectorScript = preload("res://scripts/sound_director.gd")

var world
var player
var hud_layer: CanvasLayer
var overlay_layer: CanvasLayer
var objective_label: Label
var battery_label: Label
var battery_bar: ProgressBar
var noise_bar: ProgressBar
var noise_label: Label
var noise_fill_style: StyleBoxFlat
var _external_noise_level := 0.0
var _external_noise_timer := 0.0
var hint_label: Label
var message_label: Label
var transition_overlay: ColorRect
var running := false
var transition_in_progress := false
var caught_lock := false
var _running_smoke_test := false
var sound_director: Node
var scare_overlay: ColorRect
var scare_flash_tween: Tween

func _process(delta: float) -> void:
	if sound_director != null:
		if player is Node3D:
			sound_director.call("tick_ambience", delta, player, running and not get_tree().paused)
		else:
			sound_director.call("tick_ambience", delta, null, false)
	if noise_bar == null or noise_label == null:
		return
	if not running or player == null or not is_instance_valid(player):
		noise_bar.value = 0.0
		noise_label.text = "УРОВЕНЬ ШУМА  ·  ТИХО"
		noise_fill_style.bg_color = Color(0.18, 0.48, 0.3)
		return

	if _external_noise_timer > 0.0:
		_external_noise_timer = maxf(0.0, _external_noise_timer - delta)
		_external_noise_level = move_toward(_external_noise_level, 0.0, delta * 0.9)
	else:
		_external_noise_level = 0.0

	var player_level := clampf(float(player.get("noise_level")), 0.0, 1.0)
	var level := maxf(player_level, _external_noise_level)
	var state := str(player.get("movement_state"))
	if _external_noise_level > player_level + 0.05:
		state = "ГРОХОТ" if _external_noise_level >= 0.68 else "ШУМ"
	noise_bar.value = level
	noise_label.text = "УРОВЕНЬ ШУМА  ·  " + state
	if level >= 0.68:
		noise_fill_style.bg_color = Color(0.72, 0.12, 0.12)
	elif level >= 0.12:
		noise_fill_style.bg_color = Color(0.78, 0.43, 0.12)
	else:
		noise_fill_style.bg_color = Color(0.18, 0.48, 0.3)

func _on_noise_emitted(_noise_position: Vector3, strength: float, _source: String) -> void:
	_external_noise_level = maxf(_external_noise_level, clampf(strength, 0.0, 1.0))
	_external_noise_timer = maxf(_external_noise_timer, 1.1 if strength >= 0.68 else 0.7)

func _ready() -> void:
	add_to_group("game")
	GameState.objective_updated.connect(_on_objective_updated)
	GameState.battery_updated.connect(_on_battery_updated)
	GameState.message_updated.connect(_on_message_updated)
	GameState.hint_updated.connect(_on_hint_updated)
	GameState.chapter_finished.connect(_on_chapter_finished)
	GameState.noise_emitted.connect(_on_noise_emitted)
	_create_hud()
	_create_transition_overlay()
	var ambient_music = AmbientMusicScript.new()
	ambient_music.name = "OriginalAmbientDrone"
	add_child(ambient_music)
	sound_director = SoundDirectorScript.new()
	sound_director.name = "ProceduralHorrorSoundDirector"
	add_child(sound_director)
	_show_main_menu()
	_running_smoke_test = OS.get_cmdline_user_args().has("--smoke-test")
	if _running_smoke_test:
		call_deferred("_run_headless_smoke_test")

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if event.keycode == KEY_J and running and not get_tree().paused:
		get_tree().paused = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_show_journal()
		return
	if event.keycode == KEY_ESCAPE and running:
		if get_tree().paused:
			get_tree().paused = false
			_remove_overlay()
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		else:
			get_tree().paused = true
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			_show_pause_menu()

func _create_hud() -> void:
	hud_layer = CanvasLayer.new()
	hud_layer.name = "HUD"
	hud_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(hud_layer)

	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_layer.add_child(root)

	objective_label = Label.new()
	objective_label.position = Vector2(26, 52)
	objective_label.size = Vector2(670, 68)
	objective_label.add_theme_font_size_override("font_size", 20)
	objective_label.add_theme_color_override("font_color", Color(0.88, 0.89, 0.84))
	root.add_child(objective_label)

	battery_label = Label.new()
	battery_label.anchor_left = 1.0
	battery_label.anchor_right = 1.0
	battery_label.offset_left = -230
	battery_label.offset_right = -24
	battery_label.offset_top = 24
	battery_label.offset_bottom = 54
	battery_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	battery_label.add_theme_font_size_override("font_size", 17)
	battery_label.add_theme_color_override("font_color", Color(0.86, 0.88, 0.82))
	root.add_child(battery_label)

	battery_bar = ProgressBar.new()
	battery_bar.anchor_left = 1.0
	battery_bar.anchor_right = 1.0
	battery_bar.offset_left = -230
	battery_bar.offset_right = -24
	battery_bar.offset_top = 58
	battery_bar.offset_bottom = 72
	battery_bar.max_value = 100
	battery_bar.show_percentage = false
	root.add_child(battery_bar)

	noise_label = Label.new()
	noise_label.anchor_left = 0.5
	noise_label.anchor_right = 0.5
	noise_label.offset_left = -150
	noise_label.offset_right = 150
	noise_label.offset_top = 3
	noise_label.offset_bottom = 24
	noise_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	noise_label.add_theme_font_size_override("font_size", 14)
	noise_label.add_theme_color_override("font_color", Color(0.86, 0.87, 0.82))
	noise_label.text = "УРОВЕНЬ ШУМА  ·  ТИХО"
	root.add_child(noise_label)

	noise_bar = ProgressBar.new()
	noise_bar.anchor_left = 0.5
	noise_bar.anchor_right = 0.5
	noise_bar.offset_left = -135
	noise_bar.offset_right = 135
	noise_bar.offset_top = 27
	noise_bar.offset_bottom = 43
	noise_bar.min_value = 0.0
	noise_bar.max_value = 1.0
	noise_bar.value = 0.0
	noise_bar.show_percentage = false
	var noise_background := StyleBoxFlat.new()
	noise_background.bg_color = Color(0.025, 0.032, 0.04, 0.88)
	noise_background.corner_radius_top_left = 3
	noise_background.corner_radius_top_right = 3
	noise_background.corner_radius_bottom_left = 3
	noise_background.corner_radius_bottom_right = 3
	noise_bar.add_theme_stylebox_override("background", noise_background)
	noise_fill_style = StyleBoxFlat.new()
	noise_fill_style.bg_color = Color(0.18, 0.48, 0.3)
	noise_fill_style.corner_radius_top_left = 3
	noise_fill_style.corner_radius_top_right = 3
	noise_fill_style.corner_radius_bottom_left = 3
	noise_fill_style.corner_radius_bottom_right = 3
	noise_bar.add_theme_stylebox_override("fill", noise_fill_style)
	root.add_child(noise_bar)

	hint_label = Label.new()
	hint_label.anchor_left = 0.0
	hint_label.anchor_right = 1.0
	hint_label.anchor_top = 1.0
	hint_label.anchor_bottom = 1.0
	hint_label.offset_top = -96
	hint_label.offset_bottom = -63
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.add_theme_font_size_override("font_size", 19)
	hint_label.add_theme_color_override("font_color", Color(0.95, 0.88, 0.68))
	root.add_child(hint_label)

	message_label = Label.new()
	message_label.anchor_left = 0.12
	message_label.anchor_right = 0.88
	message_label.anchor_top = 1.0
	message_label.anchor_bottom = 1.0
	message_label.offset_top = -150
	message_label.offset_bottom = -108
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.add_theme_font_size_override("font_size", 19)
	message_label.add_theme_color_override("font_color", Color(0.91, 0.9, 0.82))
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(message_label)

	scare_overlay = ColorRect.new()
	scare_overlay.name = "ScareFlash"
	scare_overlay.color = Color(0.32, 0.015, 0.025, 0.0)
	scare_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scare_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scare_overlay.z_index = 100
	root.add_child(scare_overlay)

	_on_objective_updated(GameState.current_objective_text())
	_on_battery_updated(GameState.battery, GameState.flashlight_on)

func trigger_scare_flash(tint: Color) -> void:
	if scare_overlay == null:
		return
	if scare_flash_tween != null and scare_flash_tween.is_running():
		scare_flash_tween.kill()
	scare_overlay.color = Color(tint.r, tint.g, tint.b, 0.82)
	scare_flash_tween = create_tween()
	scare_flash_tween.tween_property(scare_overlay, "color", Color(tint.r, tint.g, tint.b, 0.0), 0.48).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _show_main_menu() -> void:
	_remove_overlay()
	overlay_layer = CanvasLayer.new()
	overlay_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(overlay_layer)

	var background := ColorRect.new()
	background.color = Color(0.012, 0.016, 0.023, 0.97)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay_layer.add_child(background)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay_layer.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(500, 570)
	center.add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 13)
	panel.add_child(column)

	var title := Label.new()
	title.text = "ДЕРЕВНЯ ТЕШЕВЛЕ"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	column.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Психологический хоррор от первого лица"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 15)
	column.add_child(subtitle)

	_add_menu_button(column, "НОВАЯ ИГРА", _start_new_game)
	var continue_button := _make_button("ПРОДОЛЖИТЬ")
	continue_button.disabled = not GameState.has_save()
	continue_button.pressed.connect(_continue_game)
	column.add_child(continue_button)
	_add_menu_button(column, "НАЧАТЬ С ЧАСТИ I", _start_chapter_one)
	_add_menu_button(column, "НАЧАТЬ С ЧАСТИ II", _start_chapter_two)
	_add_menu_button(column, "НАЧАТЬ С ЧАСТИ III", _start_chapter_three)

	var controls := Label.new()
	controls.text = "WASD — движение   Shift — бег   Space — прыжок   C — присесть\nE — взаимодействие   F — фонарик   F5 — сохранить\nJ — журнал   Esc — меню/пауза"
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls.add_theme_font_size_override("font_size", 14)
	column.add_child(controls)

	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	running = false
	hud_layer.visible = false

func _show_pause_menu() -> void:
	_remove_overlay()
	overlay_layer = CanvasLayer.new()
	overlay_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(overlay_layer)

	var background := ColorRect.new()
	background.color = Color(0.01, 0.015, 0.02, 0.88)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay_layer.add_child(background)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay_layer.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(420, 310)
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)

	var title := Label.new()
	title.text = "ПАУЗА"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	column.add_child(title)
	_add_menu_button(column, "ПРОДОЛЖИТЬ", _resume_game)
	_add_menu_button(column, "СОХРАНИТЬ", _save_game)
	_add_menu_button(column, "В ГЛАВНОЕ МЕНЮ", _quit_to_menu)

func _make_button(label_text: String) -> Button:
	var button := Button.new()
	button.text = label_text
	button.custom_minimum_size = Vector2(360, 43)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return button

func _add_menu_button(parent: VBoxContainer, label_text: String, callback: Callable) -> void:
	var button := _make_button(label_text)
	button.pressed.connect(callback)
	parent.add_child(button)

func _start_new_game() -> void:
	GameState.reset_progress()
	_start_play()

func _continue_game() -> void:
	if not GameState.load_game():
		GameState.reset_progress()
	if GameState.is_chapter_complete():
		if GameState.chapter < 3:
			GameState.begin_chapter(GameState.chapter + 1)
		else:
			_show_ending()
			return
	_start_play()

func _start_chapter_one() -> void:
	GameState.reset_progress()
	_start_play()

func _start_chapter_two() -> void:
	GameState.begin_chapter(2)
	_start_play()

func _start_chapter_three() -> void:
	GameState.begin_chapter(3)
	_start_play()

func _start_play() -> void:
	get_tree().paused = false
	_remove_overlay()
	running = true
	hud_layer.visible = true
	_build_chapter()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	GameState.show_message(GameState.chapter_title())

func _build_chapter() -> void:
	if world != null:
		remove_child(world)
		world.queue_free()
	if player != null:
		player.remove_from_group("player")
		remove_child(player)
		player.queue_free()

	world = WorldScript.new()
	world.name = "World"
	add_child(world)
	world.build(GameState.chapter)

	player = PlayerScript.new()
	player.name = "Player"
	add_child(player)
	if GameState.saved_player_position != Vector3.ZERO:
		player.global_position = GameState.saved_player_position
	else:
		player.global_position = world.player_spawn
	GameState.save_game()

	_on_objective_updated(GameState.current_objective_text())
	_on_battery_updated(GameState.battery, GameState.flashlight_on)

func _on_objective_updated(text: String) -> void:
	if objective_label != null:
		objective_label.text = GameState.chapter_title() + "\n" + text

func _on_battery_updated(value: float, enabled: bool) -> void:
	if battery_label != null:
		battery_label.text = "ФОНАРИК  " + str(int(round(value))) + "%  " + ("ON" if enabled else "OFF")
	if battery_bar != null:
		battery_bar.value = value

func _on_hint_updated(text: String) -> void:
	if hint_label != null:
		hint_label.text = text

func _on_message_updated(text: String) -> void:
	if message_label == null:
		return
	message_label.text = text
	message_label.visible = text != ""
	if text != "":
		get_tree().create_timer(4.0).timeout.connect(func():
			if is_instance_valid(message_label) and message_label.text == text:
				message_label.visible = false
		)

func _on_chapter_finished(chapter_number: int) -> void:
	if transition_in_progress:
		return
	transition_in_progress = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	GameState.set_hint("")

	if chapter_number == 1:
		if player != null:
			player.controls_locked = true
		GameState.show_message("Юзя: Влад! Быстро, садись на «Ящера»!")
		await get_tree().create_timer(2.2).timeout
		GameState.emit_noise(player.global_position if player != null else Vector3.ZERO, 1.0, "велосипед и калитка")
		GameState.show_message("За спиной Степан ударил когтями по калитке. Юзя даже не обернулась.")
		if world != null:
			var bicycle = world.get_node_or_null("YuziBicycle")
			if bicycle != null:
				if world.has_method("begin_yuzi_departure"):
					world.begin_yuzi_departure()
				var bike_tween := create_tween()
				bike_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				bike_tween.tween_property(bicycle, "position", bicycle.position + Vector3(0, 0, -7), 2.0)
		await get_tree().create_timer(2.0).timeout
		await _fade_screen(1.0, 0.9)
		GameState.begin_chapter(2)
		_build_chapter()
		GameState.show_message("СТАРАЯ ШКОЛА — поездка оборвалась у школьных ворот.")
		await _fade_screen(0.0, 1.1)
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif chapter_number < 3:
		if player != null:
			player.controls_locked = true
		await get_tree().create_timer(2.8).timeout
		GameState.begin_chapter(chapter_number + 1)
		_build_chapter()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		GameState.save_game()
		_show_ending()
	transition_in_progress = false

func _create_transition_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.name = "CinematicFade"
	layer.layer = 20
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	transition_overlay = ColorRect.new()
	transition_overlay.color = Color(0, 0, 0, 0)
	transition_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	transition_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(transition_overlay)

func _fade_screen(alpha: float, duration: float) -> void:
	var tween := create_tween()
	tween.tween_property(transition_overlay, "color", Color(0, 0, 0, alpha), duration)
	await tween.finished

func _smoke_enter_trigger(trigger_id: String) -> void:
	var trigger := world.get_node_or_null(trigger_id) as Area3D
	if trigger == null or player == null:
		push_error("Smoke test could not find quest trigger: " + trigger_id)
		get_tree().quit(1)
		return
	if not trigger.monitoring:
		push_error("Smoke test found a disabled quest trigger: " + trigger_id)
		get_tree().quit(1)
		return
	player.velocity = Vector3.ZERO
	player.global_position = trigger.global_position
	# Allow the physics server to update overlap lists and World._process to consume them.
	await get_tree().create_timer(0.12).timeout
	if not trigger.overlaps_body(player):
		push_error("Smoke test player did not overlap quest trigger: " + trigger_id)
		get_tree().quit(1)
		return

func _run_headless_smoke_test() -> void:
	_start_chapter_one()
	await get_tree().process_frame
	var graphics_environment_node := world.get_node_or_null("CinematicWorldEnvironment") as WorldEnvironment
	if graphics_environment_node == null or graphics_environment_node.environment == null:
		push_error("Forward+ WorldEnvironment was not created.")
		get_tree().quit(1)
		return
	if player.flashlight == null or player.flashlight.light_energy < 9.0 or player.flashlight.spot_range < 40.0 or player.flashlight.spot_angle < 48.0 or player.flashlight.light_volumetric_fog_energy < 1.0:
		push_error("The player flashlight is missing its high-power Forward+ beam settings.")
		get_tree().quit(1)
		return
	if player.viewmodel_root == null or player.flashlight.get_parent() != player.viewmodel_root:
		push_error("The first-person flashlight viewmodel or attached beam is missing.")
		get_tree().quit(1)
		return
	for part_name in ["ArmSleeve", "HandPalm", "GripFinger1", "GripFinger2", "GripFinger3", "GripFinger4", "GripThumb", "FlashlightBody", "FlashlightBezel", "FlashlightInnerRing", "FlashlightLens", "FlashlightPowerSwitch"]:
		if player.viewmodel_root.get_node_or_null(part_name) == null:
			push_error("The first-person flashlight viewmodel part is missing: " + part_name)
			get_tree().quit(1)
			return
	var village_expansion: Node3D = world.get_node_or_null("VillageMapExpansion") as Node3D
	if village_expansion == null:
		push_error("The modular first-chapter village map expansion is missing.")
		get_tree().quit(1)
		return
	if get_tree().get_nodes_in_group("chapter_one_map_route").size() < 15:
		push_error("The first-chapter village route network is incomplete.")
		get_tree().quit(1)
		return
	if get_tree().get_nodes_in_group("chapter_one_map_landmark").size() < 6:
		push_error("The first-chapter village landmarks are incomplete.")
		get_tree().quit(1)
		return
	for landmark_name in ["AbandonedBusStop", "OldVillageWell", "West_AbandonedHouse", "East_AbandonedHouse", "South_AbandonedHouse", "OldFarmYard"]:
		if village_expansion.get_node_or_null(landmark_name) == null:
			push_error("The first-chapter map landmark is missing: " + landmark_name)
			get_tree().quit(1)
			return
	var well_detail: Node3D = village_expansion.get_node_or_null("OldVillageWell") as Node3D
	var farm_detail: Node3D = village_expansion.get_node_or_null("OldFarmYard") as Node3D
	for required_detail in [
		{"root": well_detail, "node": "Well_Bucket"},
		{"root": well_detail, "node": "Well_Roof_LeftSlope"},
		{"root": farm_detail, "node": "Yard_RainBarrel"},
		{"root": farm_detail, "node": "Yard_WaterTrough"}
	]:
		var detail_root: Node3D = required_detail["root"] as Node3D
		if detail_root == null or detail_root.get_node_or_null(str(required_detail["node"])) == null:
			push_error("A village environment detail is missing: " + str(required_detail["node"]))
			get_tree().quit(1)
			return
	if village_expansion.get_node_or_null("ForestBrush_0") == null or village_expansion.get_node_or_null("Road_DrainGrate_0") == null:
		push_error("Forest or road environment dressing is incomplete.")
		get_tree().quit(1)
		return
	for body_name in ["AbandonedBusStop", "OldVillageWell", "West_AbandonedHouse", "East_AbandonedHouse", "South_AbandonedHouse"]:
		if not (village_expansion.get_node_or_null(body_name) is StaticBody3D):
			push_error("A village landmark is missing its collision body: " + body_name)
			get_tree().quit(1)
			return
	for interior_check in [
		{"house": "West_AbandonedHouse", "prop": "Interior_BedFrame"},
		{"house": "East_AbandonedHouse", "prop": "Interior_Cabinet"},
		{"house": "South_AbandonedHouse", "prop": "Interior_Crate"},
		{"house": "Пустой дом", "prop": "Interior_BedFrame"},
		{"house": "Сарай", "prop": "Barn_Workbench"}
	]:
		var house_name: String = str(interior_check["house"])
		var house_root: Node3D = village_expansion.get_node_or_null(house_name) as Node3D
		if house_root == null:
			house_root = world.get_node_or_null(house_name) as Node3D
		if house_root == null or house_root.get_node_or_null(str(interior_check["prop"])) == null:
			push_error("An explorable village house is missing interior props: " + str(interior_check["house"]))
			get_tree().quit(1)
			return
	for note_check in [
		{"house": "West_AbandonedHouse", "note": "read_house_diary_west"},
		{"house": "East_AbandonedHouse", "note": "read_house_warning_east"},
		{"house": "South_AbandonedHouse", "note": "read_house_letter_south"}
	]:
		var note_house: Node3D = village_expansion.get_node_or_null(str(note_check["house"])) as Node3D
		var note_item: Node = note_house.get_node_or_null(str(note_check["note"])) if note_house != null else null
		if note_item == null or not note_item.has_method("interact") or str(note_item.get("action_id")) != "read_house_note":
			push_error("A village house lore note is missing its interaction: " + str(note_check["note"]))
			get_tree().quit(1)
			return
	for door_check in [
		{"house": "West_AbandonedHouse", "pivot": "HouseFrontDoorPivot", "interaction": "HouseFrontDoorInteraction"},
		{"house": "East_AbandonedHouse", "pivot": "HouseFrontDoorPivot", "interaction": "HouseFrontDoorInteraction"},
		{"house": "South_AbandonedHouse", "pivot": "HouseFrontDoorPivot", "interaction": "HouseFrontDoorInteraction"},
		{"house": "West_AbandonedHouse", "pivot": "CabinetDoorLeftPivot", "interaction": "CabinetDoorLeftInteraction"},
		{"house": "West_AbandonedHouse", "pivot": "CabinetDoorRightPivot", "interaction": "CabinetDoorRightInteraction"}
	]:
		var door_house: Node3D = village_expansion.get_node_or_null(str(door_check["house"])) as Node3D
		if door_house == null:
			push_error("A village door test could not find its house: " + str(door_check["house"]))
			get_tree().quit(1)
			return
		var pivot_name: String = str(door_check["pivot"])
		var interaction_name: String = str(door_check["interaction"])
		var door_pivot := door_house.find_child(pivot_name, true, false) as AnimatableBody3D
		if door_pivot == null:
			push_error("A village house is missing door pivot '%s' in '%s'." % [pivot_name, door_house.name])
			get_tree().quit(1)
			return
		var door_collision := door_pivot.find_child("DoorCollisionShape", true, false) as CollisionShape3D
		if door_collision == null:
			push_error("Village door pivot '%s' has no collision shape." % pivot_name)
			get_tree().quit(1)
			return
		var door_interaction := door_house.find_child(interaction_name, true, false) as Area3D
		if door_interaction == null or not door_interaction.has_method("interact"):
			push_error("Village door '%s' has no working interaction node '%s'." % [pivot_name, interaction_name])
			get_tree().quit(1)
			return
	for route_name in ["Path_To_GrandpaHouse", "Path_To_OldYard", "Path_To_BatteryCache", "Path_To_AbandonedWell", "Path_To_EmptyCottage", "Path_To_CottagePorch", "Path_To_Barn", "Path_To_BarnFront", "Path_BarnLane", "Path_To_YuziBicycle", "Path_To_BusStop", "Path_To_WestHouse", "Path_To_EastHouse", "Path_To_SouthHouse", "Path_To_FarmYard"]:
		if village_expansion.get_node_or_null(route_name) == null:
			push_error("The first-chapter footpath is missing: " + route_name)
			get_tree().quit(1)
			return
	var graphics_environment := graphics_environment_node.environment
	if graphics_environment.background_mode != Environment.BG_SKY or not graphics_environment.ssao_enabled or graphics_environment.ssil_enabled or not graphics_environment.glow_enabled or not graphics_environment.volumetric_fog_enabled or graphics_environment.ssr_enabled:
		push_error("The village Forward+ environment does not match the optimized sky, SSAO, Glow and fog profile.")
		get_tree().quit(1)
		return
	if get_tree().get_nodes_in_group("localized_fog").size() < 3:
		push_error("The village does not have its localized volumetric fog banks.")
		get_tree().quit(1)
		return
	if world.get_node_or_null("Stopped classroom clock") != null or world.get_node_or_null("Nurse station monitor") != null:
		push_error("Chapter-one environment unexpectedly contains another chapter's props.")
		get_tree().quit(1)
		return
	if sound_director == null or not sound_director.has_method("play_stepan_screamer") or not sound_director.has_method("play_fiona_screamer") or not sound_director.has_method("play_rustle"):
		push_error("The procedural horror sound director or its main sound events are missing.")
		get_tree().quit(1)
		return
	var audio_clips: Dictionary = sound_director.get("_clips")
	for clip_name in ["stepan_scream", "fiona_scream", "rustle", "heavy_step", "light_step"]:
		if not (audio_clips.get(clip_name) is AudioStreamWAV):
			push_error("The generated audio clip is missing: " + clip_name)
			get_tree().quit(1)
			return

	var grounded := false
	for _frame_index in range(30):
		await get_tree().physics_frame
		if player != null and player.is_on_floor():
			grounded = true
			break
	if not grounded:
		push_error("Player did not settle on the village ground before the movement test.")
		get_tree().quit(1)
		return

	var player_animator := player.find_child("FirstPersonAnimationPack", true, false) as TeshevleAnimationPack
	if player_animator == null:
		push_error("The player is missing the shared first-person animation pack.")
		get_tree().quit(1)
		return
	var viewmodel_rest_position: Vector3 = player.viewmodel_root.position
	player.velocity = Vector3(0.0, 0.0, -6.6)
	player.call("_update_viewmodel_animation", 0.1)
	player_animator.call("_process", 0.1)
	if player.viewmodel_root.position.distance_to(viewmodel_rest_position) < 0.001:
		push_error("The first-person flashlight arm did not animate while sprinting.")
		get_tree().quit(1)
		return
	player.velocity = Vector3.ZERO
	player.call("_update_viewmodel_animation", 0.1)
	player_animator.call("_process", 0.1)

	if noise_bar == null or noise_label == null:
		push_error("The top noise indicator is missing from the HUD.")
		get_tree().quit(1)
		return
	GameState.emit_noise(player.global_position, 1.0, "smoke-test loud noise")
	_process(0.016)
	if noise_bar.value < 0.9 or noise_label.text.find("ГРОХОТ") == -1:
		push_error("The HUD noise meter does not reflect world noise events.")
		get_tree().quit(1)
		return
	if not player.has_method("_try_jump") or not player.has_method("_toggle_crouch"):
		push_error("Jump or crouch controls are missing.")
		get_tree().quit(1)
		return
	player.call("_toggle_crouch")
	if not bool(player.get("crouching")):
		push_error("The crouch toggle did not activate.")
		get_tree().quit(1)
		return
	var crouch_shape := player.get("_body_capsule") as CapsuleShape3D
	if crouch_shape == null or crouch_shape.height >= 1.2:
		push_error("Crouching does not reduce the player collision capsule.")
		get_tree().quit(1)
		return
	player.call("_toggle_crouch")
	await get_tree().physics_frame
	if not bool(player.call("_try_jump")):
		push_error("The player could not jump while standing on the ground.")
		get_tree().quit(1)
		return
	if float(player.velocity.y) <= 0.0:
		push_error("Jump did not apply upward velocity.")
		get_tree().quit(1)
		return
	player.velocity.y = 0.0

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
			push_error("Missing chapter one object or quest trigger: " + node_name)
			get_tree().quit(1)
			return
	if world.get_node("inspect_sign/PropVisuals/Village sign lettering") == null:
		push_error("The physical village sign is missing its lettering.")
		get_tree().quit(1)
		return
	if world.get_node("noise_metal_can/PropVisuals/Metal can body") == null or world.get_node("noise_broken_glass/PropVisuals/Glass shard one") == null:
		push_error("Chapter one can or broken glass physical meshes were not created.")
		get_tree().quit(1)
		return
	if world.get_node("read_grandpa_note/PropVisuals/Grandpa note paper") == null or world.get_node("hide_wardrobe_village/PropVisuals/Wardrobe left door") == null:
		push_error("Chapter one note or wardrobe physical meshes were not created.")
		get_tree().quit(1)
		return
	if world.get_node("battery_village_1/PropVisuals/Battery cell") == null:
		push_error("Chapter one battery is missing its physical mesh.")
		get_tree().quit(1)
		return
	if not (world.get_node("enter_grandpa_house") is Area3D) or not (world.get_node("search_old_yard") is Area3D):
		push_error("Chapter one walk-through quest triggers were not created as Area3D zones.")
		get_tree().quit(1)
		return
	# New house architecture must exist without replacing any quest or door nodes.
	for visual_name in ["GrandpaHouse_FrontGable", "GrandpaHouse_BackGable", "GrandpaRoof_LeftDetails", "GrandpaRoof_RightDetails", "GrandpaDoor_TransomFill", "GrandpaPorch_Canopy", "GrandpaHouse_Chimney", "GrandpaInterior_FamilyPhoto_Frame", "GrandpaInterior_LampBulb", "GrandpaInterior_CurtainLeft_0", "GrandpaInterior_CeilingBeam_0"]:
		if world.find_child(visual_name, true, false) == null:
			push_error("Grandfather house architectural detail is missing: " + visual_name)
			get_tree().quit(1)
			return
	for visual_name in ["Пустой дом_FrontGable", "Пустой дом_RoofLeftDetails", "Сарай_FrontGable", "Сарай_RoofRightDetails"]:
		if world.find_child(visual_name, true, false) == null:
			push_error("A secondary village house is missing new roof or facade geometry: " + visual_name)
			get_tree().quit(1)
			return
	for house_path in ["VillageMapExpansion/West_AbandonedHouse/House_FrontGable", "VillageMapExpansion/East_AbandonedHouse/House_FrontGable", "VillageMapExpansion/South_AbandonedHouse/House_FrontGable"]:
		if world.get_node_or_null(house_path) == null:
			push_error("An outskirts house is missing its triangular gable: " + house_path)
			get_tree().quit(1)
			return

	var grandpa_door := world.get_node("GrandpaFrontDoorPivot") as AnimatableBody3D
	var grandpa_door_sensor := world.get_node("GrandpaDoorApproachSensor") as Area3D
	if grandpa_door == null or grandpa_door_sensor == null or absf(grandpa_door.rotation.y) > 0.01:
		push_error("The grandfather house needs a closed physical door and an approach sensor.")
		get_tree().quit(1)
		return
	var grandpa_door_collision := grandpa_door.find_child("GrandpaFrontDoorCollision", true, false) as CollisionShape3D
	var grandpa_door_shape: BoxShape3D = null
	if grandpa_door_collision != null:
		grandpa_door_shape = grandpa_door_collision.shape as BoxShape3D
	if grandpa_door_shape == null or grandpa_door_shape.size.x < 1.85 or grandpa_door_shape.size.y < 2.45:
		push_error("The grandfather house door must fit its full entrance opening.")
		get_tree().quit(1)
		return
	for visual_name in ["Grandpa window glass", "Grandpa window frame top", "Grandpa window vertical mullion", "Grandpa window shutter Right Right", "Grandpa window shutter Left Left", "Grandfather door panel", "Grandfather door lower iron strap", "GrandpaPorch_Deck"]:
		if world.find_child(visual_name, true, false) == null:
			push_error("The grandfather house entrance or window detail is missing: " + visual_name)
			get_tree().quit(1)
			return

	world.get_node("hide_wardrobe_village").interact(player)
	if not player.is_hidden:
		push_error("The wardrobe does not hide the player.")
		get_tree().quit(1)
		return
	player.leave_hiding()

	world.get_node("inspect_sign").interact(player)
	if GameState.current_objective_id() != "enter_grandpa_house":
		push_error("The village sign did not unlock the house-entry objective.")
		get_tree().quit(1)
		return
	player.global_position = grandpa_door_sensor.global_position
	await get_tree().physics_frame
	await get_tree().create_timer(0.65).timeout
	if grandpa_door.rotation.y > -1.4:
		push_error("The grandfather door did not swing outward when the player approached.")
		get_tree().quit(1)
		return
	await _smoke_enter_trigger("enter_grandpa_house")
	if GameState.current_objective_id() != "read_grandpa_note":
		push_error("Walking through the grandfather house doorway did not advance the quest.")
		get_tree().quit(1)
		return
	world.get_node("read_grandpa_note").interact(player)
	await _smoke_enter_trigger("search_old_yard")
	if GameState.current_objective_id() != "meet_yuzi":
		push_error("Entering the old yard quest zone did not unlock the rescue objective.")
		get_tree().quit(1)
		return

	GameState.battery = 55.0
	var battery_pickup = world.get_node("battery_village_1")
	battery_pickup.interact(player)
	if GameState.battery < 84.0 or not battery_pickup.is_queued_for_deletion():
		push_error("The physical battery pickup did not restore charge and disappear.")
		get_tree().quit(1)
		return

	var metal_can = world.get_node("noise_metal_can")
	metal_can.interact(player)
	if not metal_can.is_queued_for_deletion():
		push_error("The metal can did not react to the interaction.")
		get_tree().quit(1)
		return

	await get_tree().physics_frame
	var stepan = world.get_node_or_null("Stepan")
	if stepan == null:
		push_error("Stepan was not created in chapter one.")
		get_tree().quit(1)
		return
	sound_director.call("play_rustle", player.global_position + Vector3(2.0, 0.0, 1.0))
	sound_director.call("play_stepan_screamer", stepan.global_position)
	trigger_scare_flash(Color(0.42, 0.008, 0.018))
	if float(stepan.get("_search_timer")) <= 0.0:
		push_error("Interacting with the metal can did not make Stepan investigate its noise.")
		get_tree().quit(1)
		return

	var broken_glass = world.get_node("noise_broken_glass")
	broken_glass.interact(player)
	if not broken_glass.is_queued_for_deletion() or GameState.last_noise_strength < 0.9:
		push_error("The broken glass did not emit a loud sound when interacted with.")
		get_tree().quit(1)
		return

	if stepan.find_child("Left empty eye socket", true, false) == null:
		push_error("Stepan is missing the empty eye sockets from the new model.")
		get_tree().quit(1)
		return
	if stepan.find_child("RightLongArm", true, false) == null:
		push_error("Stepan is missing the elongated arm model.")
		get_tree().quit(1)
		return
	if stepan.find_child("LeftLegPivot", true, false) == null or stepan.find_child("RightLegPivot", true, false) == null:
		push_error("Stepan is missing the animated leg pivots.")
		get_tree().quit(1)
		return
	if not stepan.has_method("_start_grab_scare"):
		push_error("Stepan is missing the close-range scare animation.")
		get_tree().quit(1)
		return
	var stepan_animator := stepan.get_node_or_null("AnimationPack") as TeshevleAnimationPack
	if stepan_animator == null:
		push_error("Stepan is missing the shared procedural animation pack.")
		get_tree().quit(1)
		return
	stepan.set("_search_timer", 3.0)
	stepan.velocity = Vector3(0.0, 0.0, -4.7)
	stepan.call("_process", 0.1)
	stepan_animator.call("_process", 0.1)
	var animated_leg := stepan.get_node("LeftLegPivot") as Node3D
	if absf(animated_leg.rotation.x) < 0.05:
		push_error("Stepan's stalking leg cycle did not animate.")
		get_tree().quit(1)
		return
	stepan_animator.play_action(&"attack", 0.58)
	stepan_animator.call("_process", 0.12)
	var attacking_arm := stepan.get_node("LeftLongArm") as Node3D
	if absf(attacking_arm.rotation.z) < 0.10:
		push_error("Stepan's attack animation did not spread his arms.")
		get_tree().quit(1)
		return
	if stepan.find_child("Torn football jersey", true, false) == null:
		push_error("Stepan is missing his torn football jersey.")
		get_tree().quit(1)
		return

	var bicycle = world.get_node_or_null("YuziBicycle")
	if bicycle == null or bicycle.find_child("Yuzi face", true, false) == null:
		push_error("Yuzi and the Yashcher bicycle model were not assembled.")
		get_tree().quit(1)
		return
	if bicycle.find_child("Yashcher plate", true, false) == null:
		push_error("The Yashcher bicycle plate is missing.")
		get_tree().quit(1)
		return
	if bicycle.find_child("YuziRiderPivot", true, false) == null:
		push_error("Yuzi's rider animation pivot is missing.")
		get_tree().quit(1)
		return
	if not world.has_method("begin_yuzi_departure"):
		push_error("The bicycle departure animation is missing.")
		get_tree().quit(1)
		return
	var bike_wheels: Array = world.get("_bike_wheels")
	if bike_wheels.size() != 2:
		push_error("The bicycle must have two separately animated wheels.")
		get_tree().quit(1)
		return
	world.call("begin_yuzi_departure")
	world.call("_process", 0.2)
	if absf((bike_wheels[0] as Node3D).rotation.x) < 0.1:
		push_error("The bicycle wheel spin animation did not advance.")
		get_tree().quit(1)
		return
	if not bool(world.get("_bike_departing")):
		push_error("Yuzi's departure animation did not activate.")
		get_tree().quit(1)
		return

	if GameState.current_objective_id() != "meet_yuzi" or world.get_node_or_null("meet_yuzi") == null:
		push_error("Chapter one objective chain did not reach the bicycle rescue trigger.")
		get_tree().quit(1)
		return
	await _smoke_enter_trigger("meet_yuzi")
	await get_tree().create_timer(6.5).timeout
	if GameState.chapter != 2 or world == null or player == null:
		push_error("Entering the Yuzi rescue zone did not transition into chapter two.")
		get_tree().quit(1)
		return

	# Validate chapter two, including its Forward+ environment and detailed classroom props.
	await get_tree().process_frame
	var school_environment_node := world.get_node_or_null("CinematicWorldEnvironment") as WorldEnvironment
	if school_environment_node == null or not school_environment_node.environment.volumetric_fog_enabled or not school_environment_node.environment.glow_enabled:
		push_error("The school Forward+ environment is missing volumetric fog or glow.")
		get_tree().quit(1)
		return
	if world.get_node_or_null("Stopped classroom clock") == null or world.get_node_or_null("Classroom chalkboard") == null:
		push_error("The school is missing its detailed classroom props.")
		get_tree().quit(1)
		return
	for action_id in ["find_school_key", "hide_from_stepan", "escape_school"]:
		if world.get_node_or_null(action_id) == null:
			push_error("Missing chapter two object or exit trigger: " + action_id)
			get_tree().quit(1)
			return
	if world.get_node("find_school_key/PropVisuals/Old school key ring") == null or world.get_node("hide_from_stepan/PropVisuals/School locker door") == null:
		push_error("The school key or locker is missing its physical mesh.")
		get_tree().quit(1)
		return
	if not (world.get_node("escape_school") is Area3D):
		push_error("The rear exit does not have a walk-through quest trigger.")
		get_tree().quit(1)
		return
	var school_exit_door := world.get_node("SchoolExitDoorPivot") as AnimatableBody3D
	if school_exit_door == null or absf(school_exit_door.rotation.y) > 0.01:
		push_error("The school exit door must exist and start closed.")
		get_tree().quit(1)
		return
	if world.get_node_or_null("Stepan") == null or world.get_node_or_null("Fiona") == null:
		push_error("Chapter two enemies were not created.")
		get_tree().quit(1)
		return
	var fiona_capsule := world.get_node("Fiona/CollisionShape3D").shape as CapsuleShape3D
	if fiona_capsule == null or fiona_capsule.height < 1.9:
		push_error("Fiona's interactable body collider does not reach her face.")
		get_tree().quit(1)
		return
	var fiona_character = world.get_node("Fiona")
	var fiona_animator := fiona_character.get_node_or_null("AnimationPack") as TeshevleAnimationPack
	for pivot_name in ["FionaBMWVehicle", "BMWBodySuspensionPivot", "FionaBodyPivot", "FionaHeadPivot", "FionaLeftArmPivot", "FionaRightArmPivot", "FionaLeftLegPivot", "FionaRightLegPivot", "BMW_SteeringWheel", "BMW_FrontLeftWheelPivot", "BMW_FrontRightWheelPivot", "BMW_RearLeftWheelPivot", "BMW_RearRightWheelPivot"]:
		if fiona_character.find_child(pivot_name, true, false) == null:
			push_error("Fiona's BMW or seated driver rig is missing: " + pivot_name)
			get_tree().quit(1)
			return
	var bmw_root := fiona_character.get_node_or_null("FionaBMWVehicle") as Node3D
	var fiona_body_pivot := fiona_character.find_child("FionaBodyPivot", true, false) as Node3D
	if bmw_root == null or fiona_body_pivot == null or fiona_body_pivot.get_parent().name != "BMWBodySuspensionPivot":
		push_error("Fiona must be seated inside the BMW cabin, not standing beside it.")
		get_tree().quit(1)
		return
	var front_left_wheel := fiona_character.find_child("BMW_FrontLeftWheelPivot", true, false) as Node3D
	fiona_character.rotation.y = 0.0
	fiona_character.velocity = Vector3(0.0, 0.0, -4.0)
	fiona_character.set("_target_steering", 0.35)
	fiona_character.call("_process", 0.1)
	var steering_root := fiona_character.find_child("BMW_SteeringWheel", true, false) as Node3D
	if absf(front_left_wheel.rotation.x) < 0.1:
		push_error("The BMW wheels did not rotate when Fiona drove forward.")
		get_tree().quit(1)
		return
	if absf(front_left_wheel.rotation.y) < 0.05 or steering_root == null or absf(steering_root.rotation.z) < 0.05:
		push_error("The BMW steering wheel or front wheels did not respond to steering input.")
		get_tree().quit(1)
		return
	fiona_character.velocity = Vector3.ZERO
	fiona_character.set("_target_steering", 0.0)
	if fiona_animator == null:
		push_error("Fiona is missing the shared procedural animation pack.")
		get_tree().quit(1)
		return
	world.get_node("find_school_key").interact(player)
	if GameState.current_objective_id() != "hide_from_stepan":
		push_error("Chapter two did not advance to the hiding objective after finding the key.")
		get_tree().quit(1)
		return
	world.get_node("hide_from_stepan").interact(player)
	if not player.is_hidden:
		push_error("Chapter two hiding spot did not hide the player.")
		get_tree().quit(1)
		return
	player.call("_process", 3.1)
	if GameState.current_objective_id() != "meet_fiona":
		push_error("Waiting in the chapter two hiding spot did not complete the objective.")
		get_tree().quit(1)
		return
	player.leave_hiding()
	fiona_animator.play_action(&"scream", 0.78)
	fiona_animator.call("_process", 0.12)
	var fiona_left_arm := fiona_character.find_child("FionaLeftArmPivot", true, false) as Node3D
	if absf(fiona_left_arm.rotation.z) < 0.05:
		push_error("Fiona's scream animation did not move her arm pivots.")
		get_tree().quit(1)
		return
	sound_director.call("play_fiona_screamer", fiona_character.global_position)
	trigger_scare_flash(Color(0.18, 0.015, 0.12))
	if not fiona_character.has_method("interact"):
		push_error("Fiona is not directly interactable as a character.")
		get_tree().quit(1)
		return
	fiona_character.interact(player)
	if GameState.current_objective_id() != "escape_school":
		push_error("Chapter two did not advance to the escape objective after meeting Fiona.")
		get_tree().quit(1)
		return
	await get_tree().create_timer(1.3).timeout
	if school_exit_door.rotation.y < 1.4:
		push_error("Fiona did not open the physical school exit door.")
		get_tree().quit(1)
		return
	await _smoke_enter_trigger("escape_school")
	await get_tree().create_timer(3.4).timeout
	if GameState.chapter != 3 or world == null or player == null:
		push_error("The chapter two exit did not transition into chapter three.")
		get_tree().quit(1)
		return

	# Validate chapter three reflections, hospital props and local fog.
	await get_tree().process_frame
	var hospital_environment_node := world.get_node_or_null("CinematicWorldEnvironment") as WorldEnvironment
	if hospital_environment_node == null or not hospital_environment_node.environment.ssr_enabled or not hospital_environment_node.environment.volumetric_fog_enabled:
		push_error("The hospital Forward+ environment is missing reflections or volumetric fog.")
		get_tree().quit(1)
		return
	if world.get_node_or_null("Nurse station monitor") == null or world.get_node_or_null("IV fluid bag") == null or get_tree().get_nodes_in_group("localized_fog").size() < 2:
		push_error("The hospital is missing its detailed medical props or corridor fog.")
		get_tree().quit(1)
		return
	for action_id in ["leave_ward", "follow_grandpa_phantom", "find_pig_record", "reach_yuzi_phantom", "open_archive"]:
		if world.get_node_or_null(action_id) == null:
			push_error("Missing chapter three object or quest trigger: " + action_id)
			get_tree().quit(1)
			return
	if world.get_node("find_pig_record/PropVisuals/Pig record folder") == null or world.get_node("open_archive/PropVisuals/ArchiveDoorPivot") == null:
		push_error("Hospital record or animated archive door model is missing.")
		get_tree().quit(1)
		return
	var archive_door := world.get_node("open_archive/PropVisuals/ArchiveDoorPivot") as Node3D
	if archive_door == null or absf(archive_door.rotation.y) > 0.01:
		push_error("The archive door should begin closed.")
		get_tree().quit(1)
		return
	var hospital_phantoms := get_tree().get_nodes_in_group("hospital_phantoms")
	if hospital_phantoms.size() != 4:
		push_error("Chapter three must create all four hospital phantoms.")
		get_tree().quit(1)
		return
	var human_phantom := hospital_phantoms[0] as Node3D
	var phantom_animator: TeshevleAnimationPack = null
	var phantom_body: Node3D = null
	if human_phantom != null:
		phantom_animator = human_phantom.get_node_or_null("AnimationPack") as TeshevleAnimationPack
		phantom_body = human_phantom.get_node_or_null("PhantomBody") as Node3D
	if human_phantom == null or phantom_animator == null or phantom_body == null:
		push_error("Hospital phantoms are missing the shared floating animation component or rig.")
		get_tree().quit(1)
		return
	var phantom_rest_height := phantom_body.position.y
	phantom_animator.call("_process", 0.15)
	if absf(phantom_body.position.y - phantom_rest_height) < 0.001:
		push_error("The hospital phantom float animation did not advance.")
		get_tree().quit(1)
		return
	await _smoke_enter_trigger("leave_ward")
	await _smoke_enter_trigger("follow_grandpa_phantom")
	var record_folder = world.get_node("find_pig_record")
	record_folder.interact(player)
	if not record_folder.is_queued_for_deletion():
		push_error("The medical record did not disappear after being collected.")
		get_tree().quit(1)
		return
	await _smoke_enter_trigger("reach_yuzi_phantom")
	world.get_node("open_archive").interact(player)
	await get_tree().create_timer(1.25).timeout
	if archive_door.rotation.y > -1.4:
		push_error("The archive door did not swing open after interaction.")
		get_tree().quit(1)
		return
	if not GameState.is_chapter_complete():
		push_error("Chapter three objective chain did not complete.")
		get_tree().quit(1)
		return

	print("TESHEVLE_FULL_PROJECT_SMOKE_TEST_OK")
	get_tree().quit(0)

func _show_journal() -> void:
	_remove_overlay()
	overlay_layer = CanvasLayer.new()
	overlay_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(overlay_layer)

	var background := ColorRect.new()
	background.color = Color(0.01, 0.015, 0.02, 0.93)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay_layer.add_child(background)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay_layer.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(700, 470)
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	panel.add_child(column)
	var title := Label.new()
	title.text = "ЖУРНАЛ ВЛАДА"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	column.add_child(title)
	var entries := Label.new()
	entries.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	entries.custom_minimum_size = Vector2(620, 300)
	var journal_text := ""
	for entry in GameState.journal:
		journal_text += str(entry) + "\n\n"
	entries.text = "Пока нет найденных записей." if journal_text.is_empty() else journal_text
	column.add_child(entries)
	_add_menu_button(column, "ЗАКРЫТЬ ЖУРНАЛ", _resume_game)

func _show_ending() -> void:
	running = false
	hud_layer.visible = false
	if not _running_smoke_test:
		get_tree().paused = true
	_remove_overlay()
	overlay_layer = CanvasLayer.new()
	overlay_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(overlay_layer)
	var background := ColorRect.new()
	background.color = Color(0.01, 0.015, 0.02, 0.96)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay_layer.add_child(background)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay_layer.add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	center.add_child(column)
	var title := Label.new()
	title.text = "ТЕШЕВЛЕ"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 38)
	column.add_child(title)
	var ending := Label.new()
	ending.text = "Конец первой истории.\nВ архиве осталось ещё одно дело без подписи."
	ending.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ending.add_theme_font_size_override("font_size", 18)
	column.add_child(ending)
	_add_menu_button(column, "В ГЛАВНОЕ МЕНЮ", _quit_to_menu)

func _resume_game() -> void:
	get_tree().paused = false
	_remove_overlay()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _save_game() -> void:
	GameState.save_game()
	GameState.show_message("Сохранение создано.")
	get_tree().paused = false
	_remove_overlay()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _quit_to_menu() -> void:
	GameState.save_game()
	get_tree().paused = false
	running = false
	hud_layer.visible = false
	if world != null:
		remove_child(world)
		world.queue_free()
		world = null
	if player != null:
		player.remove_from_group("player")
		remove_child(player)
		player.queue_free()
		player = null
	_show_main_menu()

func _remove_overlay() -> void:
	if overlay_layer != null and is_instance_valid(overlay_layer):
		overlay_layer.queue_free()
	overlay_layer = null

func player_caught() -> void:
	if caught_lock or player == null or world == null:
		return
	caught_lock = true
	var caught_player = player
	caught_player.controls_locked = true
	caught_player.velocity = Vector3.ZERO
	caught_player.is_hidden = false
	caught_player.noise_level = 0.0
	caught_player.movement_state = "ТИХО"
	caught_player._jump_key_was_down = false
	if caught_player.crouching:
		caught_player.crouching = false
		caught_player.call("_apply_stance")
	GameState.show_message("Степан услышал тебя. Ты вернулся к последней точке.")
	caught_player.global_position = world.player_spawn + Vector3(0, 0, 1.5)
	await get_tree().create_timer(2.0).timeout
	if is_instance_valid(caught_player):
		caught_player.controls_locked = false
	caught_lock = false
