extends Node2D
class_name Weed

# Growth stages: 0 (young) -> 1 (juvenile) -> 2 (grown)
var growth_stage: int = 0
var growth_progress: float = 0.0

# Boss weed
var is_boss: bool = false
var boss_health: float = 100.0

# Visual
const STAGE_THRESHOLDS = [33.0, 66.0, 100.0]
const GROWTH_PER_ROUND = 7.0  # grows 7% per sprinkler round (1.5x faster than plants)

# Effect radius grows with stage
const EFFECT_RADII = [1, 2, 3]  # grid cells affected per stage (1.5 rounds = 1 stage up)

# State
var is_alive: bool = true
var position_grid: Vector2i = Vector2i.ZERO  # grid position

signal weed_grown(weed: Weed)
signal weed_died(weed: Weed)

func _ready():
	pass

func grow_by_rounds(rounds_since_last: float):
	"""Called externally by game.gd when sprinkler completes rounds."""
	if not is_alive:
		return
	
	# Grow based on sprinkler rounds (1.5 rounds = 1 growth tick)
	var growth_amount = GROWTH_PER_ROUND * (rounds_since_last / 1.5)
	growth_progress += growth_amount
	growth_progress = min(growth_progress, 100.0)
	
	# Update stage
	var new_stage = 0
	if growth_progress >= STAGE_THRESHOLDS[2]:
		new_stage = 2
	elif growth_progress >= STAGE_THRESHOLDS[1]:
		new_stage = 1
	
	if new_stage != growth_stage:
		growth_stage = new_stage
		if growth_stage >= 2:
			weed_grown.emit(self)
	
	queue_redraw()

func damage(amount: float):
	if is_boss:
		boss_health -= amount
		if boss_health <= 0:
			kill()
	else:
		kill()

func kill():
	is_alive = false
	weed_died.emit(self)
	queue_free()

func demote():
	# Weed killer: knock down one stage
	if growth_stage > 0:
		growth_stage -= 1
		growth_progress = STAGE_THRESHOLDS[growth_stage - 1] if growth_stage > 0 else 0.0
	else:
		# Young weed - kill it
		kill()

func apply_growth_hormone():
	# Grows the weed (bad for player!)
	growth_progress += 20.0
	growth_progress = min(growth_progress, 100.0)

func is_fully_grown() -> bool:
	return growth_stage >= 2

func get_effect_radius() -> int:
	"""Returns grid cell radius of effect. 1 for young/juvenile, 2 for mature (5x5 area)."""
	if growth_stage >= 2:
		return 2  # 5x5 area when fully grown
	return 1  # 3x3 area when not fully grown

func get_stage_name() -> String:
	match growth_stage:
		0: return "young"
		1: return "juvenile"
		2: return "grown"
	return "unknown"

func _draw():
	if not is_alive:
		return
	
	var base_size = 6
	var stage_size = base_size + growth_stage * 5
	
	# Draw effect radius indicator (grows with maturity)
	var effect_radius = get_effect_radius()
	var pulse = sin(Time.get_ticks_msec() * 0.003) * 0.15 + 0.85
	var danger_color = Color(0.4, 0.15, 0.05, 0.3 * pulse)
	# Draw affected area (3x3 or 5x5 based on radius)
	for dx in range(-effect_radius, effect_radius + 1):
		for dy in range(-effect_radius, effect_radius + 1):
			draw_rect(Rect2(dx * 55 - 27, dy * 55 - 27, 54, 54), danger_color)
	
	if is_boss:
		# Boss weed - bright red
		var boss_color = Color(0.8, 0.1, 0.1)
		# Spiky shape
		var points = PackedVector2Array()
		for i in range(8):
			var angle = i * TAU / 8
			var radius = stage_size if i % 2 == 0 else stage_size * 0.6
			points.append(Vector2(cos(angle), sin(angle)) * radius)
		draw_colored_polygon(points, boss_color)
		
		# Boss label
		# Health bar if damaged
		if boss_health < 100:
			var bar_width = stage_size * 2
			draw_rect(Rect2(-bar_width / 2, -stage_size - 8, bar_width, 4), Color(0.3, 0.3, 0.3))
			draw_rect(Rect2(-bar_width / 2, -stage_size - 8, bar_width * boss_health / 100, 4), Color(1, 0, 0))
	else:
		# Regular weed - dark green
		var weed_color = Color(0.1, 0.35, 0.1)
		
		# Weed shape (pointy leaves)
		var points = PackedVector2Array()
		for i in range(6):
			var angle = i * TAU / 6
			var radius = stage_size if i % 2 == 0 else stage_size * 0.5
			points.append(Vector2(cos(angle), sin(angle)) * radius)
		draw_colored_polygon(points, weed_color)
		
		# Center dot
		draw_circle(Vector2.ZERO, stage_size * 0.2, Color(0.05, 0.2, 0.05))
