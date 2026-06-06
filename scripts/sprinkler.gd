extends Node2D

@export var rotation_speed: float = 1.5  # radians per second
@export var base_rotation_speed: float = 1.5
var boosted: bool = false
var boost_timer: float = 0.0
const BOOST_DURATION = 4.0  # "2 rounds" approx seconds

# Shooting
var is_shooting: bool = false
var shoot_hold_time: float = 0.0
var shoot_timer: float = 0.0
const SHOOT_COOLDOWN = 0.3

# Rotation tracking
var total_rotation: float = 0.0
var last_round_check: float = 0.0
var rotation_rounds: float = 0.0  # fractional rounds completed

signal shot_fired(direction: Vector2, distance: float, powerup_type: int)
signal round_completed(round_number: float)

func _draw():
	# Sprinkler body (gray circle)
	draw_circle(Vector2.ZERO, 20.0, Color(0.4, 0.4, 0.45))
	draw_circle(Vector2.ZERO, 12.0, Color(0.3, 0.3, 0.35))
	
	# Nozzle pointing outward (rotates with the node)
	draw_line(Vector2.ZERO, Vector2(25, 0), Color(0.6, 0.6, 0.65), 4.0)
	draw_circle(Vector2(25, 0), 4.0, Color(0.5, 0.5, 0.55))

func _process(delta: float):
	# Rotation
	var current_speed = rotation_speed
	if boosted:
		boost_timer -= delta
		if boost_timer <= 0:
			boosted = false
			rotation_speed = base_rotation_speed
	
	var prev_rotation = rotation
	rotation += current_speed * delta
	
	# Track total rotation for round counting
	total_rotation += abs(rotation - prev_rotation)
	
	# Check for completed rounds (2*PI per round)
	var new_rounds = total_rotation / TAU
	if new_rounds - last_round_check >= 0.01:
		rotation_rounds = new_rounds
		# Emit signal every 0.1 rounds (10% of a rotation) for smooth growth
		if rotation_rounds >= last_round_check + 0.1:
			round_completed.emit(rotation_rounds)
			last_round_check = rotation_rounds
	
	# Shooting cooldown
	if shoot_timer > 0:
		shoot_timer -= delta

func _on_button_down():
	if shoot_timer > 0:
		return
	is_shooting = true
	shoot_hold_time = 0.0

func _on_button_up():
	if not is_shooting:
		return
	is_shooting = false
	
	# Calculate direction and distance
	var direction = Vector2(cos(rotation), sin(rotation))
	var distance = 50.0 + (shoot_hold_time * 300.0)  # min 50, scales with hold time
	distance = min(distance, 500.0)  # max distance
	
	shot_fired.emit(direction, distance, -1)
	shoot_timer = SHOOT_COOLDOWN

func _physics_process(delta: float):
	if is_shooting:
		shoot_hold_time += delta

func activate_boost():
	boosted = true
	boost_timer = BOOST_DURATION
	rotation_speed = base_rotation_speed * 2.5

func set_rotation_speed(speed: float):
	base_rotation_speed = speed
	if not boosted:
		rotation_speed = speed

func get_rounds() -> float:
	return rotation_rounds
