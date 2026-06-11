extends Control

const TOTAL_LEVELS = 9
var level_buttons = []

func _ready():
	# Connect back button
	$BackButton.pressed.connect(_on_back_pressed)
	
	# Create level buttons with custom layout
	_create_level_buttons()

func _create_level_buttons():
	var screen_size = get_viewport_rect().size
	var center_y = screen_size.y * 0.5  # Center vertically
	
	# Grid: 3 columns x 3 rows
	var cols = 3
	var rows = 3
	var btn_size = 100.0
	var spacing = 30.0
	
	# Calculate total grid size
	var grid_width = cols * btn_size + (cols - 1) * spacing
	var grid_height = rows * btn_size + (rows - 1) * spacing
	
	# Start position (centered)
	var start_x = (screen_size.x - grid_width) / 2
	var start_y = center_y - grid_height / 2
	
	for i in range(TOTAL_LEVELS):
		var level = i + 1
		var row = i / cols
		var col = i % cols
		
		var btn = Button.new()
		btn.custom_minimum_size = Vector2(btn_size, btn_size)
		btn.text = str(level)
		btn.add_theme_font_size_override("font_size", 36)
		
		# Position
		btn.position = Vector2(
			start_x + col * (btn_size + spacing),
			start_y + row * (btn_size + spacing)
		)
		
		# Check if level is unlocked
		var unlocked = _is_level_unlocked(level)
		btn.disabled = not unlocked
		
		if unlocked:
			btn.pressed.connect(_on_level_selected.bind(level))
			btn.add_theme_color_override("font_color", Color.WHITE)
		else:
			btn.add_theme_color_override("font_color", Color(0.5, 0.5, 0.5))
		
		add_child(btn)
		level_buttons.append(btn)

func _is_level_unlocked(level: int) -> bool:
	if level == 1:
		return true
	# Level is unlocked if previous level score > 0
	var scores = _load_scores()
	return scores.get(str(level - 1), 0) > 0

func _load_scores() -> Dictionary:
	var score_file = FileAccess.open("user://scores.json", FileAccess.READ)
	if score_file:
		var json = JSON.new()
		var err = json.parse(score_file.get_as_text())
		score_file.close()
		if err == OK:
			return json.data
	return {}

func _on_level_selected(level: int):
	AudioManager.play_sfx("menu_click")
	# Store selected level and go to game
	var config = ConfigFile.new()
	config.set_value("game", "current_level", level)
	config.save("user://game_config.cfg")
	get_tree().change_scene_to_file("res://scenes/game.tscn")

func _on_back_pressed():
	AudioManager.play_sfx("menu_click")
	get_tree().change_scene_to_file("res://scenes/title_screen.tscn")
