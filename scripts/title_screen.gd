extends Control

# Button configs: [text, color]
var button_configs = [
	["START GAME", Color(0.2, 0.7, 0.2)],
	["SETTINGS", Color(0.3, 0.5, 0.9)],
	["SCOREBOARD", Color(0.9, 0.7, 0.1)],
	["HOW TO PLAY", Color(0.8, 0.3, 0.6)],
]

var buttons: Array[Button] = []

func _ready():
	buttons = [
		$VBoxContainer/StartButton,
		$VBoxContainer/SettingsButton,
		$VBoxContainer/ScoreboardButton,
		$VBoxContainer/HowToPlayButton,
	]
	
	for i in range(buttons.size()):
		var btn = buttons[i]
		var config = button_configs[i]
		
		# Connect signals
		btn.button_down.connect(_on_button_down.bind(i))
		btn.button_up.connect(_on_button_up.bind(i))
		btn.pressed.connect(_on_button_pressed.bind(i))
		
		# Font
		btn.add_theme_font_size_override("font_size", 20)
		btn.add_theme_color_override("font_color", Color.WHITE)
		
		# Normal style - raised look
		var style = StyleBoxFlat.new()
		style.bg_color = config[1]
		style.corner_radius_top_left = 6
		style.corner_radius_top_right = 6
		style.corner_radius_bottom_left = 6
		style.corner_radius_bottom_right = 6
		style.content_margin_left = 24
		style.content_margin_right = 24
		style.content_margin_top = 12
		style.content_margin_bottom = 12
		style.shadow_color = Color(0, 0, 0, 0.5)
		style.shadow_size = 4
		style.shadow_offset = Vector2(2, 3)
		style.border_width_top = 2
		style.border_width_left = 2
		style.border_color = config[1].lightened(0.3)
		style.border_width_bottom = 2
		style.border_width_right = 2
		btn.add_theme_stylebox_override("normal", style)
		
		# Pressed style - sunken look (smaller margins = text shifts down-right)
		var style_pressed = style.duplicate()
		style_pressed.content_margin_left = 26
		style_pressed.content_margin_top = 14
		style_pressed.content_margin_right = 22
		style_pressed.content_margin_bottom = 10
		style_pressed.bg_color = config[1].darkened(0.15)
		style_pressed.shadow_size = 1
		style_pressed.shadow_offset = Vector2(1, 1)
		btn.add_theme_stylebox_override("pressed", style_pressed)
		
		# Hover
		var style_hover = style.duplicate()
		style_hover.bg_color = config[1].lightened(0.1)
		btn.add_theme_stylebox_override("hover", style_hover)
	
	# Start menu music
	AudioManager.play_music("menu")

	# Gordo introduction
	await get_tree().create_timer(0.5).timeout
	if GordoManager.has_shown("first_launch"):
		GordoManager.trigger("returning_launch")
	else:
		GordoManager.trigger("first_launch")

func _on_button_down(index: int):
	pass  # Style change handles the visual

func _on_button_up(index: int):
	pass  # Style change handles the visual

func _on_button_pressed(index: int):
	AudioManager.play_sfx("menu_click")
	await get_tree().create_timer(0.1).timeout
	match index:
		0: get_tree().change_scene_to_file("res://scenes/level_select.tscn")
		1: get_tree().change_scene_to_file("res://scenes/settings.tscn")
		2: get_tree().change_scene_to_file("res://scenes/scoreboard.tscn")
		3: get_tree().change_scene_to_file("res://scenes/how_to_play.tscn")
