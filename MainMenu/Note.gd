# Note.gd
extends Node2D

var total_semitones = 0
var is_collected = false
var is_active = false
var is_flashing = false
var debug_mode = true

@onready var label = %Label
@onready var panel = $Panel
@onready var area_2d = $Area2D
@onready var collision_shape = $Area2D/CollisionShape2D

const INACTIVE_COLOR = Color(1, 1, 1, 1) # White
const ACTIVE_COLOR = Color(1, 1, 0, 1)   # Yellow
const COLLECTED_COLOR = Color(0, 1, 0, 1) # Green
const FLASH_COLOR = Color(0.5, 1, 1, 1) # Light Cyan for flash

# Add new colors for pitch accuracy feedback
const PITCH_PERFECT_COLOR = Color(0, 1, 0.5, 1)  # Teal green
const PITCH_GOOD_COLOR = Color(0.5, 1, 0, 1)     # Lime green  
const PITCH_OK_COLOR = Color(1, 1, 0, 1)         # Yellow
const PITCH_OFF_COLOR = Color(1, 0.5, 0, 1)      # Orange
const IN_SCALE_COLOR = Color(0.8, 0.8, 1, 1)     # Light blue tint

var is_in_scale = false
var pitch_accuracy = "none"  # "perfect", "good", "ok", "off", or "none"

func _ready():
	if not label:
		printerr("CRITICAL ERROR: Could not find Label node in Note.tscn")
		return
		
	if debug_mode:
		# Add visual debug for collision shape
		var debug_rect = ColorRect.new()
		debug_rect.name = "CollisionDebug"
		debug_rect.color = Color(0, 0, 1, 0.3)  # Semi-transparent blue
		
		if collision_shape and collision_shape.shape:
			if collision_shape.shape is RectangleShape2D:
				var rect_shape = collision_shape.shape as RectangleShape2D
				debug_rect.size = rect_shape.size * 2
				debug_rect.position = -debug_rect.size/2
			elif collision_shape.shape is CircleShape2D:
				var circle_shape = collision_shape.shape as CircleShape2D
				debug_rect.size = Vector2(circle_shape.radius * 2, circle_shape.radius * 2)
				debug_rect.position = -debug_rect.size/2
		
		add_child(debug_rect)
		
	# Ensure collision is enabled
	if collision_shape:
		collision_shape.disabled = false
		print("Note collision initialized at position: ", global_position)

func setup(note_name: String):
	if label:
		label.text = note_name
	else:
		printerr("ERROR: The 'label' variable was null when setup() was called.")

# Override the existing set_active function to preserve pitch accuracy coloring
func set_active(active: bool):
	is_active = active
	if is_collected:
		return
	
	if pitch_accuracy != "none":
		# Don't change color if we're showing pitch accuracy
		return
	
	if active:
		panel.modulate = ACTIVE_COLOR
	elif is_in_scale:
		panel.modulate = IN_SCALE_COLOR
	else:
		panel.modulate = INACTIVE_COLOR

func set_collected():
	is_collected = true
	panel.modulate = COLLECTED_COLOR
	# --- THIS IS THE FIX ---
	# Use call_deferred to disable the shape at a safe time.
	# This tells the collision shape to call its own "set_disabled" function
	# with the argument "true" at the end of the current physics frame.
	collision_shape.call_deferred("set_disabled", true)

func reset_state():
	is_collected = false
	is_active = false
	panel.modulate = INACTIVE_COLOR
	# Re-enable the collision shape so the bird can detect it again.
	if collision_shape:
		collision_shape.call_deferred("set_disabled", false)
		print("Note collision re-enabled")

func flash():
	if is_collected or is_flashing:
		return

	is_flashing = true
	var tween = get_tree().create_tween()
	tween.finished.connect(func(): is_flashing = false)
	
	var original_color = panel.modulate
	
	tween.tween_property(panel, "modulate", FLASH_COLOR, 0.1)
	tween.tween_property(panel, "modulate", original_color, 0.1)

# New function to check if we're colliding with a specific node
func is_colliding_with(node: Node) -> bool:
	if not area_2d:
		return false
		
	var overlapping_areas = area_2d.get_overlapping_areas()
	for area in overlapping_areas:
		if area.owner == node:
			return true
	
	return false

# Expose the area for validation
func get_area() -> Area2D:
	return area_2d

# Add this new function
func debug_collision_shape():
	var cs = $Area2D/CollisionShape2D # Changed from collision_shape to cs
	if not cs or not cs.shape:
		print("Note has no valid collision shape!")
		return
		
	var debug_color = Color(0, 0, 1, 0.4)  # Blue with transparency
	var debug_shape = ColorRect.new()
	debug_shape.name = "DebugCollisionVisual"
	
	if cs.shape is RectangleShape2D:
		var shape = cs.shape as RectangleShape2D
		debug_shape.size = shape.size * 2  # Size is half-extents
		debug_shape.position = -debug_shape.size/2
	elif cs.shape is CircleShape2D:
		var shape = cs.shape as CircleShape2D
		debug_shape.size = Vector2(shape.radius * 2, shape.radius * 2)
		debug_shape.position = -debug_shape.size/2
		
	debug_shape.color = debug_color
	$Area2D.add_child(debug_shape)
	
	# Add a label to show active status
	var status_label = Label.new() # Changed from label to status_label
	status_label.name = "CollisionStatusLabel"
	status_label.text = "Active: true\nDisabled: " + str(cs.disabled)
	status_label.position = Vector2(0, -30)
	add_child(status_label)

# Set if this note is part of the raga's scale
func set_in_scale(in_scale: bool):
	is_in_scale = in_scale
	if in_scale and not is_active and not is_collected:
		panel.modulate = IN_SCALE_COLOR

# Indicate current pitch accuracy relative to this note
func set_pitch_accuracy(accuracy: String):
	pitch_accuracy = accuracy
	
	if is_collected:
		return
	
	match accuracy:
		"perfect":
			panel.modulate = PITCH_PERFECT_COLOR
		"good":
			panel.modulate = PITCH_GOOD_COLOR
		"ok":
			panel.modulate = PITCH_OK_COLOR
		"off":
			panel.modulate = PITCH_OFF_COLOR
		_:
			if is_active:
				panel.modulate = ACTIVE_COLOR
			elif is_in_scale:
				panel.modulate = IN_SCALE_COLOR
			else:
				panel.modulate = INACTIVE_COLOR
