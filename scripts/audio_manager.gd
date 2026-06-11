extends Node
## AudioManager - Autoload singleton for music and SFX.
## Persists across scene changes. Background music loops continuously.
##
## Audio files go in:
##   res://assets/audio/music/  - background tracks (menu.ogg, gameplay.ogg)
##   res://assets/audio/sfx/    - sound effects (menu_click.wav, spout_water.wav, etc.)
##
## Expected SFX names (auto-resolves .wav/.ogg/.mp3):
##   menu_click       - menu/navigation button press
##   spout_water      - shooting water
##   spout_fire       - shooting fire
##   spout_weedkiller - shooting weed killer
##   game_over_win    - winning a level
##   game_over_lose   - losing a level
##   gordo_enter      - Gordo sliding onto screen

signal music_volume_changed(value: float)
signal sfx_volume_changed(value: float)

const SFX_POOL_SIZE = 8
const MUSIC_BUS = "Music"
const SFX_BUS = "SFX"

var music_player: AudioStreamPlayer
var sfx_pool: Array[AudioStreamPlayer] = []

var music_volume: float = 80.0
var sfx_volume: float = 80.0

var _current_music_path: String = ""
var is_muted: bool = false

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_buses()
	
	# Music player (persists across scenes, loops continuously)
	music_player = AudioStreamPlayer.new()
	music_player.bus = MUSIC_BUS
	add_child(music_player)
	music_player.finished.connect(_on_music_finished)
	
	# SFX player pool (8 concurrent sounds)
	for i in SFX_POOL_SIZE:
		var player = AudioStreamPlayer.new()
		player.bus = SFX_BUS
		add_child(player)
		sfx_pool.append(player)
	
	_load_volumes()

func _setup_buses():
	if AudioServer.get_bus_index(MUSIC_BUS) == -1:
		AudioServer.add_bus()
		var idx = AudioServer.get_bus_count() - 1
		AudioServer.set_bus_name(idx, MUSIC_BUS)
		AudioServer.set_bus_send(idx, "Master")
	
	if AudioServer.get_bus_index(SFX_BUS) == -1:
		AudioServer.add_bus()
		var idx = AudioServer.get_bus_count() - 1
		AudioServer.set_bus_name(idx, SFX_BUS)
		AudioServer.set_bus_send(idx, "Master")

func _load_volumes():
	var config = ConfigFile.new()
	config.load("user://settings.cfg")
	music_volume = config.get_value("audio", "music", 80.0)
	sfx_volume = config.get_value("audio", "sfx", 80.0)
	_apply_bus_volume(MUSIC_BUS, music_volume)
	_apply_bus_volume(SFX_BUS, sfx_volume)

func _apply_bus_volume(bus_name: String, vol: float):
	var idx = AudioServer.get_bus_index(bus_name)
	if idx >= 0:
		if vol > 0:
			AudioServer.set_bus_volume_db(idx, linear_to_db(vol / 100.0))
		else:
			AudioServer.set_bus_volume_db(idx, -80.0)

func set_music_volume(value: float):
	music_volume = value
	_apply_bus_volume(MUSIC_BUS, value)
	_save_settings()
	music_volume_changed.emit(value)

func set_sfx_volume(value: float):
	sfx_volume = value
	_apply_bus_volume(SFX_BUS, value)
	_save_settings()
	sfx_volume_changed.emit(value)

func _save_settings():
	var config = ConfigFile.new()
	config.load("user://settings.cfg")
	config.set_value("audio", "music", music_volume)
	config.set_value("audio", "sfx", sfx_volume)
	config.save("user://settings.cfg")

## Play background music by track name (resolves to assets/audio/music/{name}.*)
## Loops continuously. No-op if the same track is already playing.
func play_music(track_name: String):
	var path = "res://assets/audio/music/%s" % track_name
	if path == _current_music_path and music_player.playing:
		return
	var stream = _load_audio(path)
	if stream:
		_current_music_path = path
		music_player.stream = stream
		music_player.play()

func _on_music_finished():
	if _current_music_path != "":
		music_player.play()

## Play a sound effect by name (resolves to assets/audio/sfx/{name}.*)
## Tries .wav, .ogg, .mp3 in order. Silently skips if file not found.
func play_sfx(sfx_name: String):
	var stream = _load_audio("res://assets/audio/sfx/%s" % sfx_name)
	if stream:
		var player = _get_free_player()
		player.stream = stream
		player.play()

func _load_audio(base_path: String) -> AudioStream:
	for ext in ["wav", "ogg", "mp3"]:
		var path = "%s.%s" % [base_path, ext]
		var stream = load(path)
		if stream:
			return stream
	return null

func _get_free_player() -> AudioStreamPlayer:
	for player in sfx_pool:
		if not player.playing:
			return player
	return sfx_pool[0]

func toggle_mute():
	is_muted = !is_muted
	var music_idx = AudioServer.get_bus_index(MUSIC_BUS)
	var sfx_idx = AudioServer.get_bus_index(SFX_BUS)
	if music_idx >= 0:
		AudioServer.set_bus_mute(music_idx, is_muted)
	if sfx_idx >= 0:
		AudioServer.set_bus_mute(sfx_idx, is_muted)
