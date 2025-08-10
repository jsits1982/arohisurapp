# Pitch Detector Native Libraries

## Option 1: Build the Libraries Yourself

### Prerequisites
- C++ compiler (GCC, Clang, or MSVC)
- CMake (3.10+)
- Godot GDNative/GDExtension headers
- [Aubio library](https://aubio.org/) for audio processing (optional but recommended)

### Building Steps

1. Clone the Godot C++ bindings:
```bash
git clone https://github.com/godotengine/godot-cpp
cd godot-cpp
git checkout 3.x # For Godot 3.x
# OR
git checkout master # For Godot 4.x
```

2. Build the C++ bindings:
```bash
scons platform=<platform> generate_bindings=yes target=release
# platform can be windows, linux, or osx
```

3. Create a CMakeLists.txt in your pitch detector source directory:
```cmake
cmake_minimum_required(VERSION 3.10)
project(pitchdetector)

# Set path to godot-cpp
set(GODOT_CPP_PATH "/path/to/godot-cpp")

# Include directories
include_directories(
    ${GODOT_CPP_PATH}/godot-headers
    ${GODOT_CPP_PATH}/include
    ${GODOT_CPP_PATH}/include/core
    ${GODOT_CPP_PATH}/include/gen
)

# Library directories
link_directories(${GODOT_CPP_PATH}/bin)

# Define source files
set(SOURCES
    pitch_detector.cpp
)

# Set platform-specific library name
if(WIN32)
    add_library(pitchdetector SHARED ${SOURCES})
    set_target_properties(pitchdetector PROPERTIES PREFIX "")
elseif(APPLE)
    add_library(pitchdetector SHARED ${SOURCES})
    set_target_properties(pitchdetector PROPERTIES PREFIX "lib")
else()
    add_library(pitchdetector SHARED ${SOURCES})
    set_target_properties(pitchdetector PROPERTIES PREFIX "lib")
endif()

# Link libraries
target_link_libraries(pitchdetector godot-cpp)
```

4. Configure and build:
```bash
mkdir build && cd build
cmake ..
cmake --build . --config Release
```

5. Copy the built library to the project:
```bash
# For macOS
cp libpitchdetector.dylib /Users/amritsar/src/godotprojects/testpitch/addons/pitch_detector/bin/

# For Windows
cp pitchdetector.dll /Users/amritsar/src/godotprojects/testpitch/addons/pitch_detector/bin/

# For Linux
cp libpitchdetector.so /Users/amritsar/src/godotprojects/testpitch/addons/pitch_detector/bin/
```

## Option 2: Use Pure GDScript Implementation

If building native libraries is challenging, you can create a pure GDScript implementation of pitch detection:

```gdscript
# /Users/amritsar/src/godotprojects/testpitch/addons/pitch_detector/pitch_detector_gdscript.gd
extends Node

signal pitch_detected(frequency)

var buffer_size = 1024
var sample_rate = 44100
var min_freq = 80.0
var max_freq = 1100.0
var confidence = 0.0

# YIN algorithm implementation in GDScript
func detect_pitch(audio_buffer):
    var yin_buffer = []
    yin_buffer.resize(buffer_size / 2)
    
    # Step 1: Autocorrelation
    for tau in range(yin_buffer.size()):
        yin_buffer[tau] = 0.0
        for j in range(yin_buffer.size()):
            var diff = audio_buffer[j] - audio_buffer[j + tau]
            yin_buffer[tau] += diff * diff
    
    # Step 2: Cumulative mean normalized difference
    var running_sum = 0.0
    yin_buffer[0] = 1.0
    for tau in range(1, yin_buffer.size()):
        running_sum += yin_buffer[tau]
        yin_buffer[tau] *= tau / running_sum
    
    # Step 3: Absolute threshold
    var tau_min = 0
    var threshold = 0.15
    for tau in range(2, yin_buffer.size()):
        if yin_buffer[tau] < threshold:
            if yin_buffer[tau] < yin_buffer[tau_min]:
                tau_min = tau
            break
        elif yin_buffer[tau] < yin_buffer[tau_min]:
            tau_min = tau
    
    # Calculate frequency
    var frequency = 0.0
    if tau_min != 0:
        frequency = sample_rate / tau_min
    
    # Store confidence
    confidence = 1.0 - yin_buffer[tau_min]
    
    # Frequency range check
    if frequency < min_freq or frequency > max_freq:
        return 0.0
    
    return frequency
```

## Option 3: Download Pre-built Libraries

For convenience, we provide pre-built libraries for common platforms:

1. Download the appropriate file for your platform from our releases:
   [https://github.com/yourusername/pitch-detector-godot/releases](https://github.com/yourusername/pitch-detector-godot/releases)

2. Place the downloaded file in:
   `/Users/amritsar/src/godotprojects/testpitch/addons/pitch_detector/bin/`

## Option 4: Use a Third-Party Audio Analysis Plugin

As an alternative, consider using an existing audio analysis plugin for Godot:

- [Godot Audio Analysis](https://github.com/dorasalt/godot-audio-analysis)
- [Godot Pitch Detector](https://github.com/kyzfrintin/Godot-Pitch-Detector)

These might provide pre-built binaries or easier implementation options.
