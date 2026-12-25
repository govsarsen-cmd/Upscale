extends Area3D

var action_id: String = ""
var prompt_text: String = "Осмотреть"
var note_text: String = ""
var _consumed: bool = false

func interact(actor: Node = null) -> void:
	if _consumed:
		return

	if action_id == "read_house_note":
		GameState.collect_note(prompt_text, note_text)
		_consume()
		return

	if action_id.begins_with("battery_"):
		GameState.collect_battery(action_id, 30.0)
		_consume()
		return

	if action_id.begins_with("noise_"):
		if GameState.collected_items.has(action_id):
			GameState.show_message("Предмет уже использован.")
			return
		GameState.collected_items.append(action_id)
		GameState.emit_noise(global_position, 1.0, prompt_text)
		GameState.show_message("Грохот разнёсся по улице. Кажется, Степан услышал.")
		GameState.save_game()
		_consume()
		return

	if action_id.begins_with("hide_"):
		if actor != null and actor.has_method("enter_hiding"):
			actor.enter_hiding()
		return

	match action_id:
		"inspect_sign":
			GameState.collect_note("Указатель Тешевле", "На обратной стороне краской написано: «Не кричи. Здесь звук идёт дальше дороги».")
		"read_grandpa_note":
			GameState.collect_note("Записка деда", "Не верь тишине. В Тешевле тебя услышат раньше, чем увидят. Если услышишь три удара — не отвечай.")
		"find_school_key":
			GameState.collect_note("Ключ от школы", "На старом ключе нацарапано: «Не выходи через главный вход».")
			GameState.complete_action(action_id)
			_consume()
			return
		"find_pig_record":
			GameState.collect_note("Медицинская запись", "В журнале повторяется одно слово: ТЕШЕВЛЕ.")
			GameState.complete_action(action_id)
			_consume()
			return
		"open_archive":
			_begin_archive_open()
			return

	GameState.complete_action(action_id)

func _consume() -> void:
	_consumed = true
	queue_free()

func _begin_archive_open() -> void:
	var pivot: Node3D = get_node_or_null("PropVisuals/ArchiveDoorPivot") as Node3D
	if pivot == null:
		GameState.show_message("Дверь архива заперта и не поддаётся.")
		return

	var door_tween: Tween = create_tween()
	door_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	door_tween.tween_property(pivot, "rotation", Vector3(0, -PI * 0.48, 0), 1.1)
	door_tween.finished.connect(_finish_archive_open)

func _finish_archive_open() -> void:
	if not is_inside_tree():
		return
	GameState.collect_note("Архив Тешевле", "В папке указано, что Влад числился пациентом этой больницы задолго до приезда в деревню.")
	GameState.show_message("Тяжёлая дверь архива медленно открывается.")
	GameState.complete_action("open_archive")
