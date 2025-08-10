# Bird.gd
extends Node2D

# Define signals
signal note_entered(note_node)
signal note_exited(note_node)

@onready var area_2d = $Area2D
@onready var sprite = $Sprite2D  # Assuming you have a Sprite2D node
var current_note = null # Keep track of the current note
var collision_debug_enabled = true  # Debug flag

func _ready():
	# Connect to Area2D signals
	area_2d.area_entered.connect(_on_area_entered)
	area_2d.area_exited.connect(_on_area_exited)
	
	# Add a ColorRect for visualizing the collision shape in debug mode
	if collision_debug_enabled:
		var debug_rect = ColorRect.new()
		debug_rect.name = "CollisionDebug"
		debug_rect.color = Color(1, 0, 0, 0.3)  # Semi-transparent red
		
		# Get the collision shape dimensions
		var collision_shape = $Area2D/CollisionShape2D
		if collision_shape and collision_shape.shape:
			if collision_shape.shape is RectangleShape2D:
				var rect_shape = collision_shape.shape as RectangleShape2D
				debug_rect.size = rect_shape.size * 2  # Size is half-extents
				debug_rect.position = -debug_rect.size/2  # Center the rect
			elif collision_shape.shape is CircleShape2D:
				var circle_shape = collision_shape.shape as CircleShape2D
				debug_rect.size = Vector2(circle_shape.radius * 2, circle_shape.radius * 2)
				debug_rect.position = -debug_rect.size/2
		
		add_child(debug_rect)
	
	# Debug line to verify script is loaded
	print("Bird script initialized with collision debug: ", collision_debug_enabled)

func _on_area_entered(other_area: Area2D):
	print("COLLISION DETECTED! Area entered: ", other_area.get_path())
	
	# Make sure the other area has a valid owner
	if !is_instance_valid(other_area) or !is_instance_valid(other_area.owner):
		print("Warning: Invalid area or owner")
		return
		
	# Check if the owner is a Note
	if other_area.owner.has_method("set_collected"):
		current_note = other_area.owner
		print("COLLISION SUCCESS: Detected note: ", current_note.get_path())
		emit_signal("note_entered", current_note)
		
		# Visual feedback
		if sprite:
			var original_scale = sprite.scale
			var tween = create_tween()
			tween.tween_property(sprite, "scale", original_scale * 1.2, 0.1)
			tween.tween_property(sprite, "scale", original_scale, 0.1)

func _on_area_exited(other_area: Area2D):
	if !is_instance_valid(other_area) or !is_instance_valid(other_area.owner):
		return
		
	if other_area.owner == current_note:
		print("COLLISION EXIT: Exited note: ", current_note.get_path())
		emit_signal("note_exited", current_note)
		current_note = null

func _process(_delta):
	# Debug visualization of nearby notes
	if collision_debug_enabled and is_instance_valid(get_parent()):
		var parent = get_parent()
		if parent.has_method("get_notes_array"):
			var notes = parent.get_notes_array()
			for note in notes:
				if is_instance_valid(note) and global_position.distance_to(note.global_position) < 150:
					print("Bird is near note: ", note.get_path(), " Distance: ", global_position.distance_to(note.global_position))

# Exposed method to query collision state
func is_colliding_with_note() -> bool:
	return current_note != null

# Add this new function
func debug_collision_shape():
	var collision_shape = $Area2D/CollisionShape2D
	if not collision_shape or not collision_shape.shape:
		print("Bird has no valid collision shape!")
		return
		
	var debug_color = Color(1, 0, 0, 0.4)  # Red with transparency
	var debug_shape = ColorRect.new()
	debug_shape.name = "DebugCollisionVisual"
	
	if collision_shape.shape is RectangleShape2D:
		var shape = collision_shape.shape as RectangleShape2D
		debug_shape.size = shape.size * 2  # Size is half-extents
		debug_shape.position = -debug_shape.size/2
	elif collision_shape.shape is CircleShape2D:
		var shape = collision_shape.shape as CircleShape2D
		debug_shape.size = Vector2(shape.radius * 2, shape.radius * 2)
		debug_shape.position = -debug_shape.size/2
		
	debug_shape.color = debug_color
	$Area2D.add_child(debug_shape)
	
	# Add a collision monitor
	if not $Area2D.area_entered.is_connected(_on_area_entered):
		print("WARNING: Bird's area_entered signal is not connected!")
	
	# Add a label to show collision count
	var label = Label.new()
	label.name = "CollisionCountLabel"
	label.text = "Collisions: 0"
	label.position = Vector2(0, -30)
	add_child(label)
	
	# Keep track of collision count for debugging
	var collision_count = 0
	$Area2D.area_entered.connect(func(area):
		collision_count += 1
		label.text = "Collisions: " + str(collision_count)
	)
