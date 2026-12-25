extends StaticBody3D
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
		"enter_grandpa_house":
			GameState.collect_note("Фотография деда", "На снимке дед стоит у дома в Тешевле. На обороте дата и короткая надпись: «Я обещал вернуться».")
		"read_grandpa_note":
			GameState.collect_note("Записка деда", "Не верь тишине. В Тешевле тебя услышат раньше, чем увидят. Если услышишь три удара — не отвечай.")
		"search_old_yard":
			GameState.collect_note("Следы во дворе", "Следы босых ног обрываются у забора. Рядом валяется раздавленная жестяная банка.")
		"find_school_key":
			GameState.collect_note("Ключ от школы", "На старом ключе нацарапано: «Не выходи через главный вход».")
		"find_pig_record":
			GameState.collect_note("Медицинская запись", "В журнале повторяется одно слово: ТЕШЕВЛЕ.")

	GameState.complete_action(action_id)
