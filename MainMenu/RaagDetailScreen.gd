# RaagDetailScreen.gd
extends Control

const MODULE_SEQUENCE = [
	{"id": "arohi", "name": "Arohi (Ascent)"},
	{"id": "avrohi", "name": "Avrohi (Descent)"},
	{"id": "pakad", "name": "Pakad (Characteristic Phrases)"}
	# Add other modules here
]

var raag_data: Dictionary
var current_progress = 0

@onready var raag_name_label = $MarginContainer/VBoxContainer/RaagNameLabel
@onready var raag_description_label = $MarginContainer/VBoxContainer/RaagDescriptionLabel
@onready var modules_container = $MarginContainer/VBoxContainer/ModuleButtonsContainer
@onready var back_button = $MarginContainer/VBoxContainer/BackButton

func _ready():
	back_button.pressed.connect(_on_back_button_pressed)
	
	# Get the raag data from SaveSystem
	raag_data = SaveSystem.temp_raag_data
	
	if not raag_data or raag_data.is_empty():
		raag_name_label.text = "Error"
		raag_description_label.text = "No raag data was found."
		print("ERROR: No raag data found in SaveSystem")
		return

	raag_name_label.text = raag_data.name
	raag_description_label.text = raag_data.description
	
	current_progress = SaveSystem.get_progress_for_raag(raag_data.id)
	setup_module_buttons()

func setup_module_buttons():
	for child in modules_container.get_children():
		child.queue_free()
		
	for i in range(MODULE_SEQUENCE.size()):
		var module_data = MODULE_SEQUENCE[i]
		var button = Button.new()
		
		if i < current_progress:
			button.text = module_data.name + " ✅"
			button.disabled = false
		elif i == current_progress:
			button.text = module_data.name
			button.disabled = false
		else:
			button.text = module_data.name + " 🔒"
			button.disabled = true
			
		button.pressed.connect(_on_module_button_pressed.bind(i))
		modules_container.add_child(button)

func _on_module_button_pressed(module_index: int):
	var module_data = MODULE_SEQUENCE[module_index]
	
	# Pass data to the SaveSystem and change scenes safely.
	SaveSystem.temp_raag_data = self.raag_data
	SaveSystem.temp_module_data = module_data
	SaveSystem.temp_module_index = module_index
	
	get_tree().change_scene_to_file("res://MainMenu/CalibrationScreen.tscn")

func _on_back_button_pressed():
	get_tree().change_scene_to_file("res://MainMenu/RaagSelection.tscn")
