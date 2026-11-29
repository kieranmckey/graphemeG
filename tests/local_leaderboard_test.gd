extends Node

const Leaderboard = preload("res://scripts/local_leaderboard.gd")
const TEST_PATH := "user://local_leaderboard_test.cfg"

var _failures := 0

func _ready() -> void:
	call_deferred("_run")

func _expect(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		_failures += 1

func _run() -> void:
	if FileAccess.file_exists(TEST_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
	var board = Leaderboard.new(TEST_PATH)
	_expect(board.is_available() and board.get_results(0, Constants.PieceDifficulty.EASY).is_empty(),
		"A new leaderboard should be empty")
	_expect(board.set_player_name("  Alex  ") == OK, "Player name should save")
	for moves in range(12, 0, -1):
		_expect(board.record_result(0, Constants.PieceDifficulty.EASY, moves, 30000) == OK,
			"Result should save")
	_expect(board.record_result(0, Constants.PieceDifficulty.EASY, 1, 20000) == OK,
		"Tie-break result should save")
	_expect(board.record_result(0, Constants.PieceDifficulty.HARD, 20, 60000) == OK,
		"Another difficulty should save independently")
	_expect(board.record_result(1, Constants.PieceDifficulty.EASY, 30, 90000) == OK,
		"Another level should save independently")

	var results: Array = board.get_results(0, Constants.PieceDifficulty.EASY)
	_expect(results.size() == 10, "A board must retain only its best ten results")
	_expect(results[0]["moves"] == 1 and results[0]["elapsed_msec"] == 20000 and \
		results[1]["moves"] == 1 and results[1]["elapsed_msec"] == 30000,
		"Rank by moves first, then elapsed time")
	_expect(results[9]["moves"] == 9, "Results outside the top ten must be discarded")
	results[0]["name"] = "Changed"
	_expect(board.get_results(0, Constants.PieceDifficulty.EASY)[0]["name"] == "Alex",
		"Reading a board must not mutate stored results")

	var reloaded = Leaderboard.new(TEST_PATH)
	_expect(reloaded.player_name == "Alex", "Player name must persist")
	_expect(reloaded.get_results(0, Constants.PieceDifficulty.EASY).size() == 10,
		"Top results must persist")
	_expect(reloaded.get_results(0, Constants.PieceDifficulty.HARD).size() == 1 and \
		reloaded.get_results(1, Constants.PieceDifficulty.EASY).size() == 1 and \
		reloaded.get_results(1, Constants.PieceDifficulty.HARD).is_empty(),
		"Levels and difficulties must have separate boards")

	var previous = Leveller.leaderboard
	Leveller.leaderboard = reloaded
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	get_tree().root.add_child(menu)
	menu._level_select.select(0)
	menu._difficulty_select.select(Constants.PieceDifficulty.EASY)
	Leveller.selected_difficulty = Constants.PieceDifficulty.EASY
	menu._update_menu_state()
	_expect(menu._player_name.text == "Alex" and menu._leaderboard_list.item_count == 10,
		"The menu must show the saved name and selected board")
	_expect(menu._leaderboard_list.get_item_text(0).contains("Alex") and \
		menu._leaderboard_list.get_item_text(0).contains("00:20.000"),
		"The menu must display the best result and precise time")
	menu._difficulty_select.select(Constants.PieceDifficulty.HARD)
	menu._on_difficulty_selected(Constants.PieceDifficulty.HARD)
	_expect(menu._leaderboard_list.item_count == 1 and \
		menu._leaderboard_list.get_item_text(0).contains("20 moves"),
		"Changing difficulty must refresh the visible board")
	menu._player_name.text = "   "
	menu._on_player_name_changed(menu._player_name.text)
	_expect(menu._play_btn.disabled, "A blank player name must not start a game")
	menu.queue_free()
	Leveller.leaderboard = previous
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
	if _failures == 0:
		print("Local leaderboard tests passed")
	get_tree().quit(1 if _failures else 0)
