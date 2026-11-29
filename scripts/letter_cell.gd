## letter_cell.gd
## One letter tile — Kenney square background + Label overlay centred in _ready().
class_name LetterCell
extends Node2D

var _label: Label
var _border: Line2D

func setup(ch: String, tile_tex: Texture2D, font: Font, font_size: int) -> void:
	var bg := Sprite2D.new()
	bg.texture = tile_tex
	bg.scale = Vector2(Constants.LETTER_SCALE, Constants.LETTER_SCALE)
	add_child(bg)

	_label = Label.new()
	_label.text = ch
	_label.add_theme_font_override("font", font)
	_label.add_theme_font_size_override("font_size", font_size)
	_label.add_theme_color_override("font_color", Color.WHITE)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_label)

func show_border(color: Color) -> void:
	if not _border:
		var hw := Constants.WORLD_TILE_SIZE * 0.5 - 2.0
		_border = Line2D.new()
		_border.points = PackedVector2Array([Vector2(-hw, -hw), Vector2(hw, -hw),
			Vector2(hw, hw), Vector2(-hw, hw)])
		_border.closed = true
		_border.width = 4.0
		add_child(_border)
	_border.default_color = color
	_border.show()

func hide_border() -> void:
	if _border:
		_border.hide()

func _ready() -> void:
	# Size and position the label after entering the tree; add offset to nudge baseline down.
	if _label:
		var hw := Constants.WORLD_TILE_SIZE * 0.5
		_label.position = Vector2(-hw, -hw + Constants.LETTER_Y_OFFSET)
		_label.size = Vector2(Constants.WORLD_TILE_SIZE, Constants.WORLD_TILE_SIZE)
