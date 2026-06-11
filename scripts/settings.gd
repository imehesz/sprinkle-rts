extends Control

var music_slider: HSlider
var sfx_slider: HSlider

func _ready():
	$BackButton.pressed.connect(_on_back_pressed)
	music_slider = $VBoxContainer/MusicRow/MusicSlider
	sfx_slider = $VBoxContainer/SFXRow/SFXSlider
	
	# Load from AudioManager (persists across scenes)
	music_slider.value = AudioManager.music_volume
	sfx_slider.value = AudioManager.sfx_volume
	
	music_slider.value_changed.connect(_on_music_changed)
	sfx_slider.value_changed.connect(_on_sfx_changed)

func _on_music_changed(value: float):
	AudioManager.set_music_volume(value)
	AudioManager.play_sfx("menu_click")

func _on_sfx_changed(value: float):
	AudioManager.set_sfx_volume(value)
	AudioManager.play_sfx("menu_click")

func _on_back_pressed():
	AudioManager.play_sfx("menu_click")
	get_tree().change_scene_to_file("res://scenes/title_screen.tscn")
