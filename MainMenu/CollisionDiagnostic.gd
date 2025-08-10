extends Node2D

var bird_scene = preload("res://MainMenu/Bird.tscn")
var note_scene = preload("res://MainMenu/Note.tscn")

var bird
var test_notes = []
var collisions_detected = 0

func _ready():
	# Setup UI
	var ui = CanvasLayer.new()
	add_child(ui)
	
	var container = VBoxContainer.new()
	container.position = Vector2(20, 20)
	ui.add_child(container)
	
	var title = Label.new()
	title.text = "Collision Diagnostic Tool"
	container.add_child(title)
	
	var status_label = Label.new()
	status_label.name = "StatusLabel"
	status_label.text = "Initializing..."
	container.add_child(status_label)
	
	var reset_button = Button.new()
	reset_button.text = "Reset Test"
	reset_button.pressed.connect(_on_reset_pressed)
	container.add_child(reset_button)
	
	# Setup test environment
	setup_test()

func setup_test():
	# Create bird
	bird = bird_scene.instantiate()
	bird.position = Vector2(200, 300)
	add_child(bird)
	
	# Connect to bird signals
	bird.note_entered.connect(_on_bird_note_entered)
	
	# Create test notes
	for i in range(5):
		var note = note_scene.instantiate()
		note.position = Vector2(400 + i * 100, 300)
		note.setup("Test" + str(i))
		add_child(note)
		test_notes.append(note)

func _process(_delta):
	# Make sure the node exists before accessing it
	var status_label = get_node_or_null("CanvasLayer/VBoxContainer/StatusLabel")
	if not status_label:
		print("Warning: StatusLabel not found")
		return
		
	status_label.text = "Collisions detected: " + str(collisions_detected) + "\n"
	status_label.text += "Bird position: " + str(bird.position) + "\n"
	
	# Move bird with arrow keys
	var move_speed = 5
	if Input.is_action_pressed("ui_right"):
		bird.position.x += move_speed
	if Input.is_action_pressed("ui_left"):
		bird.position.x -= move_speed
	if Input.is_action_pressed("ui_up"):
		bird.position.y -= move_speed
	if Input.is_action_pressed("ui_down"):
		bird.position.y += move_speed
	
	# Check for manual collision testing
	for note in test_notes:
		var distance = bird.position.distance_to(note.position)
		if distance < 50:
			status_label.text += "NEAR NOTE: " + str(note.position) + " Distance: " + str(distance) + "\n"

func _on_bird_note_entered(note):
	collisions_detected += 1
	print("Diagnostic: Bird collided with note!")

func _on_reset_pressed():
	# Remove all existing nodes
	for note in test_notes:
		note.queue_free()
	test_notes.clear()
	
	if bird:
		bird.queue_free()
	
	collisions_detected = 0
	setup_test()
