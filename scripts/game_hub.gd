extends Control

signal game_selected(scene: PackedScene)

const HEARTS_SCENE: PackedScene = preload("res://scenes/games/hearts.tscn")
const CHESS_SCENE: PackedScene = preload("res://scenes/games/chess.tscn")
const DRAGON_FARM_SCENE: PackedScene = preload("res://scenes/games/dragon_farm.tscn")

const INK := Color("#172728")
const PAPER := Color("#f3eddf")
const MUTED := Color("#b7c8bb")
const ACCENT := Color("#d8a85f")
const PANEL := Color("#243738")

var active_game: Node

func _ready() -> void:
	game_selected.connect(_open_game)
	_build_hub()

func _build_hub() -> void:
	var background := ColorRect.new()
	background.color = INK
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 52)
	margin.add_theme_constant_override("margin_top", 32)
	margin.add_theme_constant_override("margin_right", 52)
	margin.add_theme_constant_override("margin_bottom", 32)
	add_child(margin)

	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 20)
	margin.add_child(page)

	var eyebrow := _label("A LITTLE CORNER OF PLAY", 14, ACCENT)
	page.add_child(eyebrow)
	var title := _label("Game Garden", 48, PAPER)
	page.add_child(title)
	var intro := _label("Classic tables today. Original worlds tomorrow.", 20, MUTED)
	page.add_child(intro)

	var games := HBoxContainer.new()
	games.add_theme_constant_override("separation", 18)
	page.add_child(games)
	games.add_child(_game_card(
		"01  ·  HEARTS",
		"A warm, four-player trick-taking table. Play a hand against three thoughtful bots.",
		"Play Hearts",
		func(): game_selected.emit(HEARTS_SCENE)
	))
	games.add_child(_game_card(
		"02  ·  CHESS",
		"A quiet local chessboard for two. Find legal moves, give check, and play to mate.",
		"Play Chess",
		func(): game_selected.emit(CHESS_SCENE)
	))
	games.add_child(_game_card(
		"03  ·  EMBERHOM",
		"A short farming-and-adventure draft. Discover an egg, raise Ember, and defend the village.",
		"Play Emberhom",
		func(): game_selected.emit(DRAGON_FARM_SCENE)
	))

	var roadmap_title := _label("GROWING GARDENS", 16, ACCENT)
	page.add_child(roadmap_title)
	var roadmap := HBoxContainer.new()
	roadmap.add_theme_constant_override("separation", 18)
	page.add_child(roadmap)
	roadmap.add_child(_roadmap_card(
		"Emberhom",
		"The initial top-down draft is now playable. The full kingdom story and seasonal systems remain on the road ahead."
	))

	var footer := _label("Made for curious minds · All game content and presentation are original.", 13, MUTED)
	page.add_child(footer)

func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label

func _game_card(title: String, description: String, action: String, on_press: Callable) -> Control:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(0, 205)
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL
	style.set_corner_radius_all(14)
	style.content_margin_left = 22
	style.content_margin_top = 20
	style.content_margin_right = 22
	style.content_margin_bottom = 20
	panel.add_theme_stylebox_override("panel", style)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	panel.add_child(content)
	content.add_child(_label(title, 18, ACCENT))
	content.add_child(_label(description, 16, PAPER))
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(spacer)
	var button := Button.new()
	button.text = action
	button.custom_minimum_size = Vector2(0, 44)
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", INK)
	button.add_theme_stylebox_override("normal", _button_style(ACCENT))
	button.add_theme_stylebox_override("hover", _button_style(Color("#e9bf7e")))
	button.add_theme_stylebox_override("pressed", _button_style(Color("#bd8c48")))
	button.pressed.connect(on_press)
	content.add_child(button)
	return panel

func _roadmap_card(title: String, description: String) -> Control:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#1d3031")
	style.set_corner_radius_all(12)
	style.content_margin_left = 18
	style.content_margin_top = 14
	style.content_margin_right = 18
	style.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", style)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	content.add_child(_label(title, 18, PAPER))
	content.add_child(_label(description, 14, MUTED))
	panel.add_child(content)
	return panel

func _button_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(8)
	style.content_margin_left = 12
	style.content_margin_top = 8
	style.content_margin_right = 12
	style.content_margin_bottom = 8
	return style

func _open_game(scene: PackedScene) -> void:
	if is_instance_valid(active_game):
		active_game.queue_free()
	active_game = scene.instantiate()
	active_game.connect("exit_requested", _close_game)
	add_child(active_game)

func _close_game() -> void:
	if is_instance_valid(active_game):
		active_game.queue_free()
	active_game = null
