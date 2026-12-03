extends SceneTree

const HeartsGameScript = preload("res://scripts/hearts_game.gd")
const HeartsCardScript = preload("res://scripts/playing_card.gd")
const ChessGameScript = preload("res://scripts/chess_game.gd")

var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	_test_hearts_round()
	_test_chess_checkmate_and_promotion()
	_test_chess_special_moves()
	await _test_game_scenes()
	_test_hub_navigation()
	if failures.is_empty():
		print("Game Garden smoke tests passed.")
		quit(0)
	else:
		push_error("%d Game Garden smoke test(s) failed." % failures.size())
		quit(1)

func _test_hearts_round() -> void:
	var game = HeartsGameScript.new()
	_check(game.hands.size() == 4, "Hearts deals four hands.")
	_check(game.passing_phase and game.pass_direction == "left", "The first Hearts hand passes three cards left.")
	var initial_pass: Array = game.hands[0].slice(0, 3)
	_check(not game.complete_passing(initial_pass.slice(0, 2)), "Hearts rejects an incomplete pass.")
	_check(not game.complete_passing([initial_pass[0], initial_pass[0], initial_pass[1]]), "Hearts rejects duplicate pass cards.")
	_check(game.complete_passing(initial_pass), "Hearts accepts three cards for passing.")
	_check(not game.passing_phase and game.current_player >= 0, "Hearts starts play after all passes are exchanged.")
	for card in initial_pass:
		_check(not game.hands[0].has(card), "Passed Hearts cards leave the human hand.")
		_check(game.hands[1].has(card), "Passing left delivers cards to the next player.")
	for hand in game.hands:
		_check(hand.size() == 13, "Each Hearts player has 13 cards after passing.")
	for turn in range(52):
		if game.round_over:
			break
		var player: int = game.current_player
		var hand_size: int = game.hands[player].size()
		var legal: Array = game.legal_cards(player)
		_check(not legal.is_empty(), "Hearts always offers a legal card.")
		if legal.is_empty():
			return

		if game.trick.is_empty() and game.tricks_played == 0:
			_check(legal.size() == 1 and legal[0]["suit"] == "C" and legal[0]["rank"] == 2, "Two of clubs starts the first trick.")
		elif not game.trick.is_empty():
			var lead_suit: String = game.trick[0]["card"]["suit"]
			var can_follow := false
			for card in game.hands[player]:
				if card["suit"] == lead_suit:
					can_follow = true
					break
			if can_follow:
				for card in legal:
					_check(card["suit"] == lead_suit, "Hearts requires following suit when possible.")

		var result: Dictionary = game.play_card(legal[0])
		_check(result["played"], "A legal Hearts card is accepted.")
		_check(game.hands[player].size() == hand_size - 1, "Played Hearts cards leave the hand.")

	_check(game.round_over, "A Hearts round ends after all 13 tricks.")
	_check(game.tricks_played == 13, "A Hearts round contains 13 tricks.")
	var points_total := 0
	for score in game.round_scores:
		points_total += score
	_check(points_total == 26 or points_total == 78, "Hearts scoring accounts for all points, including a moon.")
	game.deal_round()
	_check(game.pass_direction == "right", "The second Hearts hand passes right.")
	initial_pass = game.hands[0].slice(0, 3)
	_check(game.complete_passing(initial_pass), "Hearts completes the rightward pass.")
	for card in initial_pass:
		_check(game.hands[3].has(card), "Passing right delivers cards to the previous player.")
	game.deal_round()
	_check(game.pass_direction == "across", "The third Hearts hand passes across.")
	initial_pass = game.hands[0].slice(0, 3)
	_check(game.complete_passing(initial_pass), "Hearts completes the across pass.")
	for card in initial_pass:
		_check(game.hands[2].has(card), "Passing across delivers cards to the opposite player.")
	game.deal_round()
	_check(game.pass_direction == "hold" and not game.passing_phase, "The fourth Hearts hand holds and starts without passing.")
	_check(game.hands[game.current_player].has({"suit": "C", "rank": 2}), "The hold hand starts with the two of clubs owner.")

func _test_chess_checkmate_and_promotion() -> void:
	var game = ChessGameScript.new()
	_check(not game.make_move(Vector2i(4, 6), Vector2i(4, 3)), "Chess rejects an illegal pawn move.")
	var fool_mate_moves: Array = [
		[Vector2i(5, 6), Vector2i(5, 5)],
		[Vector2i(4, 1), Vector2i(4, 3)],
		[Vector2i(6, 6), Vector2i(6, 4)],
		[Vector2i(3, 0), Vector2i(7, 4)]
	]
	for move in fool_mate_moves:
		var origin: Vector2i = move[0]
		var destination: Vector2i = move[1]
		_check(game.legal_moves_from(origin).has(destination), "Chess permits a legal Fool's Mate move.")
		_check(game.make_move(origin, destination), "Chess applies a legal move.")
	_check(game.game_over and game.result_text.begins_with("Checkmate"), "Chess recognizes checkmate.")
	_check(game.result_text.contains("Black wins"), "Chess reports the checkmate winner.")

	game = ChessGameScript.new()
	game.board = [
		[".", ".", ".", ".", "k", ".", ".", "."],
		["P", ".", ".", ".", ".", ".", ".", "."],
		[".", ".", ".", ".", ".", ".", ".", "."],
		[".", ".", ".", ".", ".", ".", ".", "."],
		[".", ".", ".", ".", ".", ".", ".", "."],
		[".", ".", ".", ".", ".", ".", ".", "."],
		[".", ".", ".", ".", ".", ".", ".", "."],
		[".", ".", ".", ".", "K", ".", ".", "."]
	]
	_check(game.legal_moves_from(Vector2i(0, 1)).has(Vector2i(0, 0)), "Chess permits a pawn to promote on the last rank.")
	_check(game.make_move(Vector2i(0, 1), Vector2i(0, 0)), "Chess applies a promoting pawn move.")
	_check(game.board[0][0] == "Q", "Chess promotes pawns to queens.")

func _test_chess_special_moves() -> void:
	var game = ChessGameScript.new()
	game.board = _empty_chess_board()
	game.board[0][4] = "k"
	game.board[7][4] = "K"
	game.board[7][0] = "R"
	game.board[7][7] = "R"
	var white_king_moves: Array[Vector2i] = game.legal_moves_from(Vector2i(4, 7))
	_check(white_king_moves.has(Vector2i(6, 7)), "Chess permits kingside castling when the path is clear.")
	_check(white_king_moves.has(Vector2i(2, 7)), "Chess permits queenside castling when the path is clear.")
	_check(game.make_move(Vector2i(4, 7), Vector2i(6, 7)), "Chess applies kingside castling.")
	_check(game.board[7][6] == "K" and game.board[7][5] == "R", "Kingside castling moves the rook beside the king.")
	_check(not game.white_kingside_castling and not game.white_queenside_castling, "Moving the king removes both castling rights.")

	game = ChessGameScript.new()
	game.board = _empty_chess_board()
	game.board[0][0] = "k"
	game.board[0][7] = "r"
	game.board[7][4] = "K"
	game.board[7][7] = "R"
	game.board[0][5] = "r"
	_check(not game.legal_moves_from(Vector2i(4, 7)).has(Vector2i(6, 7)), "Chess forbids castling through an attacked square.")

	game = ChessGameScript.new()
	game.board = _empty_chess_board()
	game.board[0][0] = "k"
	game.board[0][4] = "r"
	game.board[7][4] = "K"
	game.board[7][7] = "R"
	_check(not game.legal_moves_from(Vector2i(4, 7)).has(Vector2i(6, 7)), "Chess forbids castling while in check.")

	game = ChessGameScript.new()
	game.board = _empty_chess_board()
	game.board[0][4] = "k"
	game.board[7][4] = "K"
	game.board[7][7] = "R"
	_check(game.make_move(Vector2i(7, 7), Vector2i(7, 6)), "Chess permits a rook to move away from its starting square.")
	_check(game.make_move(Vector2i(4, 0), Vector2i(4, 1)), "Black can make a reply after the rook move.")
	_check(game.make_move(Vector2i(7, 6), Vector2i(7, 7)), "Chess permits a rook to return to its starting square.")
	_check(game.make_move(Vector2i(4, 1), Vector2i(4, 0)), "Black can complete the rook-rights sequence.")
	_check(not game.legal_moves_from(Vector2i(4, 7)).has(Vector2i(6, 7)), "A rook returning home does not restore castling rights.")

	game = ChessGameScript.new()
	game.board = _empty_chess_board()
	game.board[0][0] = "k"
	game.board[0][7] = "r"
	game.board[7][4] = "K"
	game.board[7][7] = "R"
	game.white_to_move = false
	_check(game.make_move(Vector2i(7, 0), Vector2i(7, 7)), "Chess permits capturing a rook on its original square.")
	_check(not game.white_kingside_castling, "Capturing a rook on its original square removes its castling right.")

	game = ChessGameScript.new()
	game.board = _empty_chess_board()
	game.board[0][4] = "k"
	game.board[0][0] = "r"
	game.board[0][7] = "r"
	game.board[7][4] = "K"
	game.white_to_move = false
	_check(game.make_move(Vector2i(4, 0), Vector2i(2, 0)), "Chess applies queenside castling for Black.")
	_check(game.board[0][2] == "k" and game.board[0][3] == "r", "Black queenside castling moves the rook.")

	game = ChessGameScript.new()
	game.board = _empty_chess_board()
	game.board[0][4] = "k"
	game.board[3][4] = "P"
	game.board[1][3] = "p"
	game.board[7][4] = "K"
	game.white_to_move = false
	_check(game.make_move(Vector2i(3, 1), Vector2i(3, 3)), "Chess records a two-square pawn advance.")
	_check(game.en_passant_target == Vector2i(3, 2), "Chess records the en-passant target square.")
	_check(game.legal_moves_from(Vector2i(4, 3)).has(Vector2i(3, 2)), "Chess permits an en-passant capture immediately.")
	_check(game.make_move(Vector2i(4, 3), Vector2i(3, 2)), "Chess applies an en-passant capture.")
	_check(game.board[2][3] == "P" and game.board[3][3] == ".", "En passant moves the capturing pawn and removes the passed pawn.")
	_check(game.en_passant_target == Vector2i(-1, -1), "The en-passant right expires after one turn.")

	game = ChessGameScript.new()
	game.board = _empty_chess_board()
	game.board[0][4] = "k"
	game.board[3][7] = "K"
	game.board[3][0] = "r"
	game.board[3][5] = "P"
	game.board[3][6] = "p"
	game.en_passant_target = Vector2i(6, 2)
	_check(not game.legal_moves_from(Vector2i(5, 3)).has(Vector2i(6, 2)), "Chess rejects en passant when removing both pawns exposes its king.")

func _empty_chess_board() -> Array:
	var empty_board: Array = []
	for _rank in 8:
		empty_board.append([".", ".", ".", ".", ".", ".", ".", "."])
	return empty_board

func _test_game_scenes() -> void:
	var hearts_scene: PackedScene = load("res://scenes/games/hearts.tscn")
	var chess_scene: PackedScene = load("res://scenes/games/chess.tscn")
	var dragon_scene: PackedScene = load("res://scenes/games/dragon_farm.tscn")
	var hearts_screen := hearts_scene.instantiate()
	hearts_screen.get("game").set("current_player", 0)
	root.add_child(hearts_screen)
	_check(is_instance_valid(hearts_screen), "Hearts screen instantiates.")
	var initial_hand_row: HFlowContainer = hearts_screen.get("hand_row")
	_check(initial_hand_row.get_child_count() == 13, "The player's face-up hand has 13 cards.")
	var initial_players_label: Label = hearts_screen.get("players_label")
	_check(initial_players_label.text.contains("DEALER"), "Hearts marks the dealer among the players.")
	var hearts_game_state = hearts_screen.get("game")
	var pass_cards: Array = hearts_game_state.get("hands")[0].slice(0, 3)
	for card in pass_cards:
		hearts_screen.call("_on_card_pressed", card)
	_check(hearts_screen.get("pass_button").disabled == false, "Hearts enables passing after three cards are selected.")
	hearts_screen.call("_on_pass_pressed")
	_check(not hearts_game_state.get("passing_phase"), "The Hearts screen submits the selected pass.")
	var hands: Array = hearts_game_state.get("hands")
	hands[0] = [{"suit": "C", "rank": 2}]
	hearts_game_state.set("tricks_played", 0)
	hearts_game_state.set("hearts_broken", false)
	hearts_game_state.set("current_player", 0)
	hearts_screen.call("_refresh")
	await process_frame
	var hand_row: HFlowContainer = hearts_screen.get("hand_row")
	_check(hand_row.get_child_count() == 1, "Hearts shows the player's cards as controls.")
	if hand_row.get_child_count() == 1:
		var two_clubs: Button = hand_row.get_child(0)
		_check(two_clubs.get("card_data") == {"suit": "C", "rank": 2} and not two_clubs.disabled, "The playable Hearts card is drawn and enabled.")
		_check(two_clubs.get_script() == HeartsCardScript, "Hearts uses a drawn standard card face.")
		_check(two_clubs.custom_minimum_size == Vector2(70, 100), "Hearts cards use a traditional playing-card proportion.")
		var opponent_hands: Control = hearts_screen.get("opponent_hands_layer")
		_check(opponent_hands.get_child_count() == 39, "Hearts displays the three opponents' card backs.")
		if opponent_hands.get_child_count() > 0:
			_check(opponent_hands.get_child(0).get("is_face_down"), "Opponent cards display their backs.")
		two_clubs.emit_signal("pressed")
		_check(hands[0].is_empty(), "Clicking a Hearts card plays it.")
		_check(hearts_game_state.get("trick").size() == 1, "The Hearts trick records the played card.")
		var trick_cards: Control = hearts_screen.get("trick_cards_layer")
		_check(trick_cards.get_child_count() == 1, "A played Hearts card animates onto the table.")
		if trick_cards.get_child_count() == 1:
			_check(trick_cards.get_child(0).get("card_data") == {"suit": "C", "rank": 2}, "The table displays the played card face.")
	hearts_game_state.set("current_player", 0)
	hearts_screen.queue_free()

	var chess_screen := chess_scene.instantiate()
	root.add_child(chess_screen)
	_check(is_instance_valid(chess_screen), "Chess screen instantiates.")
	var chess_game_state = chess_screen.get("game")
	var square_buttons: Array = chess_screen.get("square_buttons")
	_check(square_buttons.size() == 64, "Chess displays all 64 board squares.")
	if square_buttons.size() == 64:
		square_buttons[52].emit_signal("pressed")
		_check(chess_game_state.get("selected_from") == Vector2i(4, 6), "Clicking a chess piece selects it.")
		square_buttons[36].emit_signal("pressed")
		_check(chess_game_state.get("board")[4][4] == "P", "Clicking a highlighted destination moves the piece.")
		_check(not chess_game_state.get("white_to_move"), "A chess move updates the turn.")
		for item in chess_screen.find_children("*", "Button", true, false):
			var button := item as Button
			if button.text == "New game":
				button.emit_signal("pressed")
				break
		_check(chess_game_state.get("board")[6][4] == "P" and chess_game_state.get("white_to_move"), "New game restores the starting position.")
	chess_screen.queue_free()

	var dragon_screen := dragon_scene.instantiate()
	root.add_child(dragon_screen)
	_check(is_instance_valid(dragon_screen), "Emberhom screen instantiates.")
	_check(dragon_screen.call("_is_in_bounds", Vector2i(31, 23)), "Emberhom expands the world beyond the initial field.")
	_check(not dragon_screen.call("_is_in_bounds", Vector2i(32, 24)), "Emberhom keeps movement inside the world.")
	_check(dragon_screen.get("crops").is_empty(), "Emberhom starts with a clear, larger garden.")
	_check(dragon_screen.get("inventory").get("sunseed") > 0, "Emberhom starts with seeds in the backpack.")
	dragon_screen.call("_toggle_inventory")
	_check(dragon_screen.get("inventory_panel").visible, "The satchel opens from the expanded interface.")
	_check(dragon_screen.get("inventory_details_label").text.contains("Seeds"), "The satchel shows crop and material counts.")
	dragon_screen.call("_toggle_settings")
	_check(dragon_screen.get("settings_panel").visible and not dragon_screen.get("inventory_panel").visible, "Settings replace the satchel overlay.")
	dragon_screen.call("_set_music_enabled", false)
	_check(not dragon_screen.get("music_enabled"), "Music can be disabled from settings.")
	dragon_screen.call("_set_music_volume", 0.5)
	_check(absf(dragon_screen.get("music_volume") - 0.5) < 0.001, "Music volume is adjustable.")
	dragon_screen.call("_set_music_enabled", true)
	dragon_screen.call("_toggle_settings")
	var animation_start: float = dragon_screen.get("animation_time")
	dragon_screen.call("_move_player_continuously", Vector2.RIGHT, 0.1)
	var horizontal_position: Vector2 = dragon_screen.get("player_visual_position")
	dragon_screen.call("_process", 0.1)
	_check(dragon_screen.get("animation_time") > animation_start, "Emberhom scenery animation advances.")
	_check(horizontal_position.x > 4.0 and dragon_screen.get("player").x == 4, "Emberhom movement is continuous within a tile.")
	var diagonal_start: Vector2 = dragon_screen.get("player_visual_position")
	dragon_screen.call("_move_player_continuously", Vector2(1, 1), 0.1)
	var diagonal_distance: float = diagonal_start.distance_to(dragon_screen.get("player_visual_position"))
	_check(absf(diagonal_distance - 0.44) < 0.02, "Diagonal walking keeps the same smooth movement speed.")
	dragon_screen.set("player", Vector2i(4, 6))
	dragon_screen.set("player_visual_position", Vector2(4, 6))
	dragon_screen.set("player_is_moving", false)
	var plot_tile: Vector2i = dragon_screen.get("plot_origin")
	dragon_screen.call("_handle_map_click", _world_screen_point(dragon_screen, plot_tile), true)
	_check(not dragon_screen.get("movement_path").is_empty(), "Clicking a plot plans a path to it.")
	_finish_dragon_walk(dragon_screen)
	_check(dragon_screen.get("tilled_soil").has(plot_tile), "Clicking the plot tills it on arrival.")
	dragon_screen.call("_select_crop", "moonroot_seed")
	dragon_screen.call("_on_plot_action", plot_tile)
	_check(dragon_screen.get("crops").get(plot_tile, {}).get("type") == "moonroot_seed", "The player can plant a different crop.")
	_check(dragon_screen.get("inventory").get("moonroot_seed") == 2, "Planting consumes a seed from inventory.")
	dragon_screen.set("selected_tool", 3)
	dragon_screen.call("_on_plot_action", plot_tile)
	_check(dragon_screen.get("crops").get(plot_tile).get("watered"), "The player can water a planted crop.")
	var second_plot: Vector2i = plot_tile + Vector2i(1, 0)
	dragon_screen.set("selected_tool", 1)
	dragon_screen.call("_on_plot_action", second_plot)
	dragon_screen.call("_select_crop", "starberry_seed")
	dragon_screen.call("_on_plot_action", second_plot)
	_check(dragon_screen.get("crops").get(second_plot, {}).get("type") == "starberry_seed", "A second crop variety can be planted.")
	dragon_screen.set("energy", 18)

	var house_door: Vector2i = dragon_screen.get("house_door_position")
	dragon_screen.call("_handle_map_click", _world_screen_point(dragon_screen, house_door), true)
	_finish_dragon_walk(dragon_screen)
	_check(dragon_screen.get("mode") == "house", "Clicking the cottage door enters the house.")
	var bed_tile: Vector2i = dragon_screen.get("house_bed_position")
	dragon_screen.call("_handle_map_click", _world_screen_point(dragon_screen, bed_tile), true)
	_finish_dragon_walk(dragon_screen)
	var old_day: int = dragon_screen.get("day")
	_check(dragon_screen.get("mode") == "sleeping", "Clicking the bed begins a sleep animation.")
	dragon_screen.call("_process", 1.3)
	_check(dragon_screen.get("day") == old_day + 1, "Sleeping advances the day.")
	_check(dragon_screen.get("energy") == 100, "Sleeping restores energy.")
	_check(dragon_screen.get("crops").get(plot_tile).get("days") == 1, "Sleeping grows watered crops.")
	_check(not dragon_screen.get("crops").get(plot_tile).get("watered"), "Watering resets at daybreak.")
	dragon_screen.set("player", dragon_screen.get("house_exit_position"))
	dragon_screen.call("_interact")
	_check(dragon_screen.get("mode") == "farm", "The player can leave the cottage.")

	dragon_screen.set("player", Vector2i(12, 6))
	dragon_screen.set("player_visual_position", Vector2(12, 6))
	dragon_screen.call("_update_camera", 1.0)
	dragon_screen.call("_interact")
	_check(dragon_screen.get("dragon_hatched"), "Interacting with the egg hatches Ember.")
	var stick_tile: Vector2i = dragon_screen.get("sticks").keys()[0]
	dragon_screen.call("_handle_map_click", _world_screen_point(dragon_screen, stick_tile), true)
	_finish_dragon_walk(dragon_screen)
	_check(dragon_screen.get("inventory").get("sticks") == 1, "Clicking a stick gathers it into the backpack.")
	dragon_screen.call("_activate_interaction", Vector2i(1, 2))
	_check(dragon_screen.get("inventory").get("wood") == 3, "Interacting with a tree gathers wood.")
	var stone_tile: Vector2i = dragon_screen.get("stones").keys()[0]
	dragon_screen.call("_activate_interaction", stone_tile)
	_check(dragon_screen.get("inventory").get("stones") == 1, "Interacting with a stone adds it to the backpack.")
	var ground_click := Vector2i(14, 13)
	var drag_target := Vector2i(15, 13)
	dragon_screen.call("_handle_map_click", _world_screen_point(dragon_screen, ground_click), true)
	dragon_screen.call("_handle_map_click", _world_screen_point(dragon_screen, drag_target), false)
	_check(dragon_screen.get("movement_path").back() == drag_target, "Dragging the mouse updates the walk destination.")
	dragon_screen.get("movement_path").clear()
	dragon_screen.call("_dragon_action")
	_check(dragon_screen.get("bond") >= 1, "Ember can bond through a dragon action.")
	dragon_screen.queue_free()

func _test_hub_navigation() -> void:
	var hub_scene: PackedScene = load("res://scenes/main.tscn")
	var hub := hub_scene.instantiate()
	root.add_child(hub)

	var hearts_button: Button
	var chess_button: Button
	var dragon_button: Button
	for item in hub.find_children("*", "Button", true, false):
		var button := item as Button
		if button.text == "Play Hearts":
			hearts_button = button
		elif button.text == "Play Chess":
			chess_button = button
		elif button.text == "Play Emberhom":
			dragon_button = button
	_check(hearts_button != null and chess_button != null and dragon_button != null, "The hub exposes all game launch buttons.")
	if dragon_button != null:
		dragon_button.emit_signal("pressed")
		var dragon_game: Node = hub.get("active_game")
		_check(dragon_game != null and dragon_game.name == "DragonFarm", "The hub launches Emberhom.")
		if dragon_game != null:
			dragon_game.emit_signal("exit_requested")
			_check(hub.get("active_game") == null, "Emberhom returns cleanly to the hub.")
	hub.queue_free()

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)

func _world_screen_point(screen: Node, tile: Vector2i) -> Vector2:
	var tile_center := Vector2(tile) + Vector2(0.5, 0.5)
	if screen.get("mode") == "house":
		return Vector2(88, 194) + tile_center * 38.0
	var camera: Vector2 = screen.get("camera_position")
	var relative := tile_center - camera
	return Vector2(24, 154) + Vector2(14, 40) + Vector2(relative.x * 38.0 + relative.y * 10.0, relative.y * 38.0)

func _finish_dragon_walk(screen: Node) -> void:
	for _step in 100:
		if screen.get("movement_path").is_empty():
			return
		screen.call("_process", 0.17)
