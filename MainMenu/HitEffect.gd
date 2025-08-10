extends GPUParticles2D

func _ready():
	# Start emitting particles.
	emitting = true
	# Wait for the lifetime of the particles to pass, then free the node.
	# This prevents the scene from getting cluttered with old effects.
	await get_tree().create_timer(lifetime).timeout
	queue_free()
