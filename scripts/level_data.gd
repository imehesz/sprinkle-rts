extends Node
class_name LevelData

# Level configuration
# weeds_enabled: bool
# weed_spawn_rate: float (seconds between spawns)
# weed_growth_multiplier: float (how fast weeds grow vs flowers)
# max_weeds: int
# boss_weeds: int (only killed by fire)
# starting_powerups: Dictionary {powerup_name: count}
# weed_killer_starting: int

static func get_level_config(level: int) -> Dictionary:
	match level:
		1:
			return {
				"weeds_enabled": false,
				"weed_spawn_rate": 999.0,
				"weed_growth_multiplier": 3.0,
				"max_weeds": 0,
				"boss_weeds": 0,
				"starting_powerups": {},
				"weed_killer_starting": 0,
				"starting_seedlings": 20,
				"description": "Learn the basics!"
			}
		2:
			return {
				"weeds_enabled": true,
				"weed_spawn_rate": 15.0,
				"weed_growth_multiplier": 3.0,
				"max_weeds": 3,
				"boss_weeds": 0,
				"starting_powerups": {"weed_killer": 1},
				"weed_killer_starting": 1,
				"starting_seedlings": 10,
				"description": "Weeds appear!"
			}
		3:
			return {
				"weeds_enabled": true,
				"weed_spawn_rate": 12.0,
				"weed_growth_multiplier": 3.5,
				"max_weeds": 5,
				"boss_weeds": 0,
				"starting_powerups": {"weed_killer": 1},
				"weed_killer_starting": 1,
				"description": "Weeds grow faster!"
			}
		4:
			return {
				"weeds_enabled": true,
				"weed_spawn_rate": 10.0,
				"weed_growth_multiplier": 4.0,
				"max_weeds": 7,
				"boss_weeds": 0,
				"starting_powerups": {"weed_killer": 1},
				"weed_killer_starting": 1,
				"description": "Weeds spread quickly!"
			}
		5:
			return {
				"weeds_enabled": true,
				"weed_spawn_rate": 8.0,
				"weed_growth_multiplier": 4.0,
				"max_weeds": 8,
				"boss_weeds": 1,
				"starting_powerups": {"weed_killer": 1},
				"weed_killer_starting": 1,
				"description": "BOSS WEED APPEARS!"
			}
		6:
			return {
				"weeds_enabled": true,
				"weed_spawn_rate": 7.0,
				"weed_growth_multiplier": 4.5,
				"max_weeds": 10,
				"boss_weeds": 1,
				"starting_powerups": {"weed_killer": 1},
				"weed_killer_starting": 1,
				"starting_weeds": 1,
				"description": "The garden is under siege!"
			}
		7:
			return {
				"weeds_enabled": true,
				"weed_spawn_rate": 6.0,
				"weed_growth_multiplier": 5.0,
				"max_weeds": 12,
				"boss_weeds": 1,
				"starting_powerups": {"weed_killer": 1},
				"weed_killer_starting": 1,
				"starting_weeds": 1,
				"description": "Weeds are relentless!"
			}
		8:
			return {
				"weeds_enabled": true,
				"weed_spawn_rate": 5.0,
				"weed_growth_multiplier": 5.0,
				"max_weeds": 14,
				"boss_weeds": 2,
				"starting_powerups": {"weed_killer": 1},
				"weed_killer_starting": 1,
				"starting_weeds": 2,
				"description": "TWO BOSS WEEDS!"
			}
		9:
			return {
				"weeds_enabled": true,
				"weed_spawn_rate": 4.0,
				"weed_growth_multiplier": 5.5,
				"max_weeds": 16,
				"boss_weeds": 3,
				"starting_powerups": {"weed_killer": 1},
				"weed_killer_starting": 1,
				"starting_weeds": 3,
				"description": "FINAL LEVEL - 3 BOSS WEEDS!"
			}
		_:
			return {
				"weeds_enabled": true,
				"weed_spawn_rate": 4.0,
				"weed_growth_multiplier": 5.5,
				"max_weeds": 16,
				"boss_weeds": 3,
				"starting_powerups": {"weed_killer": 1},
				"weed_killer_starting": 1,
				"description": "Endless mode!"
			}

static func get_powerup_cost(powerup: int = -1) -> int:
	# -1 = default/legacy, 0 = weed killer, 1 = growth hormones, 2 = fire
	match powerup:
		0: return 100   # Weed Killer
		1: return 100   # Growth Hormones
		2: return 500   # Fire
		_: return 100   # Default

static func get_game_over_time() -> float:
	return 10.0
