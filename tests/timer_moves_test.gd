extends Node

var _failures := 0

func _ready() -> void:
	call_deferred("_run")

func _expect(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		_failures += 1

func _run() -> void:
	var test_path := "user://timer_moves_leaderboard_test.cfg"
	if FileAccess.file_exists(test_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	var previous_leaderboard = Leveller.leaderboard
	Leveller.leaderboard = Leveller.LocalLeaderboard.new(test_path)
	Leveller.leaderboard.set_player_name("Tester")
	var game = load("res://scenes/game_level.tscn").instantiate()
	get_tree().root.add_child(game)
	game.set_process(false)
	var hud: HUD = game.get_node("HUD")
	_expect(game._moves == 0 and hud._progress_label.text == "TIME 00:00   MOVES 0",
		"Each level should start at zero time and moves")
	game._update_elapsed_time(game._start_ticks_msec + 65000)
	_expect(hud._progress_label.text == "TIME 01:05   MOVES 0",
		"Elapsed time should be displayed in minutes and seconds")
	game._start_ticks_msec = Time.get_ticks_msec()
	game._update_elapsed_time(game._start_ticks_msec)

	var grid: Grid = game.get_node("Grid")
	grid.build({"cells": [[0, 0], [0, 1]]}, Vector2(100, 100))
	game._piece_to_solution.clear()
	var dot: PieceShape
	for shape in PieceShape.load_library():
		if shape.id == "dot":
			dot = shape
			break
	var piece_scene := load("res://scenes/components/grapheme.tscn") as PackedScene
	var a: Grapheme = piece_scene.instantiate()
	var t: Grapheme = piece_scene.instantiate()
	a.setup(dot, 0, ["a"])
	t.setup(dot, 0, ["t"])
	game.add_child(a)
	game.add_child(t)
	game._piece_tray.load_pieces([a, t])
	game._piece_to_solution[a] = {"cells": [Vector2i(0, 0)], "letters": ["a"]}
	game._piece_to_solution[t] = {"cells": [Vector2i(0, 1)], "letters": ["t"]}

	game._begin_drag(a, a.global_position)
	a.global_position = Vector2(2000, 2000)
	game._end_drag()
	_expect(game._moves == 0, "An unsuccessful drop must not count as a move")

	game._begin_drag(a, a.global_position)
	a.global_position = grid.get_tile(0, 0).global_position
	game._end_drag()
	_expect(game._moves == 1, "A successful placement should count once")
	game._tap_piece(a)
	_expect(game._moves == 1, "Rotating a placed piece must not count as a placement")
	_expect(Leveller.leaderboard.get_results(Leveller.level, Leveller.selected_difficulty).is_empty(),
		"Unfinished games must not be recorded")
	game._begin_drag(a, a.global_position)
	a.global_position = grid.get_tile(0, 0).global_position
	game._end_drag()
	_expect(game._moves == 2, "A successful re-drop should count as a placement")

	game._begin_drag(t, t.global_position)
	t.global_position = grid.get_tile(0, 1).global_position
	game._end_drag()
	_expect(game._level_over and game._moves == 3,
		"The winning placement must be counted before the level completes")
	_expect(hud._progress_label.text.ends_with("MOVES 3"),
		"The HUD should display the final move count")
	var results: Array = Leveller.leaderboard.get_results(Leveller.level, Leveller.selected_difficulty)
	_expect(results.size() == 1 and results[0]["name"] == "Tester" and \
		results[0]["moves"] == 3 and results[0]["elapsed_msec"] == game._elapsed_msec,
		"Winning should save the final player, move count and time")
	game._on_words_validated(true, [])
	_expect(Leveller.leaderboard.get_results(Leveller.level, Leveller.selected_difficulty).size() == 1,
		"A completed game must not be recorded twice")
	var finished_time: int = game._elapsed_msec
	game._start_ticks_msec -= 10000
	game._process(1.0)
	_expect(game._elapsed_msec == finished_time, "The timer must stop after completion")

	game.queue_free()
	Leveller.leaderboard = previous_leaderboard
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	if _failures == 0:
		print("Timer and moves tests passed")
	get_tree().quit(1 if _failures else 0)
