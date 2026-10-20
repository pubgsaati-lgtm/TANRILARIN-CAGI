extends Node2D

var life

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if life == null: return
	var pulse := 0.6+sin(Time.get_ticks_msec()/240.0)*0.2
	for job in life.state.data.operations.values():
		if job.region != life.state.data.region_id or job.method == "follower" or job.stage not in ["preparation","effect"]: continue
		var center: Vector2 = life.game.player.position if job.stage == "preparation" else life.operations.destination(job)
		var harmful: bool = job.definition.operation in ["fire","nightmare"]
		var color := Color(0.9,0.12,0.2,pulse) if harmful else Color(0.4,0.8,1.0,pulse)
		draw_arc(center,34,0,TAU,48,color,2)
		draw_arc(center,43,0,TAU,48,Color(color,0.35),1)
		for index in range(6):
			var first := center+Vector2.from_angle(index*TAU/6)*34
			var second := center+Vector2.from_angle((index+2)*TAU/6)*34
			draw_line(first,second,color,1)
			draw_circle(first,3,color)
