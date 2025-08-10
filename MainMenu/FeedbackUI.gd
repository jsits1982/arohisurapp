extends CanvasLayer

# Get references to the labels within this scene.
@onready var score_label = $FeedbackContainer/ScoreLabel
@onready var combo_label = $FeedbackContainer/ComboLabel
@onready var feedback_label = $FeedbackContainer/FeedbackLabel
@onready var note_display_label = $FeedbackContainer/NoteDisplayLabel

func _ready():
	# Ensure labels are clear at the start.
	feedback_label.text = ""
	update_score(0)
	update_combo(0)
	
	# Initialize note display if it exists
	if note_display_label:
		note_display_label.text = ""

# --- Public Functions ---
# These functions can be called from other scripts (like TrainingScreen).

func update_score(new_score: int):
	score_label.text = "Score: %d" % new_score

func update_combo(new_combo: int):
	combo_label.text = "Combo: x%d" % new_combo

func show_feedback(message: String, color: Color):
	feedback_label.text = message
	feedback_label.modulate = color
	feedback_label.show()
	
	# Create a tween to fade out the message.
	var tween = create_tween()
	tween.tween_property(feedback_label, "modulate:a", 0.0, 1.0).from(1.0).set_delay(0.5)
	tween.tween_callback(feedback_label.hide)

# New function to show current note information
func update_note_display(note_name: String, octave: int, cents_off: float):
	if not note_display_label:
		return
		
	var display_text = note_name + str(octave)
	
	# Add cents deviation if not exact
	if abs(cents_off) > 2.0:  # Only show if more than 2 cents off
		var sign = "+" if cents_off > 0 else ""
		display_text += " (" + sign + str(int(cents_off)) + "¢)"
	
	note_display_label.text = display_text
	
	# Color based on accuracy
	if abs(cents_off) < 15.0:
		note_display_label.modulate = Color.GREEN
	elif abs(cents_off) < 35.0:
		note_display_label.modulate = Color.YELLOW
	else:
		note_display_label.modulate = Color.ORANGE

