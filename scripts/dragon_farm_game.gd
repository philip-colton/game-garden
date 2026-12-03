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
const WOOD := Color("#76543d")
const LEAF := Color("#3d6652")
const LEAF_LIGHT := Color("#64835a")
const WATER := Color("#5c9292")

const TILE_SIZE := 46
const MAP_WIDTH := 16
const MAP_HEIGHT := 10
const MAP_OFFSET := Vector2(24, 154)
const TREE_TILES := [
	Vector2i(0, 3), Vector2i(0, 8), Vector2i(2, 8), Vector2i(7, 1),
	Vector2i(8, 0), Vector2i(8, 2), Vector2i(8, 4), Vector2i(9, 3),
	Vector2i(10, 1), Vector2i(11, 2), Vector2i(13, 1), Vector2i(15, 2),
	Vector2i(15, 7), Vector2i(6, 8)
]

var player := Vector2i(2, 5)
var player_visual_position := Vector2(2, 5)
var player_facing := Vector2.RIGHT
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
var dragon_breath_timer := 0.0
var animation_time := 0.0
var status_text := "Till a 3x3 patch, then plant and water."
var quest_text := "1. Prepare the homestead"

var status_label: Label
var quest_label: Label
var tool_label: Label
var choice_panel: PanelContainer
var choice_text: Label

func _ready() -> void:
	player_visual_position = Vector2(player)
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
	animation_time += delta
	player_visual_position = player_visual_position.move_toward(Vector2(player), delta * 7.0)
	if dragon_cooldown > 0.0:
		dragon_cooldown -= delta
		_refresh_ui()
	if dragon_breath_timer > 0.0:
		dragon_breath_timer = maxf(0.0, dragon_breath_timer - delta)
	queue_redraw()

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
			player_facing = Vector2(direction)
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
		dragon_breath_timer = 0.7
		if player.distance_to(enemy_position) <= 3:
			enemy_health -= 2
			bond += 1
			status_text = "Ember sweeps the wraith with warm amber fire."
			if enemy_health <= 0:
				_defeat_enemy()
		else:
			status_text = "Ember roars toward the trail."
	else:
		dragon_breath_timer = 0.7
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
	var offset := MAP_OFFSET
	for y in range(MAP_HEIGHT):
		for x in range(MAP_WIDTH):
			var tile := Vector2i(x, y)
			_draw_tile(offset, tile)
	_draw_trail(offset)
	_draw_river(offset)
	_draw_mountains(offset)
	_draw_cottage(offset)
	_draw_fence(offset)
	_draw_trees(offset)
	_draw_meadow_details(offset)

	for y in range(plot_origin.y, plot_origin.y + plot_size.y):
		for x in range(plot_origin.x, plot_origin.x + plot_size.x):
			var tile := Vector2i(x, y)
			var stage: int = crops.get(tile, 0)
			if stage > 0:
				_draw_crop(offset, tile, stage)

	_draw_egg_or_dragon(offset)
	_draw_gate(offset)
	if mode == "hike" or not boss_defeated:
		_draw_wraith(offset)
	_draw_player_and_companion(offset)

func _draw_tile(offset: Vector2, tile: Vector2i) -> void:
	var color := LIGHT_GREEN
	var variation: int = posmod(tile.x * 7 + tile.y * 11, 5)
	if variation == 0:
		color = Color("#879d70")
	elif variation == 1:
		color = Color("#91a477")
	if tile.x >= 10:
		color = Color("#768568") if variation % 2 == 0 else Color("#82906b")
	if tile.y >= 7:
		color = Color("#71846a")
	if tile.x >= 12 and tile.y <= 3:
		color = Color("#777d69")
	if _in_plot(tile):
		color = SOIL
	var position := offset + Vector2(tile.x * TILE_SIZE, tile.y * TILE_SIZE)
	draw_rect(Rect2(position, Vector2(TILE_SIZE - 2, TILE_SIZE - 2)), color)
	if _in_plot(tile):
		draw_rect(Rect2(position + Vector2(3, 3), Vector2(TILE_SIZE - 8, TILE_SIZE - 8)), Color("#805f43"), false, 1.0)

func _draw_trail(offset: Vector2) -> void:
	var path := PackedVector2Array([
		_world_point(offset, Vector2(1.5, 6.4)),
		_world_point(offset, Vector2(5.2, 6.4)),
		_world_point(offset, Vector2(8.0, 6.1)),
		_world_point(offset, Vector2(9.7, 5.2)),
		_world_point(offset, Vector2(12.3, 5.2)),
		_world_point(offset, Vector2(14.5, 5.2))
	])
	draw_polyline(path, Color("#6c523b"), 18.0, true)
	draw_polyline(path, Color("#a18155"), 11.0, true)
	draw_polyline(path, Color("#b29465", 0.55), 2.0, true)

func _draw_river(offset: Vector2) -> void:
	var river := PackedVector2Array([
		_world_point(offset, Vector2(8.1, 9.0)),
		_world_point(offset, Vector2(9.0, 8.8)),
		_world_point(offset, Vector2(10.0, 9.0)),
		_world_point(offset, Vector2(11.0, 8.8)),
		_world_point(offset, Vector2(12.0, 9.0)),
		_world_point(offset, Vector2(13.0, 8.8)),
		_world_point(offset, Vector2(14.0, 9.0)),
		_world_point(offset, Vector2(15.7, 8.8))
	])
	draw_polyline(river, Color("#426b68"), 25.0, true)
	draw_polyline(river, WATER, 18.0, true)
	var ripple := sin(animation_time * 2.4) * 2.0
	for index in 5:
		var point := _world_point(offset, Vector2(9.0 + index * 1.2, 8.9))
		draw_line(point + Vector2(-4, ripple), point + Vector2(4, ripple), Color("#b4d2b0", 0.65), 1.5, true)

func _draw_mountains(offset: Vector2) -> void:
	var ridge := Color("#5d7164")
	var ridge_light := Color("#788672")
	_polygon([
		offset + Vector2(9 * TILE_SIZE, 4 * TILE_SIZE),
		offset + Vector2(10 * TILE_SIZE, 18),
		offset + Vector2(11 * TILE_SIZE, 4 * TILE_SIZE)
	], ridge)
	_polygon([
		offset + Vector2(10 * TILE_SIZE, 4 * TILE_SIZE),
		offset + Vector2(12 * TILE_SIZE, 0),
		offset + Vector2(14 * TILE_SIZE, 4 * TILE_SIZE)
	], ridge_light)
	_polygon([
		offset + Vector2(12 * TILE_SIZE, 4 * TILE_SIZE),
		offset + Vector2(14 * TILE_SIZE, 24),
		offset + Vector2(16 * TILE_SIZE, 4 * TILE_SIZE)
	], ridge)
	draw_line(offset + Vector2(12 * TILE_SIZE, 12), offset + Vector2(12.5 * TILE_SIZE, 29), Color("#e6dfc3"), 3.0)
	draw_line(offset + Vector2(13 * TILE_SIZE, 23), offset + Vector2(13.5 * TILE_SIZE, 34), Color("#e6dfc3"), 2.0)

func _draw_cottage(offset: Vector2) -> void:
	var base := _world_point(offset, Vector2(1.4, 1.4))
	draw_rect(Rect2(base + Vector2(-25, -5), Vector2(50, 34)), Color("#b78158"))
	draw_rect(Rect2(base + Vector2(-19, 1), Vector2(38, 28)), Color("#d3ac75"))
	_polygon([
		base + Vector2(-32, 0),
		base + Vector2(0, -26),
		base + Vector2(32, 0)
	], Color("#694a42"))
	draw_rect(Rect2(base + Vector2(-6, 12), Vector2(12, 17)), WOOD)
	draw_rect(Rect2(base + Vector2(-21, 5), Vector2(10, 9)), Color("#90b7af"))
	draw_rect(Rect2(base + Vector2(11, 5), Vector2(10, 9)), Color("#90b7af"))
	draw_line(base + Vector2(-21, 9), base + Vector2(-11, 9), PAPER, 1.0)
	draw_line(base + Vector2(16, 5), base + Vector2(16, 14), PAPER, 1.0)
	draw_rect(Rect2(base + Vector2(16, -24), Vector2(9, 14)), WOOD)

func _draw_fence(offset: Vector2) -> void:
	var left := offset.x + 3 * TILE_SIZE
	var right := offset.x + 7 * TILE_SIZE
	var top := offset.y + 2.5 * TILE_SIZE
	var bottom := offset.y + 6 * TILE_SIZE
	var fence := Color("#d0b27a")
	draw_line(Vector2(left, top), Vector2(right, top), fence, 3.0)
	draw_line(Vector2(left, top), Vector2(left, bottom), fence, 3.0)
	draw_line(Vector2(right, top), Vector2(right, bottom), fence, 3.0)
	draw_line(Vector2(left, bottom), Vector2(offset.x + 4 * TILE_SIZE, bottom), fence, 3.0)
	draw_line(Vector2(offset.x + 5.7 * TILE_SIZE, bottom), Vector2(right, bottom), fence, 3.0)
	for x in range(3, 8):
		_fence_post(Vector2(offset.x + x * TILE_SIZE, top), fence)
		_fence_post(Vector2(offset.x + x * TILE_SIZE, bottom), fence)
	for y in range(3, 6):
		_fence_post(Vector2(left, offset.y + y * TILE_SIZE), fence)
		_fence_post(Vector2(right, offset.y + y * TILE_SIZE), fence)

func _fence_post(position: Vector2, color: Color) -> void:
	draw_rect(Rect2(position - Vector2(2, 6), Vector2(4, 13)), WOOD)
	draw_rect(Rect2(position - Vector2(3, 8), Vector2(6, 3)), color)

func _draw_trees(offset: Vector2) -> void:
	for tree_tile in TREE_TILES:
		var center := _world_point(offset, Vector2(tree_tile) + Vector2(0.5, 0.5))
		_draw_tree(center, int(posmod(tree_tile.x + tree_tile.y, 2)))

func _draw_tree(center: Vector2, variant: int) -> void:
	draw_rect(Rect2(center + Vector2(-4, 2), Vector2(8, 19)), WOOD)
	var canopy := LEAF if variant == 0 else LEAF_LIGHT
	draw_circle(center + Vector2(-5, -4), 12.0, Color("#345743"))
	draw_circle(center + Vector2(6, -6), 13.0, canopy)
	draw_circle(center + Vector2(0, -13), 12.0, Color("#53784f"))
	draw_circle(center + Vector2(-4, -15), 4.0, Color("#779260", 0.8))

func _draw_meadow_details(offset: Vector2) -> void:
	for index in 42:
		var x := posmod(index * 17 + 5, MAP_WIDTH)
		var y := posmod(index * 11 + 2, MAP_HEIGHT)
		var tile := Vector2i(x, y)
		if _in_plot(tile) or _is_tree_tile(tile) or tile.y >= 8 or tile.x >= 13 and tile.y < 4:
			continue
		var point := _world_point(offset, Vector2(tile) + Vector2(0.5, 0.5))
		var sway := sin(animation_time * 1.7 + index) * 1.5
		if index % 4 == 0:
			draw_circle(point + Vector2(sway, -2), 2.0, Color("#f0d895"))
			draw_circle(point + Vector2(3 + sway, 2), 1.6, Color("#e5ab9b"))
		else:
			draw_line(point + Vector2(-2, 3), point + Vector2(sway, -2), Color("#b1c184", 0.8), 1.3, true)

func _draw_crop(offset: Vector2, tile: Vector2i, stage: int) -> void:
	var center := _world_point(offset, Vector2(tile) + Vector2(0.5, 0.5))
	var sway := sin(animation_time * 2.5 + tile.x * 0.8 + tile.y) * 2.0
	if stage == 1:
		draw_rect(Rect2(center + Vector2(-12, -9), Vector2(24, 18)), Color("#533d31"))
		return
	var height := 9.0 if stage == 2 else 16.0
	var crop_color := Color("#a6bd6d") if stage == 2 else Color("#edc86f")
	draw_line(center + Vector2(0, 10), center + Vector2(sway, -height), GREEN, 3.0, true)
	draw_line(center + Vector2(sway, 1), center + Vector2(-9 + sway, -5), crop_color, 3.0, true)
	draw_line(center + Vector2(sway, -3), center + Vector2(9 + sway, -9), crop_color, 3.0, true)
	draw_circle(center + Vector2(sway, -height), 4.0 if stage == 3 else 2.0, ACCENT if stage == 3 else Color("#e5d38f"))
	if stage == 3:
		draw_circle(center + Vector2(-6 + sway, -10), 2.0, PAPER)

func _draw_egg_or_dragon(offset: Vector2) -> void:
	if dragon_hatched:
		return
	var center := _world_point(offset, Vector2(egg_position) + Vector2(0.5, 0.5))
	var glow := 12.0 + sin(animation_time * 3.2) * 2.0
	draw_circle(center, glow + 6.0, Color("#e8bf72", 0.13))
	draw_circle(center, glow, Color("#e8bf72", 0.22))
	_draw_ellipse(center + Vector2(0, 4), Vector2(9, 12), PAPER)
	_draw_ellipse(center + Vector2(0, 4), Vector2(5, 8), ACCENT)
	draw_line(center + Vector2(-3, 3), center + Vector2(2, -1), Color("#fff1c8"), 2.0)

func _draw_gate(offset: Vector2) -> void:
	var base := _world_point(offset, Vector2(gate_position) + Vector2(0.5, 0.5))
	draw_rect(Rect2(base + Vector2(-12, -17), Vector2(5, 34)), WOOD)
	draw_rect(Rect2(base + Vector2(7, -17), Vector2(5, 34)), WOOD)
	draw_rect(Rect2(base + Vector2(-16, -21), Vector2(32, 6)), Color("#bc925c"))
	draw_circle(base + Vector2(0, -23), 5.0 + sin(animation_time * 2.0), ACCENT)

func _draw_wraith(offset: Vector2) -> void:
	var center := _world_point(offset, Vector2(enemy_position) + Vector2(0.5, 0.5))
	var hover := sin(animation_time * 3.5) * 3.0
	var pulse := 13.0 + sin(animation_time * 4.0) * 1.5
	draw_circle(center + Vector2(0, hover), pulse + 7.0, Color("#cf7467", 0.12))
	draw_circle(center + Vector2(0, hover), pulse, Color("#624b52"))
	draw_circle(center + Vector2(-4, hover - 2), 2.0, Color("#f2c47b"))
	draw_circle(center + Vector2(4, hover - 2), 2.0, Color("#f2c47b"))
	draw_line(center + Vector2(-10, hover + 9), center + Vector2(-15, hover + 18), Color("#624b52"), 3.0)
	draw_line(center + Vector2(10, hover + 9), center + Vector2(15, hover + 18), Color("#624b52"), 3.0)

func _draw_player_and_companion(offset: Vector2) -> void:
	var phase := animation_time * 10.0
	var walking := player_visual_position.distance_to(Vector2(player)) > 0.015
	var bob := sin(phase * 2.0) * 2.0 if walking else sin(animation_time * 2.0) * 0.8
	var player_center := _world_point(offset, player_visual_position + Vector2(0.5, 0.5)) + Vector2(0, bob)
	if dragon_hatched:
		var dragon_offset := Vector2(-player_facing.x * 19.0, 8.0 + sin(animation_time * 4.0) * 2.0)
		_draw_dragon(player_center + dragon_offset, phase, walking)
	if dragon_breath_timer > 0.0 and dragon_hatched:
		_draw_breath(player_center)
	_draw_hero(player_center, phase, walking)

func _draw_hero(center: Vector2, phase: float, walking: bool) -> void:
	draw_rect(Rect2(center + Vector2(-10, 12), Vector2(20, 5)), Color("#273d32", 0.6))
	var stride := sin(phase) * 3.0 if walking else 0.0
	draw_line(center + Vector2(-4, 7), center + Vector2(-5 + stride, 15), Color("#423a42"), 4.0, true)
	draw_line(center + Vector2(4, 7), center + Vector2(5 - stride, 15), Color("#423a42"), 4.0, true)
	draw_line(center + Vector2(-5 + stride, 15), center + Vector2(-8 + stride, 16), WOOD, 3.0, true)
	draw_line(center + Vector2(5 - stride, 15), center + Vector2(8 - stride, 16), WOOD, 3.0, true)
	_polygon([
		center + Vector2(-8, -5),
		center + Vector2(0, -10),
		center + Vector2(8, -5),
		center + Vector2(6, 8),
		center + Vector2(-6, 8)
	], Color("#628b70"))
	draw_rect(Rect2(center + Vector2(-7, -2), Vector2(14, 4)), Color("#d7aa69"))
	var arm_swing := sin(phase) * 2.0 if walking else sin(animation_time * 1.7) * 0.6
	draw_line(center + Vector2(-7, -2), center + Vector2(-11, 4 + arm_swing), Color("#d7aa69"), 3.0, true)
	draw_line(center + Vector2(7, -2), center + Vector2(11, 4 - arm_swing), Color("#d7aa69"), 3.0, true)
	draw_circle(center + Vector2(0, -12), 7.0, Color("#d99e73"))
	draw_arc(center + Vector2(0, -13), 7.2, PI, TAU, 12, Color("#493a39"), 4.0, true)
	draw_rect(Rect2(center + Vector2(-5, -18), Vector2(10, 3)), Color("#604a3d"))
	draw_circle(center + Vector2(2, -12), 1.0, INK)

func _draw_dragon(center: Vector2, phase: float, walking: bool) -> void:
	var flap := sin(phase * 1.7) * 6.0 if walking else sin(animation_time * 3.0) * 3.0
	draw_rect(Rect2(center + Vector2(-9, 8), Vector2(18, 4)), Color("#273d32", 0.5))
	_polygon([
		center + Vector2(-2, -3),
		center + Vector2(-13, -12 - flap),
		center + Vector2(-10, 2),
		center + Vector2(-2, 5)
	], Color("#ba654e"))
	_polygon([
		center + Vector2(2, -3),
		center + Vector2(13, -12 + flap),
		center + Vector2(10, 2),
		center + Vector2(2, 5)
	], Color("#d27b58"))
	draw_line(center + Vector2(-8, 2), center + Vector2(-16, 5 + sin(animation_time * 5.0) * 2), RED, 3.0, true)
	_draw_ellipse(center + Vector2(0, 2), Vector2(10, 7), Color("#c86d50"))
	draw_circle(center + Vector2(8, -2), 6.0, Color("#e18e5c"))
	draw_circle(center + Vector2(10, -3), 1.5, Color("#fff0b0"))
	_polygon([
		center + Vector2(4, -7),
		center + Vector2(5, -12),
		center + Vector2(8, -7)
	], ACCENT)
	draw_line(center + Vector2(1, 5), center + Vector2(-1, 9), Color("#884c43"), 2.0, true)
	draw_line(center + Vector2(7, 5), center + Vector2(8, 9), Color("#884c43"), 2.0, true)

func _draw_breath(player_center: Vector2) -> void:
	var progress := 1.0 - dragon_breath_timer / 0.7
	var dragon_center := player_center + Vector2(-player_facing.x * 19.0, 8.0)
	var direction := player_facing
	if mode != "hike":
		direction = Vector2.RIGHT
	var start := dragon_center + Vector2(direction.x * 9.0, -4.0)
	var finish := start + direction * (20.0 + progress * 60.0)
	draw_line(start, finish, Color("#f2a75d", 0.7 - progress * 0.45), 8.0 * (1.0 - progress * 0.55), true)
	draw_line(start, finish, Color("#ffe4a3", 0.8 - progress * 0.5), 3.0, true)
	for index in 4:
		var drift := progress * (index * 7 + 10)
		var spark := start + direction * drift + Vector2(0, sin(animation_time * 15.0 + index) * 4.0)
		draw_circle(spark, 2.5 * (1.0 - progress * 0.65), ACCENT)

func _draw_ellipse(center: Vector2, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for index in 16:
		var angle := TAU * float(index) / 16.0
		points.append(center + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	draw_colored_polygon(points, color)

func _polygon(points: Array[Vector2], color: Color) -> void:
	var packed_points := PackedVector2Array()
	for point in points:
		packed_points.append(point)
	draw_colored_polygon(packed_points, color)

func _world_point(offset: Vector2, tile_position: Vector2) -> Vector2:
	return offset + tile_position * TILE_SIZE

func _is_tree_tile(tile: Vector2i) -> bool:
	return TREE_TILES.has(tile)
