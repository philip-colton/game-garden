extends Control

signal exit_requested

const INK := Color("#172728")
const PAPER := Color("#f3eddf")
const MUTED := Color("#b7c8bb")
const ACCENT := Color("#d8a85f")
const GREEN := Color("#557664")
const LIGHT_GREEN := Color("#91a46f")
const SOIL := Color("#73543d")
const RED := Color("#d66c61")

const TILE_SIZE := 46
const MAP_WIDTH := 16
const MAP_HEIGHT := 10

var player := Vector2i(2, 5)
var plot_origin := Vector2i(4, 3)
var plot_size := Vector2i(3, 3)
var egg_position := Vector2i(11, 3)
var gate_position := Vector2i(14, 5)
var enemy_position := Vector2i(12, 7)
var crops: Dictionary = {}
var selected_tool := 1
var crops_harvested := 0
var egg_found := false
var dragon_hatched := false
var bond := 0
var enemy_health := 4
var boss_defeated := false
var choice_made := ""
var mode := "farm"
var dragon_cooldown := 0.0
var status_text := "Till a 3x3 patch, then plant and water."
var quest_text := "1. Prepare the homestead"

var status_label: Label
var quest_label: Label
var tool_label: Label
var choice_panel: PanelContainer
var choice_text: Label

func _ready() -> void:
	for y in range(plot_origin.y, plot_origin.y + plot_size.y):
		for x in range(plot_origin.x, plot_origin.x + plot_size.x):
			crops[Vector2i(x, y)] = 0
	set_process(true)
	_build_screen()
	queue_redraw()

func _build_screen() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var top := HBoxContainer.new()
	top.position = Vector2(24, 18)
	top.size = Vector2(1052, 44)
	add_child(top)
	var back := Button.new()
	back.text = "<  Garden"
	back.pressed.connect(func(): exit_requested.emit())
	top.add_child(back)
	var title_spacer := Control.new()
	title_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title_spacer)
	var title := Label.new()
	title.text = "EMBERHOM"
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", ACCENT)
	top.add_child(title)

	quest_label = _ui_label("", 16, PAPER)
	quest_label.position = Vector2(24, 70)
	quest_label.size = Vector2(690, 28)
	add_child(quest_label)
	status_label = _ui_label("", 14, MUTED)
	status_label.position = Vector2(24, 100)
	status_label.size = Vector2(690, 52)
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(status_label)

	tool_label = _ui_label("", 14, PAPER)
	tool_label.position = Vector2(24, 710)
	tool_label.size = Vector2(690, 28)
	add_child(tool_label)

	var side := VBoxContainer.new()
	side.position = Vector2(780, 70)
	side.size = Vector2(280, 630)
	side.add_theme_constant_override("separation", 10)
	add_child(side)
	side.add_child(_ui_label("THE PLOT", 13, ACCENT))
	side.add_child(_ui_label("WASD / arrows move\n1 Tiller  2 Seed  3 Water  4 Harvest\nE interact  F attack  Space dragon", 15, PAPER))
	side.add_child(_ui_label("DRAGON", 13, ACCENT))
	choice_text = _ui_label("Egg not found", 15, PAPER)
	side.add_child(choice_text)
	side.add_child(_ui_label("MIDPOINT", 13, ACCENT))
	side.add_child(_ui_label("Protect the village or answer the kingdom's call.", 15, MUTED))

	choice_panel = PanelContainer.new()
	choice_panel.position = Vector2(250, 260)
	choice_panel.size = Vector2(600, 210)
	choice_panel.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = _panel_color()
	style.set_corner_radius_all(14)
	style.content_margin_left = 24
	style.content_margin_top = 20
	style.content_margin_right = 24
	style.content_margin_bottom = 20
	choice_panel.add_theme_stylebox_override("panel", style)
	add_child(choice_panel)
	var choice_column := VBoxContainer.new()
	choice_column.add_theme_constant_override("separation", 12)
	choice_panel.add_child(choice_column)
	var prompt := _ui_label("", 20, PAPER)
	prompt.name = "ChoicePrompt"
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	choice_column.add_child(prompt)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 14)
	choice_column.add_child(buttons)
	var war := Button.new()
	war.text = "Go to war"
	war.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	war.pressed.connect(func(): _make_choice("war"))
	buttons.add_child(war)
	var stay := Button.new()
	stay.text = "Stay and defend"
	stay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stay.pressed.connect(func(): _make_choice("stay"))
	buttons.add_child(stay)
	_refresh_ui()

func _panel_color() -> Color:
	return Color("#243738")

func _ui_label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label

func _process(delta: float) -> void:
	if dragon_cooldown > 0.0:
		dragon_cooldown -= delta
		_refresh_ui()

func _input(event: InputEvent) -> void:
	if not event.is_pressed():
		return
	if mode == "choice" or mode == "ending":
		return

	var direction := Vector2i.ZERO
	if event.is_action_pressed("ui_left") or event is InputEventKey and event.keycode == KEY_A:
		direction = Vector2i(-1, 0)
	elif event.is_action_pressed("ui_right") or event is InputEventKey and event.keycode == KEY_D:
		direction = Vector2i(1, 0)
	elif event.is_action_pressed("ui_up") or event is InputEventKey and event.keycode == KEY_W:
		direction = Vector2i(0, -1)
	elif event.is_action_pressed("ui_down") or event is InputEventKey and event.keycode == KEY_S:
		direction = Vector2i(0, 1)

	if direction != Vector2i.ZERO:
		var destination := player + direction
		if destination.x >= 0 and destination.x < MAP_WIDTH and destination.y >= 0 and destination.y < MAP_HEIGHT:
			player = destination
			if destination.x >= 13 and egg_found and mode != "choice" and mode != "ending":
				mode = "hike"
				status_text = "The eastern trail opens. Ember senses the ash-wraith ahead."
				quest_text = "4. Reach the threatened hillside"

	if event is InputEventKey:
		match event.keycode:
			KEY_1:
				selected_tool = 1
			KEY_2:
				selected_tool = 2
			KEY_3:
				selected_tool = 3
			KEY_4:
				selected_tool = 4
			KEY_E:
				_interact()
			KEY_F:
				_attack()
			KEY_SPACE:
				_dragon_action()

	_refresh_ui()
	queue_redraw()

func _interact() -> void:
	if mode == "hike":
		if player.distance_to(enemy_position) <= 1:
			status_text = "Use F to attack the ash-wraith. Let Ember help with Space."
		return
	if player.distance_to(egg_position) <= 1 and not egg_found:
		egg_found = true
		dragon_hatched = true
		bond = 1
		status_text = "A warm egg hatches. The little dragon Ember answers your hand."
		quest_text = "2. Learn Ember's gift"
		return
	if _in_plot(player):
		_on_plot_action()

func _on_plot_action() -> void:
	var state: int = crops.get(player, -1)
	match selected_tool:
		1:
			if state == 0:
				crops[player] = 1
				status_text = "The soil is open for seed."
			else:
				status_text = "This patch is already worked."
		2:
			if state == 1:
				crops[player] = 2
				status_text = "A sunseed is planted."
			else:
				status_text = "Till the soil before planting."
		3:
			if state == 2:
				crops[player] = 3
				status_text = "The spring rain-soaked seed begins to grow."
				if not egg_found:
					status_text += " Something warm glimmers by the eastern stones."
			else:
				status_text = "Plant a seed before watering."
		4:
			if state == 3:
				crops[player] = 0
				crops_harvested += 1
				status_text = "Sunseed harvested."
				if crops_harvested == 1:
					status_text += " Visit the stones to discover the egg."
				if crops_harvested >= 3 and egg_found:
					quest_text = "3. Reach the hillside trail"
					status_text = "The homestead is ready. Follow the eastern trail."
			else:
				status_text = "Nothing is ready to harvest."

	if crops_harvested >= 3 and egg_found:
		quest_text = "3. Reach the hillside trail"

func _attack() -> void:
	if mode != "hike":
		status_text = "The trail is east of the homestead. Reach the warning beacon."
		return
	if player.distance_to(enemy_position) <= 1:
		enemy_health -= 1
		status_text = "Your sling strike lands."
		if enemy_health <= 0:
			_defeat_enemy()

func _dragon_action() -> void:
	if not dragon_hatched:
		status_text = "Ember has not hatched yet."
		return
	if dragon_cooldown > 0.0:
		status_text = "Ember needs a moment to catch breath."
		return
	dragon_cooldown = 5.0
	if mode == "hike":
		if player.distance_to(enemy_position) <= 3:
			enemy_health -= 2
			bond += 1
			status_text = "Ember sweeps the wraith with warm amber fire."
			if enemy_health <= 0:
				_defeat_enemy()
		else:
			status_text = "Ember roars toward the trail."
	else:
		var watered := 0
		for y in range(plot_origin.y, plot_origin.y + plot_size.y):
			for x in range(plot_origin.x, plot_origin.x + plot_size.x):
				var tile := Vector2i(x, y)
				if crops.get(tile, 0) == 2:
					crops[tile] = 3
					watered += 1
		bond += 1
		status_text = "Ember waters %d plot(s) with a bright ember-spray." % watered

func _defeat_enemy() -> void:
	boss_defeated = true
	mode = "choice"
	status_text = "The hillside clears. A village runner arrives with a summons."
	choice_panel.visible = true
	var prompt: Label = choice_panel.find_child("ChoicePrompt", true, false)
	prompt.text = "The kingdom is calling. Where will you stand?"

func _make_choice(choice: String) -> void:
	choice_made = choice
	mode = "ending"
	choice_panel.visible = false
	if choice == "war":
		status_text = "You and Ember join the king's march. The homestead will wait."
		quest_text = "Act I: The March to Cinder Keep"
	else:
		status_text = "You raise the village banners. Ember guards the harvest."
		quest_text = "Act I: The Village at Dawn"
	_refresh_ui()
	queue_redraw()

func _in_plot(tile: Vector2i) -> bool:
	return tile.x >= plot_origin.x and tile.x < plot_origin.x + plot_size.x and tile.y >= plot_origin.y and tile.y < plot_origin.y + plot_size.y

func _refresh_ui() -> void:
	if not is_instance_valid(status_label):
		return
	status_label.text = status_text
	quest_label.text = "QUEST  " + quest_text
	var tool_names := ["", "Tiller", "Seed", "Water", "Harvest"]
	var hatch_text := "Egg not found"
	if egg_found:
		hatch_text = "Ember · hatchling · bond %d" % bond
	choice_text.text = hatch_text
	tool_label.text = "Tool: %s   Sunseed: %d   Bond: %d" % [tool_names[selected_tool], crops_harvested, bond]

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), INK)
	var offset := Vector2(24, 154)
	for y in range(MAP_HEIGHT):
		for x in range(MAP_WIDTH):
			var tile := Vector2i(x, y)
			var color := LIGHT_GREEN
			if x >= 13:
				color = Color("#6f7d62")
			if y >= 7:
				color = Color("#647661")
			if _in_plot(tile):
				color = SOIL
			if x == 13:
				color = Color("#69745b")
			_draw_tile(offset + Vector2(x * TILE_SIZE, y * TILE_SIZE), TILE_SIZE, color)

	for y in range(plot_origin.y, plot_origin.y + plot_size.y):
		for x in range(plot_origin.x, plot_origin.x + plot_size.x):
			var tile := Vector2i(x, y)
			var stage: int = crops.get(tile, 0)
			if stage > 0:
				var crop_color := ACCENT if stage == 3 else Color("#c7b58d")
				var rect := Rect2(offset + Vector2(x * TILE_SIZE + 10, y * TILE_SIZE + 10), Vector2(26, 26))
				draw_rect(rect, SOIL if stage == 1 else crop_color)
				if stage >= 2:
					draw_circle(offset + Vector2(x * TILE_SIZE + 23, y * TILE_SIZE + 23), 7.0, GREEN)

	# Egg or hatchling
	if egg_found:
		draw_circle(offset + Vector2(egg_position.x * TILE_SIZE + 23, egg_position.y * TILE_SIZE + 23), 13.0, ACCENT)
		draw_circle(offset + Vector2(egg_position.x * TILE_SIZE + 23, egg_position.y * TILE_SIZE + 23), 7.0, RED)
	else:
		draw_circle(offset + Vector2(egg_position.x * TILE_SIZE + 23, egg_position.y * TILE_SIZE + 23), 12.0, PAPER)
		draw_circle(offset + Vector2(egg_position.x * TILE_SIZE + 23, egg_position.y * TILE_SIZE + 23), 7.0, ACCENT)

	# Trail marker and threat
	draw_rect(Rect2(offset + Vector2(gate_position.x * TILE_SIZE + 12, gate_position.y * TILE_SIZE + 8), Vector2(22, 30)), ACCENT)
	if mode == "hike" or not boss_defeated:
		draw_circle(offset + Vector2(enemy_position.x * TILE_SIZE + 23, enemy_position.y * TILE_SIZE + 23), 15.0, RED)

	# Player
	draw_rect(Rect2(offset + Vector2(player.x * TILE_SIZE + 10, player.y * TILE_SIZE + 8), Vector2(26, 32)), PAPER)
	draw_circle(offset + Vector2(player.x * TILE_SIZE + 23, player.y * TILE_SIZE + 20), 7.0, INK)

func _draw_tile(position: Vector2, size: int, color: Color) -> void:
	draw_rect(Rect2(position, Vector2(size - 2, size - 2)), color)
