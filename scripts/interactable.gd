extends StaticBody3D
class_name TeshevleInteractable

var action_id := ""
var prompt_text := "Осмотреть"
var note_text := ""

func interact(_actor: Node = null) -> void:
	if action_id.begins_with("battery_"):
		GameState.collect_battery(action_id, 30.0)
		queue_free()
		return

	if action_id == "read_grandpa_note":
		GameState.collect_note("Записка деда", "Не верь тишине. В Тешевле тебя услышат раньше, чем увидят.")
	if action_id == "find_school_key":
		GameState.collect_note("Ключ от школы", "На старом ключе нацарапано: «Не выходи через главный вход».")
	if action_id == "find_pig_record":
		GameState.collect_note("Медицинская запись", "В журнале повторяется одно слово: ТЕШЕВЛЕ.")
	GameState.complete_action(action_id)
