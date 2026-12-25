extends Node

signal objective_updated(text: String)
signal battery_updated(value: float, enabled: bool)
signal message_updated(text: String)
signal hint_updated(text: String)
signal chapter_finished(chapter_number: int)
signal noise_emitted(position: Vector3, strength: float, source: String)

const SAVE_PATH := "user://teshevle_save.json"

const CHAPTERS := {
	1: {
		"title": "ЧАСТЬ I — ПРОЛОГ: ТЕШЕВЛЕ",
		"objectives": [
			{"id": "inspect_sign", "text": "Осмотрите старый указатель на въезде в Тешевле."},
			{"id": "enter_grandpa_house", "text": "Найдите дом покойного деда и осмотрите его."},
			{"id": "read_grandpa_note", "text": "Прочитайте записку деда. В ней есть странное предупреждение."},
			{"id": "search_old_yard", "text": "Проверьте заброшенный двор. Не шумите: кто-то прислушивается."},
			{"id": "meet_yuzi", "text": "Доберитесь до бабушки Юзи и её велосипеда «Ящер»."}
		]
	},
	2: {
		"title": "ЧАСТЬ II — СТАРАЯ ШКОЛА",
		"objectives": [
			{"id": "find_school_key", "text": "Обыщите класс и найдите ключ от бокового выхода."},
			{"id": "hide_from_stepan", "text": "Переждите Степана в укрытии. Он ориентируется на слух."},
			{"id": "meet_fiona", "text": "Разберитесь, кто такая Фиона и почему она приехала на игрушечной BMW."},
			{"id": "escape_school", "text": "Откройте задний выход и сбегите из школы."}
		]
	},
	3: {
		"title": "ЧАСТЬ III — ПАЛАТА",
		"objectives": [
			{"id": "leave_ward", "text": "Встаньте с койки и выберитесь из палаты."},
			{"id": "follow_grandpa_phantom", "text": "Проследуйте за фантомом деда и выслушайте его."},
			{"id": "find_pig_record", "text": "Найдите медицинскую запись рядом с фантомом свиньи."},
			{"id": "reach_yuzi_phantom", "text": "Дойдите до конца коридора. Фантом бабушки пытается что-то показать."},
			{"id": "open_archive", "text": "Откройте архив и узнайте, что связывает Тешевле с больницей."}
		]
	}
}

var chapter: int = 1
var objective_index: int = 0
var battery: float = 100.0
var flashlight_on: bool = true
var collected_items: Array = []
var journal: Array = []
var saved_player_position: Vector3 = Vector3.ZERO
var last_noise_position: Vector3 = Vector3.ZERO
var last_noise_strength: float = 0.0
var last_noise_source: String = ""
var _hint := ""
var _battery_timer := 0.0

func _ready() -> void:
	load_game()

func reset_progress() -> void:
	chapter = 1
	objective_index = 0
	battery = 100.0
	flashlight_on = true
	collected_items.clear()
	journal.clear()
	last_noise_position = Vector3.ZERO
	last_noise_strength = 0.0
	last_noise_source = ""
	saved_player_position = Vector3.ZERO
	save_game(false)
	_emit_state()

func begin_chapter(chapter_number: int) -> void:
	chapter = clampi(chapter_number, 1, 3)
	objective_index = 0
	last_noise_position = Vector3.ZERO
	last_noise_strength = 0.0
	last_noise_source = ""
	saved_player_position = Vector3.ZERO
	save_game(false)
	objective_updated.emit(current_objective_text())
	show_message(chapter_title())

func chapter_title() -> String:
	return str(CHAPTERS.get(chapter, {}).get("title", "ТЕШЕВЛЕ"))

func current_objective_text() -> String:
	var objectives: Array = CHAPTERS.get(chapter, {}).get("objectives", [])
	if objective_index >= objectives.size():
		return "Глава завершена."
	return str(objectives[objective_index].get("text", ""))

func current_objective_id() -> String:
	var objectives: Array = CHAPTERS.get(chapter, {}).get("objectives", [])
	if objective_index >= objectives.size():
		return ""
	return str(objectives[objective_index].get("id", ""))

func is_chapter_complete() -> bool:
	return objective_index >= CHAPTERS.get(chapter, {}).get("objectives", []).size()

func complete_action(action_id: String) -> bool:
	if action_id != current_objective_id():
		show_message("Сейчас это не поможет. Текущая цель: " + current_objective_text())
		return false

	objective_index += 1
	save_game()
	if objective_index >= CHAPTERS.get(chapter, {}).get("objectives", []).size():
		show_message("Глава завершена: " + chapter_title())
		chapter_finished.emit(chapter)
	else:
		show_message("Цель выполнена.")
		objective_updated.emit(current_objective_text())
	return true

func emit_noise(source_position: Vector3, strength: float, source: String) -> void:
	last_noise_position = source_position
	last_noise_strength = clampf(strength, 0.0, 1.0)
	last_noise_source = source
	noise_emitted.emit(last_noise_position, last_noise_strength, last_noise_source)

func collect_battery(item_id: String, amount: float = 30.0) -> void:
	if collected_items.has(item_id):
		show_message("Здесь уже пусто.")
		return
	collected_items.append(item_id)
	battery = clampf(battery + amount, 0.0, 100.0)
	battery_updated.emit(battery, flashlight_on)
	show_message("Найдена батарейка: заряд фонарика +" + str(int(amount)) + "%.")
	save_game()

func collect_note(note_id: String, note_text: String) -> void:
	if not journal.has(note_id):
		journal.append(note_id + ": " + note_text)
		show_message("Запись добавлена в журнал.")
		save_game()

func toggle_flashlight() -> void:
	if battery <= 0.0:
		flashlight_on = false
		show_message("Батарея фонарика разряжена. Найдите батарейку.")
	else:
		flashlight_on = not flashlight_on
	battery_updated.emit(battery, flashlight_on)

func drain_battery(delta: float) -> void:
	if not flashlight_on or battery <= 0.0:
		return
	battery = maxf(0.0, battery - delta * 0.14)
	_battery_timer += delta
	if _battery_timer >= 0.25:
		_battery_timer = 0.0
		battery_updated.emit(battery, flashlight_on)
	if battery <= 0.0:
		flashlight_on = false
		show_message("Фонарик погас. Батарея разряжена.")
		battery_updated.emit(battery, false)
		save_game()

func save_game(capture_position: bool = true) -> void:
	if capture_position:
		var player = get_tree().get_first_node_in_group("player")
		if player != null:
			saved_player_position = player.global_position

	var data := {
		"chapter": chapter,
		"objective_index": objective_index,
		"battery": battery,
		"flashlight_on": flashlight_on,
		"collected_items": collected_items,
		"journal": journal,
		"player_position": [saved_player_position.x, saved_player_position.y, saved_player_position.z]
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(data, "\t"))

func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return false
	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return false

	chapter = clampi(int(parsed.get("chapter", 1)), 1, 3)
	var objectives: Array = CHAPTERS.get(chapter, {}).get("objectives", [])
	objective_index = clampi(int(parsed.get("objective_index", 0)), 0, objectives.size())
	battery = clampf(float(parsed.get("battery", 100.0)), 0.0, 100.0)
	flashlight_on = bool(parsed.get("flashlight_on", true)) and battery > 0.0
	var saved_items = parsed.get("collected_items", [])
	collected_items = saved_items if saved_items is Array else []
	var saved_journal = parsed.get("journal", [])
	journal = saved_journal if saved_journal is Array else []
	var position_data = parsed.get("player_position", [])
	if position_data is Array and position_data.size() == 3:
		saved_player_position = Vector3(float(position_data[0]), float(position_data[1]), float(position_data[2]))
	else:
		saved_player_position = Vector3.ZERO
	_emit_state()
	objective_updated.emit(current_objective_text())
	return true

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func show_message(text: String) -> void:
	message_updated.emit(text)

func set_hint(text: String) -> void:
	if _hint == text:
		return
	_hint = text
	hint_updated.emit(text)

func _emit_state() -> void:
	battery_updated.emit(battery, flashlight_on)
	objective_updated.emit(current_objective_text())
