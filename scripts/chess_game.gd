class_name ChessGame
extends RefCounted

var board: Array = []
var white_to_move := true
var selected_from := Vector2i(-1, -1)
var game_over := false
var result_text := ""
var white_kingside_castling := true
var white_queenside_castling := true
var black_kingside_castling := true
var black_queenside_castling := true
var en_passant_target := Vector2i(-1, -1)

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
	white_kingside_castling = true
	white_queenside_castling = true
	black_kingside_castling = true
	black_queenside_castling = true
	en_passant_target = Vector2i(-1, -1)

func legal_moves_from(origin: Vector2i) -> Array[Vector2i]:
	var moves: Array[Vector2i] = []
	if game_over or not _inside(origin):
		return moves
	var piece: String = board[origin.y][origin.x]
	if piece == "." or _is_white(piece) != white_to_move:
		return moves
	for destination in _pseudo_moves(origin):
		var candidate := _copy_board(board)
		if piece.to_lower() == "p" and destination == en_passant_target and destination.x != origin.x:
			candidate[origin.y][destination.x] = "."
		candidate[destination.y][destination.x] = piece
		candidate[origin.y][origin.x] = "."
		if piece.to_lower() == "k" and absi(destination.x - origin.x) == 2:
			var rook_from_x := 7 if destination.x > origin.x else 0
			var rook_to_x := 5 if destination.x > origin.x else 3
			candidate[origin.y][rook_to_x] = candidate[origin.y][rook_from_x]
			candidate[origin.y][rook_from_x] = "."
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
	var captured_piece: String = board[destination.y][destination.x]
	var is_en_passant := piece.to_lower() == "p" and destination == en_passant_target and (
		destination.x != origin.x and captured_piece == "."
	)
	if is_en_passant:
		captured_piece = board[origin.y][destination.x]
		board[origin.y][destination.x] = "."
	_clear_castling_rights_for_piece(piece, origin)
	_clear_castling_rights_for_piece(captured_piece, destination)
	board[destination.y][destination.x] = piece
	board[origin.y][origin.x] = "."
	if piece.to_lower() == "k" and absi(destination.x - origin.x) == 2:
		var rook_from_x := 7 if destination.x > origin.x else 0
		var rook_to_x := 5 if destination.x > origin.x else 3
		board[origin.y][rook_to_x] = board[origin.y][rook_from_x]
		board[origin.y][rook_from_x] = "."
	if piece == "P" and destination.y == 0:
		board[destination.y][destination.x] = "Q"
	elif piece == "p" and destination.y == 7:
		board[destination.y][destination.x] = "q"
	en_passant_target = Vector2i(-1, -1)
	if piece.to_lower() == "p" and absi(destination.y - origin.y) == 2:
		en_passant_target = Vector2i(origin.x, int((origin.y + destination.y) / 2))
	white_to_move = not white_to_move
	selected_from = Vector2i(-1, -1)
	var side_name := "White" if white_to_move else "Black"
	if _has_legal_move(white_to_move):
		result_text = "%s to move%s." % [side_name, " — check" if _king_in_check(board, white_to_move) else ""]
	else:
		game_over = true
		result_text = "Checkmate — %s wins." % ("Black" if white_to_move else "White") if _king_in_check(board, white_to_move) else "Stalemate — draw."
	return true

func computer_move() -> Dictionary:
	if white_to_move or game_over:
		return {}
	var best_score := -100000
	var best_moves: Array[Dictionary] = []
	for y in 8:
		for x in 8:
			var origin := Vector2i(x, y)
			var piece: String = board[y][x]
			if piece == "." or _is_white(piece):
				continue
			for destination in legal_moves_from(origin):
				var captured_piece: String = board[destination.y][destination.x]
				if piece.to_lower() == "p" and destination == en_passant_target and destination.x != origin.x:
					captured_piece = board[origin.y][destination.x]
				var score := 3 - absi(destination.x - 3) - absi(destination.y - 3)
				if captured_piece != ".":
					score += _piece_value(captured_piece) * 10 - _piece_value(piece)
				if piece == "p" and destination.y == 7:
					score += 80
				var move := {"from": origin, "to": destination, "captured_piece": captured_piece}
				if score > best_score:
					best_score = score
					best_moves = [move]
				elif score == best_score:
					best_moves.append(move)
	if best_moves.is_empty():
		return {}
	var chosen: Dictionary = best_moves[randi_range(0, best_moves.size() - 1)]
	if not make_move(chosen["from"], chosen["to"]):
		push_error("Chess computer selected a move that the rules engine rejected.")
		return {}
	return chosen

func _piece_value(piece: String) -> int:
	match piece.to_lower():
		"p":
			return 1
		"n", "b":
			return 3
		"r":
			return 5
		"q":
			return 9
		"k":
			return 100
	return 0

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
			elif capture == en_passant_target and _inside(capture):
				var adjacent_pawn: String = board[origin.y][capture.x]
				if adjacent_pawn == ("p" if white else "P"):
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
		if _can_castle(white, true):
			moves.append(Vector2i(6, origin.y))
		if _can_castle(white, false):
			moves.append(Vector2i(2, origin.y))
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

func _can_castle(white: bool, kingside: bool) -> bool:
	var row := 7 if white else 0
	var king := "K" if white else "k"
	var rook := "R" if white else "r"
	var allowed := false
	if white:
		allowed = white_kingside_castling if kingside else white_queenside_castling
	else:
		allowed = black_kingside_castling if kingside else black_queenside_castling
	if not allowed or board[row][4] != king:
		return false
	var rook_x := 7 if kingside else 0
	if board[row][rook_x] != rook:
		return false
	var empty_files: Array = [5, 6] if kingside else [1, 2, 3]
	for file in empty_files:
		if board[row][file] != ".":
			return false
	var enemy_white := not white
	var start_square := Vector2i(4, row)
	if _is_attacked(board, start_square, enemy_white):
		return false
	var transit_files: Array = [5, 6] if kingside else [3, 2]
	for file in transit_files:
		var transit_board := _copy_board(board)
		transit_board[row][4] = "."
		transit_board[row][file] = king
		if _is_attacked(transit_board, Vector2i(file, row), enemy_white):
			return false
	return true

func _clear_castling_rights_for_piece(piece: String, square: Vector2i) -> void:
	if piece == "K":
		white_kingside_castling = false
		white_queenside_castling = false
	elif piece == "k":
		black_kingside_castling = false
		black_queenside_castling = false
	elif piece == "R":
		if square == Vector2i(7, 7):
			white_kingside_castling = false
		elif square == Vector2i(0, 7):
			white_queenside_castling = false
	elif piece == "r":
		if square == Vector2i(7, 0):
			black_kingside_castling = false
		elif square == Vector2i(0, 0):
			black_queenside_castling = false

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
