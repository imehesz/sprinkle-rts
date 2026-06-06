extends Node2D

var velocity: Vector2 = Vector2.ZERO
var lifetime: float = 2.0
var powerup_type: int = -1  # -1 = water, matches PowerupManager.PowerupType
var damage: float = 0.0

signal hit_target(position: Vector2, powerup_type: int)

func _ready():
	# Auto-destroy after lifetime
	await get_tree().create_timer(lifetime).timeout
	queue_free()

func _physics_process(delta: float):
	position += velocity * delta
	
	# Update visual
	queue_redraw()

func setup(direction: Vector2, distance: float, type: int = -1):
	powerup_type = type
	var speed = 300.0 + (distance * 0.5)
	velocity = direction * speed
	lifetime = distance / speed + 0.5
	
	# Set color based on type
	match type:
		-1:  # Water
			damage = 0
		0:  # Weed killer
			damage = 0
		1:  # Growth hormones
			damage = 0
		2:  # Fire
			damage = 50.0
		3:  # Speed up (not a projectile, shouldn't reach here)
			damage = 0

func _draw():
	var color: Color
	match powerup_type:
		-1:  # Water - blue
			color = Color(0.3, 0.5, 1.0, 0.8)
		0:  # Weed killer - yellow
			color = Color(1.0, 0.9, 0.2, 0.9)
		1:  # Growth hormones - pink
			color = Color(1.0, 0.4, 0.8, 0.9)
		2:  # Fire - orange/red
			color = Color(1.0, 0.3, 0.1, 0.9)
		_:
			color = Color.WHITE
	
	draw_circle(Vector2.ZERO, 5.0, color)

func _on_area_entered(area):
	# Detect collision with plants/weeds
	hit_target.emit(position, powerup_type)
