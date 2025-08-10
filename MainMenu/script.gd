extends Node

@export var audio_bus_name: String = "MicInput" # Name of your audio bus 

var spectrum_analyzer_instance: AudioEffectSpectrumAnalyzerInstance
var audio_input_started: bool = false

func _ready():
	# Ensure audio input is enabled
 

	# Get the index of your audio bus
	var bus_index = AudioServer.get_bus_index(audio_bus_name)
	if bus_index == -1:
		print("Audio bus '%s' not found!" % audio_bus_name)
		return

	# Get the SpectrumAnalyzer instance from the bus
	for i in range(AudioServer.get_bus_effect_count(bus_index)):
		var effect = AudioServer.get_bus_effect(bus_index, i)
		if effect is AudioEffectSpectrumAnalyzer:
			spectrum_analyzer_instance = AudioServer.get_bus_effect_instance(bus_index, i) as AudioEffectSpectrumAnalyzerInstance
			break

	if not spectrum_analyzer_instance:
		print("AudioEffectSpectrumAnalyzer not found on bus '%s'!" % audio_bus_name)
		return

 
	# Start audio capture (if not already started by AudioStreamMicrophone autoplay)
	# If you're not using AudioStreamMicrophone, you might need to enable capture explicitly
	# AudioServer.set_bus_bypass_effects_enabled(bus_index, false) # Ensure effects are not bypassed

	audio_input_started = true

func _process(delta):
	if not audio_input_started or not spectrum_analyzer_instance:
		return

	# Define the frequency range for analysis (e.g., human vocal range)
	# You might want to adjust these based on what pitches you're trying to detect
	var min_freq = 50.0  # Hz (low bass)
	var max_freq = 2000.0 # Hz (high treble, enough for most vocals)
	var step_freq = 20.0 # How fine-grained your frequency steps are

	var max_magnitude = 0.0
	var detected_frequency = 0.0

	# Iterate through frequency ranges to find the one with the highest magnitude
	# This is a simple peak detection. More advanced algorithms exist for better accuracy.
	for freq_start in range(int(min_freq), int(max_freq), int(step_freq)):
		var freq_end = freq_start + step_freq
		var magnitude_vector = spectrum_analyzer_instance.get_magnitude_for_frequency_range(freq_start, freq_end)
		var magnitude = magnitude_vector.length() # Use the length of the vector for combined stereo magnitude

		if magnitude > max_magnitude:
			max_magnitude = magnitude
			detected_frequency = (freq_start + freq_end) / 2.0 # Midpoint of the range

	if max_magnitude > 0.01: # Threshold to avoid detecting silence as a pitch
		print("Detected Frequency: %.2f Hz (Magnitude: %.4f)" % [detected_frequency, max_magnitude])

		# Optional: Convert frequency to musical note
		var note_name = frequency_to_note(detected_frequency)
		if note_name:
			print("Detected Note: %s" % note_name)
	else:
		print("No significant audio detected.")

# Helper function to convert frequency to a musical note (simple example)
func frequency_to_note(frequency: float) -> String:
	# A4 is 440 Hz
	var a4_freq = 440.0
	var notes = ["S", "r", "R", "g", "G", "M", "m", "P", "d", "D", "n", "N"]

	# Calculate the number of semitones from A4
	var semitones_from_a4 = 12 * log(frequency / a4_freq) / log(2.0)
	var rounded_semitones = round(semitones_from_a4)

	# Calculate the octave
	var octave = floor((rounded_semitones + 9) / 12) + 4 # A4 is in octave 4, C4 is 9 semitones below A4

	# Calculate the note index within the octave
	var note_index = int(fmod(rounded_semitones + 9, 12)) # +9 to shift C to index 0

	if note_index < 0:
		note_index += 12 # Handle negative indices correctly

	return "%s%d" % [notes[note_index], octave]
