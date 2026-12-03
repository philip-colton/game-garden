extends SceneTree

const ChessGameScript = preload("res://scripts/chess_game.gd")
const ChessScreenScript = preload("res://scripts/chess_screen.gd")

var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	_test_computer_turn_and_legality()
	_test_computer_game_over()
	await _test_screen_mode_and_feedback()
	if failures.is_empty():
		print("Chess computer tests passed.")
		quit(0)
	else:
		push_error("%d Chess computer test(s) failed." % failures.size())
		quit(1)

func _test_computer_turn_and_legality() -> void:
	var game = ChessGameScript.new()
	_check(game.computer_move().is_empty(), "Computer waits for Black's turn.")
	_check(game.make_move(Vector2i(4, 6), Vector2i(4, 4)), "White can make a legal opening move.")
	var legal_moves: Array[Dictionary] = []
	for y in 8:
		for x in 8:
			var origin := Vector2i(x, y)
			var piece: String = game.board[y][x]
			if piece != "." and piece == piece.to_lower():
				for destination in game.legal_moves_from(origin):
					legal_moves.append({"from": origin, "to": destination})

	var computer_move: Dictionary = game.computer_move()
	_check(not computer_move.is_empty(), "Computer makes a move on Black's turn.")
	var selected_move_is_legal := false
	for move in legal_moves:
		if move["from"] == computer_move.get("from") and move["to"] == computer_move.get("to"):
			selected_move_is_legal = true
			break
	_check(selected_move_is_legal, "Computer selects only a legal move.")
	_check(game.white_to_move, "Computer move returns the turn to White.")

func _test_computer_game_over() -> void:
	var game = ChessGameScript.new()
	game.board = _empty_board()
	game.board[0][7] = "k"
	game.board[1][5] = "K"
	game.board[3][6] = "Q"
	_check(game.make_move(Vector2i(6, 3), Vector2i(6, 2)), "White can make the move that creates stalemate.")
	_check(game.game_over and game.result_text.begins_with("Stalemate"), "Chess recognizes stalemate.")
	_check(game.computer_move().is_empty(), "Computer does not move after game over.")

func _test_screen_mode_and_feedback() -> void:
	var screen = ChessScreenScript.new()
	root.add_child(screen)
	await process_frame
	screen.call("_on_opponent_mode_selected", 1)
	_check(screen.get("play_vs_computer"), "Chess offers a local-vs-computer mode.")
	_check(screen.get("status_label").text.contains("You are White"), "Chess explains the player's side.")
	var square_buttons: Array = screen.get("square_buttons")
	square_buttons[52].emit_signal("pressed")
	square_buttons[36].emit_signal("pressed")
	_check(screen.get("game").get("white_to_move"), "Computer reply hands the turn back to the player.")
	_check(screen.get("status_label").text.contains("Computer played"), "Chess reports the computer's move.")
	screen.queue_free()
	await process_frame

func _empty_board() -> Array:
	var board: Array = []
	for _rank in 8:
		board.append([".", ".", ".", ".", ".", ".", ".", "."])
	return board

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)
