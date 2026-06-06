extends Control

func _ready():
	$BackButton.pressed.connect(_on_back_pressed)
	_load_scores()

func _load_scores():
	var score_file = FileAccess.open("user://scores.json", FileAccess.READ)
	var scores = {}
	
	if score_file:
		var json = JSON.new()
		var err = json.parse(score_file.get_as_text())
		score_file.close()
		if err == OK:
			scores = json.data
	
	# Display scores
	var container = $ScrollContainer/VBoxContainer
	# Clear existing entries
	for child in container.get_children():
		if child.name.begins_with("Level"):
			child.queue_free()
	
	if scores.is_empty():
		var label = Label.new()
		label.name = "NoScores"
		label.text = "No scores yet!"
		label.horizontal_alignment = 1
		container.add_child(label)
	else:
		for level in range(1, 10):
			var key = str(level)
			if scores.has(key) and scores[key] > 0:
				var label = Label.new()
				label.name = "Level" + key
				label.text = "Level %d: %d points" % [level, scores[key]]
				label.horizontal_alignment = 1
				label.add_theme_font_size_override("font_size", 22)
				container.add_child(label)

func _on_back_pressed():
	get_tree().change_scene_to_file("res://scenes/title_screen.tscn")
