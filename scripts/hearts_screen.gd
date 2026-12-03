extends Control

signal exit_requested

const HeartsGameScript = preload("res://scripts/hearts_game.gd")

const INK := Color("#172728")
const PAPER := Color("#f3eddf")
const MUTED := Color("#b7c8bb")
const ACCENT := Color("#d8a85f")
const GREEN := Color("#31534a")
const RED := Color("#df8f82")
const SUIT_MARKS := {"C": "♣", "D": "♦", "S": "♠", "H": "♥"}

var game := HeartsGameScript.new()
var status_label: Label
var players_label: Label
var trick_label: Label
var hand_row: HFlowContainer
var pass_button: Button
var round_button: Button
var last_trick_notice := ""
var selected_passing_cards: Array[Dictionary] = []

func _ready() -> void:
	_build_screen()
	_refresh()
	call_deferred("_advance_bots")

func _build_screen() -> void:
	var background := ColorRect.new()
	background.color = INK
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 34)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_right", 34)
	margin.add_theme_constant_override("margin_bottom", 22)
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
	title.text = "HEARTS"
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", PAPER)
	top.add_child(title)

	players_label = _label("", 15, MUTED)
	players_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(players_label)

	var table := PanelContainer.new()
	table.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var table_style := StyleBoxFlat.new()
	table_style.bg_color = GREEN
	table_style.set_corner_radius_all(18)
	table_style.content_margin_left = 24
	table_style.content_margin_top = 22
	table_style.content_margin_right = 24
	table_style.content_margin_bottom = 22
	table.add_theme_stylebox_override("panel", table_style)
	page.add_child(table)

	var table_content := VBoxContainer.new()
	table_content.add_theme_constant_override("separation", 14)
	table_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	table.add_child(table_content)
	var table_top_space := Control.new()
	table_top_space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	table_content.add_child(table_top_space)
	status_label = _label("", 18, PAPER)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	table_content.add_child(status_label)
	var trick_title := _label("CURRENT TRICK", 12, MUTED)
	trick_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	table_content.add_child(trick_title)
	trick_label = _label("", 20, PAPER)
	trick_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	table_content.add_child(trick_label)
	var table_bottom_space := Control.new()
	table_bottom_space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	table_content.add_child(table_bottom_space)

	var hand_title := _label("YOUR HAND · Choose an enabled card · Hearts = 1 point · Q♠ = 13", 15, PAPER)
	page.add_child(hand_title)
	hand_row = HFlowContainer.new()
	hand_row.add_theme_constant_override("h_separation", 7)
	hand_row.add_theme_constant_override("v_separation", 7)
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

func _refresh() -> void:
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
		player_lines.append("%s%s · %d cards · %d points" % [
			prefix, game.player_names[player], game.cards_for(player).size(), game.scores[player]
		])
	players_label.text = "       ".join(player_lines)

	var trick_parts: Array[String] = []
	for play in game.trick:
		trick_parts.append("%s: %s" % [
			game.player_names[play["player"]], _compact_card_text(play["card"])
		])
	trick_label.text = "        ·        ".join(trick_parts) if not trick_parts.is_empty() else "The table is clear"

	for child in hand_row.get_children():
		child.queue_free()
	for i in game.cards_for(0).size():
		var card: Dictionary = game.cards_for(0)[i]
		var button := Button.new()
		button.text = _card_text(card)
		button.custom_minimum_size = Vector2(64, 82)
		button.add_theme_font_size_override("font_size", 17)
		var color: Color = RED if card["suit"] == "H" or card["suit"] == "D" else INK
		button.add_theme_color_override("font_color", color)
		var card_color := Color("#e8bf72") if selected_passing_cards.has(card) else Color("#f3eddf")
		button.add_theme_stylebox_override("normal", _card_style(card_color))
		button.add_theme_stylebox_override("hover", _card_style(Color("#fff8e9")))
		button.add_theme_stylebox_override("disabled", _card_style(Color("#a5afa4")))
		button.disabled = not game.passing_phase and (
			game.current_player != 0 or game.round_over or not game.legal_cards(0).has(card)
		)
		button.pressed.connect(_on_card_pressed.bind(card))
		hand_row.add_child(button)

func _advance_bots() -> void:
	while not game.round_over and not game.passing_phase and game.current_player != 0:
		await get_tree().create_timer(0.32).timeout
		var card := game.choose_bot_card()
		if card.is_empty():
			return
		var result := game.play_card(card)
		_record_trick_notice(result)
		_refresh()
		if result["trick_complete"]:
			await get_tree().create_timer(0.45).timeout

func _on_card_pressed(card: Dictionary) -> void:
	if game.passing_phase:
		if selected_passing_cards.has(card):
			selected_passing_cards.erase(card)
		elif selected_passing_cards.size() < 3:
			selected_passing_cards.append(card)
		_refresh()
		return
	var result := game.play_card(card)
	if not result["played"]:
		return
	_record_trick_notice(result)
	_refresh()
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
	_refresh()
	call_deferred("_advance_bots")

func _record_trick_notice(result: Dictionary) -> void:
	if not result["trick_complete"]:
		return
	var winner: int = result["trick_winner"]
	var points: int = result["points"]
	var score_note := " · %d points collected" % points if points > 0 else " · no points"
	last_trick_notice = "%s takes the trick%s." % [game.player_names[winner], score_note]

func _score_text() -> String:
	var parts: Array[String] = []
	for player in 4:
		parts.append("%s %d" % [game.player_names[player], game.scores[player]])
	return " · ".join(parts)

func _card_text(card: Dictionary) -> String:
	return "%s\n%s" % [_card_rank(card), SUIT_MARKS[card["suit"]]]

func _compact_card_text(card: Dictionary) -> String:
	return "%s%s" % [_card_rank(card), SUIT_MARKS[card["suit"]]]

func _card_rank(card: Dictionary) -> String:
	var rank_names := {11: "J", 12: "Q", 13: "K", 14: "A"}
	return rank_names.get(card["rank"], str(card["rank"]))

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
	return style
