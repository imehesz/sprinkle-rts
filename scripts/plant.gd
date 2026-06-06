extends Node2D
class_name Plant

# Growth stages: 0 (seed) -> 1 (sprout) -> 2 (young) -> 3 (mature)
var growth_stage: int = 0
var growth_progress: float = 0.0  # 0.0 to 100.0
const GROWTH_PER_ROUND = 5.0  # grows 5% per sprinkler round
const BONUS_PER_HIT = 2.0  # 2% bonus per water hit
const ROUNDS_TO_MATURE = 20.0  # 20 rounds * 5% = 100% (but we have 2 rounds = 1 growth tick, so ~10 growth ticks = 20 rounds)

# Health
var health: float = 100.0
var max_health: float = 100.0
var weed_danger: float = 0.0  # Accumulated danger from nearby weeds (affects damage)

# Visual
var flower_color: Color
var stage_sizes = [4, 8, 14, 22]  # pixel sizes per stage

# State
var is_alive: bool = true
var nearby_weeds: int = 0
var is_weed_damaged: bool = false  # visual indicator
var position_grid: Vector2i = Vector2i.ZERO  # grid position

signal plant_died(plant: Plant)
signal plant_matured(plant: Plant)
signal growth_tick(plant: Plant, progress: float)

func _ready():
	# Random flower color when mature
	var colors = [
		Color(1.0, 0.4, 0.4),   # Red
		Color(1.0, 0.7, 0.2),   # Orange
		Color(1.0, 1.0, 0.3),   # Yellow
		Color(0.5, 0.8, 1.0),   # Blue
		Color(0.9, 0.4, 0.9),   # Pink
		Color(0.6, 0.3, 0.9),   # Purple
	]
	flower_color = colors[randi() % colors.size()]
	queue_redraw()

func grow_by_rounds(rounds_since_last: float):
	"""Called externally by game.gd when sprinkler completes rounds."""
	if not is_alive:
		return
	
	# Grow based on sprinkler rounds (2 rounds = 1 growth tick)
	var growth_amount = GROWTH_PER_ROUND * (rounds_since_last / 2.0)
	growth_progress += growth_amount
	growth_progress = min(growth_progress, 100.0)
	
	# Update stage
	var new_stage = int(growth_progress / 25.0)
	new_stage = min(new_stage, 3)
	if new_stage != growth_stage:
		growth_stage = new_stage
	
	# Weed damage (based on danger level, not just count)
	if weed_danger > 0:
		health -= weed_danger
		is_weed_damaged = true
	
	# Check death
	if health <= 0:
		is_alive = false
		plant_died.emit(self)
		queue_free()
		return
	
	# Check maturity
	if growth_stage >= 3 and growth_progress >= 100.0:
		plant_matured.emit(self)
	
	growth_tick.emit(self, growth_progress)
	queue_redraw()

func water(amount: float = 1.0):
	if not is_alive:
		return
	growth_progress += BONUS_PER_HIT * amount
	growth_progress = min(growth_progress, 100.0)

func apply_growth_hormone():
	if not is_alive:
		return
	growth_progress += 15.0  # Big boost
	growth_progress = min(growth_progress, 100.0)

func damage(amount: float):
	health -= amount
	if health <= 0:
		is_alive = false
		plant_died.emit(self)
		queue_free()

func heal(amount: float):
	health = min(health + amount, max_health)

func set_nearby_weeds(count: int, danger: float = 0.0):
	nearby_weeds = count
	weed_danger = danger
	if count == 0:
		is_weed_damaged = false

func get_health() -> float:
	return health

func _draw():
	if not is_alive:
		return
	
	var size = stage_sizes[growth_stage]
	
	# Weed damage indicator - darkened background circle
	if is_weed_damaged:
		draw_circle(Vector2.ZERO, size + 4, Color(0.25, 0.15, 0.05, 0.6))
	
	if growth_stage < 3:
		# Green stages (seed -> sprout -> young)
		var green_shade = Color(0.2 + growth_stage * 0.15, 0.6 + growth_stage * 0.1, 0.1)
		draw_circle(Vector2.ZERO, size, green_shade)
		
		# Small stem for sprout+
		if growth_stage >= 1:
			draw_line(Vector2(0, 0), Vector2(0, -size * 0.5), green_shade, 2.0)
	else:
		# Mature flower!
		# Stem
		draw_line(Vector2(0, 0), Vector2(0, -size * 0.7), Color(0.2, 0.5, 0.1), 3.0)
		
		# Petals
		var petal_count = 5
		for i in range(petal_count):
			var angle = i * TAU / petal_count
			var petal_pos = Vector2(cos(angle), sin(angle)) * size * 0.5
			draw_circle(petal_pos, size * 0.35, flower_color)
		
		# Center
		draw_circle(Vector2.ZERO, size * 0.25, Color(1.0, 0.9, 0.2))
	
	# Health bar (if damaged)
	if health < max_health:
		var bar_width = size * 2
		var bar_height = 3.0
		var bar_y = size + 6.0
		# Background
		draw_rect(Rect2(-bar_width / 2, bar_y, bar_width, bar_height), Color(0.3, 0.3, 0.3))
		# Health
		var health_ratio = health / max_health
		var health_color = Color(0.2, 0.8, 0.2) if health_ratio > 0.5 else Color(0.8, 0.8, 0.2) if health_ratio > 0.25 else Color(0.8, 0.2, 0.2)
		draw_rect(Rect2(-bar_width / 2, bar_y, bar_width * health_ratio, bar_height), health_color)

func get_growth_percent() -> float:
	return growth_progress

func is_mature() -> bool:
	return growth_stage >= 3 and growth_progress >= 100.0
