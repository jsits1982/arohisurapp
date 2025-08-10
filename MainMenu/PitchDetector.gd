extends Node

# Signals
signal detector_initialized
signal pitch_detected(frequency)
signal note_detected(note_name, octave, cents_off)

@export var audio_bus_name: String = "MicInput"

var spectrum_analyzer_instance: AudioEffectSpectrumAnalyzerInstance
var audio_input_started: bool = false
var is_initialized = false

# Note names using standard Western notation
const NOTE_NAMES = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]

func _ready():
	# Wait for one frame to ensure the AudioServer is fully ready
	await get_tree().process_frame
	
	# Get the index of your audio bus
	var bus_index = AudioServer.get_bus_index(audio_bus_name)
	if bus_index == -1:
		print("Audio bus '%s' not found!" % audio_bus_name)
		emit_signal("detector_initialized") # Emit signal anyway so game doesn't hang
		return

	# Get the SpectrumAnalyzer instance from the bus
	for i in range(AudioServer.get_bus_effect_count(bus_index)):
		var effect = AudioServer.get_bus_effect(bus_index, i)
		if effect is AudioEffectSpectrumAnalyzer:
			spectrum_analyzer_instance = AudioServer.get_bus_effect_instance(bus_index, i) as AudioEffectSpectrumAnalyzerInstance
			break

	if not spectrum_analyzer_instance:
		print("AudioEffectSpectrumAnalyzer not found on bus '%s'!" % audio_bus_name)
		# Add a spectrum analyzer if one doesn't exist
		var spectrum_analyzer = AudioEffectSpectrumAnalyzer.new()
		spectrum_analyzer.buffer_length = 0.1  # 100ms buffer
		spectrum_analyzer.fft_size = AudioEffectSpectrumAnalyzer.FFT_SIZE_4096
		AudioServer.add_bus_effect(bus_index, spectrum_analyzer)
		spectrum_analyzer_instance = AudioServer.get_bus_effect_instance(bus_index, AudioServer.get_bus_effect_count(bus_index) - 1)

	audio_input_started = true
	is_initialized = true
	emit_signal("detector_initialized")

func _process(delta):
	if not audio_input_started or not spectrum_analyzer_instance:
		return

	# Define the frequency range for analysis
	var min_freq = 50.0  # Hz (low bass)
	var max_freq = 2000.0 # Hz (high treble)
	
	# Two-step approach: first coarse scan, then fine scan
	const COARSE_STEP = 50.0
	const FINE_STEP = 1.0
	
	# 1) Coarse scan
	var best_coarse_mag = 0.0
	var coarse_peak = min_freq
	for f in range(int(min_freq), int(max_freq), int(COARSE_STEP)):
		var mag = spectrum_analyzer_instance.get_magnitude_for_frequency_range(f, f + COARSE_STEP).length()
		if mag > best_coarse_mag:
			best_coarse_mag = mag
			coarse_peak = f
	
	# Skip if no significant audio detected
	if best_coarse_mag < 0.01:
		return
		
	# 2) Fine scan around the coarse peak
	var start_f = max(min_freq, coarse_peak - COARSE_STEP)
	var end_f = min(max_freq, coarse_peak + COARSE_STEP)
	var best_fine_mag = 0.0
	var detected_frequency = start_f
	
	for f in range(int(start_f), int(end_f), int(FINE_STEP)):
		var mag = spectrum_analyzer_instance.get_magnitude_for_frequency_range(f, f + FINE_STEP).length()
		if mag > best_fine_mag:
			best_fine_mag = mag
			detected_frequency = f + (FINE_STEP * 0.5)  # Midpoint of the range
	
	# Emit signals with detected pitch and note information
	emit_signal("pitch_detected", detected_frequency)
	var note_info = _frequency_to_note(detected_frequency)
	emit_signal("note_detected", note_info[0], note_info[1], note_info[2])
	
	print("Detected Frequency: %.2f Hz" % detected_frequency)
	print("Detected Note: %s%d (%.2f cents off)" % [note_info[0], note_info[1], note_info[2]])

# Convert frequency to musical note with cents deviation
func _frequency_to_note(freq: float) -> Array:
	if freq <= 0:
		return ["", -1, 0.0]
		
	# A4 is 440 Hz, calculate semitones from A4
	var midi_note_float = 12 * (log(freq / 440.0) / log(2.0)) + 69
	var note_index = int(round(midi_note_float))
	var cents_off = (midi_note_float - note_index) * 100.0
	
	var note_name = NOTE_NAMES[note_index % 12]
	var octave = int(note_index / 12) - 1
	
	return [note_name, octave, cents_off]
