extends Node
## Headless regression check. Exits 1 if any check fails.
## Run: godot --headless --path . res://tests/selftest.tscn

const DT := 1.0 / 60.0

var main: Node2D
var court: Node2D
var ball: Node2D
var player: Node2D
var failures := 0
var ball_draws := 0


func _ready() -> void:
	seed(1)
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.set_physics_process(false)  # we drive the simulation by hand
	court = main.get_node("Court")
	ball = main.get_node("Ball")
	player = main.get_node("Player")

	_test_projection()
	_test_drop()
	_test_launch_accuracy()
	_test_idle_does_not_juggle()
	_test_landing_resets_count()
	_test_chasing_sustains_juggle()
	await _test_ball_redraws()

	print("SELFTEST OK" if failures == 0 else "SELFTEST FAILED: %d" % failures)
	get_tree().quit(mini(failures, 1))


func _check(label: String, passed: bool, detail: Variant) -> void:
	print("%s  %s  (%s)" % ["ok  " if passed else "FAIL", label, detail])
	if not passed:
		failures += 1


func _test_projection() -> void:
	var screen := Rect2(Vector2.ZERO, Rules.VIEW_SIZE)
	for x: float in [-Rules.COURT_HALF_LENGTH, Rules.COURT_HALF_LENGTH]:
		for y: float in [-Rules.COURT_HALF_WIDTH, Rules.COURT_HALF_WIDTH]:
			var p: Vector2 = court.project(Vector3(x, y, 0.0))
			_check("court corner on screen", screen.has_point(p), p)


func _test_drop() -> void:
	ball.pos = Vector3(-4.0, 0.0, 3.0)
	ball.vel = Vector3.ZERO
	for i in range(600):
		ball.tick(DT)
	_check("dropped ball comes to rest",
			ball.pos.is_equal_approx(Vector3(-4.0, 0.0, Rules.BALL_RADIUS)), ball.pos)


func _test_launch_accuracy() -> void:
	var target := Vector3(-1.0, 1.0, 0.12)
	var flight := 1.4
	ball.pos = Vector3(-4.0, 0.0, 1.0)
	ball.launch_to(target, flight)
	for i in range(roundi(flight / DT)):
		ball.tick(DT)
	var error: float = ball.pos.distance_to(target)
	_check("launch_to lands within 2 cm", error < 0.02, error)


func _test_idle_does_not_juggle() -> void:
	# centre, net and corners: drift is mirrored at the edges
	for spot: Vector3 in [Vector3(-3, 0, 0), Vector3(-0.05, 0, 0),
			Vector3(-8, -4, 0), Vector3(-8, 4, 0), Vector3(-0.05, 4, 0)]:
		var worst := 0
		for attempt in range(50):
			player.pos = spot
			main._reset_ball()
			main.best = 0
			for i in range(180):
				main._physics_process(DT)
			worst = maxi(worst, main.best)
		_check("standing still gets one touch at %s" % spot, worst == 1, worst)


func _test_landing_resets_count() -> void:
	player.pos = Vector3(-3.0, 0.0, 0.0)
	main._reset_ball()
	main.juggles = 5
	ball.pos = Vector3(-7.0, 3.0, 2.0)
	for i in range(60):
		main._physics_process(DT)
	_check("landing resets the count", main.juggles == 0, main.juggles)


## A player who simply runs under the ball at normal speed must be able to keep it up.
func _test_chasing_sustains_juggle() -> void:
	player.pos = Vector3(-3.0, 0.0, 0.0)
	main._reset_ball()
	main.best = 0
	for i in range(3600):
		var under := Vector3(ball.pos.x, ball.pos.y, player.pos.z)
		player.pos = player.pos.move_toward(under, Rules.PLAYER_SPEED * DT)
		main._physics_process(DT)
	_check("chasing the ball sustains 10+", main.best >= 10, main.best)


func _test_ball_redraws() -> void:
	ball.draw.connect(func() -> void: ball_draws += 1)
	for i in range(10):
		ball.tick(DT)
		await get_tree().process_frame
	_check("ball redraws as it moves", ball_draws >= 9, ball_draws)
