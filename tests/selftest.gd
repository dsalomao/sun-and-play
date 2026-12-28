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
	_test_neutral_passe()
	_test_passe_button()
	_test_passe_aim()
	_test_passe_strength()
	_test_passe_arrows()
	_test_chasing()
	_test_sim_world()
	_test_far_side()
	_test_serve()
	_test_computer_serve()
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
	for action in ["move_forward", "move_back", "move_left", "move_right", "jump", "reset_ball",
			"passe_forward", "passe_back", "passe_left", "passe_right"]:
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


func _press(aim := Vector2.ZERO) -> PlayerIntent:
	var intent := PlayerIntent.new()
	intent.passe = true
	intent.aim = aim
	return intent


func _let_go(aim := Vector2.ZERO) -> PlayerIntent:
	var intent := PlayerIntent.new()
	intent.aim = aim
	return intent


## Charge for `ticks` with the ball parked at `offset` from the player's chest, then
## release. Returns the world right after the release tick.
func _passe_world(ticks: int, aim: Vector2, offset := Vector3.ZERO) -> SimWorld:
	var world := _world_with_ball_overhead(Vector3(-5, 0, 0), 0)
	for i in range(ticks):
		world.ball.vel = Vector3.ZERO
		world.step(DT, [_press(aim)])
	world.ball.pos = world.players[0].pos + Vector3(0.0, 0.0, 1.15) + offset
	world.ball.vel = Vector3.ZERO
	world.step(DT, [_let_go(aim)])
	return world


## Where the ball lands, relative to the player.
func _landing_offset(world: SimWorld) -> Vector2:
	for i in range(240):
		world.ball.tick(DT)
		if world.ball.landed:
			break
	var d: Vector3 = world.ball.pos - world.players[0].pos
	return Vector2(d.x, d.y)


func _test_neutral_passe() -> void:
	print("--- passe with no direction ---")
	# centre, net and corners: drift is mirrored at the edges
	for spot: Vector3 in [Vector3(-3, 0, 0), Vector3(-0.05, 0, 0),
			Vector3(-8, -4, 0), Vector3(-8, 4, 0), Vector3(-0.05, 4, 0)]:
		var in_range := true
		var in_court := true
		var rng := RandomNumberGenerator.new()
		for seed_value in range(50):
			rng.seed = seed_value
			var target: Vector3 = Passe.target(spot, 1.0, Vector2.ZERO, 1.0, rng)
			var drift: float = Vector2(target.x - spot.x, target.y - spot.y).length()
			in_range = in_range and drift > Rules.NEUTRAL_DRIFT_MIN - 0.001 \
					and drift < Rules.NEUTRAL_DRIFT_MAX + 0.001
			in_court = in_court and target.x <= 0.0 and target.x >= -Rules.COURT_HALF_LENGTH \
					and absf(target.y) <= Rules.COURT_HALF_WIDTH
		_check(in_range, "drifts 1.0-1.8 m from %s" % spot)
		_check(in_court, "stays on our half from %s" % spot)


func _test_passe_button() -> void:
	print("--- passe button ---")
	var touches := [0]
	var count := func(_i: int, _zone: String) -> void: touches[0] += 1

	var idle_world := _world_with_ball_overhead(Vector3(-3, 0, 0), 0)
	idle_world.touched.connect(count)
	for i in range(180):
		idle_world.step(DT, [_let_go()])
	_check(touches[0] == 0, "no button, no touch")

	var held := _world_with_ball_overhead(Vector3(-3, 0, 0), 0)
	held.touched.connect(count)
	for i in range(180):
		held.step(DT, [_press()])
	_check(touches[0] == 0, "holding without releasing does not touch the ball")

	# release `early` ticks before the ball enters reach
	for case: Array in [[4, 1, "released just before the ball arrives still fires"],
			[20, 0, "released far too early misses"]]:
		touches[0] = 0
		var world := _world_with_ball_overhead(Vector3(-3, 0, 0), 0)
		world.touched.connect(count)
		var probe := BallSim.new()
		probe.pos = world.ball.pos
		var arrival := 0
		while not world.players[0].contact(probe.pos)["hit"]:
			probe.tick(DT)
			arrival += 1
		for i in range(120):
			var early: bool = i < arrival - int(case[0])
			world.step(DT, [_press() if early else _let_go()])
		_check(touches[0] == int(case[1]), "%s (touches %d)" % [case[2], touches[0]])

	var fired := _passe_world(30, Vector2(1, 0))
	_check(fired.players[0].passe.charge == 0.0 and not fired.players[0].passe.can_fire(),
			"a passe spends the charge")


func _test_passe_aim() -> void:
	print("--- passe direction ---")
	for aim: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1),
			Vector2(1, 1), Vector2(1, -1)]:
		var landed: Vector2 = _landing_offset(_passe_world(1, aim))
		_check(landed.normalized().dot(aim.normalized()) > 0.999, "lands toward %s" % aim)

	# the direction is read at the passe, not when the charge began, and running does not steer
	var world := _world_with_ball_overhead(Vector3(-5, 0, 0), 0)
	world.step(DT, [_press(Vector2(0, 1))])
	world.ball.pos = world.players[0].pos + Vector3(0.0, 0.0, 1.15)
	world.ball.vel = Vector3.ZERO
	var last := _let_go(Vector2(1, 0))
	last.move = Vector2(0, -1)
	world.step(DT, [last])
	_check(_landing_offset(world).normalized().x > 0.99, "arrows at the moment of the passe decide")

	# button released first, arrow let go a tick later, ball arrives after both
	world = _world_with_ball_overhead(Vector3(-5, 0, 0), 0)
	world.step(DT, [_press(Vector2(1, 0))])
	world.step(DT, [_let_go(Vector2(1, 0))])
	world.ball.pos = world.players[0].pos + Vector3(0.0, 0.0, 1.15)
	world.ball.vel = Vector3.ZERO
	world.step(DT, [_let_go()])
	_check(_landing_offset(world).x > 2.0, "arrow released with the button is remembered")


func _test_passe_strength() -> void:
	print("--- passe strength ---")
	var forward := Vector2(1, 0)
	var tap: float = _landing_offset(_passe_world(1, forward)).x
	var half: float = _landing_offset(_passe_world(24, forward)).x
	var full: float = _landing_offset(_passe_world(48, forward)).x
	var over: float = _landing_offset(_passe_world(120, forward)).x
	_check(absf(tap - Rules.PASSE_DISTANCE_MIN) < 0.3, "a tap is short (%.1f m)" % tap)
	_check(half > tap + 2.0 and full > half + 2.0, "longer hold, longer passe (%.1f, %.1f m)" % [half, full])
	_check(absf(full - Rules.PASSE_DISTANCE_MAX) < 0.3 and absf(over - full) < 0.1, "charge caps at full")

	var near := _passe_world(48, forward, Vector3(0.0, 0.2, 0.0)).players[0].passe
	var off := _passe_world(48, forward, Vector3(0.0, 0.475, 0.0)).players[0].passe
	var edge := _passe_world(48, forward, Vector3(0.0, 0.70, 0.0)).players[0].passe
	_check(near.last_strength > 0.99, "well positioned keeps the whole charge")
	_check(absf(off.last_strength - 0.5) < 0.05, "half off position keeps half (%.2f)" % off.last_strength)
	_check(edge.last_strength < 0.01, "at the edge of reach the charge is lost")


## The keyboard scheme, through HumanController: one entry in `script` per tick, each
## a list of arrows held. The ball sits on the player's chest from the last entry on.
func _arrow_landing(script: Array) -> Vector2:
	var world := _world_with_ball_overhead(Vector3(-5, 0, 0), 0)
	var human := HumanController.new()
	for i in range(script.size()):
		for action in ["passe_forward", "passe_back", "passe_left", "passe_right"]:
			if action in script[i]:
				Input.action_press(action)
			else:
				Input.action_release(action)
		world.ball.vel = Vector3.ZERO
		if i == script.size() - 1:
			world.ball.pos = world.players[0].pos + Vector3(0.0, 0.0, 1.15)
		world.step(DT, [human.read()])
	return _landing_offset(world)


func _held(arrows: Array, ticks: int) -> Array:
	var script: Array = []
	for i in range(ticks):
		script.append(arrows)
	return script


func _test_passe_arrows() -> void:
	print("--- arrows are the passe buttons ---")
	var up := ["passe_forward"]
	var up_right := ["passe_forward", "passe_right"]
	var tap: Vector2 = _arrow_landing(_held(up, 3) + [[]])
	var full: Vector2 = _arrow_landing(_held(up, 50) + [[]])
	_check(tap.x > 2.3 and tap.x < 3.2 and absf(tap.y) < 0.01, "tapping up is a short forward passe")
	_check(absf(full.x - Rules.PASSE_DISTANCE_MAX) < 0.3 and absf(full.y) < 0.01,
			"holding up is a long forward passe")
	var turned: Vector2 = _arrow_landing(_held(up, 30) + _held(["passe_left"], 10) + [[]])
	_check(turned.y < -4.9 and absf(turned.x) < 0.01, "last arrow held decides, charge carries over")  # clamped 1 m outside the line
	var diagonal: Vector2 = _arrow_landing(_held(up_right, 20) + _held(up, 3) + [[]])
	_check(absf(diagonal.x - diagonal.y) < 0.05, "arrows released 3 ticks apart stay diagonal")
	var straight: Vector2 = _arrow_landing(_held(up_right, 20) + _held(up, 10) + [[]])
	_check(absf(straight.y) < 0.01, "keeping one arrow held turns the passe straight")


## A player who simply runs under the ball at normal speed must be able to keep it up.
func _test_chasing() -> void:
	print("--- chasing the ball (60 s) ---")
	var world := _world_with_ball_overhead(Vector3(-3, 0, 0), 1)
	var streak := [0, 0]  # current, best
	world.touched.connect(func(_i: int, _zone: String) -> void:
		streak[0] += 1
		streak[1] = maxi(streak[1], streak[0]))
	world.ball_landed.connect(func() -> void: streak[0] = 0)
	var player: PlayerSim = world.players[0]
	for i in range(3600):
		var under := Vector3(world.ball.pos.x, world.ball.pos.y, player.pos.z)
		player.pos = player.pos.move_toward(under, Rules.PLAYER_SPEED * DT)
		# charge while the ball is up, let go as it drops to the head
		var ready: bool = world.ball.vel.z < 0.0 and world.ball.pos.z < 2.2
		world.step(DT, [_let_go() if ready else _press()])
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
	for i in range(9):  # TOUCH_COOLDOWN worth of ticks, mashing the button
		world.step(DT, [_press() if i % 2 == 0 else _let_go()])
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


## A player on the far half is the same player, turned around.
func _test_far_side() -> void:
	print("--- far side ---")
	var near := PlayerSim.new(1.0)
	var far := PlayerSim.new(-1.0)
	var intent := PlayerIntent.new()
	intent.move = Vector2(0.6, 0.8)
	for i in range(200):
		near.step(intent, DT)
		far.step(intent, DT)
	_check(far.pos.is_equal_approx(Vector3(-near.pos.x, -near.pos.y, near.pos.z)), "moves mirrored")
	_check(far.pos.x > 0.0, "stays on the far half")
	var there: Vector3 = Passe.target(Vector3(3, 0, 0), -1.0, Vector2(1, 0), 0.0, null)
	_check(there.x < 3.0, "its forward passe goes toward the net")


## One player with the ball in hand on the given side.
func _serve_world(facing: float) -> SimWorld:
	var world := SimWorld.new()
	world.players.append(PlayerSim.new(facing))
	world.begin_serve(0)
	return world


## Hold for `ticks`, release, and follow the serve. {landing, net_height}
func _serve_result(world: SimWorld, aim: Vector2, ticks: int) -> Dictionary:
	for i in range(ticks):
		world.step(DT, [_press(aim)])
	world.step(DT, [_let_go()])
	var net_height := -1.0
	for i in range(240):
		var before: float = world.ball.pos.x
		world.ball.tick(DT)
		if signf(before) != signf(world.ball.pos.x) and net_height < 0.0:
			net_height = world.ball.pos.z
		if world.ball.landed:
			break
	return {"landing": world.ball.pos, "net_height": net_height}


func _test_serve() -> void:
	print("--- saque ---")
	var forward := Vector2(1, 0)
	var world := _serve_world(1.0)
	var counts := [0, 0]
	world.served.connect(func(_i: int) -> void: counts[0] += 1)
	world.touched.connect(func(_i: int, _zone: String) -> void: counts[1] += 1)
	var run := _press(forward)
	run.move = Vector2(1.0, 1.0)
	for i in range(30):
		world.step(DT, [run])
	var server: PlayerSim = world.players[0]
	_check(server.pos.x == -Rules.COURT_HALF_LENGTH and server.pos.y > 1.0,
			"the server slides along the end line only")
	_check(world.ball.pos.distance_to(server.pos) < 0.6 and world.server == 0, "the ball stays in hand")
	world.step(DT, [_let_go()])
	_check(counts[0] == 1 and counts[1] == 0 and world.server == -1, "releasing serves, once")

	for facing: float in [1.0, -1.0]:
		var side: String = "near" if facing > 0.0 else "far"
		var tap: Dictionary = _serve_result(_serve_world(facing), forward, 1)
		var middle: Dictionary = _serve_result(_serve_world(facing), forward, 29)
		var full: Dictionary = _serve_result(_serve_world(facing), forward, 90)
		_check(tap["landing"].x * facing < 0.0, "%s: a tap falls short" % side)
		_check(middle["landing"].x * facing > 2.0 and middle["net_height"] > Rules.NET_HEIGHT,
				"%s: a medium saque clears the net" % side)
		_check(full["landing"].x * facing > 6.8 and full["landing"].x * facing < Rules.COURT_HALF_LENGTH,
				"%s: a full saque lands deep but in (%.1f)" % [side, full["landing"].x])
		_check(absf(full["landing"].y) < 0.01, "%s: straight ahead is straight" % side)
		var diagonal: Vector3 = _serve_result(_serve_world(facing), Vector2(1, 1), 29)["landing"]
		var sideways: Vector3 = _serve_result(_serve_world(facing), Vector2(0, 1), 29)["landing"]
		var left: Vector3 = _serve_result(_serve_world(facing), Vector2(1, -1), 29)["landing"]
		_check(diagonal.y * facing > 1.5 and sideways.y * facing > diagonal.y * facing + 1.0,
				"%s: diagonal is angled, sideways more" % side)
		_check(absf(left.y + diagonal.y) < 0.01, "%s: left mirrors right" % side)


func _test_computer_serve() -> void:
	print("--- computer saque (100 seeded) ---")
	var good := true
	var clears := true
	var spots: Array = []
	var strengths: Array = []
	for seed_value in range(100):
		var world := _serve_world(-1.0)
		var computer := ComputerServer.new()
		computer.rng.seed = seed_value
		computer.begin(world.players[0])
		var net_height := -1.0
		for i in range(400):
			var before: float = world.ball.pos.x
			world.step(DT, [computer.read(world.players[0], world.server == 0, DT)])
			if before > 0.0 and world.ball.pos.x <= 0.0:
				net_height = world.ball.pos.z
			if world.ball.landed:
				break
		var p: Vector3 = world.ball.pos
		good = good and world.ball.landed and p.x < -1.0 and p.x > -Rules.COURT_HALF_LENGTH \
				and absf(p.y) < Rules.COURT_HALF_WIDTH
		clears = clears and net_height > Rules.NET_HEIGHT
		spots.append(p.y)
		strengths.append(world.players[0].passe.last_strength)
	_check(good, "every saque lands in on our half")
	_check(clears, "every saque clears the net")
	_check(spots.max() - spots.min() > 4.0, "directions vary")
	_check(strengths.max() - strengths.min() > 0.3, "strengths vary (%.2f to %.2f)"
			% [strengths.min(), strengths.max()])


func _run_until(main: Node, done: Callable, limit := 600) -> bool:
	for i in range(limit):
		if done.call():
			return true
		main._physics_process(DT)
	return false


func _test_game_flow() -> void:
	print("--- game flow (main.gd) ---")
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	main.set_physics_process(false)  # stepped by hand below
	var sim: SimWorld = main.sim

	for i in range(120):
		main._physics_process(DT)
	_check(sim.server == main.HUMAN and sim.ball.vel == Vector3.ZERO, "starts on our saque and waits")

	Input.action_press("passe_forward")
	for i in range(29):
		main._physics_process(DT)
	Input.action_release("passe_forward")
	main._physics_process(DT)
	_check(sim.server == -1 and main.touches == 0, "arrow serves; a saque is not a touch")
	main.touches = 3
	_run_until(main, func() -> bool: return not sim.ball_live)
	_check(main.touches == 3 and main.next_server == main.HUMAN, "good on the far half: we serve again")
	_check(_run_until(main, func() -> bool: return sim.server == main.HUMAN), "our next saque starts")

	Input.action_press("passe_forward")
	main._physics_process(DT)
	Input.action_release("passe_forward")
	main._physics_process(DT)
	_run_until(main, func() -> bool: return not sim.ball_live)
	_check(main.touches == 0 and main.next_server == main.COMPUTER, "short saque: the computer serves")

	_check(_run_until(main, func() -> bool: return sim.server == main.COMPUTER), "computer gets the ball")
	_check(_run_until(main, func() -> bool: return sim.server == -1), "computer serves on its own")
	sim.players[main.HUMAN].pos = Vector3(-8, 4, 0)
	_run_until(main, func() -> bool: return not sim.ball_live)
	_check(main.next_server == main.COMPUTER, "not received: the computer serves again")

	for spot: Array in [[Vector3(7.9, 0, 0), true], [Vector3(9, 0, 0), false],
			[Vector3(3, 5, 0), false], [Vector3(-1, 0, 0), false]]:
		_check(main._good_on_far_half(spot[0]) == spot[1], "good at %s: %s" % spot)

	main._restart()
	_check(sim.server == main.HUMAN and main.touches == 0, "reset returns to our saque")
	main.queue_free()
