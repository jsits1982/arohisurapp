# RaagListItem.gd
extends PanelContainer

# This signal will be emitted when this item is clicked.
signal item_pressed(data)

# This holds the data for this specific raag
var raag_data: Dictionary

func _gui_input(event):
	# Detect a mouse click or touch screen press on this item
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.is_pressed():
		emit_signal("item_pressed", raag_data)

# This function sets up the item's appearance based on the data it receives
func set_data(data: Dictionary):
	self.raag_data = data
	
	# Find the child nodes and set their text
	$MarginContainer/HBoxContainer/VBoxContainer/RaagName.text = data.name
	$MarginContainer/HBoxContainer/VBoxContainer/RaagDescription.text = data.description
	
	var lock_icon = $MarginContainer/HBoxContainer/LockIcon
	
	# Check if the raag is premium
	if data.is_premium:
		lock_icon.show()
		# Modulate makes it look greyed out and disabled
		self.modulate = Color(0.5, 0.5, 0.5, 1)
	else:
		lock_icon.hide()
		self.modulate = Color(1, 1, 1, 1) # Full color

