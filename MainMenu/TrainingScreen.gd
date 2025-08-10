# TrainingScreen.gd
extends Control

const NoteScene = preload("res://MainMenu/Note.tscn")
const RaagDetailScenePath = "res://MainMenu/RaagDetailScreen.tscn" # Changed from preload to string path
const HitEffectScene = preload("res://MainMenu/HitEffect.tscn")

var raag_data: Dictionary
var module_data: Dictionary
var module_index: int
var semitone_map = {}
var note_nodes = []
var game_speed = 100.0
var current_note_index = 0
var time_on_correct_note = 0.0 # Renamed from time_on_note
const PITCH_TOLERANCE_SEMITONES = 0.5
const TIME_TO_COLLECT = 0.2 # Time to hold the correct pitch
var base_frequency_f0 = 0.0
var current_pitch = 0.0

var scroll_offset = 0.0
var total_path_width = 0.0

# --- NEW: Gameplay Variables ---
var score = 0
var combo = 0
var bird_is_on_target_note = false

# --- Variables for smoother pitch detection ---
var pitch_buffer = []
const PITCH_BUFFER_SIZE = 8 # Number of recent pitches to average
var smoothed_pitch = 0.0
var pitch_confidence = 0.0 # How confident we are in the current pitch

# Added new gameplay features
var perfect_hits = 0
var good_hits = 0
var streak_multiplier = 1.0
var highest_combo = 0
var game_difficulty = 1.0  # Scale from 0.5 (easy) to 2.0 (hard)

@onready var raag_name_label = $HeaderContainer/Header/RaagNameLabel
@onready var module_name_label = $HeaderContainer/Header/ModuleNameLabel
@onready var notes_container = $NotesContainer
@onready var complete_button = $UI_Layer/Footer/CompleteButton
@onready var bird = $Bird
# --- UI References ---
@onready var feedback_ui = $UI_Layer/FeedbackUI

# Fallback UI nodes in case FeedbackUI is missing
@onready var fallback_score_label = $UI_Layer/ScoreLabel
@onready var fallback_combo_label = $UI_Layer/ComboLabel
@onready var fallback_feedback_label = $UI_Layer/FeedbackLabel

var has_feedback_ui = false

# Musical constants 
const NOTE_NAMES = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
const CENTS_PRECISION_THRESHOLD = 25.0  # How many cents off is still considered "in tune"

# More specific variables for note accuracy
var good_notes_threshold = 35.0  # cents
var perfect_notes_threshold = 15.0  # cents

func _ready():
	if bird:
		bird.note_entered.connect(_on_bird_note_entered)
		bird.note_exited.connect(_on_bird_note_exited)
	
	# Create basic UI if nothing exists
	if not feedback_ui and not fallback_score_label:
		_create_emergency_ui()
	
	# Check if the FeedbackUI is available
	has_feedback_ui = feedback_ui != null
	
	base_frequency_f0 = SaveSystem.temp_f0
	raag_data = SaveSystem.temp_raag_data
	module_data = SaveSystem.temp_module_data
	module_index = SaveSystem.temp_module_index

	if PitchDetector.is_initialized:
		connect_to_detector()
	else:
		await PitchDetector.detector_initialized
		connect_to_detector()
	
	complete_button.pressed.connect(_on_complete_button_pressed)
	
	if base_frequency_f0 <= 0:
		base_frequency_f0 = 130.0
	
	load_semitone_map()
	
	if raag_data and module_data:
		raag_name_label.text = raag_data.name
		module_name_label.text = module_data.name
		draw_note_path()
		reset_level() # Use a function to set initial state

	# Add debug button for development
	var debug_button = Button.new()
	debug_button.text = "Debug Heights"
	debug_button.pressed.connect(_debug_heights)
	debug_button.position = Vector2(50, 50)
	add_child(debug_button)

func connect_to_detector():
	if not PitchDetector.is_initialized:
		await PitchDetector.detector_initialized
	
	# Ensure we don't double-connect
	if PitchDetector.is_connected("pitch_detected", Callable(self, "_on_pitch_detected")):
		PitchDetector.pitch_detected.disconnect(_on_pitch_detected)
	
	PitchDetector.pitch_detected.connect(_on_pitch_detected)

func _exit_tree():
	if PitchDetector.is_connected("pitch_detected", Callable(self, "_on_pitch_detected")):
		PitchDetector.pitch_detected.disconnect(_on_pitch_detected)

func _process(delta):
	if current_note_index >= note_nodes.size():
		return # Level is complete, stop processing

	# --- Gameplay Logic ---
	scroll_offset += game_speed * delta
	notes_container.position.x = -scroll_offset

	# Simplified bird movement logic - only handle vertical movement based on pitch
	if current_pitch > 0:
		var target_y = pitch_to_y_position(current_pitch)
		# Use a smoother interpolation with more gradual movement
		bird.position.y = lerp(bird.position.y, target_y, delta * 8.0) # Smoother response
		
		# Debug output to check alignment (remove in production)
		if current_note_index < note_nodes.size():
			var target_note = note_nodes[current_note_index]
			var note_freq = semitones_to_frequency(target_note.total_semitones)
			print("Bird Y: ", bird.position.y, " | Target Note Y: ", target_note.position.y, 
				  " | Bird Freq: ", current_pitch, " | Note Freq: ", note_freq)

func _on_bird_note_entered(note_node):
	if current_note_index >= note_nodes.size(): return
	
	# Print debug info about the collision
	print("Collision with note: ", note_node.name, " | Target note: ", note_nodes[current_note_index].name)
	print("Note position: ", note_node.position, " | Bird position: ", bird.position)

	if note_node == note_nodes[current_note_index]:
		# Immediately collect the note upon collision - no pitch matching required
		collect_current_note()
		show_feedback("Note Collected!", Color.GREEN)
	else:
		# Find which note this is in our sequence
		var note_index = note_nodes.find(note_node)
		if note_index != -1:
			show_feedback("Wrong sequence! Expected note " + str(current_note_index + 1) + ", got " + str(note_index + 1), Color.ORANGE)
		else:
			show_feedback("Unknown note!", Color.ORANGE)
		note_node.flash()
		reset_combo()

# Make sure this function exists and is properly defined
func _on_bird_note_exited(note_node):
	# No action needed since collection happens immediately on collision
	pass

# Enhanced score calculation with hit quality
func collect_current_note():
	if current_note_index >= note_nodes.size(): return
	
	# --- Update Score and Combo ---
	combo += 1
	score += 100 * combo
	safe_show_feedback("Perfect! x" + str(combo), Color.GREEN)
	safe_update_score(score)
	safe_update_combo(combo)

	var collected_note = note_nodes[current_note_index]
	collected_note.set_collected()

	var effect = HitEffectScene.instantiate()
	add_child(effect) # Add to main screen to not scroll away
	effect.global_position = collected_note.global_position

	current_note_index += 1
	time_on_correct_note = 0
	bird_is_on_target_note = false # Move to next note
	
	if current_note_index < note_nodes.size():
		update_note_highlights()
	else:
		_level_complete()

func reset_combo():
	if combo > 0:
		combo = 0
		safe_update_combo(combo)

func reset_level_progress():
	# Reset all notes to their initial state and restart scrolling
	scroll_offset = 0
	notes_container.position.x = 0
	current_note_index = 0
	for note in note_nodes:
		note.reset_state()
	update_note_highlights()

func reset_level():
	score = 0
	combo = 0
	reset_level_progress()
	safe_update_score(score)
	safe_update_combo(combo)

func show_feedback(message: String, color: Color):
	safe_show_feedback(message, color)

func update_note_highlights():
	for i in range(note_nodes.size()):
		var note_node = note_nodes[i]
		if i == current_note_index:
			note_node.set_active(true)
		else:
			note_node.set_active(false)

func pitch_to_y_position(frequency: float) -> float:
	if frequency <= 0 or base_frequency_f0 <= 0: return bird.position.y 
	var semitones_from_f0 = frequency_to_semitones(frequency)
	var base_y = 400
	var pitch_scale = 20
	return base_y - (semitones_from_f0 * pitch_scale)

func frequency_to_semitones(frequency: float) -> float:
	if frequency <= 0 or base_frequency_f0 <= 0: return -100
	return 12 * log(frequency / base_frequency_f0) / log(2)

# Modified pitch detection handling - direct frequency usage
func _on_pitch_detected(frequency: float):
	current_pitch = frequency  # Store raw frequency
	
	# Process the pitch to determine note information for UI
	if frequency > 0 and base_frequency_f0 > 0:
		var semitones = frequency_to_semitones(frequency)
		var semitone_int = int(round(semitones))
		var cents_off = (semitones - semitone_int) * 100
		
		# Calculate note name based on semitones
		var note_index = semitone_int % 12
		if note_index < 0:
			note_index += 12
		var note_name = NOTE_NAMES[note_index]
		var octave = floor(semitone_int / 12) + 1
		
		# Update UI with this information
		if has_feedback_ui:
			feedback_ui.update_note_display(note_name, octave, cents_off)
		
		# Check note accuracy if we're on a target note
		if bird_is_on_target_note and current_note_index < note_nodes.size():
			check_pitch_accuracy(semitones)

# New function to check pitch accuracy
func check_pitch_accuracy(user_semitones: float):
	if current_note_index >= note_nodes.size():
		return
		
	var target_note = note_nodes[current_note_index]
	var target_semitones = target_note.total_semitones
	
	# Calculate absolute difference in semitones
	var semitone_diff = abs(user_semitones - target_semitones)
	
	# Convert semitones to cents (1 semitone = 100 cents)
	var cents_diff = semitone_diff * 100.0
	
	# Check if close enough to the target note
	if cents_diff < CENTS_PRECISION_THRESHOLD:
		# Give visual feedback about pitch accuracy
		if cents_diff < perfect_notes_threshold:
			target_note.set_pitch_accuracy("perfect")
		elif cents_diff < good_notes_threshold:
			target_note.set_pitch_accuracy("good")
		else:
			target_note.set_pitch_accuracy("ok")
	else:
		target_note.set_pitch_accuracy("off")

func load_semitone_map():
	var file = FileAccess.open("res://MainMenu/raags.json", FileAccess.READ)
	var content = file.get_as_text()
	var json_data = JSON.parse_string(content)
	if json_data and json_data.has("semitones"):
		semitone_map = json_data.semitones

# Revised draw note path function with more musical context
func draw_note_path():
	var notes_array = raag_data.modules[module_data.id]
	var start_x = 300
	var spacing_x = 150
	var base_y = 400  # Must match pitch_to_y_position
	var pitch_scale = 20  # Must match pitch_to_y_position
	
	# Generate the scale pitches first for highlighting
	var scale_semitones = []
	if raag_data.has("scale"):
		scale_semitones = raag_data.scale
	
	for note_data in notes_array:
		var note_name = note_data.note
		var octave = note_data.octave
		var note_node = NoteScene.instantiate()
		var semitone_value = semitone_map.get(note_name, 0)
		var total_semitones = semitone_value + ((octave - 1) * 12)
		
			# Calculate frequency this note represents (for debugging)
		var note_freq = semitones_to_frequency(total_semitones)
		
		# Use the exact same calculation as in pitch_to_y_position
		var y_pos = base_y - (total_semitones * pitch_scale)
		
		# Debug output for setup
		print("Note: ", note_name, octave)
		print("  Semitones: ", total_semitones)
		print("  Frequency: ", note_freq)
		print("  Y Position: ", y_pos)
		
		var display_name = note_name
		if octave > 1:
			display_name = note_name + "'"
		
		# First add to scene tree
		notes_container.add_child(note_node)
		
		# Then configure the node
		note_node.position = Vector2(start_x, y_pos)
		note_node.setup(display_name)
		note_node.total_semitones = total_semitones
		
			# Make sure collision shape is large enough
		# This assumes Note scene has a collision shape we can access
		var collision_shape = note_node.get_node_or_null("CollisionShape2D")
		if collision_shape:
			# Make collision shape slightly larger
			var shape = collision_shape.shape
			if shape is CircleShape2D:
				shape.radius *= 1.5
			elif shape is RectangleShape2D:
				shape.size *= Vector2(1.5, 1.5)
		
		# Indicate if this note belongs to the raga's scale
		if scale_semitones.has(int(semitone_value) % 12):
			note_node.set_in_scale(true)
		
		# Add to tracking array
		note_nodes.append(note_node)
		start_x += spacing_x
	
	total_path_width = start_x + 300

func _on_complete_button_pressed():
	var current_progress = SaveSystem.get_progress_for_raag(raag_data.id)
	if module_index == current_progress:
		SaveSystem.set_progress_for_raag(raag_data.id, current_progress + 1)
	go_back_to_detail_screen()

# Enhanced level completion with stats
func _level_complete():
	set_process(false)
	
	# Calculate accuracy percentage
	var total_notes = note_nodes.size()
	var accuracy = 0.0
	if total_notes > 0:
		accuracy = ((perfect_hits * 1.0) + (good_hits * 0.5)) / total_notes * 100
	
	# Create a completion panel with stats
	var stats_panel = Panel.new()
	stats_panel.anchor_right = 1.0
	stats_panel.anchor_bottom = 1.0
	stats_panel.anchor_left = 0.0
	stats_panel.anchor_top = 0.0
	stats_panel.size_flags_horizontal = Control.SIZE_FILL
	stats_panel.size_flags_vertical = Control.SIZE_FILL
	
	var stats_container = VBoxContainer.new()
	stats_container.anchor_right = 1.0
	stats_container.anchor_bottom = 1.0
	stats_container.anchor_left = 0.0
	stats_container.anchor_top = 0.0
	stats_container.size_flags_horizontal = Control.SIZE_FILL
	stats_container.size_flags_vertical = Control.SIZE_FILL
	stats_panel.add_child(stats_container)
	
	var title = Label.new()
	title.text = "Level Complete!"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Fix: Correct syntax for dictionary property access
	title.add_theme_font_size_override("font_size", 32)
	stats_container.add_child(title)
	
	var score_label = Label.new()
	score_label.text = "Final Score: " + str(score)
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats_container.add_child(score_label)
	
	var accuracy_label = Label.new()
	accuracy_label.text = "Accuracy: " + str(round(accuracy)) + "%"
	accuracy_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats_container.add_child(accuracy_label)
	
	var combo_label = Label.new()
	combo_label.text = "Highest Combo: " + str(highest_combo)
	combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats_container.add_child(combo_label)
	
	var perfect_label = Label.new()
	perfect_label.text = "Perfect Hits: " + str(perfect_hits)
	perfect_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats_container.add_child(perfect_label)
	
	var continue_button = Button.new()
	continue_button.text = "Continue"
	continue_button.pressed.connect(_on_complete_button_pressed)
	stats_container.add_child(continue_button)
	
	$UI_Layer.add_child(stats_panel)
	
	# Save progress
	var current_progress = SaveSystem.get_progress_for_raag(raag_data.id)
	if module_index == current_progress:
		SaveSystem.set_progress_for_raag(raag_data.id, current_progress + 1)
	
	# Save high score
	var high_score = SaveSystem.get_high_score_for_module(raag_data.id, module_data.id)
	if score > high_score:
		SaveSystem.set_high_score_for_module(raag_data.id, module_data.id, score)

func go_back_to_detail_screen():
	SaveSystem.temp_raag_data = self.raag_data
	get_tree().change_scene_to_file(RaagDetailScenePath)

# Helper functions to safely handle UI operations
func safe_update_score(value: int):
	if has_feedback_ui:
		feedback_ui.update_score(value)
	elif fallback_score_label:
		fallback_score_label.text = "Score: %d" % value

func safe_update_combo(value: int):
	if has_feedback_ui:
		feedback_ui.update_combo(value)
	elif fallback_combo_label:
		fallback_combo_label.text = "Combo: x%d" % value

func safe_show_feedback(message: String, color: Color):
	if has_feedback_ui:
		feedback_ui.show_feedback(message, color)
	elif fallback_feedback_label:
		fallback_feedback_label.text = message
		fallback_feedback_label.modulate = color
		fallback_feedback_label.show()
		var tween = create_tween()
		tween.tween_property(fallback_feedback_label, "modulate:a", 0.0, 1.0).from(1.0).set_delay(0.5)
		tween.tween_callback(fallback_feedback_label.hide)

# Function to create basic UI if all else fails
func _create_emergency_ui():
	var container = VBoxContainer.new()
	container.name = "EmergencyUI"
	container.anchor_left = 0.5
	container.anchor_right = 0.5
	container.anchor_top = 0
	container.grow_horizontal = Control.GROW_DIRECTION_BOTH
	container.custom_minimum_size = Vector2(300, 100)
	
	fallback_score_label = Label.new()
	fallback_score_label.name = "ScoreLabel"
	fallback_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fallback_score_label.text = "Score: 0"
	
	fallback_combo_label = Label.new()
	fallback_combo_label.name = "ComboLabel"
	fallback_combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fallback_combo_label.text = "Combo: x0"
	
	fallback_feedback_label = Label.new()
	fallback_feedback_label.name = "FeedbackLabel"
	fallback_feedback_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fallback_feedback_label.text = ""
	
	container.add_child(fallback_score_label)
	container.add_child(fallback_combo_label)
	container.add_child(fallback_feedback_label)
	
	add_child(container)
	container.position = Vector2(get_viewport_rect().size.x / 2, 20)

# Add this new helper function to convert semitones back to frequency
func semitones_to_frequency(semitones: float) -> float:
	return base_frequency_f0 * pow(2, semitones / 12.0)

# Debug function to check height alignment
func _debug_heights():
	print("DEBUGGING HEIGHTS:")
	print("Base frequency f0: ", base_frequency_f0)
	for i in range(note_nodes.size()):
		var note = note_nodes[i]
		var note_freq = semitones_to_frequency(note.total_semitones)
		var expected_y = pitch_to_y_position(note_freq)
		var actual_y = notes_container.position.y + note.position.y
		print("Note ", i, ": ", note.name)
		print("  Semitones: ", note.total_semitones)
		print("  Frequency: ", note_freq)
		print("  Expected Y: ", expected_y)
		print("  Actual Y: ", actual_y)
		print("  Difference: ", expected_y - actual_y)
		
		# Temporarily highlight height mismatch for visual debugging
		if abs(expected_y - actual_y) > 5:
			var line = Line2D.new()
			line.add_point(Vector2(note.global_position.x, expected_y))
			line.add_point(Vector2(note.global_position.x + 100, expected_y))
			line.width = 2
			line.default_color = Color.RED
			add_child(line)
			
			var label = Label.new()
			label.text = "Expected"
			label.position = Vector2(note.global_position.x + 110, expected_y - 10)
			add_child(label)
