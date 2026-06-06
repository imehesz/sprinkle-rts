extends Node
class_name ScoreManager

const SCORE_FILE = "user://scores.json"

static func load_scores() -> Dictionary:
	var score_file = FileAccess.open(SCORE_FILE, FileAccess.READ)
	if score_file:
		var json = JSON.new()
		var err = json.parse(score_file.get_as_text())
		score_file.close()
		if err == OK:
			return json.data
	return {}

static func save_score(level: int, score: int):
	var scores = load_scores()
	var key = str(level)
	# Only save if it's a new high score
	if not scores.has(key) or score > scores[key]:
		scores[key] = score
		var file = FileAccess.open(SCORE_FILE, FileAccess.WRITE)
		if file:
			file.store_string(JSON.stringify(scores, "	"))
			file.close()

static func get_high_score(level: int) -> int:
	var scores = load_scores()
	return scores.get(str(level), 0)

static func get_total_score() -> int:
	var scores = load_scores()
	var total = 0
	for key in scores:
		total += scores[key]
	return total
