extends Node

var mic_recording: AudioStreamMicrophone
var audio_stream_player: AudioStreamPlayer
var spectrum: AudioEffectSpectrumAnalyzer
var bus_index: int
var pitch_detector: PitchDetector

func _ready():
    # Initialize microphone
    mic_recording = AudioStreamMicrophone.new()
    audio_stream_player = AudioStreamPlayer.new()
    audio_stream_player.stream = mic_recording
    add_child(audio_stream_player)
    
    # Create a new audio bus for microphone input
    bus_index = AudioServer.bus_count
    AudioServer.add_bus(bus_index)
    AudioServer.set_bus_name(bus_index, "Microphone")
    AudioServer.set_bus_send(bus_index, "Master")
    
    # Add spectrum analyzer to the bus
    spectrum = AudioEffectSpectrumAnalyzer.new()
    spectrum.buffer_length = 0.1  # 100ms buffer
    spectrum.tap_back_pos = 0.1
    AudioServer.add_bus_effect(bus_index, spectrum)
    
    # Set the audio stream player to use the microphone bus
    audio_stream_player.bus = "Microphone"
    audio_stream_player.play()
    
    # Initialize pitch detector
    pitch_detector = PitchDetector.new()
    pitch_detector.set_sample_rate(AudioServer.get_mix_rate())
    pitch_detector.set_buffer_size(1024)

func _process(_delta):
    var buffer = get_audio_buffer()
    if buffer.size() > 0:
        var pitch = pitch_detector.detect_pitch(buffer)
        if pitch > 0:
            print("Detected pitch: %.2f Hz" % pitch)

func get_audio_buffer() -> PackedFloat32Array:
    # Get audio data from the spectrum analyzer
    var magnitude = AudioServer.get_bus_effect_instance(bus_index, 0)
    var freq_arr = PackedFloat32Array()
    
    # Get 1024 samples for pitch analysis
    for i in range(1024):
        var mag = magnitude.get_magnitude_for_frequency_range(20.0, 20000.0).length()
        freq_arr.push_back(mag)
    
    return freq_arr
