class_name ChessGame
extends RefCounted

var board: Array = []
var white_to_move := true
var selected_from := Vector2i(-1, -1)
var game_over := false
var result_text := ""

func _init() -> void:
	reset()

func reset() -> void:
	board = [
		["r", "n", "b", "q", "k", "b", "n", "r"],
		["p", "p", "p", "p", "p", "p", "p", "p"],
		[".", ".", ".", ".", ".", ".", ".", "."],
		[".", ".", ".", ".", ".", ".", ".", "."],
		[".", ".", ".", ".", ".", ".", ".", "."],
		[".", ".", ".", ".", ".", ".", ".", "."],
		["P", "P", "P", "P", "P", "P", "P", "P"],
		["R", "N", "B", "Q", "K", "B", "N", "R"]
	]
	white_to_move = true
	selected_from = Vector2i(-1, -1)
	game_over = false
	result_text = "White to move."

func legal_moves_from(origin: Vector2i) -> Array[Vector2i]:
	var moves: Array[Vector2i] = []
	if game_over or not _inside(origin):
		return moves
	var piece: String = board[origin.y][origin.x]
	if piece == "." or _is_white(piece) != white_to_move:
		return moves
	for destination in _pseudo_moves(origin):
		var candidate := _copy_board(board)
		candidate[destination.y][destination.x] = piece
		candidate[origin.y][origin.x] = "."
		if piece == "P" and destination.y == 0:
			candidate[destination.y][destination.x] = "Q"
		elif piece == "p" and destination.y == 7:
			candidate[destination.y][destination.x] = "q"
		if not _king_in_check(candidate, white_to_move):
			moves.append(destination)
	return moves

func make_move(origin: Vector2i, destination: Vector2i) -> bool:
	if not legal_moves_from(origin).has(destination):
		return false
	var piece: String = board[origin.y][origin.x]
	board[destination.y][destination.x] = piece
	board[origin.y][origin.x] = "."
	if piece == "P" and destination.y == 0:
		board[destination.y][destination.x] = "Q"
	elif piece == "p" and destination.y == 7:
		board[destination.y][destination.x] = "q"
	white_to_move = not white_to_move
	selected_from = Vector2i(-1, -1)
	var side_name := "White" if white_to_move else "Black"
	if _has_legal_move(white_to_move):
		result_text = "%s to move%s." % [side_name, " — check" if _king_in_check(board, white_to_move) else ""]
	else:
		game_over = true
		result_text = "Checkmate — %s wins." % ("Black" if white_to_move else "White") if _king_in_check(board, white_to_move) else "Stalemate — draw."
	return true

func _has_legal_move(for_white: bool) -> bool:
	var original_turn := white_to_move
	white_to_move = for_white
	for y in 8:
		for x in 8:
			var piece: String = board[y][x]
			if piece != "." and _is_white(piece) == for_white and not legal_moves_from(Vector2i(x, y)).is_empty():
				white_to_move = original_turn
				return true
	white_to_move = original_turn
	return false

func _pseudo_moves(origin: Vector2i) -> Array[Vector2i]:
	var moves: Array[Vector2i] = []
	var piece: String = board[origin.y][origin.x]
	var kind := piece.to_lower()
	var white := _is_white(piece)
	if kind == "p":
		var direction := -1 if white else 1
		var start_row := 6 if white else 1
		var one := origin + Vector2i(0, direction)
		if _inside(one) and board[one.y][one.x] == ".":
			moves.append(one)
			var two := origin + Vector2i(0, direction * 2)
			if origin.y == start_row and board[two.y][two.x] == ".":
				moves.append(two)
		for dx in [-1, 1]:
			var capture := origin + Vector2i(dx, direction)
			if _inside(capture) and board[capture.y][capture.x] != "." and board[capture.y][capture.x].to_lower() != "k" and _is_white(board[capture.y][capture.x]) != white:
				moves.append(capture)
	elif kind == "n":
		for offset in [
			Vector2i(1, 2), Vector2i(2, 1), Vector2i(2, -1), Vector2i(1, -2),
			Vector2i(-1, -2), Vector2i(-2, -1), Vector2i(-2, 1), Vector2i(-1, 2)
		]:
			_add_if_available(moves, origin + offset, white)
	elif kind == "k":
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				if dx != 0 or dy != 0:
					_add_if_available(moves, origin + Vector2i(dx, dy), white)
	else:
		var directions: Array[Vector2i] = []
		if kind == "b" or kind == "q":
			directions.append_array([Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)])
		if kind == "r" or kind == "q":
			directions.append_array([Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)])
		for direction in directions:
			var target := origin + direction
			while _inside(target):
				if board[target.y][target.x] == ".":
					moves.append(target)
				else:
					if board[target.y][target.x].to_lower() != "k" and _is_white(board[target.y][target.x]) != white:
						moves.append(target)
					break
				target += direction
	return moves

func _add_if_available(moves: Array[Vector2i], target: Vector2i, white: bool) -> void:
	if _inside(target) and (board[target.y][target.x] == "." or (
		board[target.y][target.x].to_lower() != "k" and _is_white(board[target.y][target.x]) != white
	)):
		moves.append(target)

func _king_in_check(position: Array, white: bool) -> bool:
	var king := "K" if white else "k"
	var king_square := Vector2i(-1, -1)
	for y in 8:
		for x in 8:
			if position[y][x] == king:
				king_square = Vector2i(x, y)
				break
		if king_square.x >= 0:
			break
	if king_square.x < 0:
		return true
	return _is_attacked(position, king_square, not white)

func _is_attacked(position: Array, target: Vector2i, by_white: bool) -> bool:
	var pawn_row := target.y + 1 if by_white else target.y - 1
	for dx in [-1, 1]:
		var pawn_x: int = target.x + dx
		if _inside(Vector2i(pawn_x, pawn_row)):
			var pawn: String = position[pawn_row][pawn_x]
			if pawn == ("P" if by_white else "p"):
				return true

	for offset in [
		Vector2i(1, 2), Vector2i(2, 1), Vector2i(2, -1), Vector2i(1, -2),
		Vector2i(-1, -2), Vector2i(-2, -1), Vector2i(-2, 1), Vector2i(-1, 2)
	]:
		var square: Vector2i = target + offset
		if _inside(square) and position[square.y][square.x] == ("N" if by_white else "n"):
			return true

	for dx in range(-1, 2):
		for dy in range(-1, 2):
			if dx == 0 and dy == 0:
				continue
			var king_square := target + Vector2i(dx, dy)
			if _inside(king_square) and position[king_square.y][king_square.x] == ("K" if by_white else "k"):
				return true

	for direction in [
		Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
		Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)
	]:
		var square: Vector2i = target + direction
		var distance := 1
		while _inside(square):
			var piece: String = position[square.y][square.x]
			if piece != ".":
				if _is_white(piece) == by_white:
					var kind := piece.to_lower()
					if kind == "q" or (distance == 1 and kind == "k"):
						return true
					if direction.x == 0 or direction.y == 0:
						if kind == "r":
							return true
					elif kind == "b":
						return true
				break
			square += direction
			distance += 1
	return false

func _copy_board(source: Array) -> Array:
	var copy: Array = []
	for row in source:
		copy.append(row.duplicate())
	return copy

func _inside(square: Vector2i) -> bool:
	return square.x >= 0 and square.x < 8 and square.y >= 0 and square.y < 8

func _is_white(piece: String) -> bool:
	return piece == piece.to_upper()
