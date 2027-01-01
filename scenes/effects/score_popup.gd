extends Node2D

@onready var label: Label = %Label


func setup(
	text: String,
	color: Color = Color.WHITE,
	font_size: int = 10,
	rise_distance: float = 24.0,
	duration: float = 0.65
) -> void:
	label.text = text
	label.modulate = color
	label.add_theme_font_size_override("font_size", font_size)

	scale = Vector2(0.7, 0.7)
	var move_tween := create_tween().set_parallel(true)
	move_tween.tween_property(self, "position:y", position.y - rise_distance, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	move_tween.tween_property(label, "modulate:a", 0.0, duration * 0.45).set_delay(duration * 0.55)

	var scale_tween := create_tween()
	scale_tween.tween_property(self, "scale", Vector2(1.15, 1.15), 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	scale_tween.tween_property(self, "scale", Vector2.ONE, 0.08)

	get_tree().create_timer(duration + 0.05).timeout.connect(queue_free)
