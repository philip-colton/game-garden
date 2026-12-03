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

const TILE_SIZE := 38
const TILE_SHEAR := 10.0
const MAP_WIDTH := 32
const MAP_HEIGHT := 24
const MAP_VIEW_TILES := Vector2i(16, 10)
const MAP_VIEW_PIXELS := Vector2(736, 460)
const MAP_OFFSET := Vector2(24, 154)
const MAP_PROJECTION_MARGIN := Vector2(14, 40)
const HOUSE_INTERIOR_ORIGIN := Vector2(88, 194)
const VISIBLE_WORLD_WIDTH := MAP_VIEW_TILES.x + TILE_SHEAR / TILE_SIZE * MAP_VIEW_TILES.y
const WALK_SPEED := 4.4
const DIRECTIONS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const PATH_DIRECTIONS := [
	Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT,
	Vector2i(-1, -1), Vector2i(1, -1), Vector2i(1, 1), Vector2i(-1, 1)
]
const MUSIC_CHORD_ROOTS := [130.81, 110.0, 174.61, 146.83]
const MUSIC_MELODY := [392.0, 440.0, 523.25, 440.0, 349.23, 392.0, 440.0, 392.0]
const CROP_DATA := {
	"sunseed": {"seed": "sunseed", "produce": "sunseed_crop", "days": 2, "yield": 1},
	"moonroot_seed": {"seed": "moonroot_seed", "produce": "moonroot", "days": 3, "yield": 1},
	"starberry_seed": {"seed": "starberry_seed", "produce": "starberry", "days": 2, "yield": 2}
}
const TREE_TILES := [
	Vector2i(1, 2), Vector2i(0, 3), Vector2i(0, 11), Vector2i(2, 16), Vector2i(1, 21),
	Vector2i(7, 1), Vector2i(8, 0), Vector2i(8, 2), Vector2i(9, 3), Vector2i(10, 1),
	Vector2i(11, 2), Vector2i(10, 5), Vector2i(12, 3), Vector2i(12, 9), Vector2i(14, 2),
	Vector2i(15, 5), Vector2i(16, 1), Vector2i(16, 7), Vector2i(17, 4), Vector2i(18, 2),
	Vector2i(18, 9), Vector2i(20, 1), Vector2i(20, 6), Vector2i(21, 3), Vector2i(22, 8),
	Vector2i(23, 2), Vector2i(23, 6), Vector2i(25, 1), Vector2i(26, 4), Vector2i(27, 2),
	Vector2i(28, 7), Vector2i(30, 2), Vector2i(31, 5), Vector2i(29, 10), Vector2i(26, 9),
	Vector2i(23, 13), Vector2i(21, 12), Vector2i(19, 14), Vector2i(16, 12), Vector2i(13, 14),
	Vector2i(11, 16), Vector2i(8, 18), Vector2i(5, 20), Vector2i(18, 18), Vector2i(24, 18),
	Vector2i(30, 20), Vector2i(7, 22), Vector2i(13, 22), Vector2i(22, 22)
]

var player := Vector2i(4, 6)
var player_visual_position := Vector2(4, 6)
var player_facing := Vector2.RIGHT
var player_is_moving := false
var plot_origin := Vector2i(5, 7)
var plot_size := Vector2i(4, 3)
var house_door_position := Vector2i(4, 5)
var house_return_position := Vector2i(4, 6)
var house_bed_position := Vector2i(8, 5)
var house_exit_position := Vector2i(8, 9)
var egg_position := Vector2i(13, 6)
var gate_position := Vector2i(25, 12)
var enemy_position := Vector2i(27, 16)
var crops: Dictionary = {}
var tilled_soil: Dictionary = {}
var inventory: Dictionary = {
	"sunseed": 4,
	"moonroot_seed": 3,
	"starberry_seed": 3,
	"sunseed_crop": 0,
	"moonroot": 0,
	"starberry": 0,
	"sticks": 0,
	"stones": 0,
	"wood": 0
}
var sticks: Dictionary = {}
var stones: Dictionary = {}
var removed_trees: Dictionary = {}
var selected_tool := 1
var selected_crop := "sunseed"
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
var day := 1
var energy := 100
var sleep_timer := 0.0
var movement_path: Array[Vector2i] = []
var pending_interaction := Vector2i(-1, -1)
var mouse_dragging := false
var last_drag_tile := Vector2i(-1, -1)
var camera_position := Vector2.ZERO
var interaction_animation_timer := 0.0
var interaction_animation_kind := ""
var house_door_animation_timer := 0.0
var music_enabled := true
var music_volume := 0.46
var music_time := 0.0
var music_available := true
var music_player: AudioStreamPlayer
var music_playback: AudioStreamGeneratorPlayback
var status_text := "Till a 3x3 patch, then plant and water."
var quest_text := "1. Prepare the homestead"

var status_label: Label
var quest_label: Label
var tool_label: Label
var choice_panel: PanelContainer
var choice_text: Label
var inventory_label: Label
var inventory_details_label: Label
var inventory_panel: PanelContainer
var settings_panel: PanelContainer
var day_label: Label
var music_button: CheckButton
var music_settings_button: CheckButton
var music_volume_label: Label

func _ready() -> void:
	player_visual_position = Vector2(player)
	for tile in [Vector2i(7, 10), Vector2i(10, 11), Vector2i(14, 8), Vector2i(18, 12), Vector2i(22, 10), Vector2i(28, 14)]:
		sticks[tile] = true
	for tile in [Vector2i(10, 8), Vector2i(15, 11), Vector2i(19, 13), Vector2i(25, 9), Vector2i(30, 15), Vector2i(17, 17)]:
		stones[tile] = true
	_update_camera(1.0)
	set_process(true)
	_build_screen()
	_setup_music()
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
	var action_spacer := Control.new()
	action_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(action_spacer)
	var inventory_button := Button.new()
	inventory_button.text = "Satchel · I"
	inventory_button.pressed.connect(_toggle_inventory)
	top.add_child(inventory_button)
	var settings_button := Button.new()
	settings_button.text = "Settings · Esc"
	settings_button.pressed.connect(_toggle_settings)
	top.add_child(settings_button)
	music_button = CheckButton.new()
	music_button.text = "Music"
	music_button.button_pressed = music_enabled
	music_button.toggled.connect(_set_music_enabled)
	top.add_child(music_button)

	quest_label = _ui_label("", 16, PAPER)
	quest_label.position = Vector2(24, 70)
	quest_label.size = Vector2(690, 28)
	add_child(quest_label)
	status_label = _ui_label("", 14, MUTED)
	status_label.position = Vector2(24, 100)
	status_label.size = Vector2(690, 52)
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(status_label)
	day_label = _ui_label("", 15, ACCENT)
	day_label.position = Vector2(24, 126)
	day_label.size = Vector2(690, 24)
	add_child(day_label)

	tool_label = _ui_label("", 14, PAPER)
	tool_label.position = Vector2(24, 710)
	tool_label.size = Vector2(690, 28)
	add_child(tool_label)

	var side := VBoxContainer.new()
	side.position = Vector2(780, 70)
	side.size = Vector2(280, 630)
	side.add_theme_constant_override("separation", 10)
	add_child(side)
	side.add_child(_ui_label("FIELD GUIDE", 13, ACCENT))
	side.add_child(_ui_label("WASD / arrows walk · 1-4 tools\nClick ground to go · drag to guide\nClick an object to use it\nE interact · F attack · Space Ember", 13, PAPER))
	side.add_child(_ui_label("TOOLS", 13, ACCENT))
	var tool_buttons := HFlowContainer.new()
	tool_buttons.add_theme_constant_override("h_separation", 5)
	tool_buttons.add_theme_constant_override("v_separation", 5)
	side.add_child(tool_buttons)
	for tool in [
		{"id": 1, "name": "Till"},
		{"id": 2, "name": "Plant"},
		{"id": 3, "name": "Water"},
		{"id": 4, "name": "Harvest"}
	]:
		var tool_button := Button.new()
		tool_button.text = tool["name"]
		tool_button.name = "Tool%d" % tool["id"]
		tool_button.pressed.connect(_select_tool.bind(tool["id"]))
		tool_buttons.add_child(tool_button)
	side.add_child(_ui_label("SEEDS", 13, ACCENT))
	var seed_buttons := HFlowContainer.new()
	seed_buttons.add_theme_constant_override("h_separation", 5)
	seed_buttons.add_theme_constant_override("v_separation", 5)
	side.add_child(seed_buttons)
	for crop_id in ["sunseed", "moonroot_seed", "starberry_seed"]:
		var seed_button := Button.new()
		seed_button.text = _crop_short_name(crop_id)
		seed_button.pressed.connect(_select_crop.bind(crop_id))
		seed_buttons.add_child(seed_button)
	side.add_child(_ui_label("BACKPACK", 13, ACCENT))
	inventory_label = _ui_label("", 13, PAPER)
	inventory_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(inventory_label)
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
	_build_inventory_panel()
	_build_settings_panel()
	_refresh_ui()

func _build_inventory_panel() -> void:
	inventory_panel = PanelContainer.new()
	inventory_panel.position = Vector2(150, 195)
	inventory_panel.size = Vector2(620, 420)
	inventory_panel.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#263b39", 0.97)
	style.border_color = Color("#bca474")
	style.set_border_width_all(2)
	style.set_corner_radius_all(18)
	style.content_margin_left = 28
	style.content_margin_top = 22
	style.content_margin_right = 28
	style.content_margin_bottom = 22
	inventory_panel.add_theme_stylebox_override("panel", style)
	add_child(inventory_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	inventory_panel.add_child(column)
	var title := _ui_label("YOUR SATCHEL", 23, ACCENT)
	column.add_child(title)
	inventory_details_label = _ui_label("", 17, PAPER)
	inventory_details_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inventory_details_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(inventory_details_label)
	var close := Button.new()
	close.text = "Close  ·  I"
	close.pressed.connect(_toggle_inventory)
	column.add_child(close)

func _build_settings_panel() -> void:
	settings_panel = PanelContainer.new()
	settings_panel.position = Vector2(185, 175)
	settings_panel.size = Vector2(550, 455)
	settings_panel.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#263b39", 0.97)
	style.border_color = Color("#bca474")
	style.set_border_width_all(2)
	style.set_corner_radius_all(18)
	style.content_margin_left = 28
	style.content_margin_top = 22
	style.content_margin_right = 28
	style.content_margin_bottom = 22
	settings_panel.add_theme_stylebox_override("panel", style)
	add_child(settings_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	settings_panel.add_child(column)
	column.add_child(_ui_label("SETTINGS", 23, ACCENT))
	music_settings_button = CheckButton.new()
	music_settings_button.text = "Ambient music"
	music_settings_button.button_pressed = music_enabled
	music_settings_button.toggled.connect(_set_music_enabled)
	column.add_child(music_settings_button)
	music_volume_label = _ui_label("", 15, PAPER)
	column.add_child(music_volume_label)
	var volume_slider := HSlider.new()
	volume_slider.min_value = 0.0
	volume_slider.max_value = 1.0
	volume_slider.step = 0.05
	volume_slider.value = music_volume
	volume_slider.custom_minimum_size = Vector2(420, 28)
	volume_slider.value_changed.connect(_set_music_volume)
	column.add_child(volume_slider)
	var fullscreen := CheckButton.new()
	fullscreen.text = "Fullscreen window"
	fullscreen.button_pressed = DisplayServer.get_name() != "headless" and DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	fullscreen.toggled.connect(_set_fullscreen)
	column.add_child(fullscreen)
	column.add_child(_ui_label("WASD / arrows move · click to walk · drag to guide\nI opens your satchel · Esc opens settings\n1-4 choose tools · E interact · Space Ember", 14, MUTED))
	var close := Button.new()
	close.text = "Close  ·  Esc"
	close.pressed.connect(_toggle_settings)
	column.add_child(close)

func _panel_color() -> Color:
	return Color("#243738")

func _ui_label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label

func _setup_music() -> void:
	if DisplayServer.get_name() == "headless":
		music_available = false
		return
	var stream := AudioStreamGenerator.new()
	stream.mix_rate = 22050.0
	stream.buffer_length = 0.6
	music_player = AudioStreamPlayer.new()
	music_player.stream = stream
	add_child(music_player)
	_set_music_volume(music_volume)
	_set_music_enabled(music_enabled)

func _set_music_enabled(enabled: bool) -> void:
	music_enabled = enabled
	if is_instance_valid(music_button) and music_button.button_pressed != enabled:
		music_button.set_pressed_no_signal(enabled)
	if is_instance_valid(music_settings_button) and music_settings_button.button_pressed != enabled:
		music_settings_button.set_pressed_no_signal(enabled)
	if not is_instance_valid(music_player):
		return
	if not music_available:
		return
	if enabled:
		if not music_player.playing:
			music_player.play()
			music_playback = music_player.get_stream_playback() as AudioStreamGeneratorPlayback
	else:
		music_player.stop()
		music_playback = null

func _set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	if is_instance_valid(music_player):
		music_player.volume_db = -60.0 if music_volume <= 0.0 else linear_to_db(music_volume)
	if is_instance_valid(music_volume_label):
		music_volume_label.text = "Music volume  ·  %d%%" % roundi(music_volume * 100.0)

func _set_fullscreen(enabled: bool) -> void:
	var window_mode := DisplayServer.WINDOW_MODE_FULLSCREEN if enabled else DisplayServer.WINDOW_MODE_WINDOWED
	DisplayServer.window_set_mode(window_mode)

func _toggle_inventory() -> void:
	inventory_panel.visible = not inventory_panel.visible
	settings_panel.visible = false
	_refresh_ui()

func _toggle_settings() -> void:
	settings_panel.visible = not settings_panel.visible
	inventory_panel.visible = false
	_refresh_ui()

func _fill_music_buffer() -> void:
	if not music_enabled or not is_instance_valid(music_player):
		return
	if music_playback == null:
		music_playback = music_player.get_stream_playback() as AudioStreamGeneratorPlayback
	if music_playback == null:
		return
	var available_frames := music_playback.get_frames_available()
	for _frame in available_frames:
		var chord_index := int(music_time / 8.0) % 4
		var root_frequency: float = MUSIC_CHORD_ROOTS[chord_index]
		var pad := sin(TAU * root_frequency * music_time) * 0.34
		pad += sin(TAU * root_frequency * 1.5 * music_time) * 0.2
		pad += sin(TAU * root_frequency * 2.0 * music_time) * 0.12
		var note_age := fposmod(music_time, 2.5)
		var melody_index := int(music_time / 2.5) % 8
		var melody_frequency: float = MUSIC_MELODY[melody_index]
		var melody := sin(TAU * melody_frequency * note_age) * exp(-note_age * 2.8) * 0.36 if note_age < 1.2 else 0.0
		var swell := 0.65 + sin(TAU * music_time / 13.0) * 0.12
		var sample := clampf((pad * 0.1 + melody * 0.12) * swell, -0.18, 0.18)
		var pan := sin(TAU * music_time / 19.0) * 0.08
		music_playback.push_frame(Vector2(sample * (1.0 - pan), sample * (1.0 + pan)))
		music_time += 1.0 / 22050.0

func _process(delta: float) -> void:
	animation_time += delta
	if mode == "sleeping":
		sleep_timer -= delta
		if sleep_timer <= 0.0:
			_advance_day()
		player_is_moving = false
	elif not inventory_panel.visible and not settings_panel.visible:
		var keyboard_direction := _keyboard_direction()
		if keyboard_direction != Vector2.ZERO and (mode == "farm" or mode == "hike" or mode == "house"):
			movement_path.clear()
			pending_interaction = Vector2i(-1, -1)
			_move_player_continuously(keyboard_direction, delta)
		elif not movement_path.is_empty():
			_advance_path(delta)
		else:
			player_is_moving = false
	else:
		player_is_moving = false
	if mode == "farm" or mode == "hike":
		_update_camera(1.0 - exp(-delta * 6.0))
	if dragon_cooldown > 0.0:
		dragon_cooldown = maxf(0.0, dragon_cooldown - delta)
		_refresh_ui()
	if dragon_breath_timer > 0.0:
		dragon_breath_timer = maxf(0.0, dragon_breath_timer - delta)
	if interaction_animation_timer > 0.0:
		interaction_animation_timer = maxf(0.0, interaction_animation_timer - delta)
	if house_door_animation_timer > 0.0:
		house_door_animation_timer = maxf(0.0, house_door_animation_timer - delta)
	_fill_music_buffer()
	queue_redraw()

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			mouse_dragging = true
			last_drag_tile = Vector2i(-1, -1)
			_handle_map_click(event.position, true)
		elif event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			mouse_dragging = false
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			_handle_map_click(event.position, true)
		return
	if event is InputEventMouseMotion and mouse_dragging and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_handle_map_click(event.position, false)
		return
	if not event is InputEventKey or not event.pressed or event.echo or mode == "sleeping":
		return
	if event.keycode == KEY_I:
		_toggle_inventory()
		return
	if event.keycode == KEY_ESCAPE:
		if inventory_panel.visible:
			inventory_panel.visible = false
		elif settings_panel.visible:
			settings_panel.visible = false
		else:
			settings_panel.visible = true
		return
	if inventory_panel.visible or settings_panel.visible:
		return
	if mode == "choice" or mode == "ending":
		return
	if event.keycode in [KEY_A, KEY_D, KEY_W, KEY_S, KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
		movement_path.clear()
		pending_interaction = Vector2i(-1, -1)
	else:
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

func _keyboard_direction() -> Vector2:
	var direction := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		direction.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		direction.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		direction.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		direction.y += 1.0
	return direction.normalized() if direction.length_squared() > 0.0 else Vector2.ZERO

func _move_player_continuously(direction: Vector2, delta: float) -> void:
	if direction == Vector2.ZERO or delta <= 0.0:
		player_is_moving = false
		return
	player_facing = direction.normalized()
	var movement := player_facing * WALK_SPEED * delta
	var moved := false
	var horizontal := Vector2(player_visual_position.x + movement.x, player_visual_position.y)
	if _can_occupy(horizontal):
		player_visual_position.x = horizontal.x
		moved = true
	var vertical := Vector2(player_visual_position.x, player_visual_position.y + movement.y)
	if _can_occupy(vertical):
		player_visual_position.y = vertical.y
		moved = true
	player = Vector2i(floori(player_visual_position.x), floori(player_visual_position.y))
	player_is_moving = moved
	_check_trail_entry()

func _can_occupy(position: Vector2) -> bool:
	var tile := Vector2i(floori(position.x), floori(position.y))
	return _is_in_bounds(tile) and not _is_blocked(tile)

func _interact() -> void:
	if mode == "house":
		if player.distance_to(house_bed_position) <= 1:
			_begin_sleep()
		elif player.distance_to(house_exit_position) <= 1:
			_leave_house()
		else:
			status_text = "The bed is upstairs by the window. The door is south."
		return
	if mode == "hike" and player.distance_to(enemy_position) <= 1:
		status_text = "Use F to attack the ash-wraith. Let Ember help with Space."
		return
	if player.distance_to(house_door_position) <= 1:
		_enter_house()
		return
	if player.distance_to(egg_position) <= 1 and not egg_found:
		_hatch_egg()
		return
	var nearby_resource := _nearby_resource_tile()
	if nearby_resource != Vector2i(-1, -1):
		_activate_interaction(nearby_resource)
		return
	if _in_plot(player):
		_on_plot_action(player)

func _hatch_egg() -> void:
	egg_found = true
	dragon_hatched = true
	bond = 1
	interaction_animation_kind = "hatch"
	interaction_animation_timer = 0.8
	status_text = "A warm egg hatches. The little dragon Ember answers your hand."
	quest_text = "2. Learn Ember's gift"
	_refresh_ui()
	queue_redraw()

func _on_plot_action(tile: Vector2i = Vector2i(-1, -1)) -> void:
	if mode != "farm":
		return
	if tile == Vector2i(-1, -1):
		tile = player
	if not _in_plot(tile):
		status_text = "Work the garden inside the fenced plot."
		return
	if energy <= 0:
		status_text = "You are worn out. Sleep in the cottage to recover."
		return
	var crop: Dictionary = crops.get(tile, {})
	var action_performed := false
	match selected_tool:
		1:
			if crop.is_empty() and not tilled_soil.has(tile):
				tilled_soil[tile] = true
				status_text = "The soil turns over in a soft little puff."
				_start_interaction_animation("till")
				action_performed = true
			else:
				status_text = "This patch is already prepared."
		2:
			if not tilled_soil.has(tile):
				status_text = "Till the patch before planting."
			elif not crop.is_empty():
				status_text = "Something is already growing here."
			elif inventory.get(selected_crop, 0) <= 0:
				status_text = "You are out of %s seeds." % _crop_short_name(selected_crop)
			else:
				inventory[selected_crop] -= 1
				crops[tile] = {"type": selected_crop, "days": 0, "watered": false}
				status_text = "You plant a %s seed." % _crop_short_name(selected_crop)
				_start_interaction_animation("plant")
				action_performed = true
		3:
			if crop.is_empty():
				status_text = "Plant a seed before watering."
			elif crop["watered"]:
				status_text = "This crop is already watered for today."
			else:
				crop["watered"] = true
				crops[tile] = crop
				status_text = "You give the %s a drink." % _crop_short_name(crop["type"])
				_start_interaction_animation("water")
				action_performed = true
		4:
			if crop.is_empty() or not _crop_is_ready(crop):
				status_text = "This crop needs more watered days before harvest."
			else:
				var crop_info: Dictionary = CROP_DATA[crop["type"]]
				inventory[crop_info["produce"]] = inventory.get(crop_info["produce"], 0) + crop_info["yield"]
				crops.erase(tile)
				status_text = "You harvest %d %s." % [crop_info["yield"], _crop_produce_name(crop_info["produce"])]
				_start_interaction_animation("harvest")
				_update_quest_after_harvest()
				action_performed = true
	if action_performed:
		energy = maxi(0, energy - 2)
	_refresh_ui()

func _crop_is_ready(crop: Dictionary) -> bool:
	var crop_info: Dictionary = CROP_DATA[crop["type"]]
	return crop["days"] >= crop_info["days"]

func _update_quest_after_harvest() -> void:
	if egg_found:
		quest_text = "3. Reach the hillside trail"

func _start_interaction_animation(kind: String) -> void:
	interaction_animation_kind = kind
	interaction_animation_timer = 0.45

func _select_crop(crop_id: String) -> void:
	if CROP_DATA.has(crop_id):
		selected_crop = crop_id
		selected_tool = 2
		_refresh_ui()

func _select_tool(tool_id: int) -> void:
	if tool_id >= 1 and tool_id <= 4:
		selected_tool = tool_id
		_refresh_ui()

func _handle_map_click(screen_position: Vector2, allow_interaction: bool) -> void:
	if mode == "choice" or mode == "ending" or mode == "sleeping" or inventory_panel.visible or settings_panel.visible:
		return
	var view_rect := Rect2(MAP_OFFSET, MAP_VIEW_PIXELS)
	if not view_rect.has_point(screen_position):
		return
	var tile: Vector2i
	if mode == "house":
		tile = Vector2i(floori((screen_position.x - HOUSE_INTERIOR_ORIGIN.x) / TILE_SIZE), floori((screen_position.y - HOUSE_INTERIOR_ORIGIN.y) / TILE_SIZE))
	else:
		var map_position := screen_position - MAP_OFFSET - MAP_PROJECTION_MARGIN
		var world_y := camera_position.y + map_position.y / TILE_SIZE
		var world_x := camera_position.x + (map_position.x - (world_y - camera_position.y) * TILE_SHEAR) / TILE_SIZE
		var world_tile := Vector2(world_x, world_y)
		tile = Vector2i(floori(world_tile.x), floori(world_tile.y))
	if not _is_in_bounds(tile):
		return
	if not allow_interaction:
		if tile == last_drag_tile:
			return
		last_drag_tile = tile
		pending_interaction = Vector2i(-1, -1)
		_plan_walk(tile)
		return

	pending_interaction = Vector2i(-1, -1)
	if _is_interactable(tile):
		pending_interaction = tile
		var goal := _interaction_spot(tile)
		_plan_walk(goal)
	else:
		_plan_walk(tile)

func _plan_walk(goal: Vector2i) -> void:
	if _is_blocked(goal):
		goal = _nearest_open_tile(goal)
	if goal == Vector2i(-1, -1):
		status_text = "There is no clear path there."
		pending_interaction = Vector2i(-1, -1)
		return
	movement_path = _find_path(player, goal)
	player_is_moving = not movement_path.is_empty()
	if movement_path.is_empty():
		if goal == player:
			_arrive_at_destination()
		else:
			status_text = "There is no clear path there."
			pending_interaction = Vector2i(-1, -1)

func _find_path(start: Vector2i, goal: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if start == goal:
		return result
	var queue: Array[Vector2i] = [start]
	var visited: Dictionary = {}
	visited[start] = true
	var previous: Dictionary = {}
	var cursor_index := 0
	while cursor_index < queue.size():
		var current: Vector2i = queue[cursor_index]
		cursor_index += 1
		if current == goal:
			break
		for direction: Vector2i in PATH_DIRECTIONS:
			var next_tile: Vector2i = current + direction
			if not _is_in_bounds(next_tile) or _is_blocked(next_tile) or visited.has(next_tile):
				continue
			if direction.x != 0 and direction.y != 0:
				if _is_blocked(current + Vector2i(direction.x, 0)) or _is_blocked(current + Vector2i(0, direction.y)):
					continue
			visited[next_tile] = true
			previous[next_tile] = current
			queue.append(next_tile)
	if not visited.has(goal):
		return result
	var step := goal
	while step != start:
		result.push_front(step)
		step = previous[step]
	return result

func _interaction_spot(target: Vector2i) -> Vector2i:
	if mode == "house" or not _is_blocked(target):
		return target
	var best := Vector2i(-1, -1)
	var best_path: Array[Vector2i] = []
	for direction: Vector2i in DIRECTIONS:
		var candidate: Vector2i = target + direction
		if not _is_in_bounds(candidate) or _is_blocked(candidate):
			continue
		var path := _find_path(player, candidate)
		if path.is_empty() and candidate != player:
			continue
		if best == Vector2i(-1, -1) or path.size() < best_path.size():
			best = candidate
			best_path = path
	return best

func _nearest_open_tile(target: Vector2i) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_path: Array[Vector2i] = []
	var directions: Array[Vector2i] = [Vector2i.ZERO]
	directions.append_array(DIRECTIONS)
	for direction: Vector2i in directions:
		var candidate: Vector2i = target + direction
		if not _is_in_bounds(candidate) or _is_blocked(candidate):
			continue
		var path := _find_path(player, candidate)
		if path.is_empty() and candidate != player:
			continue
		if best == Vector2i(-1, -1) or path.size() < best_path.size():
			best = candidate
			best_path = path
	return best

func _advance_path(delta: float) -> void:
	if movement_path.is_empty():
		player_is_moving = false
		return
	var next_tile: Vector2i = movement_path[0]
	var target := Vector2(next_tile)
	var difference := target - player_visual_position
	var distance := difference.length()
	if distance <= 0.001:
		player_visual_position = target
		player = next_tile
		movement_path.pop_front()
	else:
		player_facing = difference.normalized()
		var travel := minf(distance, WALK_SPEED * delta)
		_move_player_continuously(difference.normalized(), travel / WALK_SPEED)
		if distance <= travel + 0.001:
			player_visual_position = target
			player = next_tile
			movement_path.pop_front()
	if movement_path.is_empty():
		player_is_moving = false
		_arrive_at_destination()
	else:
		player_is_moving = true
	_check_trail_entry()

func _check_trail_entry() -> void:
	if player.x >= 24 and egg_found and mode == "farm":
		mode = "hike"
		status_text = "The hillside trail opens. Ember senses the ash-wraith ahead."
		quest_text = "4. Reach the threatened hillside"

func _arrive_at_destination() -> void:
	if pending_interaction != Vector2i(-1, -1) and player.distance_to(pending_interaction) <= 1:
		var target := pending_interaction
		pending_interaction = Vector2i(-1, -1)
		_activate_interaction(target)
	_refresh_ui()
	queue_redraw()

func _is_interactable(tile: Vector2i) -> bool:
	if mode == "house":
		return tile == house_bed_position or tile == house_exit_position
	return _in_plot(tile) or tile == house_door_position or tile == egg_position and not egg_found or sticks.has(tile) or stones.has(tile) or TREE_TILES.has(tile) and not removed_trees.has(tile) or mode == "hike" and tile.distance_to(enemy_position) <= 1

func _is_in_bounds(tile: Vector2i) -> bool:
	if mode == "house":
		return tile.x >= 5 and tile.x <= 10 and tile.y >= 3 and tile.y <= 9
	return tile.x >= 0 and tile.x < MAP_WIDTH and tile.y >= 0 and tile.y < MAP_HEIGHT

func _is_blocked(tile: Vector2i) -> bool:
	if mode == "house":
		return false
	if TREE_TILES.has(tile) and not removed_trees.has(tile):
		return true
	if mode == "hike" and tile == enemy_position:
		return true
	if tile.x >= 2 and tile.x <= 6 and tile.y >= 2 and tile.y <= 4:
		return true
	if tile.y >= 19 and tile.x >= 11 and tile.x <= 31 and not (tile.x == 18 or tile.x == 19):
		return true
	return false

func _activate_interaction(tile: Vector2i) -> void:
	if mode == "house":
		if tile == house_bed_position:
			_begin_sleep()
		elif tile == house_exit_position:
			_leave_house()
		return
	if tile == house_door_position:
		_enter_house()
	elif tile == egg_position and not egg_found:
		_hatch_egg()
	elif _in_plot(tile):
		_on_plot_action(tile)
	elif sticks.has(tile):
		sticks.erase(tile)
		inventory["sticks"] += 1
		status_text = "Picked up a useful stick."
		_start_interaction_animation("pickup")
	elif stones.has(tile):
		stones.erase(tile)
		inventory["stones"] += 1
		status_text = "Picked up a smooth stone."
		_start_interaction_animation("pickup")
	elif TREE_TILES.has(tile) and not removed_trees.has(tile):
		removed_trees[tile] = true
		inventory["wood"] += 3
		inventory["sticks"] += 1
		status_text = "You gather wood and a fallen branch from the tree."
		_start_interaction_animation("chop")
	elif mode == "hike" and tile.distance_to(enemy_position) <= 1:
		_attack()
	_refresh_ui()
	queue_redraw()

func _nearby_resource_tile() -> Vector2i:
	for tile in [house_door_position, egg_position]:
		if player.distance_to(tile) <= 1 and _is_interactable(tile):
			return tile
	for tile in sticks.keys():
		if player.distance_to(tile) <= 1:
			return tile
	for tile in stones.keys():
		if player.distance_to(tile) <= 1:
			return tile
	for tile in TREE_TILES:
		if not removed_trees.has(tile) and player.distance_to(tile) <= 1:
			return tile
	return Vector2i(-1, -1)

func _enter_house() -> void:
	house_return_position = player
	mode = "house"
	movement_path.clear()
	player = Vector2i(8, 7)
	player_visual_position = Vector2(player)
	player_is_moving = false
	house_door_animation_timer = 0.5
	status_text = "Home at last. Click the bed or walk up and press E to sleep."
	_refresh_ui()
	queue_redraw()

func _leave_house() -> void:
	mode = "farm"
	player = house_return_position
	player_visual_position = Vector2(player)
	player_is_moving = false
	_update_camera(1.0)
	status_text = "The morning air smells like rain and warm bread."
	_refresh_ui()
	queue_redraw()

func _begin_sleep() -> void:
	mode = "sleeping"
	sleep_timer = 1.25
	interaction_animation_kind = "sleep"
	status_text = "Ember curls up at the foot of the bed. Good night..."
	_refresh_ui()
	queue_redraw()

func _advance_day() -> void:
	day += 1
	energy = 100
	dragon_cooldown = 0.0
	for tile in crops.keys():
		var crop: Dictionary = crops[tile]
		if crop["watered"]:
			crop["days"] += 1
			crop["watered"] = false
			crops[tile] = crop
	mode = "house"
	interaction_animation_kind = ""
	interaction_animation_timer = 0.0
	status_text = "Day %d · The morning sun warms your little home." % day
	_refresh_ui()
	queue_redraw()

func _update_camera(weight: float) -> void:
	var target := Vector2(player_visual_position.x - MAP_VIEW_TILES.x * 0.5, player_visual_position.y - MAP_VIEW_TILES.y * 0.5)
	target = target.clamp(Vector2.ZERO, Vector2(MAP_WIDTH - VISIBLE_WORLD_WIDTH, MAP_HEIGHT - MAP_VIEW_TILES.y))
	camera_position = camera_position.lerp(target, clampf(weight, 0.0, 1.0))

func _attack() -> void:
	if mode != "hike":
		status_text = "The trail is east of the homestead. Reach the warning beacon."
		return
	if player.distance_to(enemy_position) <= 1:
		enemy_health -= 1
		status_text = "Your sling strike lands."
		_start_interaction_animation("attack")
		if enemy_health <= 0:
			_defeat_enemy()
	_refresh_ui()
	queue_redraw()

func _dragon_action() -> void:
	if not dragon_hatched:
		status_text = "Ember has not hatched yet."
		return
	if mode == "house":
		status_text = "Ember curls up beside the warm hearth."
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
		for tile in crops.keys():
			var crop: Dictionary = crops[tile]
			if not crop["watered"]:
				crop["watered"] = true
				crops[tile] = crop
				watered += 1
		bond += 1
		status_text = "Ember waters %d plot(s) with a bright ember-spray." % watered
		_start_interaction_animation("dragon_spray")
	_refresh_ui()
	queue_redraw()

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
	var location_text := "Home" if mode == "house" or mode == "sleeping" else "Hillside" if mode == "hike" else "Homestead"
	day_label.text = "DAY %d  ·  %s  ·  ENERGY %d/100" % [day, location_text, energy]
	tool_label.text = "Tool: %s   Seed: %s   Bond: %d" % [tool_names[selected_tool], _crop_short_name(selected_crop), bond]
	inventory_label.text = _inventory_text()
	if is_instance_valid(inventory_details_label):
		inventory_details_label.text = _inventory_detail_text()
	for item in find_children("*", "Button", true, false):
		var button := item as Button
		if button.text == _crop_short_name(selected_crop):
			button.modulate = Color("#e8bf72")
		elif ["Sunseed", "Moonroot", "Starberry"].has(button.text):
			button.modulate = Color.WHITE
		elif button.name.begins_with("Tool"):
			var tool_id := int(button.name.trim_prefix("Tool"))
			button.modulate = Color("#e8bf72") if tool_id == selected_tool else Color.WHITE

func _crop_short_name(crop_id: String) -> String:
	match crop_id:
		"sunseed", "sunseed_crop":
			return "Sunseed"
		"moonroot_seed", "moonroot":
			return "Moonroot"
		"starberry_seed", "starberry":
			return "Starberry"
	return crop_id.capitalize()

func _crop_produce_name(produce_id: String) -> String:
	return _crop_short_name(produce_id)

func _inventory_text() -> String:
	return "Seeds  ☀ %d  ☾ %d  ✦ %d\nHarvest  ☀ %d  ☾ %d  ✦ %d\nWood %d  ·  Sticks %d  ·  Stones %d" % [
		inventory.get("sunseed", 0),
		inventory.get("moonroot_seed", 0),
		inventory.get("starberry_seed", 0),
		inventory.get("sunseed_crop", 0),
		inventory.get("moonroot", 0),
		inventory.get("starberry", 0),
		inventory.get("wood", 0),
		inventory.get("sticks", 0),
		inventory.get("stones", 0)
	]

func _inventory_detail_text() -> String:
	var growing_crops := 0
	for crop in crops.values():
		if not _crop_is_ready(crop):
			growing_crops += 1
	return "%s\n\nCrops growing: %d\nCarried seeds can be planted in any prepared garden tile. Water them daily, then sleep to advance growth." % [
		_inventory_text(),
		growing_crops
	]

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), INK)
	if mode == "house" or mode == "sleeping":
		_draw_house_interior()
		_draw_world_clips()
		return
	var offset := MAP_OFFSET
	_draw_terrain(offset)
	_draw_mountains(offset)
	_draw_trail(offset)
	_draw_river(offset)
	_draw_cottage(offset)
	_draw_fence(offset)
	_draw_trees(offset, false)
	_draw_meadow_details(offset)
	_draw_resource_nodes(offset)
	_draw_ambient_lighting(offset)

	for y in range(plot_origin.y, plot_origin.y + plot_size.y):
		for x in range(plot_origin.x, plot_origin.x + plot_size.x):
			var tile := Vector2i(x, y)
			if tilled_soil.has(tile) and not crops.has(tile):
				var tilled_center := _world_point(offset, Vector2(tile) + Vector2(0.5, 0.5))
				_draw_ellipse(tilled_center + Vector2(0, 7), Vector2(16, 8), Color("#533d31"))
				draw_line(tilled_center + Vector2(-10, 4), tilled_center + Vector2(9, -2), Color("#8c6849"), 1.4, true)
			if crops.has(tile):
				_draw_crop(offset, tile, crops[tile])

	_draw_egg_or_dragon(offset)
	_draw_gate(offset)
	if mode == "hike" and not boss_defeated:
		_draw_wraith(offset)
	_draw_player_and_companion(offset)
	_draw_trees(offset, true)
	_draw_world_clips()

func _draw_terrain(offset: Vector2) -> void:
	_polygon([
		_world_point(offset, Vector2(0, 0)),
		_world_point(offset, Vector2(MAP_WIDTH, 0)),
		_world_point(offset, Vector2(MAP_WIDTH, MAP_HEIGHT)),
		_world_point(offset, Vector2(0, MAP_HEIGHT))
	], Color("#91a477"))
	_polygon([
		_world_point(offset, Vector2(10, 0)),
		_world_point(offset, Vector2(23, 0)),
		_world_point(offset, Vector2(24, 5)),
		_world_point(offset, Vector2(22, 10)),
		_world_point(offset, Vector2(23, 16)),
		_world_point(offset, Vector2(18, 18)),
		_world_point(offset, Vector2(13, 16)),
		_world_point(offset, Vector2(11, 11)),
		_world_point(offset, Vector2(12, 6))
	], Color("#87936e"))
	_polygon([
		_world_point(offset, Vector2(22, 0)),
		_world_point(offset, Vector2(MAP_WIDTH, 0)),
		_world_point(offset, Vector2(MAP_WIDTH, 17)),
		_world_point(offset, Vector2(29, 19)),
		_world_point(offset, Vector2(25, 16)),
		_world_point(offset, Vector2(23, 10))
	], Color("#7d846c"))
	_polygon([
		_world_point(offset, Vector2(4.5, 6.7)),
		_world_point(offset, Vector2(9.4, 6.6)),
		_world_point(offset, Vector2(9.7, 10.1)),
		_world_point(offset, Vector2(8.7, 10.6)),
		_world_point(offset, Vector2(4.6, 10.2)),
		_world_point(offset, Vector2(4.1, 8.3))
	], Color("#806447"))
	for index in 42:
		var tile := Vector2i(posmod(index * 17 + 3, MAP_WIDTH), posmod(index * 11 + 5, MAP_HEIGHT))
		if not _is_tile_visible(tile) or _is_tree_tile(tile) or _is_river_tile(tile) or _in_plot(tile):
			continue
		var center := _world_point(offset, Vector2(tile) + Vector2(0.5, 0.5))
		var patch_size := Vector2(12 + posmod(index, 9), 4 + posmod(index, 5))
		var patch_color := Color("#bac18c", 0.07) if index % 2 == 0 else Color("#586f57", 0.055)
		_draw_ellipse(center, patch_size, patch_color)

func _draw_trail(offset: Vector2) -> void:
	var path := PackedVector2Array([
		_world_point(offset, Vector2(2.5, 6.0)),
		_world_point(offset, Vector2(4.5, 6.2)),
		_world_point(offset, Vector2(8.0, 6.5)),
		_world_point(offset, Vector2(11.0, 7.0)),
		_world_point(offset, Vector2(15.0, 7.0)),
		_world_point(offset, Vector2(19.0, 9.0)),
		_world_point(offset, Vector2(22.0, 10.5)),
		_world_point(offset, Vector2(25.0, 12.5))
	])
	draw_polyline(path, Color("#6c523b"), 20.0, true)
	draw_polyline(path, Color("#a18155"), 12.0, true)
	draw_polyline(path, Color("#b29465", 0.55), 2.0, true)

func _draw_river(offset: Vector2) -> void:
	var river := PackedVector2Array([
		_world_point(offset, Vector2(10.0, 19.8)),
		_world_point(offset, Vector2(13.0, 19.3)),
		_world_point(offset, Vector2(16.0, 19.8)),
		_world_point(offset, Vector2(18.5, 19.4)),
		_world_point(offset, Vector2(21.0, 19.8)),
		_world_point(offset, Vector2(24.0, 19.4)),
		_world_point(offset, Vector2(27.0, 19.8)),
		_world_point(offset, Vector2(31.5, 19.4))
	])
	draw_polyline(river, Color("#426b68"), 31.0, true)
	draw_polyline(river, WATER, 23.0, true)
	var bridge_center := _world_point(offset, Vector2(18.5, 19.6))
	draw_rect(Rect2(bridge_center + Vector2(-33, -17), Vector2(66, 34)), WOOD)
	for plank in 5:
		var plank_x := bridge_center.x - 26 + plank * 13
		draw_line(Vector2(plank_x, bridge_center.y - 15), Vector2(plank_x, bridge_center.y + 15), Color("#c59b67"), 2.0)
	var ripple := sin(animation_time * 2.4) * 2.0
	for index in 5:
		var point := _world_point(offset, Vector2(11.0 + index * 3.5, 19.5))
		draw_line(point + Vector2(-4, ripple), point + Vector2(4, ripple), Color("#b4d2b0", 0.65), 1.5, true)

func _draw_mountains(offset: Vector2) -> void:
	var ridge := Color("#5d7164")
	var ridge_light := Color("#788672")
	_polygon([
		_world_point(offset, Vector2(19, 8)),
		_world_point(offset, Vector2(22, 1)),
		_world_point(offset, Vector2(25, 8))
	], ridge)
	_polygon([
		_world_point(offset, Vector2(22, 8)),
		_world_point(offset, Vector2(26, 0)),
		_world_point(offset, Vector2(30, 8))
	], ridge_light)
	_polygon([
		_world_point(offset, Vector2(27, 8)),
		_world_point(offset, Vector2(30, 2)),
		_world_point(offset, Vector2(33, 8))
	], ridge)
	draw_line(_world_point(offset, Vector2(26, 2)), _world_point(offset, Vector2(27, 4)), Color("#e6dfc3"), 3.0)
	draw_line(_world_point(offset, Vector2(28, 3)), _world_point(offset, Vector2(29, 5)), Color("#e6dfc3"), 2.0)

func _draw_cottage(offset: Vector2) -> void:
	var base := _world_point(offset, Vector2(4.5, 4.1))
	_draw_ellipse(base + Vector2(5, 59), Vector2(47, 11), Color("#273d32", 0.26))
	draw_rect(Rect2(base + Vector2(-35, 0), Vector2(70, 56)), Color("#b78158"))
	draw_rect(Rect2(base + Vector2(-29, 7), Vector2(58, 45)), Color("#d3ac75"))
	_polygon([
		base + Vector2(35, 7),
		base + Vector2(43, 13),
		base + Vector2(43, 55),
		base + Vector2(35, 56)
	], Color("#9a694e"))
	_polygon([
		base + Vector2(-43, 7),
		base + Vector2(0, -38),
		base + Vector2(43, 7)
	], Color("#694a42"))
	_polygon([
		base + Vector2(0, -38),
		base + Vector2(43, 7),
		base + Vector2(35, 7),
		base + Vector2(0, -28)
	], Color("#513d3d"))
	draw_rect(Rect2(base + Vector2(-6, -27), Vector2(12, 22)), WOOD)
	for puff in 3:
		var phase := animation_time * 2.0 + puff * 1.7
		var smoke := base + Vector2(0, -34) + Vector2(sin(phase) * 5.0, -fmod(animation_time * 12.0 + puff * 13.0, 25.0))
		draw_circle(smoke, 3.0 + sin(phase) * 0.5, Color("#d9d2bd", 0.55))
	draw_rect(Rect2(base + Vector2(-25, 16), Vector2(14, 14)), Color("#90b7af"))
	draw_rect(Rect2(base + Vector2(11, 16), Vector2(14, 14)), Color("#90b7af"))
	draw_line(base + Vector2(-18, 16), base + Vector2(-18, 30), PAPER, 1.0)
	draw_line(base + Vector2(-25, 23), base + Vector2(-11, 23), PAPER, 1.0)
	draw_line(base + Vector2(18, 16), base + Vector2(18, 30), PAPER, 1.0)
	draw_line(base + Vector2(11, 23), base + Vector2(25, 23), PAPER, 1.0)
	var door_color := Color("#916448") if house_door_animation_timer > 0.0 else WOOD
	draw_rect(Rect2(base + Vector2(-8, 39), Vector2(16, 25)), door_color)
	draw_circle(base + Vector2(4, 51), 1.5, ACCENT)
	draw_rect(Rect2(base + Vector2(-45, 59), Vector2(90, 8)), Color("#8f7657"))
	draw_circle(_world_point(offset, Vector2(4.5, 5.1)), 4.0 + sin(animation_time * 2.0) * 1.0, Color("#f1c97a", 0.65))

func _draw_fence(offset: Vector2) -> void:
	var left := _world_point(offset, Vector2(4.5, 6.5))
	var right := _world_point(offset, Vector2(9.5, 6.5))
	var bottom_left := _world_point(offset, Vector2(4.5, 10.5))
	var bottom_right := _world_point(offset, Vector2(9.5, 10.5))
	var fence := Color("#d0b27a")
	draw_line(left, right, fence, 3.0)
	draw_line(left, bottom_left, fence, 3.0)
	draw_line(right, bottom_right, fence, 3.0)
	draw_line(bottom_left, _world_point(offset, Vector2(6.5, 10.5)), fence, 3.0)
	draw_line(_world_point(offset, Vector2(8.0, 10.5)), bottom_right, fence, 3.0)
	for x in range(4, 10):
		_fence_post(_world_point(offset, Vector2(x + 0.5, 6.5)), fence)
		_fence_post(_world_point(offset, Vector2(x + 0.5, 10.5)), fence)
	for y in range(7, 10):
		_fence_post(_world_point(offset, Vector2(4.5, y + 0.5)), fence)
		_fence_post(_world_point(offset, Vector2(9.5, y + 0.5)), fence)

func _fence_post(position: Vector2, color: Color) -> void:
	draw_rect(Rect2(position - Vector2(2, 6), Vector2(4, 13)), WOOD)
	draw_rect(Rect2(position - Vector2(3, 8), Vector2(6, 3)), color)

func _draw_trees(offset: Vector2, foreground: bool) -> void:
	for tree_tile in TREE_TILES:
		var center := _world_point(offset, Vector2(tree_tile) + Vector2(0.5, 0.5))
		if not _is_tile_visible(tree_tile):
			continue
		if foreground != (tree_tile.y >= player_visual_position.y):
			continue
		var depth_scale := lerpf(0.82, 1.16, float(tree_tile.y) / MAP_HEIGHT)
		draw_set_transform(center, 0.0, Vector2.ONE * depth_scale)
		if removed_trees.has(tree_tile):
			_draw_ellipse(Vector2(1, 8), Vector2(13, 5), Color("#273d32", 0.28))
			draw_rect(Rect2(Vector2(-9, 2), Vector2(18, 8)), WOOD)
			for ring in 3:
				draw_line(Vector2(-6 + ring * 4, 4), Vector2(-6 + ring * 4, 8), Color("#c59b67"), 1.0)
		else:
			_draw_tree(Vector2.ZERO, int(posmod(tree_tile.x + tree_tile.y, 2)))
		draw_set_transform(Vector2.ZERO)

func _draw_tree(center: Vector2, variant: int) -> void:
	_draw_ellipse(center + Vector2(8, 15), Vector2(22, 8), Color("#273d32", 0.3))
	draw_rect(Rect2(center + Vector2(-4, 2), Vector2(8, 19)), WOOD)
	draw_rect(Rect2(center + Vector2(-1, 3), Vector2(3, 17)), Color("#9a7250"))
	var canopy := LEAF if variant == 0 else LEAF_LIGHT
	draw_circle(center + Vector2(-5, -4), 14.0, Color("#345743"))
	draw_circle(center + Vector2(7, -7), 15.0, canopy)
	draw_circle(center + Vector2(0, -15), 14.0, Color("#53784f"))
	draw_circle(center + Vector2(-4, -17), 5.0, Color("#779260", 0.8))
	draw_circle(center + Vector2(4, -9), 4.0, Color("#8ba26a", 0.75))

func _draw_meadow_details(offset: Vector2) -> void:
	for index in 144:
		var x := posmod(index * 17 + 5, MAP_WIDTH)
		var y := posmod(index * 11 + 2, MAP_HEIGHT)
		var tile := Vector2i(x, y)
		if not _is_tile_visible(tile) or _in_plot(tile) or _is_tree_tile(tile) or _is_river_tile(tile):
			continue
		var point := _world_point(offset, Vector2(tile) + Vector2(0.5, 0.5))
		var sway := sin(animation_time * 1.7 + index) * 1.5
		if index % 4 == 0:
			draw_circle(point + Vector2(sway, -2), 2.0, Color("#f0d895"))
			draw_circle(point + Vector2(3 + sway, 2), 1.6, Color("#e5ab9b"))
		else:
			draw_line(point + Vector2(-2, 3), point + Vector2(sway, -2), Color("#b1c184", 0.8), 1.3, true)

func _draw_crop(offset: Vector2, tile: Vector2i, crop: Dictionary) -> void:
	var center := _world_point(offset, Vector2(tile) + Vector2(0.5, 0.5))
	var sway := sin(animation_time * 2.5 + tile.x * 0.8 + tile.y) * 2.0
	var crop_type: String = crop["type"]
	var crop_info: Dictionary = CROP_DATA[crop_type]
	var growth_days: int = crop_info["days"]
	var stage: int = mini(crop["days"], growth_days)
	var crop_color := Color("#a6bd6d")
	match crop_type:
		"moonroot_seed":
			crop_color = Color("#a89bd1")
		"starberry_seed":
			crop_color = Color("#db8f9b")
	var height := 7.0 + stage * 4.0
	if stage == 0:
		_draw_ellipse(center + Vector2(0, 7), Vector2(16, 8), Color("#533d31"))
		if crop["watered"]:
			draw_circle(center + Vector2(0, -6), 2.0, WATER)
		return
	draw_line(center + Vector2(0, 10), center + Vector2(sway, -height), GREEN, 3.0, true)
	draw_line(center + Vector2(sway, 1), center + Vector2(-9 + sway, -5), crop_color, 3.0, true)
	draw_line(center + Vector2(sway, -3), center + Vector2(9 + sway, -9), crop_color, 3.0, true)
	if _crop_is_ready(crop):
		draw_circle(center + Vector2(sway, -height), 5.0, crop_color)
		draw_circle(center + Vector2(sway - 2, -height - 1), 1.5, PAPER)
	else:
		draw_circle(center + Vector2(sway, -height), 2.0, Color("#e5d38f"))
	if crop["watered"]:
		draw_circle(center + Vector2(12, -10), 2.0, WATER)

func _draw_resource_nodes(offset: Vector2) -> void:
	for tile in sticks.keys():
		if not _is_tile_visible(tile):
			continue
		var point := _world_point(offset, Vector2(tile) + Vector2(0.5, 0.5))
		var bob := sin(animation_time * 2.0 + tile.x) * 1.5
		_draw_ellipse(point + Vector2(0, 7), Vector2(9, 4), Color("#273d32", 0.25))
		draw_line(point + Vector2(-7, 4 + bob), point + Vector2(5, -4 + bob), WOOD, 4.0, true)
		draw_line(point + Vector2(-5, -4 + bob), point + Vector2(7, 4 + bob), Color("#a98155"), 3.0, true)
	for tile in stones.keys():
		if not _is_tile_visible(tile):
			continue
		var point := _world_point(offset, Vector2(tile) + Vector2(0.5, 0.5))
		_draw_ellipse(point + Vector2(1, 7), Vector2(10, 4), Color("#273d32", 0.25))
		draw_circle(point, 8.0, Color("#777d78"))
		draw_circle(point + Vector2(-2, -2), 3.0, Color("#b4b8aa"))
		draw_circle(point + Vector2(5, 2), 4.0, Color("#92978d"))

func _draw_ambient_lighting(offset: Vector2) -> void:
	var sun_glow := Vector2(MAP_OFFSET.x + MAP_VIEW_PIXELS.x * 0.86, MAP_OFFSET.y + 44)
	draw_circle(sun_glow, 165.0, Color("#f0d998", 0.025))
	draw_circle(sun_glow, 92.0, Color("#f0d998", 0.025))
	var porch_light := _world_point(offset, Vector2(house_door_position) + Vector2(0.5, 0.5))
	draw_circle(porch_light, 44.0, Color("#ffc879", 0.045))
	draw_circle(porch_light, 22.0, Color("#ffc879", 0.045))
	if dragon_hatched:
		var hero_ground := _world_point(offset, player_visual_position + Vector2(0.5, 0.5))
		draw_circle(hero_ground + Vector2(-11, 6), 23.0, Color("#f3a761", 0.035))

func _draw_world_clips() -> void:
	draw_rect(Rect2(Vector2(0, 0), Vector2(size.x, MAP_OFFSET.y)), INK)
	draw_rect(Rect2(Vector2(0, MAP_OFFSET.y), Vector2(MAP_OFFSET.x, MAP_VIEW_PIXELS.y)), INK)
	draw_rect(Rect2(Vector2(MAP_OFFSET.x + MAP_VIEW_PIXELS.x, MAP_OFFSET.y), Vector2(size.x, MAP_VIEW_PIXELS.y)), Color("#1b2b2c"))
	draw_rect(Rect2(Vector2(0, MAP_OFFSET.y + MAP_VIEW_PIXELS.y), Vector2(size.x, size.y)), INK)
	draw_rect(Rect2(MAP_OFFSET, MAP_VIEW_PIXELS), Color("#c1ab7a"), false, 2.0)

func _draw_house_interior() -> void:
	var area := Rect2(MAP_OFFSET, MAP_VIEW_PIXELS)
	var room_origin := HOUSE_INTERIOR_ORIGIN
	draw_rect(area, Color("#7d644d"))
	var room_size := Vector2(MAP_VIEW_TILES) * TILE_SIZE
	draw_rect(Rect2(room_origin, room_size), Color("#b58a64"))
	for plank in range(1, MAP_VIEW_TILES.y):
		var plank_y := room_origin.y + plank * TILE_SIZE
		draw_line(Vector2(room_origin.x, plank_y), Vector2(room_origin.x + room_size.x, plank_y), Color("#8f674d", 0.6), 1.5)
	for knot in 12:
		var knot_position := room_origin + Vector2(posmod(knot * 19 + 6, MAP_VIEW_TILES.x) * TILE_SIZE + 15, posmod(knot * 7 + 4, MAP_VIEW_TILES.y) * TILE_SIZE + 12)
		_draw_ellipse(knot_position, Vector2(5, 1.5), Color("#825d49", 0.22))
	draw_rect(Rect2(room_origin + Vector2(0, 0), Vector2(room_size.x, 26)), Color("#6a4d42"))
	draw_rect(Rect2(room_origin + Vector2(0, 0), Vector2(22, room_size.y)), Color("#6a4d42"))
	draw_rect(Rect2(room_origin + Vector2(room_size.x - 22, 0), Vector2(22, room_size.y)), Color("#6a4d42"))
	draw_rect(Rect2(room_origin + Vector2(0, room_size.y - 16), Vector2(room_size.x, 16)), Color("#6a4d42"))
	var rug := Rect2(room_origin + Vector2(4.2, 4.8) * TILE_SIZE, Vector2(7.5, 3.2) * TILE_SIZE)
	draw_rect(rug, Color("#a55c55"))
	draw_rect(rug.grow(-8.0), Color("#cc8571"))
	var bed := room_origin + (Vector2(house_bed_position) + Vector2(0.5, 0.5)) * TILE_SIZE
	var bed_bob := sin(animation_time * 3.0) * 1.0 if mode == "sleeping" else 0.0
	_draw_ellipse(bed + Vector2(0, 13), Vector2(27, 8), Color("#322d31", 0.32))
	draw_rect(Rect2(bed + Vector2(-22, -19), Vector2(44, 38)), WOOD)
	draw_rect(Rect2(bed + Vector2(-22, 15), Vector2(44, 5)), Color("#674833"))
	draw_rect(Rect2(bed + Vector2(-17, -15 + bed_bob), Vector2(34, 29)), Color("#f0e5cf"))
	draw_rect(Rect2(bed + Vector2(-17, -3 + bed_bob), Vector2(34, 17)), Color("#9b777e"))
	draw_line(bed + Vector2(-17, 14), bed + Vector2(17, 14), Color("#644c57"), 2.0)
	draw_rect(Rect2(bed + Vector2(-14, -12 + bed_bob), Vector2(11, 8)), PAPER)
	draw_rect(Rect2(bed + Vector2(3, -12 + bed_bob), Vector2(11, 8)), PAPER)
	draw_rect(Rect2(bed + Vector2(-1, -3 + bed_bob), Vector2(2, 15)), Color("#d9c2a8"))
	var table := room_origin + Vector2(11.5, 3.5) * TILE_SIZE
	_draw_ellipse(table + Vector2(54, 60), Vector2(51, 15), Color("#322d31", 0.26))
	draw_rect(Rect2(table, Vector2(3.0, 2.0) * TILE_SIZE), WOOD)
	draw_rect(Rect2(table + Vector2(0, 2.0 * TILE_SIZE - 7), Vector2(3.0 * TILE_SIZE, 7)), Color("#5d4538"))
	draw_circle(table + Vector2(24, 20), 8.0 + sin(animation_time * 3.0) * 1.5, Color("#f3c877"))
	var window := room_origin + Vector2(3.0, 2.5) * TILE_SIZE
	draw_rect(Rect2(window - Vector2(4, 4), Vector2(2.0, 1.3) * TILE_SIZE + Vector2(8, 8)), WOOD)
	draw_rect(Rect2(window, Vector2(2.0, 1.3) * TILE_SIZE), Color("#91b7b0"))
	draw_line(room_origin + Vector2(4.0, 2.5) * TILE_SIZE, room_origin + Vector2(4.0, 3.8) * TILE_SIZE, PAPER, 2.0)
	draw_line(room_origin + Vector2(3.0, 3.15) * TILE_SIZE, room_origin + Vector2(5.0, 3.15) * TILE_SIZE, PAPER, 2.0)
	var dresser := room_origin + Vector2(2.0, 7.0) * TILE_SIZE
	draw_rect(Rect2(dresser, Vector2(2.4, 1.8) * TILE_SIZE), Color("#815b43"))
	draw_line(dresser + Vector2(0, 0.9 * TILE_SIZE), dresser + Vector2(2.4 * TILE_SIZE, 0.9 * TILE_SIZE), Color("#b88a5d"), 2.0)
	var exit_tile := room_origin + (Vector2(house_exit_position) + Vector2(0.5, 0.5)) * TILE_SIZE
	draw_rect(Rect2(exit_tile + Vector2(-18, -12), Vector2(36, 24)), Color("#59423b"))
	draw_circle(exit_tile + Vector2(8, 0), 2.0, ACCENT)
	var hero_center := room_origin + (player_visual_position + Vector2(0.5, 0.5)) * TILE_SIZE
	if dragon_hatched:
		_draw_dragon(hero_center + Vector2(-18, 8 + sin(animation_time * 3.0) * 2.0), animation_time * 10.0, false)
	_draw_hero(hero_center, animation_time * 10.0, player_is_moving)
	if mode == "sleeping":
		var darkness := clampf(1.0 - sleep_timer / 1.25, 0.0, 0.72)
		draw_rect(area, Color("#202b42", darkness))
		for index in 3:
			var z_position := bed + Vector2(20 + sin(animation_time * 2.5 + index) * 4, -30 - fmod(animation_time * 18 + index * 19, 42))
			draw_circle(z_position, 2.5, Color("#f3eddf", 0.8 - darkness * 0.3))
	draw_rect(Rect2(area.position, area.size), Color("#c1ab7a"), false, 2.0)

func _is_tile_visible(tile: Vector2i) -> bool:
	return tile.x >= camera_position.x - 1 and tile.x <= camera_position.x + VISIBLE_WORLD_WIDTH and tile.y >= camera_position.y - 1 and tile.y <= camera_position.y + MAP_VIEW_TILES.y

func _is_river_tile(tile: Vector2i) -> bool:
	return tile.y >= 19 and tile.x >= 11 and tile.x <= 31 and not (tile.x == 18 or tile.x == 19)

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
	var walking := player_is_moving
	var bob := sin(phase * 2.0) * 2.0 if walking else sin(animation_time * 2.0) * 0.8
	var player_center := _world_point(offset, player_visual_position + Vector2(0.5, 0.5)) + Vector2(0, bob)
	var depth_scale := lerpf(0.86, 1.16, clampf(player_visual_position.y / MAP_HEIGHT, 0.0, 1.0))
	draw_set_transform(player_center, 0.0, Vector2.ONE * depth_scale)
	if dragon_hatched:
		var dragon_offset := -player_facing * 19.0 + Vector2(0, 8.0 + sin(animation_time * 4.0) * 2.0)
		_draw_dragon(dragon_offset, phase, walking)
	if dragon_breath_timer > 0.0 and dragon_hatched:
		_draw_breath(Vector2.ZERO)
	_draw_hero(Vector2.ZERO, phase, walking)
	if interaction_animation_timer > 0.0:
		_draw_interaction_effect(Vector2.ZERO)
	draw_set_transform(Vector2.ZERO)

func _draw_interaction_effect(center: Vector2) -> void:
	var progress := 1.0 - interaction_animation_timer / 0.8
	match interaction_animation_kind:
		"till":
			for index in 4:
				var puff := center + Vector2(-12 + index * 8, 13 - progress * (index * 2 + 5))
				draw_circle(puff, 2.5 * (1.0 - progress * 0.4), Color("#d6bd91", 0.65))
		"chop", "attack":
			var swing_angle := lerpf(-1.3, 1.3, progress)
			var blade_end := center + Vector2(cos(swing_angle), sin(swing_angle)) * 29.0
			draw_line(center + Vector2(8, -2), blade_end, Color("#f0d7a5", 0.8), 3.0, true)
		"plant", "water", "harvest", "pickup", "hatch", "dragon_spray":
			for index in 5:
				var angle := TAU * index / 5.0 + animation_time * 2.0
				var radius := 15.0 + progress * 15.0
				var sparkle := center + Vector2(cos(angle), sin(angle)) * radius
				draw_circle(sparkle, 2.0 * (1.0 - progress * 0.5), ACCENT)

func _draw_hero(center: Vector2, phase: float, walking: bool) -> void:
	_draw_ellipse(center + Vector2(0, 15), Vector2(12, 5), Color("#273d32", 0.36))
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
	var dragon_center := player_center - player_facing * 19.0 + Vector2(0, 8.0)
	var direction := player_facing
	if mode != "hike":
		direction = Vector2.RIGHT
	var start := dragon_center + direction * 9.0 + Vector2(0, -4.0)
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
	var camera_relative := tile_position - camera_position
	return offset + MAP_PROJECTION_MARGIN + Vector2(
		camera_relative.x * TILE_SIZE + camera_relative.y * TILE_SHEAR,
		camera_relative.y * TILE_SIZE
	)

func _is_tree_tile(tile: Vector2i) -> bool:
	return TREE_TILES.has(tile)
