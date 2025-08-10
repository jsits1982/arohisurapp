# CalibrationScreen.gd
extends Control

# We only need the path, not the preloaded scene
const TrainingScenePath = "res://MainMenu/TrainingScreen.tscn"

var raag_data: Dictionary
var module_data: Dictionary
var module_index: int

var pitch_samples = []
var calibration_timer = 0.0
var calibration_duration = 3.0
var is_calibrating = true
var detector_connected = false

# Musical note display variables
var current_note_name = ""
var current_octave = 0
var current_pitch = 0.0
var pitch_history = []  # Store recent pitches for visualization
const MAX_HISTORY_SIZE = 20

# Constants for note display
const NOTE_NAMES = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
const A4_FREQUENCY = 440.0

# References to UI elements
@onready var instruction_label = $CenterContainer/VBoxContainer/InstructionLabel
@onready var progress_bar = $CenterContainer/VBoxContainer/ProgressBar
@onready var skip_button = $CenterContainer/VBoxContainer/SkipButton

# NEW: Add new UI elements for pitch and note display
@onready var pitch_label = $CenterContainer/VBoxContainer/PitchLabel
@onready var note_label = $CenterContainer/VBoxContainer/NoteLabel
@onready var waveform_display = $CenterContainer/VBoxContainer/WaveformDisplay

func _ready():
	print("CalibrationScreen starting...")
	
	# Make sure the note and pitch labels exist
	if not pitch_label:
		pitch_label = Label.new()
		pitch_label.name = "PitchLabel"
		pitch_label.text = "Pitch: 0.0 Hz"
		$CenterContainer/VBoxContainer.add_child(pitch_label)
	
	if not note_label:
		note_label = Label.new()
		note_label.name = "NoteLabel" 
		note_label.text = "Note: --"
		$CenterContainer/VBoxContainer.add_child(note_label)
	
	# Create a waveform display if it doesn't exist
	if not waveform_display:
		waveform_display = ColorRect.new()
		waveform_display.name = "WaveformDisplay"
		waveform_display.custom_minimum_size = Vector2(300, 60)
		waveform_display.color = Color(0, 0, 0, 0.2)
		$CenterContainer/VBoxContainer.add_child(waveform_display)
	
	# Retrieve data from SaveSystem
	raag_data = SaveSystem.temp_raag_data
	module_data = SaveSystem.temp_module_data
	module_index = SaveSystem.temp_module_index
	
	# --- FIX: Simplified connection logic ---
	# There is only one global PitchDetector, so we only need one connection block.
	print("Trying to connect to PitchDetector...")
	var detector = get_node_or_null("/root/PitchDetector")
	if detector:
		if detector.is_initialized:
			connect_to_detector(detector)
		else:
			await detector.detector_initialized
			connect_to_detector(detector)
	else:
		print("ERROR: PitchDetector not found in Autoload!")
		instruction_label.text = "Error: Pitch Detector not found."
		is_calibrating = false
	
	skip_button.pressed.connect(_on_skip_pressed)
	skip_button.visible = SaveSystem.get_calibrated_f0() > 0
	
	# Make the calibration instructions clearer
	instruction_label.text = "Sing and hold a comfortable note\nfor 3 seconds to calibrate..."

func connect_to_detector(detector) -> bool:
	if not detector:
		return false
		
	print("Connecting to PitchDetector...")
	if detector.is_connected("pitch_detected", Callable(self, "_on_pitch_detected")):
		detector.pitch_detected.disconnect(_on_pitch_detected)
	
	detector.pitch_detected.connect(_on_pitch_detected)
	
	if detector.has_signal("note_detected"):
		if detector.is_connected("note_detected", Callable(self, "_on_note_detected")):
			detector.note_detected.disconnect(_on_note_detected)
		detector.note_detected.connect(_on_note_detected)
	
	detector_connected = true
	print("Successfully connected to PitchDetector")
	return true

func _exit_tree():
	# Disconnect from PitchDetector if it exists
	var detector = get_node_or_null("/root/PitchDetector")
	if detector and detector_connected:
		if detector.is_connected("pitch_detected", Callable(self, "_on_pitch_detected")):
			detector.pitch_detected.disconnect(_on_pitch_detected)
		if detector.has_signal("note_detected") and detector.is_connected("note_detected", Callable(self, "_on_note_detected")):
			detector.note_detected.disconnect(_on_note_detected)

func _process(delta):
	if is_calibrating:
		calibration_timer += delta
		progress_bar.value = (calibration_timer / calibration_duration) * 100
		
		# Update the waveform display
		if pitch_history.size() > 0:
			queue_redraw()
		
		if calibration_timer >= calibration_duration:
			finish_calibration()

func _draw():
	# Draw the waveform if we have a waveform_display
	if not waveform_display or pitch_history.size() == 0:
		return
	
	var rect = waveform_display.get_rect()
	var width = rect.size.x
	var height = rect.size.y
	var mid_y = height / 2
	
	var points = []
	for i in range(min(pitch_history.size(), MAX_HISTORY_SIZE)):
		var pitch = pitch_history[i]
		if pitch <= 0:
			continue
			
		var x = width - (i * (width / MAX_HISTORY_SIZE))
		var y = mid_y - (mid_y * (pitch / 500.0))  # Scale to fit in display
		points.append(Vector2(x, y))
	
	if points.size() >= 2:
		for i in range(1, points.size()):
			var start = waveform_display.global_position + points[i-1]
			var end = waveform_display.global_position + points[i]
			draw_line(start, end, Color(0, 1, 0.5), 2.0)

func _on_pitch_detected(frequency: float):
	# Add debugging output
	if Engine.get_frames_drawn() % 30 == 0:
		print("CalibrationScreen: Detected pitch: ", frequency, " Hz")
	
	if frequency > 0:
		current_pitch = frequency
		
		# Add to pitch history for visualization
		pitch_history.push_front(frequency)
		if pitch_history.size() > MAX_HISTORY_SIZE:
			pitch_history.pop_back()
		
		# Update the UI to show current pitch
		pitch_label.text = "Pitch: " + str(round(frequency)) + " Hz"
		
		# Calculate the note from the frequency
		calculate_note_from_frequency(frequency)
		
		if is_calibrating:
			# Visual feedback
			pitch_label.modulate = Color(0, 1, 0)
			
			# Store the sample for calibration
			pitch_samples.append(frequency)
			
			# Update instruction to show we're receiving input
			instruction_label.text = "Singing detected: " + current_note_name + str(current_octave) + "\nHold for " + str(round((calibration_duration - calibration_timer) * 10) / 10.0) + " seconds..."

	else:
		pitch_label.modulate = Color(1, 1, 1)

func _on_note_detected(note_name: String, octave: int, cents_off: float):
	current_note_name = note_name
	current_octave = octave
	
	# Update the UI
	note_label.text = "Note: " + note_name + str(octave)
	
	# Color based on pitch accuracy
	if abs(cents_off) < 15:
		note_label.modulate = Color(0, 1, 0)  # Perfect - green
	elif abs(cents_off) < 35:
		note_label.modulate = Color(1, 1, 0)  # Good - yellow
	else:
		note_label.modulate = Color(1, 0.5, 0)  # Off - orange

func calculate_note_from_frequency(frequency: float):
	# Calculate semitones from A4 (440Hz)
	var semitones = 12 * log(frequency / A4_FREQUENCY) / log(2)
	
	# Round to nearest semitone
	var rounded_semitones = round(semitones)
	
	# Calculate note index (A is 9 in our array)
	var note_index = posmod(int(9 + rounded_semitones), 12)
	
	# Calculate octave (A4 is our reference)
	var octave = 4 + floor((9 + rounded_semitones) / 12)
	
	current_note_name = NOTE_NAMES[note_index]
	current_octave = int(octave)
	
	# Update the UI
	note_label.text = "Note: " + current_note_name + str(current_octave)

func finish_calibration():
	is_calibrating = false
	var calibrated_f0 = 0.0
	
	if pitch_samples.size() > 10:
		# Sort the samples and take the median for stability
		pitch_samples.sort()
		var mid = floori(pitch_samples.size() / 2.0)
		if pitch_samples.size() % 2 == 0:
			calibrated_f0 = (pitch_samples[mid - 1] + pitch_samples[mid]) / 2.0
		else:
			calibrated_f0 = pitch_samples[mid]
			
		SaveSystem.set_calibrated_f0(calibrated_f0)
		instruction_label.text = "Calibration Complete!\nBase frequency (f0): " + str(round(calibrated_f0)) + " Hz\nDetected note: " + current_note_name + str(current_octave)
	else:
		instruction_label.text = "No sound detected. Using default calibration."
		calibrated_f0 = 130.0  # Default to a low C
		SaveSystem.set_calibrated_f0(calibrated_f0)

	await get_tree().create_timer(1.5).timeout
	start_game(calibrated_f0)

func _on_skip_pressed():
	is_calibrating = false
	var last_f0 = SaveSystem.get_calibrated_f0()
	if last_f0 <= 0:
		last_f0 = 130.0  # Default if no calibration exists
	start_game(last_f0)

func start_game(f0_value: float):
	# Use the SaveSystem to pass the new f0 value
	SaveSystem.temp_f0 = f0_value
	
	# Use Godot's safe scene-changing function.
	get_tree().change_scene_to_file(TrainingScenePath)
