extends Area3D
class_name TeshevleInteractable

var action_id := ""
var prompt_text := "Осмотреть"
var note_text := ""

func interact(actor: Node = null) -> void:
	if action_id.begins_with("battery_"):
		GameState.collect_battery(action_id, 30.0)
		queue_free()
		return

	if action_id.begins_with("noise_"):
		if GameState.collected_items.has(action_id):
			GameState.show_message("Предмет уже использован.")
			return
		GameState.collected_items.append(action_id)
		GameState.emit_noise(global_position, 1.0, prompt_text)
		GameState.show_message("Грохот разнёсся по улице. Кажется, Степан услышал.")
		GameState.save_game()
		queue_free()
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
			queue_free()
			return
		"find_pig_record":
			GameState.collect_note("Медицинская запись", "В журнале повторяется одно слово: ТЕШЕВЛЕ.")
			queue_free()
		"open_archive":
			await _open_archive_door()
			GameState.collect_note("Архив Тешевле", "В папке указано, что Влад числился пациентом этой больницы задолго до приезда в деревню.")
			GameState.show_message("Тяжёлая дверь архива медленно открывается.")
		GameState.complete_action(action_id)

func _open_archive_door() -> void:
	var pivot := get_node_or_null("PropVisuals/ArchiveDoorPivot") as Node3D
	if pivot == null:
		return
	var door_tween := create_tween()
	door_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	door_tween.tween_property(pivot, "rotation", Vector3(0, -PI * 0.48, 0), 1.1)
	await door_tween.finished
