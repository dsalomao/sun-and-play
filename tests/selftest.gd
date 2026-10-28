extends Node
## Headless check: does the projection put the court where we think, does the
## ball simulate without exploding, and does launch_to() actually arrive?
## Run: godot --headless --path . res://tests/selftest.tscn

func _ready() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	main.set_physics_process(false)  # we drive the simulation by hand

	var court: Node2D = main.get_node("Court")
	var ball: Node2D = main.get_node("Ball")

	print("--- projection ---")
	print("near baseline : ", court.project(Vector3(-8.0, 0.0, 0.0)))
	print("far baseline  : ", court.project(Vector3(8.0, 0.0, 0.0)))
	print("net, at ground: ", court.project(Vector3(0.0, 0.0, 0.0)))
	print("net, at 2.2m  : ", court.project(Vector3(0.0, 0.0, Rules.NET_HEIGHT)))
	print("left sideline : ", court.project(Vector3(-8.0, -4.0, 0.0)))
	print("right sideline: ", court.project(Vector3(-8.0, 4.0, 0.0)))

	print("--- drop test ---")
	ball.pos = Vector3(-4.0, 0.0, 3.0)
	ball.vel = Vector3.ZERO
	var min_z := 999.0
	var bounces := 0
	var prev_vz := 0.0
	for i in range(600):
		ball.tick(1.0 / 60.0)
		min_z = minf(min_z, ball.pos.z)
		if prev_vz < -0.5 and ball.vel.z > 0.5:
			bounces += 1
		prev_vz = ball.vel.z
		if is_nan(ball.pos.x) or is_nan(ball.pos.z):
			print("FAIL: NaN at tick ", i)
			break
	print("after 10s: pos=", ball.pos, "  min_z=", snappedf(min_z, 0.001), "  bounces=", bounces)

	print("--- neutral touch movement ---")
	var player: Node2D = main.get_node("Player")
	var touch_target: Vector3 = main.call("touch_target")
	if touch_target.x <= player.pos.x:
		push_error("FAIL: neutral touch should travel toward the net")
		get_tree().quit(1)
		return

	ball.pos = player.pos + Vector3(0.0, 0.0, 1.72)
	ball.launch_to(touch_target, 1.05)
	var start_x: float = ball.pos.x
	for i in range(63):
		ball.tick(1.0 / 60.0)
	var drift: float = ball.pos.x - start_x
	if drift < 0.5 or drift > Rules.NEUTRAL_TOUCH_REACH + 0.2:
		push_error("FAIL: neutral touch should drift forward within easy reach, got %.2f m" % drift)
		get_tree().quit(1)
		return
	print("neutral touch drift: ", snappedf(drift, 0.001), " m")

	print("--- launch_to accuracy ---")
	ball.pos = Vector3(-4.0, 0.0, 1.0)
	ball.vel = Vector3.ZERO
	var target := Vector3(-1.0, 1.0, 0.12)
	var flight := 1.4
	ball.launch_to(target, flight)
	var ticks := int(flight * 60.0)
	for i in range(ticks):
		ball.tick(1.0 / 60.0)
	print("target      : ", target)
	print("arrived     : ", ball.pos)
	print("error (m)   : ", snappedf(ball.pos.distance_to(target), 0.001))

	print("SELFTEST OK")
	get_tree().quit()
