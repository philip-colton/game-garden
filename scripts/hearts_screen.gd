extends Control

signal exit_requested

const HeartsGameScript = preload("res://scripts/hearts_game.gd")
const HeartsPlayingCardScript = preload("res://scripts/playing_card.gd")

const PAPER := Color("#f3eddf")
const MUTED := Color("#b7c8bb")
const FELT := Color("#22553f")
const FELT_EDGE := Color("#a9824c")
const CARD_SIZE := Vector2(70, 100)
const BACK_SIZE := Vector2(42, 58)
const BACK_STEP := 11.0

var game := HeartsGameScript.new()
var status_label: Label
var players_label: Label
var table_play_area: Control
var opponent_hands_layer: Control
var trick_cards_layer: Control
var hand_row: HFlowContainer
var pass_button: Button
var round_button: Button
var last_trick_notice := ""
var last_completed_trick: Array[Dictionary] = []
var opponent_hand_cards: Array = []
var selected_passing_cards: Array[Dictionary] = []

func _ready() -> void:
	_build_screen()
	_refresh(false, true)
	call_deferred("_start_round")

func _start_round() -> void:
	await _animate_hand_deal()
	_advance_bots()

func _build_screen() -> void:
	var background := ColorRect.new()
	background.color = Color("#13231f")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 30)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_right", 30)
	margin.add_theme_constant_override("margin_bottom", 20)
	add_child(margin)

	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 12)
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
	title.text = "HEARTS  ·  CLASSIC"
	title.add_theme_font_size_override("font_size", 21)
	title.add_theme_color_override("font_color", PAPER)
	top.add_child(title)

	players_label = _label("", 15, MUTED)
	players_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(players_label)

	var table := PanelContainer.new()
	table.size_flags_vertical = Control.SIZE_EXPAND_FILL
	table.custom_minimum_size = Vector2(0, 230)
	var table_style := StyleBoxFlat.new()
	table_style.bg_color = FELT
	table_style.border_color = FELT_EDGE
	table_style.set_border_width_all(7)
	table_style.set_corner_radius_all(110)
	table_style.shadow_color = Color(0, 0, 0, 0.35)
	table_style.shadow_size = 12
	table_style.shadow_offset = Vector2(0, 5)
	table_style.content_margin_left = 20
	table_style.content_margin_top = 12
	table_style.content_margin_right = 20
	table_style.content_margin_bottom = 12
	table.add_theme_stylebox_override("panel", table_style)
	page.add_child(table)

	var table_content := VBoxContainer.new()
	table_content.add_theme_constant_override("separation", 6)
	table_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	table.add_child(table_content)
	status_label = _label("", 18, PAPER)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	table_content.add_child(status_label)
	var trick_title := _label("CURRENT TRICK", 12, MUTED)
	trick_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	table_content.add_child(trick_title)
	table_play_area = Control.new()
	table_play_area.custom_minimum_size = Vector2(350, 190)
	table_play_area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	table_play_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	table_content.add_child(table_play_area)
	opponent_hands_layer = Control.new()
	opponent_hands_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	table_play_area.add_child(opponent_hands_layer)
	trick_cards_layer = Control.new()
	trick_cards_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	trick_cards_layer.draw.connect(_draw_table_markings)
	table_play_area.add_child(trick_cards_layer)

	var hand_title := _label("YOUR HAND  ·  Follow suit when possible  ·  ♥ 1 point  ·  Q♠ 13", 15, PAPER)
	page.add_child(hand_title)
	hand_row = HFlowContainer.new()
	hand_row.add_theme_constant_override("h_separation", 7)
	hand_row.add_theme_constant_override("v_separation", 7)
	hand_row.custom_minimum_size.y = CARD_SIZE.y
	page.add_child(hand_row)

	pass_button = Button.new()
	pass_button.text = "Pass selected cards"
	pass_button.custom_minimum_size = Vector2(0, 42)
	pass_button.pressed.connect(_on_pass_pressed)
	page.add_child(pass_button)

	round_button = Button.new()
	round_button.text = "Deal another hand"
	round_button.custom_minimum_size = Vector2(0, 42)
	round_button.visible = false
	round_button.pressed.connect(_on_round_button)
	page.add_child(round_button)

func _refresh(animate_play: bool = false, animate_deal: bool = false) -> void:
	var status := ""
	if game.passing_phase:
		status = "Choose 3 cards to pass %s." % game.pass_direction
	elif game.round_over:
		if game.match_over:
			status = "%s wins the match!  Final scores: %s" % [
				game.player_names[game.match_winner], _score_text()
			]
			round_button.text = "Start a new match"
		else:
			status = "Hand complete.  Scores: %s" % _score_text()
			round_button.text = "Deal another hand"
		round_button.visible = true
	else:
		round_button.visible = false
		if game.current_player == 0:
			status = last_trick_notice if not last_trick_notice.is_empty() else "Your turn — follow suit when you can."
		else:
			status = "%s is thinking…" % game.player_names[game.current_player]
	status_label.text = status
	pass_button.visible = game.passing_phase
	pass_button.text = "Pass %d selected card%s" % [
		selected_passing_cards.size(), "" if selected_passing_cards.size() == 1 else "s"
	]
	pass_button.disabled = selected_passing_cards.size() != 3

	var player_lines: Array[String] = []
	for player in 4:
		var prefix := "▶ " if player == game.current_player and not game.round_over else ""
		var dealer_note := "  ·  DEALER" if player == game.dealer else ""
		player_lines.append("%s%s%s · %d cards · %d points" % [
			prefix, game.player_names[player], dealer_note, game.cards_for(player).size(), game.scores[player]
		])
	players_label.text = "       ".join(player_lines)

	_render_opponent_hands(animate_deal)
	var visible_trick: Array[Dictionary] = game.trick if not game.trick.is_empty() else last_completed_trick
	_render_trick(visible_trick, animate_play and not visible_trick.is_empty())

	for child in hand_row.get_children():
		child.queue_free()
	for i in game.cards_for(0).size():
		var card: Dictionary = game.cards_for(0)[i]
		var button: Button = HeartsPlayingCardScript.new()
		button.set_card(card)
		button.custom_minimum_size = CARD_SIZE
		var card_color := Color("#e8bf72") if selected_passing_cards.has(card) else Color("#f3eddf")
		button.add_theme_stylebox_override("normal", _card_style(card_color))
		button.add_theme_stylebox_override("hover", _card_style(Color("#fff8e9")))
		button.add_theme_stylebox_override("disabled", _card_style(Color("#a5afa4")))
		button.disabled = not game.passing_phase and (
			game.current_player != 0 or game.round_over or not game.legal_cards(0).has(card)
		)
		button.pressed.connect(_on_card_pressed.bind(card))
		hand_row.add_child(button)

func _draw_table_markings() -> void:
	var center := trick_cards_layer.size / 2
	trick_cards_layer.draw_arc(center, 43, 0.0, TAU, 48, Color("#ffffff", 0.12), 1.0)
	trick_cards_layer.draw_circle(center, 2.5, Color("#ffffff", 0.28))

func _render_opponent_hands(animate_deal: bool) -> void:
	for child in opponent_hands_layer.get_children():
		child.queue_free()
	opponent_hand_cards = [[], [], [], []]
	for player in range(1, 4):
		var count: int = game.cards_for(player).size()
		for index in count:
			var card: Button = HeartsPlayingCardScript.new()
			card.set_back()
			card.custom_minimum_size = BACK_SIZE
			card.disabled = true
			card.add_theme_stylebox_override("normal", _card_style(Color("#f7f3e8")))
			card.add_theme_stylebox_override("disabled", _card_style(Color("#f7f3e8")))
			if animate_deal:
				card.modulate.a = 0.0
			opponent_hands_layer.add_child(card)
			opponent_hand_cards[player].append(card)
	_layout_opponent_hands()

func _layout_opponent_hands() -> void:
	for player in range(1, 4):
		var cards: Array = opponent_hand_cards[player]
		var count := cards.size()
		var total_width := BACK_SIZE.x + maxi(count - 1, 0) * BACK_STEP
		var total_height := BACK_SIZE.y + maxi(count - 1, 0) * BACK_STEP
		for index in count:
			var card := cards[index] as Control
			match player:
				1:
					card.position = Vector2(25, (table_play_area.size.y - total_height) / 2 + index * BACK_STEP)
				2:
					card.position = Vector2((table_play_area.size.x - total_width) / 2 + index * BACK_STEP, 14)
				3:
					card.position = Vector2(table_play_area.size.x - BACK_SIZE.x - 25, (table_play_area.size.y - total_height) / 2 + index * BACK_STEP)

func _render_trick(plays: Array[Dictionary], animate_last: bool) -> void:
	for child in trick_cards_layer.get_children():
		child.queue_free()
	if plays.is_empty():
		return

	var card_size := Vector2(58, 82)
	var offsets := [
		Vector2(0, card_size.y * 0.62),
		Vector2(-card_size.x * 1.35, 0),
		Vector2(0, -card_size.y * 0.62),
		Vector2(card_size.x * 1.35, 0)
	]
	var center := trick_cards_layer.size / 2
	for index in plays.size():
		var play: Dictionary = plays[index]
		var card: Button = HeartsPlayingCardScript.new()
		card.set_card(play["card"])
		card.custom_minimum_size = card_size
		card.add_theme_font_size_override("font_size", 18)
		card.add_theme_stylebox_override("normal", _card_style(Color("#f7f3e8")))
		card.add_theme_stylebox_override("disabled", _card_style(Color("#f7f3e8")))
		card.disabled = true
		trick_cards_layer.add_child(card)
		var seat: int = play["player"]
		var target: Vector2 = center + offsets[seat] - card_size / 2
		card.position = target
		if animate_last and index == plays.size() - 1:
			card.position = center - card_size / 2
			card.scale = Vector2(0.72, 0.72)
			card.pivot_offset = card_size / 2
			var play_tween := create_tween().set_parallel()
			play_tween.tween_property(card, "position", target, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			play_tween.tween_property(card, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _animate_hand_deal() -> void:
	await get_tree().process_frame
	if not is_instance_valid(hand_row) or not is_instance_valid(trick_cards_layer):
		return
	_layout_opponent_hands()
	var cards_by_player: Array = [
		hand_row.get_children(),
		opponent_hand_cards[1],
		opponent_hand_cards[2],
		opponent_hand_cards[3]
	]
	var deal_tween := create_tween().set_parallel()
	var deal_index := 0
	var cards_dealt := 0
	for card_index in game.cards_for(0).size():
		for offset in range(1, HeartsGameScript.PLAYER_COUNT + 1):
			var player: int = (game.dealer + offset) % HeartsGameScript.PLAYER_COUNT
			if card_index >= cards_by_player[player].size():
				continue
			var card := cards_by_player[player][card_index] as Control
			var parent := card.get_parent() as Control
			var dealer_position := _local_position(parent, _dealer_origin())
			var target: Vector2 = card.position
			card.position = dealer_position - card.size / 2
			card.modulate.a = 0.2
			card.scale = Vector2(0.72, 0.72)
			card.pivot_offset = card.size / 2
			var delay := deal_index * 0.018
			deal_tween.tween_property(card, "position", target, 0.28).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			deal_tween.tween_property(card, "scale", Vector2.ONE, 0.28).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			deal_tween.tween_property(card, "modulate:a", 1.0, 0.2).set_delay(delay)
			deal_index += 1
			cards_dealt += 1
	if cards_dealt > 0:
		await deal_tween.finished

func _dealer_origin() -> Vector2:
	var center := table_play_area.size / 2
	match game.dealer:
		0:
			return Vector2(center.x, table_play_area.size.y - 18)
		1:
			return Vector2(BACK_SIZE.x + 28, center.y)
		2:
			return Vector2(center.x, BACK_SIZE.y + 18)
		3:
			return Vector2(table_play_area.size.x - BACK_SIZE.x - 28, center.y)
	return center

func _local_position(parent: Control, table_position: Vector2) -> Vector2:
	var global_position: Vector2 = table_play_area.get_global_transform() * table_position
	return parent.get_global_transform().affine_inverse() * global_position

func _advance_bots() -> void:
	while not game.round_over and not game.passing_phase and game.current_player != 0:
		await get_tree().create_timer(0.32).timeout
		var card := game.choose_bot_card()
		if card.is_empty():
			return
		var result := _play_card(card)
		_record_trick_notice(result)
		_refresh(true)
		if result["trick_complete"]:
			await get_tree().create_timer(0.62).timeout
			if game.trick.is_empty():
				last_completed_trick.clear()
				_refresh()

func _on_card_pressed(card: Dictionary) -> void:
	if game.passing_phase:
		if selected_passing_cards.has(card):
			selected_passing_cards.erase(card)
		elif selected_passing_cards.size() < 3:
			selected_passing_cards.append(card)
		_refresh()
		return
	var result := _play_card(card)
	if not result["played"]:
		return
	_record_trick_notice(result)
	_refresh(true)
	if result["trick_complete"]:
		call_deferred("_clear_completed_trick")
	call_deferred("_advance_bots")

func _on_pass_pressed() -> void:
	if not game.complete_passing(selected_passing_cards):
		return
	selected_passing_cards.clear()
	_refresh()
	call_deferred("_advance_bots")

func _on_round_button() -> void:
	if game.match_over:
		game.scores = [0, 0, 0, 0]
		game.rounds_dealt = 0
	game.deal_round()
	selected_passing_cards.clear()
	last_trick_notice = ""
	last_completed_trick.clear()
	_refresh(false, true)
	await _animate_hand_deal()
	_advance_bots()

func _record_trick_notice(result: Dictionary) -> void:
	if not result["trick_complete"]:
		return
	var winner: int = result["trick_winner"]
	var points: int = result["points"]
	var score_note := " · %d points collected" % points if points > 0 else " · no points"
	last_trick_notice = "%s takes the trick%s." % [game.player_names[winner], score_note]

func _play_card(card: Dictionary) -> Dictionary:
	var previous_trick: Array[Dictionary] = []
	for play in game.trick:
		previous_trick.append(play.duplicate(true))
	var result: Dictionary = game.play_card(card)
	if not result["played"]:
		return result
	last_completed_trick.clear()
	if result["trick_complete"]:
		previous_trick.append({
			"player": result["player"],
			"card": result["card"].duplicate()
		})
		last_completed_trick = previous_trick
	return result

func _clear_completed_trick() -> void:
	await get_tree().create_timer(0.62).timeout
	if not is_inside_tree() or not game.trick.is_empty():
		return
	last_completed_trick.clear()
	_refresh()

func _score_text() -> String:
	var parts: Array[String] = []
	for player in 4:
		parts.append("%s %d" % [game.player_names[player], game.scores[player]])
	return " · ".join(parts)

func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label

func _card_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(7)
	style.content_margin_left = 6
	style.content_margin_top = 6
	style.content_margin_right = 6
	style.content_margin_bottom = 6
	style.border_color = Color("#d8cfbb")
	style.set_border_width_all(1)
	style.shadow_color = Color(0, 0, 0, 0.28)
	style.shadow_size = 3
	style.shadow_offset = Vector2(1, 2)
	return style
