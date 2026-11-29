## hud.gd
## In-game HUD - level-end panel and navigation buttons.
## Scene: res://scenes/components/hud.tscn
class_name HUD
extends CanvasLayer

signal next_level_pressed()
signal redo_level_pressed()
signal quit_pressed()

@onready var _end_panel: Control = $LevelEndPanel
@onready var _next_btn:  Button  = $LevelEndPanel/NextButton
@onready var _redo_btn:  Button  = $LevelEndPanel/RedoButton
@onready var _quit_btn:  Button  = $LevelEndPanel/QuitButton
@onready var _progress_label: Label = $ProgressLabel
@onready var _storage_notice: Label = $StorageNotice
@onready var _leaderboard_status: Label = $LevelEndPanel/LeaderboardStatus

var _info_label: Label = null

func _ready() -> void:
	_end_panel.visible = false
	_next_btn.pressed.connect(func(): next_level_pressed.emit())
	_redo_btn.pressed.connect(func(): redo_level_pressed.emit())
	_quit_btn.pressed.connect(func(): quit_pressed.emit())
	_build_footer_buttons()
	_apply_theme()

func _build_footer_buttons() -> void:
	var specs := [["RESTART", 0.2, redo_level_pressed], ["QUIT", 0.8, quit_pressed]]
	for spec in specs:
		var b := Button.new()
		b.text = spec[0]
		b.anchor_left = spec[1]
		b.anchor_right = spec[1]
		b.anchor_top = 1.0
		b.anchor_bottom = 1.0
		b.offset_left = -80.0
		b.offset_right = 80.0
		b.offset_top = -100.0
		b.offset_bottom = -46.0
		var sig: Signal = spec[2]
		b.pressed.connect(func(): sig.emit())
		add_child(b)

func set_info(text: String) -> void:
	if _info_label == null:
		_info_label = Label.new()
		_info_label.anchor_left = 0.0
		_info_label.anchor_right = 1.0
		_info_label.anchor_top = 1.0
		_info_label.anchor_bottom = 1.0
		_info_label.offset_top = -110.0
		_info_label.offset_bottom = -50.0
		_info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_info_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_info_label.add_theme_font_size_override("font_size", 22)
		var font: FontFile = load(Constants.FONT_PATH) as FontFile
		if font:
			_info_label.add_theme_font_override("font", font)
		add_child(_info_label)
	_info_label.text = text

func set_progress(elapsed_seconds: int, moves: int) -> void:
	_progress_label.text = "TIME %02d:%02d   MOVES %d" % [
		elapsed_seconds / 60, elapsed_seconds % 60, moves]

func set_storage_notice(message: String) -> void:
	_storage_notice.text = message

func show_level_end(won: bool, final_level: bool = false, status: String = "") -> void:
	_end_panel.visible = true
	_leaderboard_status.text = status
	_next_btn.visible  = won
	_redo_btn.visible  = not won
	_next_btn.text = "BACK TO MENU" if final_level else "NEXT LEVEL"

func _apply_theme() -> void:
	var font: FontFile = load(Constants.FONT_PATH) as FontFile
	if not font:
		return
	var btn_tex: Texture2D = load(Constants.UI_BUTTON_PATH)
	var btn_style := StyleBoxTexture.new()
	if btn_tex:
		btn_style.texture = btn_tex
		btn_style.texture_margin_left   = 12
		btn_style.texture_margin_right  = 12
		btn_style.texture_margin_top    = 10
		btn_style.texture_margin_bottom = 10
	for node in _collect_nodes(self):
		if node is Button:
			node.add_theme_font_override("font", font)
			node.add_theme_font_size_override("font_size", Constants.UI_FONT_SIZE)
			if btn_tex:
				node.add_theme_stylebox_override("normal",  btn_style)
				node.add_theme_stylebox_override("hover",   btn_style)
				node.add_theme_stylebox_override("pressed", btn_style)

func _collect_nodes(root: Node) -> Array:
	var result := [root]
	for child in root.get_children():
		result.append_array(_collect_nodes(child))
	return result
