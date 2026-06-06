extends Node
class_name PowerupManager

# Powerup types
enum PowerupType {
	WEED_KILLER,
	GROWTH_HORMONES,
	FIRE
}

# Categories
enum PowerupCategory {
	PROJECTILE  # Shot through sprinkler: FIRE, WEED_KILLER, GROWTH_HORMONES
}

# Current powerups in inventory (projectile types only)
var inventory: Array[PowerupType] = []
const MAX_PER_TYPE = 5  # Max 5 of each powerup type

# Active projectile powerup (waiting to be shot)
var active_projectile: PowerupType = -1
var active_timer: float = 0.0
const GROWTH_HORMONE_WINDOW = 5.0  # seconds to use growth hormones

# Points/money
var points: int = 0

signal powerup_acquired(powerup: PowerupType)
signal powerup_used(powerup: PowerupType)
signal powerup_expired(powerup: PowerupType)
signal active_projectile_changed(powerup: PowerupType)  # for UI updates
signal points_changed(new_amount: int)
signal inventory_full()

func _process(delta: float):
	if active_projectile == PowerupType.GROWTH_HORMONES:
		active_timer -= delta
		if active_timer <= 0:
			active_projectile = -1
			active_projectile_changed.emit(-1)
			powerup_expired.emit(PowerupType.GROWTH_HORMONES)

func add_points(amount: int):
	points += amount
	points_changed.emit(points)

func can_afford(powerup: PowerupType) -> bool:
	return points >= get_cost(powerup)

func get_cost(powerup: PowerupType) -> int:
	match powerup:
		PowerupType.FIRE:
			return 500
		PowerupType.WEED_KILLER, PowerupType.GROWTH_HORMONES:
			return 100
		_:
			return 100

func get_category(powerup: PowerupType) -> PowerupCategory:
	match powerup:
		PowerupType.FIRE, PowerupType.WEED_KILLER, PowerupType.GROWTH_HORMONES:
			return PowerupCategory.PROJECTILE
	return PowerupCategory.PROJECTILE

func buy_powerup(powerup: PowerupType) -> bool:
	if not can_afford(powerup):
		return false
	
	# Check per-type limit (max 5 of each)
	var count = inventory.count(powerup)
	if count >= MAX_PER_TYPE:
		inventory_full.emit()
		return false
	
	points -= get_cost(powerup)
	points_changed.emit(points)
	inventory.append(powerup)
	powerup_acquired.emit(powerup)
	return true

func activate_projectile(powerup: PowerupType) -> bool:
	"""Activate a projectile powerup from inventory. Returns true if successful."""
	if not inventory.has(powerup):
		return false
	
	# Don't remove from inventory yet - remove on shoot
	active_projectile = powerup
	
	if powerup == PowerupType.GROWTH_HORMONES:
		active_timer = GROWTH_HORMONE_WINDOW
	
	active_projectile_changed.emit(powerup)
	return true

func consume_active_projectile() -> PowerupType:
	"""Called after a shot is fired with an active projectile. Returns the type used."""
	var used = active_projectile
	
	if used != -1:
		# Remove one from inventory
		var idx = inventory.find(used)
		if idx != -1:
			inventory.remove_at(idx)
		
		# Check if we have more of this type in inventory
		if inventory.has(used):
			# Stay on this powerup - don't clear active
			pass
		else:
			# No more in inventory, switch back to water
			active_projectile = -1
			active_projectile_changed.emit(-1)
	
	return used

func has_powerup(powerup: PowerupType) -> bool:
	return inventory.has(powerup)

func get_inventory() -> Array[PowerupType]:
	return inventory

func get_active_projectile() -> PowerupType:
	return active_projectile

func clear_inventory():
	inventory.clear()
	active_projectile = -1
	active_timer = 0.0

func add_starting_powerups(level_config: Dictionary):
	var starting = level_config.get("starting_powerups", {})
	for powerup_name in starting:
		var count = starting[powerup_name]
		var ptype = _name_to_type(powerup_name)
		if ptype != -1:
			for i in range(count):
				if inventory.count(ptype) < MAX_PER_TYPE:
					inventory.append(ptype)
					powerup_acquired.emit(ptype)

func _name_to_type(name: String) -> PowerupType:
	match name:
		"weed_killer":
			return PowerupType.WEED_KILLER
		"growth_hormones":
			return PowerupType.GROWTH_HORMONES
		"fire":
			return PowerupType.FIRE
	return -1

func get_powerup_name(ptype: PowerupType) -> String:
	match ptype:
		PowerupType.WEED_KILLER:
			return "Weed Killer"
		PowerupType.GROWTH_HORMONES:
			return "Growth+"
		PowerupType.FIRE:
			return "Fire"
		_:
			return "Unknown"

func get_powerup_short_name(ptype: PowerupType) -> String:
	match ptype:
		PowerupType.WEED_KILLER:
			return "WEED KILLER"
		PowerupType.GROWTH_HORMONES:
			return "GROWTH+"
		PowerupType.FIRE:
			return "FIRE"
		_:
			return "WATER"
