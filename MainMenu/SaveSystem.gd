# SaveSystem.gd
extends Node

var progress_data = {}
var calibrated_f0 = 0.0

# --- NEW: Temporary variables for passing data between scenes ---
var temp_raag_data: Dictionary
var temp_module_data: Dictionary
var temp_module_index: int
var temp_f0: float


const SAVE_PATH = "user://progress.dat"

func _ready():
	load_progress()

func save_progress():
	var save_dict = {
		"progress": progress_data,
		"f0": calibrated_f0
	}
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	file.store_var(save_dict)
	# print("Progress and f0 saved!") # You can uncomment for debugging

func load_progress():
	if FileAccess.file_exists(SAVE_PATH):
		var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
		var save_dict = file.get_var()
		if save_dict is Dictionary:
			progress_data = save_dict.get("progress", {})
			calibrated_f0 = save_dict.get("f0", 0.0)
			# print("Progress and f0 loaded!") # You can uncomment for debugging
	else:
		print("No save file found. Starting fresh.")

func get_progress_for_raag(raag_id: String) -> int:
	return progress_data.get(raag_id, 0)

func set_progress_for_raag(raag_id: String, level: int):
	progress_data[raag_id] = level
	save_progress()

func set_calibrated_f0(f0: float):
	calibrated_f0 = f0
	save_progress()

func get_calibrated_f0() -> float:
	return calibrated_f0

func reset_progress():
	progress_data = {}
	if FileAccess.file_exists(SAVE_PATH):
		save_progress()
		print("Progress reset, but f0 kept.")
