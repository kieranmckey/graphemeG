## main_menu.gd
## Main menu scene.
extends Node2D

@onready var _play_btn: Button = $UI/PlayButton
@onready var _level_select: OptionButton = $UI/LevelSelect
@onready var _difficulty_select: OptionButton = $UI/DifficultySelect
@onready var _progress_label: Label = $UI/ProgressLabel
@onready var _player_name: LineEdit = $UI/PlayerName
@onready var _leaderboard_list: ItemList = $UI/LeaderboardList
@onready var _leaderboard_status: Label = $UI/LeaderboardStatus

func _ready() -> void:
	_play_btn.pressed.connect(_start_game)
	_level_select.item_selected.connect(_on_level_selected)
	_player_name.text = Leveller.leaderboard.player_name
	_player_name.text_changed.connect(_on_player_name_changed)
	for index in Leveller.DIFFICULTY_NAMES.size():
		_difficulty_select.add_item(Leveller.DIFFICULTY_NAMES[index], index)
	_difficulty_select.select(Leveller.selected_difficulty)
	_difficulty_select.item_selected.connect(_on_difficulty_selected)
	_build_level_options()

func _build_level_options() -> void:
	var level_count := Leveller.get_level_count()
	if level_count == 0:
		push_error("MainMenu: no levels are configured")
		_play_btn.disabled = true
		return

	for index in level_count:
		var shape_name := Leveller.get_level_shape(index)
		var display_name := shape_name.trim_prefix("shape_").replace("_", " ").to_upper()
		var unlocked := Leveller.is_level_unlocked(index)
		var status := " (DONE)" if Leveller.is_level_completed(index) else \
			(" (LOCKED)" if not unlocked else "")
		_level_select.add_item("LEVEL %02d - %s%s" % [index + 1, display_name, status], index)
		_level_select.set_item_disabled(index, not unlocked)

	_level_select.select(Leveller.get_continue_level())
	_update_menu_state()

func _on_level_selected(_index: int) -> void:
	_update_menu_state()

func _on_difficulty_selected(index: int) -> void:
	Leveller.set_difficulty(_difficulty_select.get_item_id(index))
	_update_menu_state()

func _on_player_name_changed(_text: String) -> void:
	_update_menu_state()

func _update_menu_state() -> void:
	_progress_label.text = "%d / %d LEVELS COMPLETE" % [
		Leveller.get_completed_level_count(), Leveller.get_level_count()]
	_play_btn.text = "CONTINUE" if \
		_level_select.get_selected_id() == Leveller.get_continue_level() else "PLAY LEVEL"
	_play_btn.disabled = _player_name.text.strip_edges().is_empty()
	_update_leaderboard()

func _update_leaderboard() -> void:
	_leaderboard_list.clear()
	_leaderboard_status.text = ""
	if not Leveller.leaderboard.is_available():
		_leaderboard_status.text = "Leaderboard data could not be loaded."
		return
	if _player_name.text.strip_edges().is_empty():
		_leaderboard_status.text = "Enter a player name to play."
	elif not OS.is_userfs_persistent():
		_leaderboard_status.text = "Local storage is unavailable; results may not persist."
	var results: Array = Leveller.leaderboard.get_results(
		_level_select.get_selected_id(), Leveller.selected_difficulty)
	if results.is_empty():
		_leaderboard_list.add_item("No results for this level and difficulty yet.")
		return
	for index in range(results.size()):
		var result: Dictionary = results[index]
		var seconds: int = result["elapsed_msec"] / 1000
		_leaderboard_list.add_item("%d. %s  -  %d moves  -  %02d:%02d.%03d" % [
			index + 1, result["name"], result["moves"], seconds / 60,
			seconds % 60, result["elapsed_msec"] % 1000])

func _start_game() -> void:
	var error: Error = Leveller.leaderboard.set_player_name(_player_name.text)
	Leveller.leaderboard_notice = ""
	if error != OK:
		Leveller.leaderboard_notice = "Leaderboard unavailable (error %d)." % error
	elif not OS.is_userfs_persistent():
		Leveller.leaderboard_notice = "Local results may not persist."
	Leveller.level = _level_select.get_selected_id()
	get_tree().change_scene_to_file("res://scenes/game_level.tscn")
