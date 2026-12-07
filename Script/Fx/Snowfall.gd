extends CPUParticles2D

func _ready() -> void:
	if texture == null:
		emitting = false
