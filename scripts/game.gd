extends Node2D

# Level state
var current_level: int = 1
var level_config: Dictionary = {}
var game_active: bool = false
var time_since_last_flower: float = 0.0
const GAME_OVER_TIME = 10.0

# Grid
const GRID_COLS = 12
const GRID_ROWS = 18
const CELL_SIZE = 55.0
var grid: Array = []  # 2D array: null = dirt, "plant" = plant, "weed" = weed
var plant_positions: Dictionary = {}  # Vector2i -> Plant
var weed_positions: Dictionary = {}  # Vector2i -> Weed

# Nodes
var sprinkler: Node2D
var powerup_manager: PowerupManager
var dirt_layer: Node2D
var entity_layer: Node2D
var ui_layer: CanvasLayer
var bg_texture: Texture2D

# Weed spawning
var weed_spawn_timer: float = 0.0
var boss_weeds_spawned: int = 0

# UI
var score_label: Label
var timer_label: Label
var level_label: Label
var game_over_panel: PanelContainer
var win_panel: PanelContainer
var meter_green: ColorRect
var meter_brown: ColorRect
var meter_red: ColorRect
var meter_flower_label: Label
var meter_weed_label: Label

# Powerup buttons (arch layout, bottom right)
var powerup_buttons: Array[Button] = []
var active_powerup: int = -1  # -1 = water, 0 = weed killer, 1 = growth, 2 = fire
var cooldowns: Dictionary = {}  # powerup_type -> rounds remaining
var shoot_charge_radius: float = 0.0  # Current charge circle radius
var is_charging: bool = false

# Plant visual tracking
var plant_count: int = 0
var flowers_matured: int = 0

func _ready():
	# Load background texture
	bg_texture = load("res://assets/bg_game.png")
	
	# Load level
	var config = ConfigFile.new()
	config.load("user://game_config.cfg")
	current_level = config.get_value("game", "current_level", 1)
	level_config = LevelData.get_level_config(current_level)
	
	# Initialize grid
	_init_grid()
	
	# Create layers
	dirt_layer = Node2D.new()
	dirt_layer.name = "DirtLayer"
	add_child(dirt_layer)
	
	entity_layer = Node2D.new()
	entity_layer.name = "EntityLayer"
	add_child(entity_layer)
	
	ui_layer = CanvasLayer.new()
	ui_layer.name = "UILayer"
	add_child(ui_layer)
	
	# Draw dirt background
	_draw_dirt()
	
	# Create sprinkler
	_create_sprinkler()
	
	# Create UI
	_create_ui()
	
	# Initialize powerup manager (kept for points tracking)
	powerup_manager = PowerupManager.new()
	powerup_manager.name = "PowerupManager"
	add_child(powerup_manager)
	powerup_manager.points_changed.connect(_on_points_changed)
	powerup_manager.add_starting_powerups(level_config)
	
	# Start game
	AudioManager.play_music("gameplay")
	game_active = true
	time_since_last_flower = 0.0
	
	# Gordo: level 1 introduction
	if current_level == 1:
		await get_tree().create_timer(0.8).timeout
		GordoManager.trigger("level_1_start")
	
	# Spawn starting seedlings for early levels
	_spawn_starting_seedlings()
	
	# Spawn starting weeds for harder levels
	_spawn_starting_weeds()
	
	# Weed spawn timer
	if level_config.weeds_enabled:
		weed_spawn_timer = level_config.weed_spawn_rate

func _draw():
	# Draw background image filling the viewport
	if bg_texture:
		var screen_size = get_viewport_rect().size
		draw_texture_rect(bg_texture, Rect2(Vector2.ZERO, screen_size), false)
		# Semi-transparent overlay for readability
		draw_rect(Rect2(Vector2.ZERO, screen_size), Color(0, 0, 0, 0.5))
	
	# Draw shoot charge circle
	if is_charging and shoot_charge_radius > 0:
		var color = Color(0.15, 0.4, 0.85)  # Default blue
		match active_powerup:
			0: color = Color(0.9, 0.55, 0.1)   # Orange for weed killer
			1: color = Color(0.9, 0.3, 0.6)    # Purple for growth
		color.a = 0.35  # Semi-transparent
		draw_circle(sprinkler.position, shoot_charge_radius, color)
		# Border
		color.a = 0.6
		draw_arc(sprinkler.position, shoot_charge_radius, 0, TAU, 64, color, 2.0)

func _init_grid():
	grid.resize(GRID_COLS)
	for x in range(GRID_COLS):
		grid[x] = []
		for y in range(GRID_ROWS):
			grid[x].append(null)

func _spawn_starting_seedlings():
	"""Spawn pre-placed seedlings for tutorial levels."""
	var count = level_config.get("starting_seedlings", 0)
	if count <= 0:
		return
	
	# Find all empty cells
	var empty_cells: Array[Vector2i] = []
	for x in range(GRID_COLS):
		for y in range(GRID_ROWS):
			if grid[x][y] == null:
				empty_cells.append(Vector2i(x, y))
	
	# Shuffle and pick random cells
	empty_cells.shuffle()
	var cells_to_use = mini(count, empty_cells.size())
	
	var screen_size = get_viewport_rect().size
	var grid_start = Vector2(
		(screen_size.x - GRID_COLS * CELL_SIZE) / 2,
		80.0
	)
	
	for i in range(cells_to_use):
		var cell_pos = empty_cells[i]
		var plant = Plant.new()
		plant.position = grid_start + Vector2(cell_pos.x * CELL_SIZE + CELL_SIZE / 2, cell_pos.y * CELL_SIZE + CELL_SIZE / 2)
		plant.position_grid = cell_pos
		plant.plant_died.connect(_on_plant_died)
		plant.plant_matured.connect(_on_plant_matured)
		plant.growth_tick.connect(_on_plant_growth)
		
		grid[cell_pos.x][cell_pos.y] = plant
		plant_positions[cell_pos] = plant
		entity_layer.add_child(plant)
		plant_count += 1
	
	# Update meter after spawning
	_update_garden_meter()

func _spawn_starting_weeds():
	"""Spawn pre-placed weeds for harder levels."""
	var count = level_config.get("starting_weeds", 0)
	if count <= 0:
		return
	
	# Find all empty cells
	var empty_cells: Array[Vector2i] = []
	for x in range(GRID_COLS):
		for y in range(GRID_ROWS):
			if grid[x][y] == null:
				empty_cells.append(Vector2i(x, y))
	
	# Shuffle and pick random cells
	empty_cells.shuffle()
	var cells_to_use = mini(count, empty_cells.size())
	
	var screen_size = get_viewport_rect().size
	var grid_start = Vector2(
		(screen_size.x - GRID_COLS * CELL_SIZE) / 2,
		80.0
	)
	
	for i in range(cells_to_use):
		var cell_pos = empty_cells[i]
		var weed = Weed.new()
		weed.position = grid_start + Vector2(cell_pos.x * CELL_SIZE + CELL_SIZE / 2, cell_pos.y * CELL_SIZE + CELL_SIZE / 2)
		weed.position_grid = cell_pos
		weed.is_boss = false  # Starting weeds are regular
		weed.weed_died.connect(_on_weed_died)
		
		grid[cell_pos.x][cell_pos.y] = weed
		weed_positions[cell_pos] = weed
		entity_layer.add_child(weed)
		
		# Update nearby plants
		_update_nearby_plants(cell_pos)
	
	# Update meter after spawning
	_update_garden_meter()

func _draw_dirt():
	var screen_size = get_viewport_rect().size
	var start_x = (screen_size.x - GRID_COLS * CELL_SIZE) / 2
	var start_y = 80.0  # Leave room for UI at top
	
	for x in range(GRID_COLS):
		for y in range(GRID_ROWS):
			var cell = ColorRect.new()
			cell.position = Vector2(start_x + x * CELL_SIZE, start_y + y * CELL_SIZE)
			cell.size = Vector2(CELL_SIZE - 1, CELL_SIZE - 1)
			# Slightly varied dirt colors
			var shade = 0.85 + randf() * 0.15
			cell.color = Color(0.35 * shade, 0.25 * shade, 0.15 * shade)
			dirt_layer.add_child(cell)

func _create_sprinkler():
	sprinkler = Node2D.new()
	sprinkler.name = "Sprinkler"
	var screen_size = get_viewport_rect().size
	sprinkler.position = Vector2(screen_size.x / 2, screen_size.y / 2)
	sprinkler.set_script(load("res://scripts/sprinkler.gd"))
	sprinkler.rotation_speed = 1.5
	sprinkler.set("base_rotation_speed", 1.5)
	add_child(sprinkler)
	sprinkler.shot_fired.connect(_on_shot_fired)
	sprinkler.round_completed.connect(_on_round_completed)

func _create_ui():
	# Top bar - score and level
	var top_bar = PanelContainer.new()
	top_bar.name = "TopBar"
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_bottom = 70.0
	top_bar.offset_left = 10.0
	top_bar.offset_right = -10.0
	top_bar.offset_top = 5.0
	ui_layer.add_child(top_bar)
	
	var top_hbox = HBoxContainer.new()
	top_hbox.name = "TopHBox"
	top_bar.add_child(top_hbox)
	
	level_label = Label.new()
	level_label.name = "LevelLabel"
	level_label.text = "Level %d" % current_level
	level_label.add_theme_font_size_override("font_size", 20)
	top_hbox.add_child(level_label)
	
	var spacer = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hbox.add_child(spacer)
	
	score_label = Label.new()
	score_label.name = "ScoreLabel"
	score_label.text = "Score: 00000"
	score_label.add_theme_font_size_override("font_size", 20)
	top_hbox.add_child(score_label)
	
	# Powerup buttons (arch layout, bottom right)
	# Order from top to bottom: Fire (F), Weed Killer (K), Growth (G+), Water (W)
	var screen_w = get_viewport_rect().size.x
	var screen_h = get_viewport_rect().size.y
	var btn_size = 100
	var btn_spacing = 12
	var arch_x = screen_w - btn_size - 20  # Right edge
	var arch_start_y = screen_h - 480  # Moved up from bottom
	
	# [type, label, color, cooldown_rounds]
	var btn_defs = [
		[2, "F", Color(0.85, 0.25, 0.1), 6],      # Fire - red, 6 round cooldown
		[0, "K", Color(0.9, 0.55, 0.1), 3],       # Weed killer - orange, 3 round
		[1, "G+", Color(0.9, 0.3, 0.6), 3],       # Growth - purple, 3 round
		[-1, "W", Color(0.15, 0.4, 0.85), 0],     # Water - blue, no cooldown
	]
	
	for i in range(btn_defs.size()):
		var def = btn_defs[i]
		var btn = Button.new()
		btn.name = "Powerup_%d" % def[0]
		btn.text = def[1]
		
		# Position in arch (more bend)
		var arch_offset_x = 0
		if i == 1:  # K curves left
			arch_offset_x = -25
		elif i == 2:  # G+ curves left more
			arch_offset_x = -35
		btn.position = Vector2(arch_x + arch_offset_x, arch_start_y + i * (btn_size + btn_spacing))
		btn.size = Vector2(btn_size, btn_size)
		
		# Round button style
		var style = StyleBoxFlat.new()
		style.bg_color = def[2]
		style.corner_radius_top_left = 50
		style.corner_radius_top_right = 50
		style.corner_radius_bottom_left = 50
		style.corner_radius_bottom_right = 50
		style.content_margin_left = 10
		style.content_margin_right = 10
		style.content_margin_top = 10
		style.content_margin_bottom = 10
		style.shadow_color = Color(0, 0, 0, 0.5)
		style.shadow_size = 4
		style.shadow_offset = Vector2(2, 3)
		btn.add_theme_stylebox_override("normal", style)
		
		var style_pressed = style.duplicate()
		style_pressed.bg_color = def[2].darkened(0.2)
		style_pressed.shadow_size = 1
		btn.add_theme_stylebox_override("pressed", style_pressed)
		
		var style_disabled = style.duplicate()
		style_disabled.bg_color = def[2].darkened(0.5)
		style_disabled.shadow_size = 0
		btn.add_theme_stylebox_override("disabled", style_disabled)
		
		var style_hover = style.duplicate()
		style_hover.bg_color = def[2].lightened(0.15)
		btn.add_theme_stylebox_override("hover", style_hover)
		
		btn.add_theme_font_size_override("font_size", 24)
		btn.add_theme_color_override("font_color", Color.WHITE)
		btn.add_theme_color_override("font_disabled_color", Color(0.5, 0.5, 0.5))
		
		# Set label
		btn.text = def[1]
		
		# Store metadata
		btn.set_meta("powerup_type", def[0])
		btn.set_meta("max_cooldown", def[3])
		btn.set_meta("label", def[1])
		
		# Fire uses pressed (instant), others use hold-to-charge
		if def[0] == 2:  # Fire - instant
			btn.pressed.connect(_on_powerup_button_pressed.bind(def[0]))
		else:  # Water, Growth, Weed Killer - hold to charge
			btn.button_down.connect(_on_powerup_button_down.bind(def[0]))
			btn.button_up.connect(_on_powerup_button_up.bind(def[0]))
		
		ui_layer.add_child(btn)
		powerup_buttons.append(btn)
		cooldowns[def[0]] = 0
	
	# No more shoot button - powerup buttons fire directly

	# Mute button (bottom left, same row as water button)
	var mute_btn = Button.new()
	mute_btn.name = "MuteButton"
	mute_btn.text = "🔊"
	mute_btn.custom_minimum_size = Vector2(btn_size, btn_size)
	mute_btn.position = Vector2(20, arch_start_y + 3 * (btn_size + btn_spacing))
	mute_btn.add_theme_font_size_override("font_size", 36)
	mute_btn.add_theme_color_override("font_color", Color.WHITE)
	mute_btn.pressed.connect(_on_mute_pressed)

	# Round style matching the powerup buttons
	var mute_style = StyleBoxFlat.new()
	mute_style.bg_color = Color(0.4, 0.4, 0.4)
	mute_style.corner_radius_top_left = 50
	mute_style.corner_radius_top_right = 50
	mute_style.corner_radius_bottom_left = 50
	mute_style.corner_radius_bottom_right = 50
	mute_style.content_margin_left = 10
	mute_style.content_margin_right = 10
	mute_style.content_margin_top = 10
	mute_style.content_margin_bottom = 10
	mute_style.shadow_color = Color(0, 0, 0, 0.5)
	mute_style.shadow_size = 4
	mute_style.shadow_offset = Vector2(2, 3)
	mute_btn.add_theme_stylebox_override("normal", mute_style)

	var mute_pressed = mute_style.duplicate()
	mute_pressed.bg_color = Color(0.3, 0.3, 0.3)
	mute_pressed.shadow_size = 1
	mute_btn.add_theme_stylebox_override("pressed", mute_pressed)

	var mute_hover = mute_style.duplicate()
	mute_hover.bg_color = Color(0.5, 0.5, 0.5)
	mute_btn.add_theme_stylebox_override("hover", mute_hover)

	ui_layer.add_child(mute_btn)
	
	# Garden meter bar (bottom of screen) - three sections: green | brown | red
	# Using absolute positioning for clean left-to-right layout
	meter_green = ColorRect.new()
	meter_green.name = "MeterGreen"
	meter_green.position = Vector2(10, 0)  # Y set later
	meter_green.size = Vector2(0, 28)
	meter_green.color = Color(0.15, 0.55, 0.15)  # Green for flowers
	meter_green.visible = false
	ui_layer.add_child(meter_green)
	
	meter_brown = ColorRect.new()
	meter_brown.name = "MeterBrown"
	meter_brown.position = Vector2(10, 0)  # Y set later
	meter_brown.size = Vector2(0, 28)
	meter_brown.color = Color(0.4, 0.25, 0.15)  # Brown for dirt
	ui_layer.add_child(meter_brown)
	
	meter_red = ColorRect.new()
	meter_red.name = "MeterRed"
	meter_red.position = Vector2(0, 0)  # X and Y set later
	meter_red.size = Vector2(0, 28)
	meter_red.color = Color(0.6, 0.15, 0.1)  # Red for weeds
	meter_red.visible = false
	ui_layer.add_child(meter_red)
	
	# Meter labels (absolute positioning)
	meter_flower_label = Label.new()
	meter_flower_label.name = "FlowerLabel"
	meter_flower_label.position = Vector2(15.0, get_viewport_rect().size.y - 28.0)
	meter_flower_label.size = Vector2(120.0, 24.0)
	meter_flower_label.text = "🌸 0%"
	meter_flower_label.add_theme_font_size_override("font_size", 18)
	ui_layer.add_child(meter_flower_label)
	
	meter_weed_label = Label.new()
	meter_weed_label.name = "WeedLabel"
	meter_weed_label.position = Vector2(get_viewport_rect().size.x - 135.0, get_viewport_rect().size.y - 28.0)
	meter_weed_label.size = Vector2(120.0, 24.0)
	meter_weed_label.text = "💀 0%"
	meter_weed_label.horizontal_alignment = 2  # Right align
	meter_weed_label.add_theme_font_size_override("font_size", 18)
	ui_layer.add_child(meter_weed_label)
	
	# Game over panel (hidden)
	game_over_panel = PanelContainer.new()
	game_over_panel.name = "GameOverPanel"
	game_over_panel.visible = false
	game_over_panel.set_anchors_preset(Control.PRESET_CENTER)
	game_over_panel.offset_left = -150.0
	game_over_panel.offset_right = 150.0
	game_over_panel.offset_top = -100.0
	game_over_panel.offset_bottom = 100.0
	ui_layer.add_child(game_over_panel)
	
	var go_vbox = VBoxContainer.new()
	go_vbox.name = "VBoxContainer"
	go_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	game_over_panel.add_child(go_vbox)
	
	var go_label = Label.new()
	go_label.text = "GAME OVER"
	go_label.horizontal_alignment = 1
	go_label.add_theme_font_size_override("font_size", 32)
	go_label.add_theme_color_override("font_color", Color.RED)
	go_vbox.add_child(go_label)
	
	var retry_btn = Button.new()
	retry_btn.text = "RETRY"
	retry_btn.pressed.connect(_on_retry)
	go_vbox.add_child(retry_btn)
	
	var menu_btn = Button.new()
	menu_btn.text = "LEVEL SELECT"
	menu_btn.pressed.connect(_on_level_select)
	go_vbox.add_child(menu_btn)
	
	# Win panel (hidden)
	win_panel = PanelContainer.new()
	win_panel.name = "WinPanel"
	win_panel.visible = false
	win_panel.set_anchors_preset(Control.PRESET_CENTER)
	win_panel.offset_left = -150.0
	win_panel.offset_right = 150.0
	win_panel.offset_top = -100.0
	win_panel.offset_bottom = 100.0
	ui_layer.add_child(win_panel)
	
	var win_vbox = VBoxContainer.new()
	win_vbox.name = "VBoxContainer"
	win_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	win_panel.add_child(win_vbox)
	
	var win_label = Label.new()
	win_label.text = "LEVEL COMPLETE!"
	win_label.horizontal_alignment = 1
	win_label.add_theme_font_size_override("font_size", 28)
	win_label.add_theme_color_override("font_color", Color.GREEN)
	win_vbox.add_child(win_label)
	
	var score_display = Label.new()
	score_display.name = "FinalScore"
	score_display.text = "Score: 0"
	score_display.horizontal_alignment = 1
	score_display.add_theme_font_size_override("font_size", 22)
	win_vbox.add_child(score_display)
	
	var next_btn = Button.new()
	next_btn.text = "NEXT LEVEL"
	next_btn.pressed.connect(_on_next_level)
	win_vbox.add_child(next_btn)
	
	var win_menu_btn = Button.new()
	win_menu_btn.text = "LEVEL SELECT"
	win_menu_btn.pressed.connect(_on_level_select)
	win_vbox.add_child(win_menu_btn)

func _process(delta: float):
	if not game_active:
		return
	
	# Weed spawning
	if level_config.weeds_enabled:
		weed_spawn_timer -= delta
		if weed_spawn_timer <= 0:
			_spawn_weed()
			weed_spawn_timer = level_config.weed_spawn_rate
	
	# Track shoot charge
	if is_charging and sprinkler.is_shooting:
		shoot_charge_radius = 50.0 + (sprinkler.shoot_hold_time * 300.0)
		shoot_charge_radius = min(shoot_charge_radius, 500.0)
		
		# Check if circle edge goes outside screen top/bottom
		var screen_h = get_viewport_rect().size.y
		var circle_top = sprinkler.position.y - shoot_charge_radius
		var circle_bottom = sprinkler.position.y + shoot_charge_radius
		
		if circle_top < 0 or circle_bottom > screen_h:
			# Reset charge
			sprinkler.shoot_hold_time = 0.0
			shoot_charge_radius = 50.0
		
		queue_redraw()  # Update the circle
	elif not is_charging:
		shoot_charge_radius = 0.0

func _on_shot_fired(direction: Vector2, distance: float, powerup_type: int):
	if not game_active:
		return
	
	var screen_size = get_viewport_rect().size
	var start_pos = sprinkler.position
	var end_pos = start_pos + direction * distance
	
	# Find which grid cell we hit
	var grid_start = Vector2(
		(screen_size.x - GRID_COLS * CELL_SIZE) / 2,
		80.0
	)
	
	var grid_x = int((end_pos.x - grid_start.x) / CELL_SIZE)
	var grid_y = int((end_pos.y - grid_start.y) / CELL_SIZE)
	
	grid_x = clampi(grid_x, 0, GRID_COLS - 1)
	grid_y = clampi(grid_y, 0, GRID_ROWS - 1)
	
	var cell_pos = Vector2i(grid_x, grid_y)
	
	# Create projectile visual
	_spawn_projectile(start_pos, end_pos, active_powerup)

	# Play SFX based on active powerup
	match active_powerup:
		-1: AudioManager.play_sfx("spout_water")
		0: AudioManager.play_sfx("spout_weedkiller")
		1: AudioManager.play_sfx("spout_water")
		2: AudioManager.play_sfx("spout_fire")

	# Handle action
	_handle_action(cell_pos, active_powerup)
	
	# Put powerup on cooldown if it's not water
	if active_powerup != -1:
		cooldowns[active_powerup] = _get_max_cooldown(active_powerup)
		_update_powerup_button_states()

func _handle_action(cell_pos: Vector2i, action_type: int):
	var existing = grid[cell_pos.x][cell_pos.y]
	
	match action_type:
		-1:  # Water
			if existing == null:
				# Plant a new flower
				_plant_flower(cell_pos)
			elif existing is Plant:
				# Water existing plant
				existing.water()
		0:  # Weed killer
			if existing is Weed:
				existing.demote()
		1:  # Growth hormones
			if existing == null:
				# Plant a stage 2 flower on dirt
				_plant_flower(cell_pos, 2)
			elif existing is Plant:
				existing.apply_growth_hormone()
			elif existing is Weed:
				existing.apply_growth_hormone()
		2:  # Fire - destroy everything in a line to edge
			_fire_line(cell_pos)

func _fire_line(start_pos: Vector2i):
	"""Destroy all plants and weeds in a line from start_pos to the edge."""
	# Calculate direction from sprinkler to start_pos
	var screen_size = get_viewport_rect().size
	var grid_start = Vector2(
		(screen_size.x - GRID_COLS * CELL_SIZE) / 2,
		80.0
	)
	
	var world_start = sprinkler.position
	var world_end = grid_start + Vector2(start_pos.x * CELL_SIZE + CELL_SIZE / 2, start_pos.y * CELL_SIZE + CELL_SIZE / 2)
	var direction = (world_end - world_start).normalized()
	
	# Step through cells in that direction until we hit the edge
	var current = Vector2(world_start)
	var step_size = CELL_SIZE * 0.5  # Small steps for accuracy
	var max_steps = 100  # Safety limit
	
	for i in range(max_steps):
		current += direction * step_size
		
		# Convert to grid coordinates
		var gx = int((current.x - grid_start.x) / CELL_SIZE)
		var gy = int((current.y - grid_start.y) / CELL_SIZE)
		
		# Check if we're still in bounds
		if gx < 0 or gx >= GRID_COLS or gy < 0 or gy >= GRID_ROWS:
			break
		
		var pos = Vector2i(gx, gy)
		var cell = grid[gx][gy]
		
		# Destroy anything in the cell
		if cell is Weed:
			cell.kill()
		elif cell is Plant:
			cell.damage(100)  # Kill plant

var last_round: float = 0.0

func _on_round_completed(current_rounds: float):
	"""Called when sprinkler completes rotation rounds. Grows plants/weeds."""
	if not game_active:
		return
	
	var rounds_since_last = current_rounds - last_round
	last_round = current_rounds
	
	# Grow all plants (every 2 rounds)
	for pos in plant_positions:
		var plant = plant_positions[pos]
		if plant and is_instance_valid(plant):
			plant.grow_by_rounds(rounds_since_last)
	
	# Grow all weeds (every 1.5 rounds)
	for pos in weed_positions:
		var weed = weed_positions[pos]
		if weed and is_instance_valid(weed):
			weed.grow_by_rounds(rounds_since_last)
	
	# Update weed effect indicators on dirt
	_update_dirt_indicators()
	
	# Tick down cooldowns
	for type in cooldowns:
		if cooldowns[type] > 0:
			cooldowns[type] -= 1
	_update_powerup_button_states()
	
	# Update garden meter and check win/lose
	_update_garden_meter()

func _update_garden_meter():
	"""Calculate and display garden percentages. Check win/lose conditions."""
	var total_cells = GRID_COLS * GRID_ROWS
	var bar_width = get_viewport_rect().size.x - 20.0  # minus margins
	
	# Count cells - plants are weighted by growth stage
	# Stage 0 = 1x, Stage 1 = 1.33x, Stage 2 = 1.67x, Stage 3 = 2x
	var flower_weight: float = 0.0
	for pos in plant_positions:
		var plant = plant_positions[pos]
		if plant and is_instance_valid(plant):
			flower_weight += 1.0 + (plant.growth_stage / 3.0)
	var flower_cells = flower_weight
	var weed_cells = 0
	
	# Calculate weed-affected cells (3x3 or 5x5 based on weed maturity)
	var weed_affected: Dictionary = {}
	for w_pos in weed_positions:
		var weed = weed_positions[w_pos]
		if weed and is_instance_valid(weed):
			var radius = weed.get_effect_radius()
			for dx in range(-radius, radius + 1):
				for dy in range(-radius, radius + 1):
					var cx = w_pos.x + dx
					var cy = w_pos.y + dy
					if cx >= 0 and cx < GRID_COLS and cy >= 0 and cy < GRID_ROWS:
						weed_affected[Vector2i(cx, cy)] = true
	weed_cells = weed_affected.size()
	
	# Calculate percentages
	var flower_percent = float(flower_cells) / float(total_cells) * 100.0
	var weed_percent = float(weed_cells) / float(total_cells) * 100.0
	var dirt_percent = 100.0 - flower_percent - weed_percent
	dirt_percent = max(dirt_percent, 0.0)
	
	# Calculate pixel widths
	var green_width = bar_width * flower_percent / 100.0
	var red_width = bar_width * weed_percent / 100.0
	var brown_width = bar_width - green_width - red_width
	brown_width = max(brown_width, 0.0)
	
	# Y position for all meter sections (bottom of screen)
	var meter_y = get_viewport_rect().size.y - 30.0
	
	# Position green section (left side)
	if flower_percent > 0.5:
		meter_green.visible = true
		meter_green.position = Vector2(10.0, meter_y)
		meter_green.size = Vector2(green_width, 28.0)
	else:
		meter_green.visible = false
	
	# Position brown section (middle)
	if dirt_percent > 0.5:
		meter_brown.visible = true
		meter_brown.position = Vector2(10.0 + green_width, meter_y)
		meter_brown.size = Vector2(brown_width, 28.0)
	else:
		meter_brown.visible = false
	
	# Position red section (right side)
	if weed_percent > 0.5:
		meter_red.visible = true
		meter_red.position = Vector2(10.0 + green_width + brown_width, meter_y)
		meter_red.size = Vector2(red_width, 28.0)
	else:
		meter_red.visible = false
	
	# Update labels
	meter_flower_label.text = "🌸 %d%%" % int(flower_percent)
	meter_weed_label.text = "💀 %d%%" % int(weed_percent)
	
	# Check win/lose conditions
	if flower_percent >= 50.0:
		_win_level()
	elif weed_percent >= 50.0:
		_game_over()

func _update_dirt_indicators():
	"""Show darkened dirt under plants affected by weeds."""
	# Reset all dirt to normal
	for child in dirt_layer.get_children():
		if child is ColorRect:
			var cell_x = int((child.position.x - dirt_layer.get_child(0).position.x) / CELL_SIZE)
			var cell_y = int((child.position.y - dirt_layer.get_child(0).position.y) / CELL_SIZE)
			# Restore normal dirt color
			var shade = 0.85 + abs(hash(Vector2i(cell_x, cell_y))) % 15 / 100.0
			child.color = Color(0.35 * shade, 0.25 * shade, 0.15 * shade)
	
	# Darken dirt under plants affected by weeds
	for pos in plant_positions:
		var plant = plant_positions[pos]
		if plant and is_instance_valid(plant) and plant.is_weed_damaged:
			# Find the dirt cell for this plant
			for child in dirt_layer.get_children():
				if child is ColorRect:
					var cell_x = int((child.position.x - dirt_layer.get_child(0).position.x) / CELL_SIZE)
					var cell_y = int((child.position.y - dirt_layer.get_child(0).position.y) / CELL_SIZE)
					if cell_x == pos.x and cell_y == pos.y:
						child.color = Color(0.2, 0.12, 0.05)  # Dark damaged dirt
						break

func _plant_flower(cell_pos: Vector2i, start_stage: int = 0):
	var screen_size = get_viewport_rect().size
	var grid_start = Vector2(
		(screen_size.x - GRID_COLS * CELL_SIZE) / 2,
		80.0
	)
	
	var plant = Plant.new()
	plant.position = grid_start + Vector2(cell_pos.x * CELL_SIZE + CELL_SIZE / 2, cell_pos.y * CELL_SIZE + CELL_SIZE / 2)
	plant.position_grid = cell_pos
	plant.plant_died.connect(_on_plant_died)
	plant.plant_matured.connect(_on_plant_matured)
	plant.growth_tick.connect(_on_plant_growth)
	
	# Set starting growth stage if specified
	if start_stage > 0:
		plant.growth_stage = start_stage
		plant.growth_progress = start_stage * 25.0  # 25% per stage
	
	grid[cell_pos.x][cell_pos.y] = plant
	plant_positions[cell_pos] = plant
	entity_layer.add_child(plant)
	plant_count += 1
	time_since_last_flower = 0.0
	
	# Recalculate damage - plant might be placed near existing weeds
	_recalculate_all_plant_damage()

func _spawn_weed():
	# Find empty dirt cell
	var empty_cells: Array[Vector2i] = []
	for x in range(GRID_COLS):
		for y in range(GRID_ROWS):
			if grid[x][y] == null:
				empty_cells.append(Vector2i(x, y))
	
	if empty_cells.is_empty():
		return
	
	# Check max weeds
	var current_weeds = 0
	for pos in weed_positions:
		if weed_positions[pos] and is_instance_valid(weed_positions[pos]):
			current_weeds += 1
	
	if current_weeds >= level_config.max_weeds:
		return
	
	# Random empty cell
	var cell_pos = empty_cells[randi() % empty_cells.size()]
	
	# Check if we should spawn boss
	var should_be_boss = false
	if boss_weeds_spawned < level_config.boss_weeds:
		# 30% chance to be boss if we haven't spawned all yet
		if randf() < 0.3:
			should_be_boss = true
			boss_weeds_spawned += 1
	
	var screen_size = get_viewport_rect().size
	var grid_start = Vector2(
		(screen_size.x - GRID_COLS * CELL_SIZE) / 2,
		80.0
	)
	
	var weed = Weed.new()
	weed.position = grid_start + Vector2(cell_pos.x * CELL_SIZE + CELL_SIZE / 2, cell_pos.y * CELL_SIZE + CELL_SIZE / 2)
	weed.position_grid = cell_pos
	weed.is_boss = should_be_boss
	weed.weed_died.connect(_on_weed_died)
	
	# Gordo: first weed / first boss weed
	if should_be_boss and not GordoManager.has_shown("first_boss_weed"):
		await get_tree().create_timer(1.0).timeout
		GordoManager.trigger("first_boss_weed")
	elif not GordoManager.has_shown("first_weed"):
		await get_tree().create_timer(1.0).timeout
		GordoManager.trigger("first_weed")
	
	grid[cell_pos.x][cell_pos.y] = weed
	weed_positions[cell_pos] = weed
	entity_layer.add_child(weed)
	
	# Update nearby plant damage
	_update_nearby_plants(cell_pos)

func _update_nearby_plants(weed_pos: Vector2i):
	"""Update nearby plants based on weed effect radius and maturity."""
	var weed = grid[weed_pos.x][weed_pos.y]
	if not weed is Weed:
		return
	
	var effect_radius = weed.get_effect_radius()
	
	# Find all plants within the effect radius
	for plant_pos in plant_positions:
		var plant = plant_positions[plant_pos]
		if plant and is_instance_valid(plant):
			# Calculate distance in grid cells
			var dx = abs(plant_pos.x - weed_pos.x)
			var dy = abs(plant_pos.y - weed_pos.y)
			var distance = max(dx, dy)  # Chebyshev distance
			
			if distance <= effect_radius:
				# Calculate total danger from all nearby weeds
				var total_danger = 0.0
				var nearby_weeds = 0
				for w_pos in weed_positions:
					var w = weed_positions[w_pos]
					if w and is_instance_valid(w):
						var w_dx = abs(plant_pos.x - w_pos.x)
						var w_dy = abs(plant_pos.y - w_pos.y)
						var w_distance = max(w_dx, w_dy)
						if w_distance <= w.get_effect_radius():
							nearby_weeds += 1
							# Danger based on weed stage
							match w.growth_stage:
								0: total_danger += 3.0  # Young: slow damage
								1: total_danger += 6.0  # Juvenile: medium damage
								2: total_danger += 10.0  # Mature: fast damage
				plant.set_nearby_weeds(nearby_weeds, total_danger)

func _spawn_projectile(start: Vector2, end: Vector2, type: int):
	# Simple visual projectile line
	var line = Line2D.new()
	line.add_point(start)
	
	# For fire, extend the line to the edge of the screen
	if type == 2:  # Fire
		var direction = (end - start).normalized()
		var screen_size = get_viewport_rect().size
		# Extend to edge (use large distance)
		line.add_point(start + direction * 1500.0)
		line.width = 8.0
	else:
		line.add_point(end)
		line.width = 3.0
	
	match type:
		-1: line.default_color = Color(0.3, 0.5, 1.0, 0.7)
		0: line.default_color = Color(1.0, 0.9, 0.2, 0.8)
		1: line.default_color = Color(1.0, 0.4, 0.8, 0.8)
		2: line.default_color = Color(1.0, 0.3, 0.1, 0.9)
		_: line.default_color = Color.WHITE
	
	add_child(line)
	
	# Fade out
	var tween = create_tween()
	tween.tween_property(line, "modulate:a", 0.0, 0.4 if type == 2 else 0.3)
	tween.tween_callback(line.queue_free)

func _on_plant_died(plant: Plant):
	var pos = plant.position_grid
	grid[pos.x][pos.y] = null
	plant_positions.erase(pos)
	plant_count -= 1
	
	# Update nearby plants
	var neighbors = [
		Vector2i(pos.x - 1, pos.y), Vector2i(pos.x + 1, pos.y),
		Vector2i(pos.x, pos.y - 1), Vector2i(pos.x, pos.y + 1),
	]
	for n in neighbors:
		if n.x >= 0 and n.x < GRID_COLS and n.y >= 0 and n.y < GRID_ROWS:
			if grid[n.x][n.y] is Plant:
				_update_nearby_plants(n)

func _on_plant_matured(plant: Plant):
	flowers_matured += 1
	powerup_manager.add_points(10)
	# Win/lose is now handled by _update_garden_meter

func _on_plant_growth(plant: Plant, progress: float):
	# 1 point per plant per growth tick
	powerup_manager.add_points(1)

func _on_weed_died(weed: Weed):
	var pos = weed.position_grid
	grid[pos.x][pos.y] = null
	weed_positions.erase(pos)
	
	# Recalculate nearby_weeds for all plants
	_recalculate_all_plant_damage()

func _recalculate_all_plant_damage():
	"""Recalculate which plants are affected by remaining weeds."""
	# Reset all plants
	for plant_pos in plant_positions:
		var plant = plant_positions[plant_pos]
		if plant and is_instance_valid(plant):
			plant.set_nearby_weeds(0)
	
	# Reapply weed effects
	for w_pos in weed_positions:
		var w = weed_positions[w_pos]
		if w and is_instance_valid(w):
			_update_nearby_plants(w_pos)

func _on_powerup_button_pressed(type: int):
	# Fire - instant, no cooldown check needed (fire is always available when not on cd)
	if type != -1 and cooldowns.get(type, 0) > 0:
		return
	
	# Set active powerup and fire immediately
	active_powerup = type
	sprinkler._on_button_down()
	await get_tree().create_timer(0.05).timeout
	sprinkler._on_button_up()
	_update_powerup_button_states()

func _on_powerup_button_down(type: int):
	# Water, Growth, Weed Killer - hold to charge
	if type != -1 and cooldowns.get(type, 0) > 0:
		return  # On cooldown
	
	active_powerup = type
	is_charging = true
	sprinkler._on_button_down()
	_update_powerup_button_states()

func _on_powerup_button_up(type: int):
	# Release to fire
	sprinkler._on_button_up()
	is_charging = false
	shoot_charge_radius = 0.0
	queue_redraw()
	_update_powerup_button_states()

func _get_max_cooldown(type: int) -> int:
	for btn in powerup_buttons:
		if btn.get_meta("powerup_type", -99) == type:
			return btn.get_meta("max_cooldown", 0)
	return 0

func _update_powerup_button_states():
	for btn in powerup_buttons:
		var type = btn.get_meta("powerup_type", -99)
		var cd = cooldowns.get(type, 0)
		
		if type == -1:
			# Water - always enabled
			btn.disabled = false
			btn.modulate = Color(1, 1, 1) if active_powerup == -1 else Color(0.7, 0.7, 0.7)
		elif cd > 0:
			# On cooldown
			btn.disabled = true
			btn.text = "%d" % cd
			btn.modulate = Color(0.5, 0.5, 0.5)
		else:
			# Available
			btn.disabled = false
			btn.text = btn.get_meta("label", "?")
			btn.modulate = Color(1, 1, 1) if active_powerup == type else Color(0.7, 0.7, 0.7)
	
	# Highlight active button
	for btn in powerup_buttons:
		var type = btn.get_meta("powerup_type", -99)
		if type == active_powerup:
			btn.modulate = Color(1.2, 1.2, 1.2)  # Brighter when active

func _on_points_changed(new_amount: int):
	score_label.text = "Score: %05d" % new_amount

func _game_over():
	game_active = false
	game_over_panel.visible = true
	ScoreManager.save_score(current_level, powerup_manager.points)
	AudioManager.play_sfx("game_over_lose")
	GordoManager.trigger("level_lose")

func _win_level():
	game_active = false
	win_panel.visible = true
	win_panel.get_node("VBoxContainer/FinalScore").text = "Score: %05d" % powerup_manager.points
	ScoreManager.save_score(current_level, powerup_manager.points)
	AudioManager.play_sfx("game_over_win")
	GordoManager.trigger("level_win")

func _on_retry():
	get_tree().reload_current_scene()

func _on_next_level():
	if current_level < 9:
		current_level += 1
		var config = ConfigFile.new()
		config.set_value("game", "current_level", current_level)
		config.save("user://game_config.cfg")
		get_tree().reload_current_scene()
	else:
		_on_level_select()

func _on_level_select():
	get_tree().change_scene_to_file("res://scenes/level_select.tscn")

func _on_mute_pressed():
	AudioManager.toggle_mute()
	var mute_btn = ui_layer.get_node_or_null("MuteButton")
	if mute_btn:
		mute_btn.text = "🔇" if AudioManager.is_muted else "🔊"
