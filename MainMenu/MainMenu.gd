# MainMenu.gd
extends Control

# Get references to the new nodes we added
@onready var popup_label = $PopupLabel
@onready var popup_timer = $PopupTimer

func _ready():
	# Connect signals in code
	$MarginContainer/CenterContainer/StartButton.pressed.connect(_on_start_button_pressed)
	$MarginContainer/CenterContainer/ContinueButton.pressed.connect(_on_continue_button_pressed)
	$MarginContainer/TopRightContainer/SettingsButton.pressed.connect(_on_settings_button_pressed)
	$MarginContainer/BottomRightContainer/PremiumButton.pressed.connect(_on_premium_button_pressed)
	$MarginContainer/BottomRightContainer/ResetButton.pressed.connect(_on_reset_button_pressed)
	
	# Connect the timer's timeout signal
	popup_timer.timeout.connect(_on_popup_timer_timeout)


func _on_start_button_pressed():
	get_tree().change_scene_to_file("res://MainMenu/RaagSelection.tscn")

func _on_continue_button_pressed():
	print("Continue Practice button pressed!")
	# TODO: Load last practiced raag

func _on_settings_button_pressed():
	print("Settings button pressed!")
	# TODO: Show settings menu

func _on_premium_button_pressed():
	print("Unlock Premium button pressed!")
	# TODO: Show purchase screen

func _on_reset_button_pressed():
	print("Reset button pressed.")
	# Call the global reset function
	SaveSystem.reset_progress()
	
	# Show the popup label and start the timer
	popup_label.text = "Progress Reset!"
	popup_label.show()
	popup_timer.start()

# This function is called when the PopupTimer finishes
func _on_popup_timer_timeout():
	# Hide the label again
	popup_label.hide()
