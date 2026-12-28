extends Node
## Headless self-test. Asserts, and exits non-zero on any failure.
## Run: godot_console --headless --path . res://tests/selftest.tscn
## Replaced by gdUnit4 in WP1 (docs/ARCHITECTURE.md).

const DT := 1.0 / 60.0

var failures := 0


func _check(ok: bool, what: String) -> void:
	if ok:
		print("  ok    ", what)
	else:
		failures += 1
		print("  FAIL  ", what)


func _ready() -> void:
	_test_scene()
	_test_input_map()
	_test_projection()
	_test_drop()
	_test_launch_accuracy()
	_test_neutral_touch()
	_test_chasing()
	_test_sim_world()
	_test_feeder()
	_test_game_flow()

	if failures > 0:
		print("SELFTEST FAILED: %d check(s)" % failures)
	else:
		print("SELFTEST OK")
	get_tree().quit(1 if failures > 0 else 0)


func _test_scene() -> void:
	print("--- scene ---")
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	main.set_physics_process(false)
	_check(main.get_node("Field").sim != null, "Field has the simulation attached")
	_check(main.get_node_or_null("Ball") == null, "no Ball node (sim is not a node)")
	main.queue_free()


func _test_input_map() -> void:
	print("--- input map ---")
	for action in ["move_forward", "move_back", "move_left", "move_right", "jump", "reset_ball"]:
		_check(InputMap.has_action(action), "action %s exists" % action)


func _test_projection() -> void:
	print("--- projection ---")
	var near: Vector2 = CourtProjection.project(Vector3(-8.0, 0.0, 0.0))
	var net: Vector2 = CourtProjection.project(Vector3.ZERO)
	_check(absf(near.y - 676.8) < 0.5, "near baseline y ~ 676.8 (got %.1f)" % near.y)
	_check(absf(net.x - 640.0) < 0.5, "net centred at x = 640 (got %.1f)" % net.x)
	_check(CourtProjection.project(Vector3(8.0, 0.0, 0.0)).y < net.y, "far baseline is above the net")


func _test_drop() -> void:
	print("--- drop test ---")
	var ball := BallSim.new()
	ball.pos = Vector3(-4.0, 0.0, 3.0)
	var min_z := 999.0
	var bounces := 0
	var landings := 0
	var prev_vz := 0.0
	var nan := false
	for i in range(600):
		ball.tick(DT)
		min_z = minf(min_z, ball.pos.z)
		if prev_vz < -0.5 and ball.vel.z > 0.5:
			bounces += 1
		if ball.landed:
			landings += 1
		prev_vz = ball.vel.z
		nan = nan or is_nan(ball.pos.x) or is_nan(ball.pos.z)
	_check(not nan, "no NaN")
	_check(min_z >= Rules.BALL_RADIUS - 0.0001, "never sinks into the sand")
	_check(absf(ball.pos.z - Rules.BALL_RADIUS) < 0.001, "comes to rest on the sand")
	_check(bounces >= 3, "bounces at least 3 times (got %d)" % bounces)
	_check(landings >= 3 and landings <= bounces + 2, "landed flag fires per arrival (got %d)" % landings)


func _test_launch_accuracy() -> void:
	print("--- launch_to accuracy ---")
	var ball := BallSim.new()
	ball.pos = Vector3(-4.0, 0.0, 1.0)
	var target := Vector3(-1.0, 1.0, 0.12)
	ball.launch_to(target, 1.4)
	for i in range(84):
		ball.tick(DT)
	var err: float = ball.pos.distance_to(target)
	_check(err < 0.02, "arrives within 2 cm (got %.1f cm)" % (err * 100.0))


func _world_with_ball_overhead(spot: Vector3, seed_value: int) -> SimWorld:
	var world := SimWorld.new()
	world.rng.seed = seed_value
	var player := PlayerSim.new()
	player.pos = spot
	world.players.append(player)
	world.ball.pos = spot + Vector3(0.0, 0.0, 3.2)
	return world


func _test_neutral_touch() -> void:
	print("--- neutral touch ---")
	var idle := PlayerIntent.new()
	# centre, net and corners: drift is mirrored at the edges
	for spot: Vector3 in [Vector3(-3, 0, 0), Vector3(-0.05, 0, 0),
			Vector3(-8, -4, 0), Vector3(-8, 4, 0), Vector3(-0.05, 4, 0)]:
		var in_range := true
		var in_court := true
		var one_touch := true
		for seed_value in range(50):
			var world := _world_with_ball_overhead(spot, seed_value)
			var target: Vector3 = world.touch_target(world.players[0], idle)
			var drift: float = Vector2(target.x - spot.x, target.y - spot.y).length()
			in_range = in_range and drift > Rules.NEUTRAL_DRIFT_MIN - 0.001 \
					and drift < Rules.NEUTRAL_DRIFT_MAX + 0.001
			in_court = in_court and target.x <= 0.0 and target.x >= -Rules.COURT_HALF_LENGTH \
					and absf(target.y) <= Rules.COURT_HALF_WIDTH
			var touches := [0]
			world.touched.connect(func(_i: int, _zone: String) -> void: touches[0] += 1)
			for i in range(180):
				world.step(DT, [idle])
			one_touch = one_touch and touches[0] == 1
		_check(in_range, "drifts 1.0-1.8 m from %s" % spot)
		_check(in_court, "stays on our half from %s" % spot)
		_check(one_touch, "standing still gets one touch at %s" % spot)

	var steered := PlayerIntent.new()
	steered.move = Vector2(0.0, 1.0)
	var aimed := _world_with_ball_overhead(Vector3(-3, 0, 0), 0)
	_check(aimed.touch_target(aimed.players[0], steered).is_equal_approx(
			Vector3(-3.0, Rules.STEERED_TOUCH_REACH, 0.12)), "a held direction is exact")


## A player who simply runs under the ball at normal speed must be able to keep it up.
func _test_chasing() -> void:
	print("--- chasing the ball (60 s) ---")
	var world := _world_with_ball_overhead(Vector3(-3, 0, 0), 1)
	var streak := [0, 0]  # current, best
	world.touched.connect(func(_i: int, _zone: String) -> void:
		streak[0] += 1
		streak[1] = maxi(streak[1], streak[0]))
	world.ball_landed.connect(func() -> void: streak[0] = 0)
	var idle := PlayerIntent.new()
	var player: PlayerSim = world.players[0]
	for i in range(3600):
		var under := Vector3(world.ball.pos.x, world.ball.pos.y, player.pos.z)
		player.pos = player.pos.move_toward(under, Rules.PLAYER_SPEED * DT)
		world.step(DT, [idle])
	_check(streak[1] >= 10, "sustains 10+ touches (got %d)" % streak[1])


func _test_sim_world() -> void:
	print("--- sim world ---")
	var world := SimWorld.new()
	world.players.append(PlayerSim.new())
	var counts := [0, 0]  # touches, landings
	world.touched.connect(func(_i: int, _zone: String) -> void: counts[0] += 1)
	world.ball_landed.connect(func() -> void: counts[1] += 1)

	var idle := PlayerIntent.new()
	world.ball.pos = world.players[0].pos + Vector3(0.0, 0.0, 1.15)
	for i in range(9):  # TOUCH_COOLDOWN worth of ticks
		world.step(DT, [idle])
	_check(counts[0] == 1, "ball on the player gives exactly one touch (got %d)" % counts[0])
	_check(Vector2(world.ball.vel.x, world.ball.vel.y).length() > 0.5, "the touch sends the ball away")

	var moving := PlayerIntent.new()
	moving.move = Vector2(0.0, 1.0)
	var y0: float = world.players[0].pos.y
	world.step(DT, [moving])
	_check(world.players[0].pos.y > y0, "intent moves the player")

	var drop := SimWorld.new()
	drop.players.append(PlayerSim.new())
	var landed := [0]
	drop.ball_landed.connect(func() -> void: landed[0] += 1)
	drop.ball.pos = Vector3(-7.0, 3.0, 2.0)  # well away from the player
	var reference := BallSim.new()
	reference.pos = drop.ball.pos
	var expected := 0
	for i in range(300):
		drop.step(DT, [idle])
		reference.tick(DT)
		if reference.landed:
			expected += 1
	_check(landed[0] == expected and expected > 0,
			"ball_landed matches ground arrivals (got %d, expected %d)" % [landed[0], expected])


func _test_feeder() -> void:
	print("--- feeder (50 seeded passes) ---")
	var feeder := Feeder.new()
	var receiver := Vector3(-3.0, 0.0, 0.0)
	var starts_far := true
	var clears_net := true
	var lands_near := true
	for seed_value in range(50):
		feeder.rng.seed = seed_value
		var ball := BallSim.new()
		feeder.feed(ball, receiver)
		starts_far = starts_far and ball.pos.x > 0.0
		var crossed := false
		for i in range(int(Rules.FEED_FLIGHT / DT)):
			var before: float = ball.pos.x
			ball.tick(DT)
			if not crossed and before > 0.0 and ball.pos.x <= 0.0:
				crossed = true
				clears_net = clears_net and ball.pos.z > Rules.NET_HEIGHT
		var flat := Vector2(ball.pos.x - receiver.x, ball.pos.y - receiver.y)
		lands_near = lands_near and ball.pos.x < 0.0 \
				and flat.length() < Rules.FEED_JITTER * 1.5 + 1.0
		clears_net = clears_net and crossed
	_check(starts_far, "every pass starts on the far half")
	_check(clears_net, "every pass clears the net")
	_check(lands_near, "every pass arrives near the receiver")


func _test_game_flow() -> void:
	print("--- game flow (main.gd, 20 s) ---")
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	main.set_physics_process(false)  # stepped by hand below

	var ball: BallSim = main.sim.ball
	_check(main.waiting, "starts waiting")
	main._physics_process(DT)
	_check(main.waiting and ball.vel == Vector3.ZERO, "ball stays parked with no input")

	Input.action_press("move_forward")
	main._physics_process(DT)
	_check(not main.waiting, "first input ends the wait")
	_check(ball.vel.length() > 1.0, "first input feeds a pass")
	Input.action_release("move_forward")

	var feeds := 0
	var nan := false
	var prev_vel: Vector3 = ball.vel
	for i in range(1200):
		main._physics_process(DT)
		# a feed is the only thing that puts the ball back on the far half mid-rally
		if ball.pos.z == 1.0 and ball.pos.x > 0.0 and prev_vel != ball.vel:
			feeds += 1
		prev_vel = ball.vel
		nan = nan or is_nan(ball.pos.x) or is_nan(ball.pos.z)
	_check(not nan, "no NaN over 20 s")
	_check(feeds >= 2, "ball is fed again after it dies (feeds: %d)" % feeds)

	main._reset_ball()
	_check(main.waiting and main.juggles == 0, "reset returns to waiting")
	main.queue_free()
