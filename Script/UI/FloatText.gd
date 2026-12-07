extends Label

@export var rise_distance := 42.0
@export var rise_time := 0.65
@export var fade_delay := 0.22
@export var fade_time := 0.45

func setup_float(text_value: String, tint: Color, start_position: Vector2) -> void:
	text = text_value
	add_theme_color_override("font_color", tint)
	position = start_position

func play() -> void:
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "position:y", position.y - rise_distance, rise_time)
	tween.tween_property(self, "modulate:a", 0.0, fade_time).set_delay(fade_delay)
	tween.chain().tween_callback(queue_free)
