extends Sprite2D

@export var duration := 0.35
@export var start_scale := 0.4
@export var end_scale := 1.3
@export var rotation_amount := 0.6
@export var fade_delay := 0.1
@export var fade_duration := 0.3

func _ready() -> void:
	var base_scale := scale
	scale = base_scale * start_scale
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale", base_scale * end_scale, duration)
	tween.tween_property(self, "rotation", rotation_amount, duration)
	tween.tween_property(self, "modulate:a", 0.0, fade_duration).set_delay(fade_delay)
	tween.chain().tween_callback(queue_free)
