extends CanvasLayer

signal dismissed

@onready var gordo_sprite: TextureRect = $GordoSprite
@onready var bubble: PanelContainer = $Bubble
@onready var bubble_label: Label = $Bubble/MarginContainer/Label

var is_showing: bool = false
var _tween: Tween

func _ready():
	# Start off-screen to the right
	var screen_w = get_viewport().get_visible_rect().size.x
	gordo_sprite.position.x = screen_w + 200
	bubble.position.x = screen_w + 200
	bubble.modulate.a = 0.0
	visible = false

func show_message(text: String):
	if is_showing:
		return
	
	is_showing = true
	visible = true
	bubble_label.text = text
	
	# Wait a frame for the label to resize
	await get_tree().process_frame
	await get_tree().process_frame
	bubble.reset_size()
	
	# Calculate positions
	var screen_w = get_viewport().get_visible_rect().size.x
	var screen_h = get_viewport().get_visible_rect().size.y
	
	# Gordo sits at bottom-right
	var gordo_final_x = screen_w - 620
	var gordo_final_y = screen_h - 620
	gordo_sprite.position.y = gordo_final_y
	
	# Bubble sits above Gordo
	var bubble_x = gordo_final_x - 50
	var bubble_y = gordo_final_y - bubble.size.y - 20
	bubble.position = Vector2(bubble_x, bubble_y)
	bubble.modulate.a = 0.0
	
	# Slide in
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(gordo_sprite, "position:x", gordo_final_x, 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_tween.tween_property(bubble, "position:x", bubble_x, 0.35).set_delay(0.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_tween.tween_property(bubble, "modulate:a", 1.0, 0.25).set_delay(0.15)
	
	await _tween.finished

func dismiss():
	if not is_showing:
		return
	
	is_showing = false
	
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	
	var screen_w = get_viewport().get_visible_rect().size.x
	_tween.tween_property(gordo_sprite, "position:x", screen_w + 200, 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	_tween.tween_property(bubble, "position:x", screen_w + 200, 0.25).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	_tween.tween_property(bubble, "modulate:a", 0.0, 0.2)
	
	await _tween.finished
	visible = false
	bubble.modulate.a = 1.0
	dismissed.emit()

# Tap to dismiss
func _unhandled_input(event: InputEvent):
	if not is_showing:
		return
	if event is InputEventMouseButton and event.pressed:
		dismiss()
	elif event is InputEventScreenTouch and event.pressed:
		dismiss()
