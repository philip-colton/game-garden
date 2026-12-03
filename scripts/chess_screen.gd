extends Control

signal exit_requested

const ChessGameScript = preload("res://scripts/chess_game.gd")
const INK := Color("#172728")
const PAPER := Color("#f3eddf")
const MUTED := Color("#b7c8bb")
const LIGHT_SQUARE := Color("#e7dcc1")
const DARK_SQUARE := Color("#718c79")
const SELECTED_SQUARE := Color("#e8bf72")
const FILES := ["a", "b", "c", "d", "e", "f", "g", "h"]
const PIECES := {
	"K": "♔", "Q": "♕", "R": "♖", "B": "♗", "N": "♘", "P": "♙",
	"k": "♚", "q": "♛", "r": "♜", "b": "♝", "n": "♞", "p": "♟"
}

var game = ChessGameScript.new()
var board_grid: GridContainer
var status_label: Label
var opponent_selector: OptionButton
var square_buttons: Array[Button] = []
var play_vs_computer := false

func _ready() -> void:
	_build_screen()
	_refresh_board()

func _build_screen() -> void:
	var background := ColorRect.new()
	background.color = INK
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 36)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_right", 36)
	margin.add_theme_constant_override("margin_bottom", 24)
	add_child(margin)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 14)
	margin.add_child(page)

	var top := HBoxContainer.new()
	page.add_child(top)
	var back := Button.new()
	back.text = "←  Garden"
	back.pressed.connect(func(): exit_requested.emit())
	top.add_child(back)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)
	var title := Label.new()
	title.text = "CHESS"
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", PAPER)
	top.add_child(title)
	status_label = Label.new()
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_font_size_override("font_size", 18)
	status_label.add_theme_color_override("font_color", PAPER)
	page.add_child(status_label)
	opponent_selector = OptionButton.new()
	opponent_selector.add_item("Local two-player")
	opponent_selector.add_item("Play vs computer")
	opponent_selector.item_selected.connect(_on_opponent_mode_selected)
	opponent_selector.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	page.add_child(opponent_selector)

	var board_holder := CenterContainer.new()
	board_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(board_holder)
	board_grid = GridContainer.new()
	board_grid.columns = 10
	board_grid.add_theme_constant_override("h_separation", 0)
	board_grid.add_theme_constant_override("v_separation", 0)
	board_grid.custom_minimum_size = Vector2(520, 520)
	board_holder.add_child(board_grid)
	for y in range(10):
		for x in range(10):
			if y == 0 or y == 9:
				var file_label := _coordinate_label(FILES[x - 1] if x > 0 and x < 9 else "", Vector2(60, 20))
				board_grid.add_child(file_label)
			elif x == 0 or x == 9:
				var rank_label := _coordinate_label(str(9 - y), Vector2(20, 60))
				board_grid.add_child(rank_label)
			else:
				var button := Button.new()
				button.custom_minimum_size = Vector2(60, 60)
				button.add_theme_font_size_override("font_size", 38)
				button.pressed.connect(_on_square_pressed.bind(Vector2i(x - 1, y - 1)))
				square_buttons.append(button)
				board_grid.add_child(button)

	var note := Label.new()
	note.text = "Select a piece, then choose a highlighted square · Pawns promote to queens · Castling and en passant are supported"
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override("font_size", 13)
	note.add_theme_color_override("font_color", MUTED)
	page.add_child(note)
	var restart := Button.new()
	restart.text = "New game"
	restart.custom_minimum_size = Vector2(0, 40)
	restart.pressed.connect(_on_restart)
	page.add_child(restart)

func _refresh_board() -> void:
	status_label.text = game.result_text
	var destinations: Array[Vector2i] = []
	if game.selected_from.x >= 0:
		destinations = game.legal_moves_from(game.selected_from)
	for i in 64:
		var square := Vector2i(i % 8, i / 8)
		var button := square_buttons[i]
		var piece: String = game.board[square.y][square.x]
		button.text = PIECES.get(piece, "")
		var white_piece := piece != "." and piece == piece.to_upper()
		button.add_theme_color_override("font_color", Color("#fff8e9") if white_piece else Color("#28313a"))
		button.add_theme_color_override("font_outline_color", Color("#385046") if white_piece else Color("#f3eddf"))
		button.add_theme_constant_override("outline_size", 2)
		var color := LIGHT_SQUARE if (square.x + square.y) % 2 == 0 else DARK_SQUARE
		if square == game.selected_from:
			color = SELECTED_SQUARE
		elif destinations.has(square):
			color = Color("#b6c886") if (square.x + square.y) % 2 == 0 else Color("#7d9d6a")
		button.add_theme_stylebox_override("normal", _square_style(color))
		button.add_theme_stylebox_override("hover", _square_style(color.lightened(0.08)))
		button.add_theme_stylebox_override("pressed", _square_style(color.darkened(0.08)))
		button.disabled = game.game_over

func _on_square_pressed(square: Vector2i) -> void:
	if play_vs_computer and not game.white_to_move:
		return
	if game.selected_from.x >= 0 and game.legal_moves_from(game.selected_from).has(square):
		var origin: Vector2i = game.selected_from
		var piece: String = game.board[origin.y][origin.x]
		var captured_piece: String = game.board[square.y][square.x]
		if piece.to_lower() == "p" and square == game.en_passant_target and square.x != origin.x:
			captured_piece = game.board[origin.y][square.x]
		if game.make_move(origin, square) and play_vs_computer and not game.white_to_move and not game.game_over:
			_play_computer_turn(_move_feedback("You", origin, square, captured_piece))
			return
	else:
		var piece: String = game.board[square.y][square.x]
		if piece != "." and (piece == piece.to_upper()) == game.white_to_move:
			game.selected_from = square
		else:
			game.selected_from = Vector2i(-1, -1)
	_refresh_board()

func _on_opponent_mode_selected(index: int) -> void:
	play_vs_computer = index == 1
	_on_restart()

func _on_restart() -> void:
	game.reset()
	if play_vs_computer:
		game.result_text = "White to move. You are White; Black is the computer."
	_refresh_board()

func _play_computer_turn(human_feedback: String) -> void:
	if not play_vs_computer or game.white_to_move or game.game_over:
		return
	var move: Dictionary = game.computer_move()
	_refresh_board()
	if move.is_empty():
		return
	var computer_feedback := _move_feedback("Computer", move["from"], move["to"], move["captured_piece"])
	status_label.text = "%s. %s. %s" % [human_feedback, computer_feedback, game.result_text]

func _move_feedback(actor: String, origin: Vector2i, destination: Vector2i, captured_piece: String) -> String:
	var feedback := "%s played %s-%s" % [actor, _square_name(origin), _square_name(destination)]
	if captured_piece != ".":
		feedback += " (captures)"
	return feedback

func _square_name(square: Vector2i) -> String:
	return "%s%d" % [FILES[square.x], 8 - square.y]

func _square_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.content_margin_left = 0
	style.content_margin_top = 0
	style.content_margin_right = 0
	style.content_margin_bottom = 0
	return style

func _coordinate_label(text: String, minimum_size: Vector2) -> Label:
	var label := Label.new()
	label.text = text
	label.custom_minimum_size = minimum_size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", MUTED)
	return label
