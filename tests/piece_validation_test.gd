extends Node

var _failures: int = 0

func _ready() -> void:
	call_deferred("_run")

func _expect(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		_failures += 1

func _run() -> void:
	Leveller.green_placement_helper_enabled = true
	var game = load("res://scenes/game_level.tscn").instantiate()
	get_tree().root.add_child(game)
	var grid: Grid = game.get_node("Grid")
	grid.build({"cells": [[0, 0], [0, 1], [0, 2], [1, 0], [1, 1], [1, 2]]},
		Vector2(100, 100))

	var library := PieceShape.load_library()
	var dot: PieceShape
	var domino: PieceShape
	for shape in library:
		if shape.id == "dot":
			dot = shape
		elif shape.id == "domino":
			domino = shape

	var scene := load("res://scenes/components/grapheme.tscn") as PackedScene
	var single: Grapheme = scene.instantiate()
	single.setup(dot, 3, ["a"], 0)
	game.add_child(single)
	game._piece_tray.load_pieces([single])
	var single_solution := {
		"origin": Vector2i(0, 0), "rotation": 0,
		"cells": [Vector2i(0, 0)], "letters": ["a"]
	}
	game._piece_to_solution[single] = single_solution
	single.global_position = grid.get_tile(0, 0).global_position
	_expect(grid.snap_to_tile(single), "Single letter should snap into the grid")
	game._piece_tray.mark_placed(single)
	game._check_piece_vs_solution(single)
	_expect(single.is_correctly_placed and not single.is_locked and single.is_selectable,
		"A correct single letter should turn green and remain movable")
	_expect(game._piece_at(single.global_position) == single, "Green pieces should be selectable")
	_expect(grid.get_tile(0, 0).tile_state == Constants.TileState.VALIDATED,
		"A correct single letter should validate its tile")

	game._begin_drag(single, single.global_position)
	_expect(not single.is_correctly_placed, "Dragging should remove the green hint")
	_expect(grid.get_tile(0, 0).tile_state == Constants.TileState.IDLE,
		"Dragging should clear the old grid tile")
	var letter_cell: LetterCell = single.get_node("LetterSprites").get_child(0)
	_expect(not letter_cell._border.visible, "Dragging should hide the green border")
	single.global_position = Vector2(2000, 2000)
	game._end_drag()
	_expect(not single.is_placed and not single.is_correctly_placed,
		"Returning a green piece to the tray should clear its hint")

	single.global_position = grid.get_tile(1, 2).global_position
	_expect(grid.snap_to_tile(single), "Single letter should snap into another cell")
	game._check_piece_vs_solution(single)
	_expect(not single.is_correctly_placed, "A single letter in the wrong cell must not be green")
	grid.remove_from_grid(single)

	var pair: Grapheme = scene.instantiate()
	pair.setup(domino, 2, ["a", "b"], 0)
	game.add_child(pair)
	var pair_solution := {
		"origin": Vector2i(0, 0), "rotation": 0,
		"cells": [Vector2i(0, 0), Vector2i(0, 1)], "letters": ["a", "b"]
	}
	pair.global_position = grid.get_tile(0, 0).global_position
	_expect(grid.snap_to_tile(pair), "Domino should snap into the grid")
	_expect(not grid.check_piece_vs_solution(pair, pair_solution),
		"Matching shape with reversed letters must not be correct")
	pair.letters = ["a", "b"]
	_expect(grid.check_piece_vs_solution(pair, pair_solution),
		"Equivalent rotations with matching cells and letters should be correct")
	game._piece_to_solution[pair] = pair_solution
	Leveller.green_placement_helper_enabled = false
	game._check_piece_vs_solution(pair)
	_expect(not pair.is_correctly_placed,
		"A correct piece should not show the green hint when the helper is disabled")
	_expect(grid.get_tile(0, 0).tile_state == Constants.TileState.FILLED,
		"A correct piece should not highlight its tiles when the helper is disabled")
	Leveller.green_placement_helper_enabled = true
	game._check_piece_vs_solution(pair)
	game._tap_piece(pair)
	_expect(not pair.is_correctly_placed and not pair.is_locked,
		"Rotating a correct piece away from its solution should clear green")

	pair.set_correctly_placed(true)
	pair.lock(false)
	_expect(not pair.is_correctly_placed,
		"Locking a piece should not show green when the helper is disabled")
	pair.set_selected(false)
	_expect(pair.grapheme_state == Constants.GraphemeState.DISABLED and not pair.is_selectable,
		"Finishing a drag after puzzle completion must leave the piece locked")

	game.queue_free()
	await get_tree().process_frame
	if _failures == 0:
		print("Piece validation tests passed")
	get_tree().quit(1 if _failures else 0)
