extends Control

var music_slider: HSlider
var sfx_slider: HSlider
var config = ConfigFile.new()

func _ready():
	$BackButton.pressed.connect(_on_back_pressed)
	music_slider = $VBoxContainer/MusicRow/MusicSlider
	sfx_slider = $VBoxContainer/SFXRow/SFXSlider
	
	# Load saved settings
	config.load("user://settings.cfg")
	music_slider.value = config.get_value("audio", "music", 80.0)
	sfx_slider.value = config.get_value("audio", "sfx", 80.0)
	
	music_slider.value_changed.connect(_on_music_changed)
	sfx_slider.value_changed.connect(_on_sfx_changed)

func _on_music_changed(value: float):
	config.set_value("audio", "music", value)
	config.save("user://settings.cfg")

func _on_sfx_changed(value: float):
	config.set_value("audio", "sfx", value)
	config.save("user://settings.cfg")

func _on_back_pressed():
	get_tree().change_scene_to_file("res://scenes/title_screen.tscn")
