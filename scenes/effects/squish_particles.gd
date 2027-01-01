extends CPUParticles2D


func setup(burst_color: Color, burst_amount: int = 10) -> void:
	color = burst_color
	amount = burst_amount
	one_shot = true
	restart()
	get_tree().create_timer(lifetime + 0.15).timeout.connect(queue_free)
