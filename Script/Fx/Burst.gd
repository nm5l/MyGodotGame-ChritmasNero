extends CPUParticles2D

@export var base_velocity_min := 60.0
@export var base_velocity_max := 180.0
@export var base_size_min := 0.25
@export var base_size_max := 0.6

func _ready() -> void:
	one_shot = true
	emitting = false
	finished.connect(queue_free)

func setup(tint: Color, count: int, velocity_scale: float, particle_size_scale: float) -> void:
	if texture == null:
		# 没有粒子贴图时不会发射，finished 也不会触发，直接回收避免节点堆积。
		queue_free()
		return
	self.amount = maxi(count, 1)
	color = tint
	initial_velocity_min = base_velocity_min * velocity_scale
	initial_velocity_max = base_velocity_max * velocity_scale
	scale_amount_min = base_size_min * particle_size_scale
	scale_amount_max = base_size_max * particle_size_scale
	emitting = true
