extends RefCounted

const MAX_RESULTS := 10
const MAX_NAME_LENGTH := 16
const DEFAULT_PATH := "user://leaderboards.cfg"

var player_name: String = "Player"
var _path: String
var _boards: Dictionary = {}
var _load_error: Error = OK

func _init(path: String = DEFAULT_PATH) -> void:
	_path = path
	var config := ConfigFile.new()
	var error := config.load(_path)
	if error == ERR_FILE_NOT_FOUND:
		return
	if error != OK:
		_load_error = error
		push_error("Leaderboard: cannot load results (error %d)" % error)
		return

	var saved_name = config.get_value("leaderboard", "player_name", "Player")
	var saved_boards = config.get_value("leaderboard", "boards", {})
	if not saved_name is String or not _valid_name(saved_name) or not saved_boards is Dictionary:
		_load_error = ERR_FILE_CORRUPT
		push_error("Leaderboard: invalid saved data")
		return
	for board in saved_boards.values():
		if not board is Array or board.size() > MAX_RESULTS:
			_load_error = ERR_FILE_CORRUPT
			push_error("Leaderboard: invalid saved board")
			return
		for entry in board:
			if not _valid_entry(entry):
				_load_error = ERR_FILE_CORRUPT
				push_error("Leaderboard: invalid saved result")
				return
	player_name = saved_name
	_boards = saved_boards

func is_available() -> bool:
	return _load_error == OK

func set_player_name(value: String) -> Error:
	var name := value.strip_edges()
	if not _valid_name(name):
		push_error("Leaderboard: player name must contain 1-%d characters" % MAX_NAME_LENGTH)
		return ERR_INVALID_PARAMETER
	var previous := player_name
	player_name = name
	var error := _save()
	if error != OK:
		player_name = previous
	return error

func get_results(level: int, difficulty: Constants.PieceDifficulty) -> Array:
	if not _valid_board(level, difficulty):
		push_error("Leaderboard: invalid level or difficulty")
		return []
	return (_boards.get(_board_key(level, difficulty), []) as Array).duplicate(true)

func record_result(level: int, difficulty: Constants.PieceDifficulty,
		moves: int, elapsed_msec: int) -> Error:
	if not _valid_board(level, difficulty) or moves < 0 or elapsed_msec < 0:
		push_error("Leaderboard: invalid result")
		return ERR_INVALID_PARAMETER
	var key := _board_key(level, difficulty)
	var had_board := _boards.has(key)
	var previous: Array = _boards.get(key, [])
	var results := previous.duplicate(true)
	results.append({"name": player_name, "moves": moves, "elapsed_msec": elapsed_msec})
	results.sort_custom(func(a, b):
		return a["moves"] < b["moves"] if a["moves"] != b["moves"] \
			else a["elapsed_msec"] < b["elapsed_msec"])
	if results.size() > MAX_RESULTS:
		results.resize(MAX_RESULTS)
	_boards[key] = results
	var error := _save()
	if error != OK:
		if had_board:
			_boards[key] = previous
		else:
			_boards.erase(key)
	return error

func _save() -> Error:
	if _load_error != OK:
		push_error("Leaderboard: refusing to overwrite unreadable saved data")
		return _load_error
	var config := ConfigFile.new()
	config.set_value("leaderboard", "player_name", player_name)
	config.set_value("leaderboard", "boards", _boards)
	var error := config.save(_path)
	if error != OK:
		push_error("Leaderboard: cannot save results (error %d)" % error)
	return error

static func _valid_board(level: int, difficulty: Constants.PieceDifficulty) -> bool:
	return level >= Constants.START_LEVEL and difficulty >= Constants.PieceDifficulty.EASY \
		and difficulty <= Constants.PieceDifficulty.HARD

static func _board_key(level: int, difficulty: Constants.PieceDifficulty) -> String:
	return "%d:%d" % [level, difficulty]

static func _valid_name(value: String) -> bool:
	return not value.strip_edges().is_empty() and value.length() <= MAX_NAME_LENGTH

static func _valid_entry(entry: Variant) -> bool:
	if not entry is Dictionary:
		return false
	var name = entry.get("name")
	var moves = entry.get("moves")
	var elapsed = entry.get("elapsed_msec")
	return name is String and _valid_name(name) and moves is int and moves >= 0 \
		and elapsed is int and elapsed >= 0
