extends Node

## GordoManager - Autoload singleton for managing Gordo helper character.
## Tracks which messages have been shown (first-time only).
## Call GordoManager.trigger("event_name") from any scene.

signal gordo_dismissed

# Message definitions - add new ones here!
var message_defs: Dictionary = {
	"first_launch": {
		"messages": [
			"Oh, Hello there Gardener!",
			"Keep our yard healthy! Sprinler up!"
		],
		"one_time": true,
	},
	"returning_launch": {
		"messages": [
			"Keep our yard healthy! Sprinler up!"
		],
		"one_time": false,
	},
	"level_1_start": {
		"messages": [
			"Grow your plants or plant them by shooting water! Good luck!"
		],
		"one_time": true,
	},
	"level_win": {
		"messages": [
			"Congrats great Gardener, you did it!"
		],
		"one_time": false,
	},
	"level_lose": {
		"messages": [
			"Oh no, better luck next time!"
		],
		"one_time": false,
	},
	"first_weed": {
		"messages": [
			"Oh no! WEED, use the Weed Killer or Fire to destroy it!"
		],
		"one_time": true,
	},
	"first_boss_weed": {
		"messages": [
			"MONSTER WEED! It can only be destroyed with FIRE!"
		],
		"one_time": true,
	},
}

var shown_events: Dictionary = {}
var _current_gordo: Node = null
var _message_queue: Array = []
var _is_showing: bool = false

const SAVE_PATH = "user://gordo_state.cfg"

func _ready():
	_load_state()

func _load_state():
	var config = ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		for key in config.get_section_keys("shown"):
			shown_events[key] = true

func _save_state():
	var config = ConfigFile.new()
	for key in shown_events:
		config.set_value("shown", key, true)
	config.save(SAVE_PATH)

func has_shown(event_name: String) -> bool:
	return shown_events.has(event_name)

func mark_shown(event_name: String):
	shown_events[event_name] = true
	_save_state()

## Show a custom message (not from message_defs)
func show_message(text: String, callback: Callable = Callable()):
	_message_queue.append({ "text": text, "callback": callback })
	if not _is_showing:
		_process_queue()

## Trigger a predefined event. Returns true if message was shown.
func trigger(event_name: String, callback: Callable = Callable()) -> bool:
	if not message_defs.has(event_name):
		push_warning("GordoManager: Unknown event '" + event_name + "'")
		return false
	
	var def = message_defs[event_name]
	
	# If one_time and already shown, skip
	if def.one_time and has_shown(event_name):
		return false
	
	# Queue all messages for this event
	for msg in def.messages:
		_message_queue.append({ "text": msg, "event": event_name, "callback": callback })
	
	if def.one_time:
		mark_shown(event_name)
	
	if not _is_showing:
		_process_queue()
	
	return true

func _process_queue():
	if _message_queue.is_empty():
		_is_showing = false
		return
	
	_is_showing = true
	var entry = _message_queue.pop_front()
	
	# Instance gordo if needed
	if _current_gordo == null or not is_instance_valid(_current_gordo):
		var gordo_scene = load("res://scenes/gordo.tscn")
		_current_gordo = gordo_scene.instantiate()
		var scene = get_tree().current_scene
		if scene:
			scene.add_child(_current_gordo)
		else:
			add_child(_current_gordo)
		
		_current_gordo.dismissed.connect(_on_gordo_dismissed)
	
	# Show the message
	_current_gordo.show_message(entry.text)

func _on_gordo_dismissed():
	await get_tree().create_timer(0.3).timeout
	gordo_dismissed.emit()
	_process_queue()

## Call this on scene change to clean up
func cleanup():
	if _current_gordo and is_instance_valid(_current_gordo):
		_current_gordo.dismiss()
	_current_gordo = null
	_message_queue.clear()
	_is_showing = false

## Reset all shown events (for testing)
func reset_all():
	shown_events.clear()
	_save_state()
