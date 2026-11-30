extends Node

var _failures := 0

func _ready() -> void:
	call_deferred("_run")

func _expect(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		_failures += 1

func _run() -> void:
	var library := PieceShape.load_library()
	var rng := RandomNumberGenerator.new()
	for level_index in range(Leveller.get_level_count()):
		Leveller.level = level_index
		var config: Dictionary = Leveller.get_level_config()
		var shape: Dictionary = Leveller.load_grid_shape(config["grid_shape"])
		var puzzle: Dictionary = Leveller.get_puzzle(config["grid_shape"])
		for seed_value in [11, 12345, 98765]:
			var solutions: Array = []
			for difficulty in [Constants.PieceDifficulty.EASY, Constants.PieceDifficulty.MEDIUM,
					Constants.PieceDifficulty.HARD]:
				rng.seed = seed_value
				var pieces := PieceSplitter.split(shape["cells"], puzzle["fill"], library, rng,
					config["allowed_piece_ids"], difficulty)
				solutions.append(pieces)
				_check_coverage(pieces, shape["cells"], puzzle["fill"], config["allowed_piece_ids"])

			var easy: Array = solutions[0]
			var medium: Array = solutions[1]
			var hard: Array = solutions[2]
			var tile_count: int = shape["cells"].size()
			_expect(easy.size() < medium.size(),
				"Easy and Medium should differ for level %d (%d, %d)" % [
					level_index + 1, easy.size(), medium.size()])
			var hard_shape_ids := {}
			for piece in hard:
				hard_shape_ids[piece["shape"].id] = true
			_expect(hard_shape_ids.size() >= 3,
				"Hard should use at least three piece shapes for level %d" % (level_index + 1))
			var target := (tile_count + easy.size()) / 2.0
			_expect(absf(medium.size() - target) <= 0.5,
				"Medium should be within half a piece of the midpoint")

	Leveller.selected_difficulty = Constants.PieceDifficulty.EASY
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	get_tree().root.add_child(menu)
	var selector: OptionButton = menu.get_node("UI/DifficultySelect")
	_expect(selector.item_count == 3 and selector.selected == Constants.PieceDifficulty.EASY,
		"Menu should display the selected difficulty")
	var helper_button: CheckButton = menu.get_node("UI/GreenPlacementHelper")
	var original_helper_setting: bool = Leveller.green_placement_helper_enabled
	var changed_helper_setting: bool = not original_helper_setting
	_expect(helper_button.button_pressed == original_helper_setting,
		"Menu should display the saved green placement helper setting")
	helper_button.toggled.emit(changed_helper_setting)
	_expect(Leveller.green_placement_helper_enabled == changed_helper_setting,
		"Changing the menu toggle should update the green placement helper setting")
	Leveller._load_progress()
	_expect(Leveller.green_placement_helper_enabled == changed_helper_setting,
		"The green placement helper setting should survive a progress reload")
	Leveller.set_green_placement_helper_enabled(original_helper_setting)
	selector.select(Constants.PieceDifficulty.HARD)
	selector.item_selected.emit(Constants.PieceDifficulty.HARD)
	_expect(Leveller.selected_difficulty == Constants.PieceDifficulty.HARD,
		"Selecting a difficulty should update the setting")
	Leveller.selected_difficulty = Constants.PieceDifficulty.EASY
	Leveller._load_progress()
	_expect(Leveller.selected_difficulty == Constants.PieceDifficulty.HARD,
		"The selected difficulty should survive a progress reload")
	for level_index in [0, 30]:
		Leveller.level = level_index
		var game = load("res://scenes/game_level.tscn").instantiate()
		get_tree().root.add_child(game)
		var game_shape_ids := {}
		for piece in game._model_solution:
			game_shape_ids[piece["shape"].id] = true
		_expect(game_shape_ids.size() >= 3,
			"Hard games should use at least three piece shapes")
		_expect(game.get_node("HUD")._info_label.text.contains("Hard"),
			"The HUD must display the selected piece difficulty")
		for piece in game._piece_tray.get_available_pieces():
			var bottom: float = piece.global_position.y + piece.get_bounding_rect().end.y
			_expect(bottom <= game.get_viewport_rect().size.y - 100.0,
				"Hard-mode tray pieces must fit above the footer")
		game.queue_free()

	var old_bank: Dictionary = Leveller._puzzle_bank
	var old_used: Dictionary = Leveller._used_puzzles
	Leveller._puzzle_bank = {"test": [{"id": 1, "difficulty": "Easy"}]}
	Leveller._used_puzzles = {}
	_expect(Leveller.get_puzzle("test").get("id") == 1,
		"Piece difficulty must not filter puzzles by their old word difficulty")
	Leveller._puzzle_bank = old_bank
	Leveller._used_puzzles = old_used
	menu.queue_free()

	if _failures == 0:
		print("Difficulty tests passed for %d levels" % Leveller.get_level_count())
	get_tree().quit(1 if _failures else 0)

func _check_coverage(pieces: Array, shape_cells: Array, fill: Array, allowed: Array) -> void:
	var seen := {}
	for piece in pieces:
		_expect(allowed.is_empty() or allowed.has(piece["shape"].id),
			"A piece must be allowed by the level")
		var offsets: Array = piece["shape"].get_cells(piece["rotation"])
		_expect(offsets.size() == piece["cells"].size(), "Piece shape must match its cells")
		for i in range(piece["cells"].size()):
			var cell: Vector2i = piece["cells"][i]
			_expect(cell == piece["origin"] + offsets[i], "Piece geometry must match its shape")
			_expect(not seen.has(cell), "Pieces must not overlap")
			seen[cell] = true
			_expect(piece["letters"][i] == fill[cell.x][cell.y],
				"Piece letters must match the puzzle fill")
	_expect(seen.size() == shape_cells.size(), "Pieces must cover every board tile")
	for cell in shape_cells:
		_expect(seen.has(Vector2i(cell[0], cell[1])), "A board tile is missing")
