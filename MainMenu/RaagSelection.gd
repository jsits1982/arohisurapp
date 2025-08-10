# RaagSelection.gd
extends Control

@export var RaagListItemScene: PackedScene

const RaagDetailScene = preload("res://MainMenu/RaagDetailScreen.tscn")
const RAAG_DATA_PATH = "res://MainMenu/raags.json"

var all_raags = []

func _ready():
	$MarginContainer/VBoxContainer/BackButton.pressed.connect(_on_back_button_pressed)
	
	load_raag_data()
	populate_list()

func load_raag_data():
	var file = FileAccess.open(RAAG_DATA_PATH, FileAccess.READ)
	var content = file.get_as_text()
	var json_data = JSON.parse_string(content)
	
	if json_data and json_data.has("raags"):
		all_raags = json_data.raags
	else:
		print("ERROR: Could not parse raags.json or it has incorrect format.")

func populate_list():
	var list_container = $MarginContainer/VBoxContainer/ScrollContainer/RaagListContainer
	
	for child in list_container.get_children():
		child.queue_free()
		
	for raag_data in all_raags:
		var list_item = RaagListItemScene.instantiate()
		list_container.add_child(list_item)
		list_item.set_data(raag_data)
		list_item.item_pressed.connect(_on_raag_item_pressed)

func _on_raag_item_pressed(data: Dictionary):
	if data.is_premium:
		print("This is a premium raag! Show an upgrade message.")
	else:
		# Store the raag data in SaveSystem before changing scenes
		SaveSystem.temp_raag_data = data
		get_tree().change_scene_to_file("res://MainMenu/RaagDetailScreen.tscn")

func _on_back_button_pressed():
	get_tree().change_scene_to_file("res://MainMenu/main_menu.tscn")