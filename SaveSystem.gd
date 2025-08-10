extends Node

# Temporary data for scene transitions
var temp_raag_data: Dictionary
var temp_module_data: Dictionary
var temp_module_index: int
var temp_f0: float

# User progress storage
var user_progress: Dictionary = {}
var user_settings: Dictionary = {}
var high_scores: Dictionary = {}

# File paths
const PROGRESS_FILE = "user://progress.save"
const SETTINGS_FILE = "user://settings.save"
const HIGH_SCORES_FILE = "user://high_scores.save"

func _ready():
	load_user_progress()
	load_user_settings()
	load_high_scores()

# --- Progress Tracking ---

func get_progress_for_raag(raag_id: String) -> int:
	if user_progress.has(raag_id):
		return user_progress[raag_id]
	return 0

func set_progress_for_raag(raag_id: String, progress: int) -> void:
	user_progress[raag_id] = progress
	save_user_progress()

func load_user_progress() -> void:
	if FileAccess.file_exists(PROGRESS_FILE):
		var file = FileAccess.open(PROGRESS_FILE, FileAccess.READ)
		var json_string = file.get_as_text()
		var json = JSON.parse_string(json_string)
		if json is Dictionary:
			user_progress = json

func save_user_progress() -> void:
	var file = FileAccess.open(PROGRESS_FILE, FileAccess.WRITE)
	var json_string = JSON.stringify(user_progress)
	file.store_string(json_string)

# --- Settings ---

func get_calibrated_f0() -> float:
	if user_settings.has("calibrated_f0"):
		return user_settings["calibrated_f0"]
	return 0.0

func set_calibrated_f0(f0: float) -> void:
	user_settings["calibrated_f0"] = f0
	save_user_settings()

func load_user_settings() -> void:
	if FileAccess.file_exists(SETTINGS_FILE):
		var file = FileAccess.open(SETTINGS_FILE, FileAccess.READ)
		var json_string = file.get_as_text()
		var json = JSON.parse_string(json_string)
		if json is Dictionary:
			user_settings = json

func save_user_settings() -> void:
	var file = FileAccess.open(SETTINGS_FILE, FileAccess.WRITE)
	var json_string = JSON.stringify(user_settings)
	file.store_string(json_string)

# --- High Scores ---

func get_high_score_for_module(raag_id: String, module_id: String) -> int:
	if high_scores.has(raag_id) and high_scores[raag_id].has(module_id):
		return high_scores[raag_id][module_id]
	return 0

func set_high_score_for_module(raag_id: String, module_id: String, score: int) -> void:
	if not high_scores.has(raag_id):
		high_scores[raag_id] = {}
	high_scores[raag_id][module_id] = score
	save_high_scores()

func load_high_scores() -> void:
	if FileAccess.file_exists(HIGH_SCORES_FILE):
		var file = FileAccess.open(HIGH_SCORES_FILE, FileAccess.READ)
		var json_string = file.get_as_text()
		var json = JSON.parse_string(json_string)
		if json is Dictionary:
			high_scores = json

func save_high_scores() -> void:
	var file = FileAccess.open(HIGH_SCORES_FILE, FileAccess.WRITE)
	var json_string = JSON.stringify(high_scores)
	file.store_string(json_string)
