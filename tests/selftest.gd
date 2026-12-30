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
	_test_net()
	_test_net_fuzz()
	_test_landing_spot()
	_test_referee()
	_test_score()
	_test_match()
	_test_predict()
	_test_ai_judgement()
	_test_ai_receives()
	_test_ai_rallies()
	_test_game_flow()
	_test_serve_turns()
	_test_teammate()
	_test_claim()
	_test_pair_moves()
	_test_pairs()
	_test_with_person()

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
	for action in ["move_forward", "move_back", "move_left", "move_right", "jump", "reset_ball", "swap_player",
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
	var across := Vector2(0, 1)  # along the net, which would stop the middle one
	var tap: float = _landing_offset(_passe_world(1, across)).y
	var half: float = _landing_offset(_passe_world(24, across)).y
	var full: float = _landing_offset(_passe_world(48, across)).y
	var over: float = _landing_offset(_passe_world(120, across)).y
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
	_check(turned.y < -4.9 and absf(turned.x) < 0.01, "last arrow held decides, charge carries over")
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


## Fly a ball for up to 5 s, or until it lands. {crossed, wide, hit}
func _fly(pos: Vector3, vel: Vector3) -> Dictionary:
	var ball := BallSim.new()
	ball.pos = pos
	ball.vel = vel
	var seen := {"ball": ball, "crossed": false, "wide": false, "hit": false}
	for i in range(300):
		ball.tick(DT)
		seen["hit"] = seen["hit"] or ball.hit_net
		seen["crossed"] = seen["crossed"] or ball.crossed
		seen["wide"] = seen["wide"] or ball.crossed_wide
		if ball.landed:
			break
	return seen


func _test_net() -> void:
	print("--- net ---")
	for side: float in [1.0, -1.0]:
		var from: String = "near" if side > 0.0 else "far"
		var low: Dictionary = _fly(Vector3(-1.0 * side, 0, 1.0), Vector3(8 * side, 0, 2))
		_check(low["hit"] and not low["crossed"] and low["ball"].pos.x * side < 0.0,
				"%s: a low ball drops on its own side" % from)
		_check(absf(low["ball"].pos.x) < 2.0, "%s: and does not bounce far (%.2f m)" % [from, absf(low["ball"].pos.x)])
		var fast: Dictionary = _fly(Vector3(-1.0 * side, 0, 1.0), Vector3(200 * side, 0, 0))
		_check(fast["hit"] and not fast["crossed"], "%s: a very fast ball cannot skip through" % from)
		var high: Dictionary = _fly(Vector3(-1.0 * side, 0, 3.0), Vector3(8 * side, 0, 1))
		_check(high["crossed"] and not high["hit"] and not high["wide"], "%s: a high ball flies over" % from)
		var tape: Dictionary = _fly(Vector3(-0.8 * side, 0, Rules.NET_HEIGHT + 0.08), Vector3(8 * side, 0, 0.9))
		_check(tape["hit"] and tape["crossed"], "%s: clipping the tape can still go over" % from)
		var around: Dictionary = _fly(Vector3(-1.0 * side, 4.5, 1.0), Vector3(8 * side, 0, 2))
		_check(around["crossed"] and around["wide"] and not around["hit"], "%s: past the post is wide" % from)

	var world := SimWorld.new()
	world.players.append(PlayerSim.new())
	world.players[0].pos = Vector3(-0.05, 0, 0)
	_check(world.players[0].contact(Vector3(-0.2, 0, 1.15))["hit"], "ball on our side of the net can be played")
	_check(not world.players[0].contact(Vector3(0.2, 0, 1.15))["hit"], "ball beyond the net cannot")


## Whatever the shot, the ball never gets inside the net or crosses it below the top.
func _test_net_fuzz() -> void:
	print("--- net, 3000 random shots ---")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var deepest := 0.0
	var under := 0
	var stuck := 0
	var hits := 0
	for shot in range(3000):
		var ball := BallSim.new()
		ball.pos = Vector3(rng.randf_range(0.2, 3.0) * (1.0 if shot % 2 else -1.0),
				rng.randf_range(-3.0, 3.0), rng.randf_range(0.2, 3.5))
		ball.vel = Vector3(-signf(ball.pos.x) * rng.randf_range(0.0, 20.0),
				rng.randf_range(-1.0, 1.0), rng.randf_range(-8.0, 8.0))
		for i in range(300):
			ball.tick(DT)
			if absf(ball.pos.y) > Rules.COURT_HALF_WIDTH:
				break
			var edge := Vector2(ball.pos.x, maxf(ball.pos.z - Rules.NET_HEIGHT, 0.0))
			deepest = maxf(deepest, Rules.BALL_RADIUS - edge.length())
			if ball.crossed and ball.pos.z < Rules.NET_HEIGHT:
				under += 1
			if ball.hit_net:
				hits += 1
			if ball.landed:
				break
			if i == 299:
				stuck += 1
	_check(hits > 500, "plenty of them hit it (%d)" % hits)
	_check(deepest < 0.001, "never inside the net (deepest %.4f m)" % deepest)
	_check(under == 0, "never crosses below the top (%d)" % under)
	_check(stuck == 0, "never sits on the tape (%d)" % stuck)


func _test_landing_spot() -> void:
	print("--- landing spot ---")
	var exact := true
	for i in range(20):
		var ball := BallSim.new()
		ball.pos = Vector3(-7.0, 0.0, 1.0 + 0.013 * i)
		ball.launch_to(Vector3(7.0, 2.0, Rules.BALL_RADIUS), 1.3)
		var before := Vector3.ZERO
		var speed := Vector3.ZERO
		while not ball.landed:
			before = ball.pos
			speed = ball.vel
			ball.tick(DT)
		speed.z += Rules.GRAVITY * DT
		var t: float = (Rules.BALL_RADIUS - before.z) / speed.z
		exact = exact and t >= 0.0 and t <= DT and absf(ball.landing.z - Rules.BALL_RADIUS) < 0.0001 \
				and absf(ball.landing.x - before.x - speed.x * t) < 0.001
	_check(exact, "is where the ball met the sand, not where the tick ended")

	var out := BallSim.new()
	out.pos = Vector3(-2, 0, 1)
	out.launch_to(Vector3(-3, 9, 0.11), 1.3)
	while not out.landed:
		out.tick(DT)
	_check(out.landing.y > 8.5, "the ball is no longer held inside the world")
	var first: Vector3 = out.landing
	for i in range(120):
		out.tick(DT)
	_check(out.landing == first, "later bounces do not move the mark")


func _test_referee() -> void:
	print("--- referee ---")
	var ours := Vector3(-3, 0, 0)
	var theirs := Vector3(3, 0, 0)
	var behind := Vector3(9, 0, 0)
	# [events, winner, reason, serve fault]; an event is [method, argument]
	for case: Array in [
			[[["ball_served", 0], ["ball_crossed", false], ["ball_landed", theirs]], 0, "ace", false],
			[[["ball_served", 0], ["ball_landed", ours]], 1, "short", true],
			[[["ball_served", 0], ["ball_hit_net"], ["ball_landed", ours]], 1, "net", true],
			[[["ball_served", 0], ["ball_hit_net"], ["ball_crossed", false], ["ball_landed", theirs]], 0, "ace", false],
			[[["ball_served", 0], ["ball_crossed", false], ["ball_landed", behind]], 1, "out", true],
			[[["ball_served", 0], ["ball_crossed", true], ["ball_landed", theirs]], 1, "wide", true],
			[[["ball_served", 0], ["ball_touched", 0]], 1, "double", true],
			[[["ball_served", 1], ["ball_crossed", false], ["ball_landed", ours]], 1, "ace", false],
			[[["ball_served", 1], ["ball_landed", theirs]], 0, "short", true],
			[[["ball_served", 1], ["ball_crossed", false], ["ball_touched", 0], ["ball_landed", ours]], 1, "down", false],
			[[["ball_served", 1], ["ball_crossed", false], ["ball_touched", 0], ["ball_crossed", false],
					["ball_landed", theirs]], 0, "down", false],
			[[["ball_served", 1], ["ball_crossed", false], ["ball_touched", 0], ["ball_landed", Vector3(-3, 6, 0)]], 1, "out", false],
			[[["ball_served", 1], ["ball_crossed", false], ["ball_touched", 0], ["ball_hit_net"], ["ball_landed", ours]], 1, "net", false],
			[[["ball_served", 1], ["ball_hit_net"], ["ball_crossed", false], ["ball_touched", 0],
					["ball_landed", ours]], 1, "down", false]]:
		var referee := Referee.new()
		var story := ""
		for event: Array in case[0]:
			referee.callv(event[0], event.slice(1))
			story += event[0].trim_prefix("ball_") + (" %s, " % str(event.slice(1)))
		_check(referee.winner == case[1] and referee.reason == case[2] and referee.serve_fault == case[3],
				"%s-> %d, %s" % [story, case[1], case[2]])

	var decided := Referee.new()
	decided.ball_served(0)
	decided.ball_landed(theirs)
	decided.ball_landed(ours)
	decided.ball_crossed(true)
	decided.ball_touched(1)
	_check(decided.winner == 0 and decided.reason == "ace", "nothing changes a decided rally")

	for spot: Array in [[Vector3(7.9, 0, 0), true], [Vector3(8.1, 4.1, 0), true], [Vector3(8.2, 0, 0), false],
			[Vector3(-3, 4.2, 0), false], [Vector3(-8.05, -4, 0), true]]:
		_check(Referee.in_bounds(spot[0]) == spot[1], "in at %s: %s" % spot)


func _give(score: MatchScore, team: int, times: int) -> void:
	for i in range(times):
		score.add_point(team)


func _test_score() -> void:
	print("--- score ---")
	var score := MatchScore.new()
	_give(score, 0, 17)
	_give(score, 1, 17)
	_check(score.set_winner == -1, "17-17 goes on")
	_give(score, 0, 1)
	_check(score.set_winner == -1, "18-17 goes on: two clear points")
	_give(score, 0, 1)
	_check(score.set_winner == 0 and score.points == [19, 17] and score.sets == [1, 0], "19-17 wins the set")
	score.start_next_set()
	_check(score.points == [0, 0] and score.set_target() == 18, "second set is also to 18")
	_give(score, 1, 18)
	_check(score.set_winner == 1 and score.match_winner == -1, "18-0 wins it, one set each")
	score.start_next_set()
	_check(score.set_target() == 15, "the deciding set is to 15")
	_give(score, 1, 15)
	_check(score.match_winner == 1 and score.sets == [1, 2], "two sets win the match")


## A whole match with nobody touching the ball: both sides only serve.
func _test_match() -> void:
	print("--- whole match ---")
	var game := Match.new()
	var computer := ComputerServer.new()
	computer.rng.seed = 3
	var servers: Array = []
	game.serve_started.connect(func(i: int) -> void:
		servers.append([i, game.score.sets.duplicate(), game.score.points.duplicate()])
		if i == 1:
			computer.begin(game.world.players[1]))
	game.start()
	var hold := 0
	for tick in range(60 * 60 * 20):
		if game.state == Match.State.OVER:
			break
		# we serve well in the first set, too short in the others
		var ours: PlayerIntent = _let_go()
		hold = hold + 1 if game.world.server == 0 else 0
		if hold > 0 and hold <= (30 if game.score.sets == [0, 0] else 2):
			ours = _press(Vector2(1, 0))
		game.step(DT, [ours, computer.read(game.world.players[1], game.world.server == 1, DT)])
	_check(game.state == Match.State.OVER and game.score.match_winner == 1, "finishes")
	_check(game.score.sets == [1, 2] and game.score.points == [0, 15], "with the right score (%s %s)"
			% [game.score.sets, game.score.points])
	var openers: Array = servers.filter(func(s: Array) -> bool: return s[2] == [0, 0]).map(
			func(s: Array) -> int: return s[0])
	_check(openers == [0, 1, 0], "teams take turns opening a set (%s)" % str(openers))
	var before: int = servers.size()
	for i in range(600):
		game.step(DT, [_let_go(), _let_go()])
	_check(servers.size() == before, "nothing is served after the match")


func _test_predict() -> void:
	print("--- predicting the ball ---")
	var exact := true
	for vel: Vector3 in [Vector3(-6, 1, 8), Vector3(8, 0, 2), Vector3(0, 0, 0)]:  # the second hits the net
		var ball := BallSim.new()
		ball.pos = Vector3(-1.5, 0, 1.5)
		ball.vel = vel
		var path: PackedVector3Array = ball.predict(DT)
		_check(ball.pos == Vector3(-1.5, 0, 1.5) and ball.vel == vel, "leaves the ball alone")
		for p in path:
			exact = exact and not ball.landed
			ball.tick(DT)
			exact = exact and p.is_equal_approx(ball.pos)
		exact = exact and ball.landed
	_check(exact, "matches the real flight tick by tick until it lands")


## The computer at `spot` (as it sees it) and a ball played to `target` by the other side.
func _ai_world(facing: float, target: Vector3, last_player: int) -> SimWorld:
	var world := SimWorld.new()
	world.players.append(PlayerSim.new(facing))
	world.players.append(PlayerSim.new(-facing))
	world.players[0].pos = Vector3(-Rules.AI_HOME_X * facing, 0, 0)
	world.ball.pos = Vector3(4.0 * facing, 0, 1.2)
	world.ball.launch_to(target * Vector3(facing, facing, 1), 1.5)
	world.last_player = last_player
	return world


func _test_ai_judgement() -> void:
	print("--- computer: what to play ---")
	for facing: float in [1.0, -1.0]:
		var side: String = "near" if facing > 0.0 else "far"
		# [target, last player, touched?, what]
		for case: Array in [[Vector3(-5, 2, 0.12), 1, true, "plays a ball coming in"],
				[Vector3(-9.5, 0, 0.12), 1, false, "leaves a ball going long"],
				[Vector3(-4, 5.2, 0.12), 1, false, "leaves a ball going wide"],
				[Vector3(1.2, 0, 0.12), 1, false, "leaves a ball that stays on the other half"],
				[Vector3(-5, 2, 0.12), 0, false, "does not touch its own saque"]]:
			var touched := 0
			for seed_value in range(10):
				var world := _ai_world(facing, case[0], case[1])
				var ai := AiController.new(0)
				ai.rng.seed = seed_value
				var seen := [0]
				world.touched.connect(func(_i: int, _zone: String) -> void: seen[0] += 1)
				while not world.ball.landed and seen[0] == 0:
					world.step(DT, [ai.read(world, DT), _let_go()])
				touched += seen[0]
			_check(touched == (10 if case[2] else 0), "%s: %s (%d of 10)" % [side, case[3], touched])

	var slow := _ai_world(1.0, Vector3(-7, 3, 0.12), 1)
	var late := AiController.new(0)
	var still := 0
	while slow.players[0].pos.is_equal_approx(Vector3(-Rules.AI_HOME_X, 0, 0)):
		slow.step(DT, [late.read(slow, DT), _let_go()])
		still += 1
	_check(absf(still * DT - float(late.level["reaction"])) < 0.04, "needs its reaction time (%.2f s)" % (still * DT))


## The same 100 good saques for each level, received from the waiting position.
func _test_ai_receives() -> void:
	print("--- computer: receiving a saque ---")
	var returned := {}
	for level: String in Rules.AI_LEVELS:
		returned[level] = 0
		for seed_value in range(100):
			var world := SimWorld.new()
			world.players.append(PlayerSim.new(1.0))
			world.players.append(PlayerSim.new(-1.0))
			var server := AiController.new(0)
			var ai := AiController.new(1)
			server.rng.seed = seed_value
			ai.rng.seed = 1000 + seed_value
			ai.level = Rules.AI_LEVELS[level]
			var over := [0]
			world.ball_crossed.connect(func(wide: bool) -> void: over[0] += 100 if wide else 1)
			world.begin_serve(0)
			for i in range(600):
				# the server serves and then only watches
				var intent: PlayerIntent = server.read(world, DT) if world.server == 0 else _let_go()
				world.step(DT, [intent, ai.read(world, DT)])
				if world.ball.landed or over[0] >= 2:
					break
			if over[0] == 2:
				returned[level] += 1
	print("  returned over the net, of 100: ", returned)
	_check(returned["medium"] >= 60, "medium returns most saques")
	_check(returned["medium"] < 100, "but not all of them")
	_check(returned["hard"] > returned["easy"], "hard returns more than easy")


## Rallies between two computers: wins per side and how often the ball crossed the net.
func _ai_rallies(count: int, near: String, far: String) -> Dictionary:
	var result := {"wins": [0, 0], "crossings": [], "most_touches": 0, "legal": true}
	for seed_value in range(count):
		var game := Match.new()
		var ais: Array = [AiController.new(0), AiController.new(1)]
		ais[0].level = Rules.AI_LEVELS[near]
		ais[1].level = Rules.AI_LEVELS[far]
		var seen := {"crossings": 0, "last": -1, "touches": 0}
		for i in range(2):
			ais[i].rng.seed = seed_value * 2 + i
		game.world.ball_crossed.connect(func(_wide: bool) -> void:
			seen["crossings"] += 1
			seen["touches"] = 0)
		game.world.touched.connect(func(_i: int, _zone: String) -> void:
			seen["touches"] += 1
			result["most_touches"] = maxi(result["most_touches"], seen["touches"]))
		game.start()
		if seed_value % 2 == 1:
			game._begin_serve(1)
		for tick in range(60 * 60):
			if game.state == Match.State.POINT:
				break
			var intents: Array = [ais[0].read(game.world, DT), ais[1].read(game.world, DT)]
			for intent: PlayerIntent in intents:
				result["legal"] = result["legal"] and intent.move.length() <= 1.001
			game.step(DT, intents)
		if game.state == Match.State.POINT:
			result["wins"][game.referee.winner] += 1
		result["crossings"].append(seen["crossings"])
	result["crossings"].sort()
	return result


func _test_ai_rallies() -> void:
	print("--- computer against computer ---")
	var even: Dictionary = _ai_rallies(80, "medium", "medium")
	var long: int = even["crossings"].filter(func(c: int) -> bool: return c >= 4).size()
	_check(long >= 40, "most rallies cross the net 4+ times (%d of 80, median %d)" % [long, even["crossings"][40]])
	_check(even["wins"][0] >= 20 and even["wins"][1] >= 20, "both sides win and lose points %s" % str(even["wins"]))
	_check(even["most_touches"] <= Rules.AI_MAX_TOUCHES and even["most_touches"] > 1,
			"settles some balls, never more than 3 touches (%d)" % even["most_touches"])
	_check(even["legal"], "never runs faster than a player can")
	var uneven: Dictionary = _ai_rallies(60, "easy", "hard")
	_check(uneven["wins"][1] > uneven["wins"][0] * 2, "hard beats easy %s" % str(uneven["wins"]))


## They stand and watch: no ball is understood in time.
func _freeze_computers(main: Node) -> void:
	for index: int in main.computers:
		main.computers[index].level = main.computers[index].level.duplicate()
		main.computers[index].level["reaction"] = 99.0


func _run_until(main: Node, done: Callable, limit := 600) -> bool:
	for i in range(limit):
		if done.call():
			return true
		main._physics_process(DT)
	return false


func _hold_forward(main: Node, ticks: int) -> void:
	Input.action_press("passe_forward")
	for i in range(ticks):
		main._physics_process(DT)
	Input.action_release("passe_forward")
	main._physics_process(DT)


func _test_game_flow() -> void:
	print("--- game flow (main.gd) ---")
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	main.set_physics_process(false)  # stepped by hand below
	var game: Match = main.game
	var sim: SimWorld = game.world
	var decided := func() -> bool: return game.state == Match.State.POINT

	for i in range(120):
		main._physics_process(DT)
	_check(sim.server == main.HUMAN and sim.ball.vel == Vector3.ZERO, "starts on our saque and waits")

	_freeze_computers(main)  # it watches our saques go by in this test
	_hold_forward(main, 29)
	_check(sim.server == -1 and main.touches == 0, "arrow serves; a saque is not a touch")
	_run_until(main, decided)
	_check(game.score.points == [1, 0] and main.call_label.text.begins_with("ACE"), "good on the far half: our point")
	_check(not sim.ball_live, "nobody can play the ball after that")
	_check(_run_until(main, func() -> bool: return sim.server == main.HUMAN), "we serve again")
	_check(main.call_label.text == "", "the call is cleared")

	_hold_forward(main, 1)
	_run_until(main, decided)
	_check(game.score.points == [1, 1] and main.call_label.text.begins_with("SAQUE FAULT"),
			"short saque: the computer's point")

	_check(_run_until(main, func() -> bool: return sim.server == main.COMPUTER), "computer gets the ball")
	_check(_run_until(main, func() -> bool: return sim.server == -1), "computer serves on its own")
	# out of the way of the saque, whichever side it goes to
	sim.players[main.HUMAN].pos = Vector3(-8, -4 * signf(sim.ball.vel.y), 0)
	_run_until(main, decided)
	_check(game.score.points == [1, 2] and game.next_server == main.COMPUTER, "not received: it scores and serves again")

	main._restart()
	_check(sim.server == main.HUMAN and game.score.points == [0, 0], "R starts a new match on our saque")
	main.queue_free()


func _test_serve_turns() -> void:
	print("--- whose saque ---")
	var game := Match.new(2)
	var servers: Array = []
	game.serve_started.connect(func(i: int) -> void: servers.append(i))
	game.start()
	for team: int in [0, 1, 1, 0, 0, 1, 0]:
		game._begin_serve(team)
	_check(servers == [0, 0, 1, 1, 2, 2, 3, 0], "teammates take turns, the server keeps it while winning %s" % str(servers))


func _press_swap(main: Node) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_E
	event.pressed = true
	main._unhandled_input(event)


func _test_teammate() -> void:
	print("--- teammate and swap ---")
	var main: Node = load("res://main.tscn").instantiate()
	main.swappable = true
	add_child(main)
	main.set_physics_process(false)
	var game: Match = main.game
	var sim: SimWorld = game.world
	var me: PlayerSim = sim.players[main.HUMAN]
	var mate: PlayerSim = sim.players[main.TEAMMATE]
	_freeze_computers(main)
	main._physics_process(DT)
	_press_swap(main)
	main._physics_process(DT)
	_check(main.team.active == main.HUMAN, "no swap with our saque in hand")

	_hold_forward(main, 29)
	_press_swap(main)
	main._physics_process(DT)
	_check(main.team.active == main.TEAMMATE and main.field.active == main.TEAMMATE, "E swaps, and the ring follows")
	Input.action_press("move_forward")
	var x: float = mate.pos.x
	for i in range(20):
		main._physics_process(DT)
	Input.action_release("move_forward")
	_check(mate.pos.x > x + 1.0, "the keys now move the teammate")
	_press_swap(main)
	for i in range(75):
		main._physics_process(DT)
	_check(main.team.active == main.HUMAN, "E again swaps back")
	_check(Vector2(mate.pos.x, mate.pos.y).distance_to(TeamController.home(1)) < 0.05, "the one left alone goes back to wait")

	# a rally of our own: passe across to the teammate, swap, and send it over
	var zones: Array = []
	sim.touched.connect(func(i: int, _zone: String) -> void: zones.append(i))
	game.referee.ball_served(1)
	game.referee.ball_crossed(false)
	game.state = Match.State.RALLY
	sim.server = -1
	sim.ball_live = true
	me.pos = Vector3(-4.4, -2.0, 0.0)
	var hang := func(over: PlayerSim) -> void:
		sim.ball.pos = over.pos + Vector3(0.0, 0.0, 1.15)
		sim.ball.vel = Vector3.ZERO
	Input.action_press("passe_right")
	for i in range(11):
		hang.call(me)
		main._physics_process(DT)
	# still holding: a swap must drop this charge, not play it
	_press_swap(main)
	hang.call(me)
	main._physics_process(DT)
	_check(zones.is_empty() and not me.passe.can_fire() and me.passe.charge == 0.0, "swapping while charging does not play the ball")
	Input.action_release("passe_right")
	_press_swap(main)
	for i in range(12):  # let the teammate's own release run out
		hang.call(me)
		main._physics_process(DT)
	Input.action_press("passe_right")
	for i in range(11):
		hang.call(me)
		main._physics_process(DT)
	Input.action_release("passe_right")
	main._physics_process(DT)
	_check(zones == [main.HUMAN], "we play it")
	_press_swap(main)
	Input.action_press("passe_forward")
	var reached := _run_until(main, func() -> bool:
		return sim.ball.vel.z < 0.0 and mate.contact(sim.ball.pos)["hit"] and sim.ball.pos.z < 1.6)
	Input.action_release("passe_forward")
	_check(reached, "a passe across reaches the waiting teammate")
	main._physics_process(DT)
	_check(zones == [main.HUMAN, main.TEAMMATE], "after a swap the teammate plays it")
	_run_until(main, func() -> bool: return game.state == Match.State.POINT)
	_check(game.referee.winner == main.HUMAN and game.referee.reason == "down", "and wins the point (%s)" % game.referee.reason)
	main.queue_free()


func _pair_world() -> SimWorld:
	return Match.new(2).world


func _test_claim() -> void:
	print("--- who takes the ball ---")
	# [near player y, teammate y, landing y, last player, person, taker]; everyone 4.4 m from the net
	for case: Array in [[-2, 2, 1.5, 1, -1, 2, "nearest takes it"], [-2, 2, -1.5, 1, -1, 0, "on either side"],
			[-2, 2, -2, 0, -1, 2, "never the one who just played it"],
			[-2, 2, 0.1, 1, 0, 0, "a close one goes to the person"],
			[-2, 2, 1.5, 1, 0, 2, "but not one clearly the teammate's"]]:
		var world := _pair_world()
		world.players[0].pos = Vector3(-4.4, case[0], 0)
		world.players[2].pos = Vector3(-4.4, case[1], 0)
		world.ball.pos = Vector3(3, 0, 1)
		world.last_player = case[3]
		world.ball.launch_to(Vector3(-4.4, case[2], 0.12), 1.4)
		var claim := Claim.new(case[4])
		_check(claim.taker(world, 1.0, DT) == case[5], case[6])
		_check(Claim.new().taker(world, -1.0, DT) == Claim.NOBODY, "  and nobody on the other half")


func _test_pair_moves() -> void:
	print("--- teammate moves with you ---")
	var world := _pair_world()
	world.ball_live = false
	var me: PlayerSim = world.players[0]
	var mate: PlayerSim = world.players[2]
	me.pos = Vector3(-4.4, -2, 0)
	var ai := AiController.new(2, Claim.new(0))
	var run := func(move: Vector2, ticks: int) -> void:
		var intent := PlayerIntent.new()
		intent.move = move
		for i in range(ticks):
			world.step(DT, [intent, _let_go(), ai.read(world, DT), _let_go()])
	run.call(Vector2.ZERO, 60)
	var before: Vector3 = mate.pos
	run.call(Vector2(1, 0), 20)
	_check(absf(mate.pos.x - before.x - (20 * DT * Rules.PLAYER_SPEED)) < 0.2, "forward when you go forward")
	run.call(Vector2(0, -1), 20)
	_check(mate.pos.y < before.y - 1.2, "left when you go left (%.1f)" % mate.pos.y)
	run.call(Vector2(0, 1), 70)
	run.call(Vector2.ZERO, 90)
	_check(me.pos.y > 1.0 and mate.pos.y < 0.0, "covers the other side when you cross over")
	_check(mate.pos.distance_to(me.pos) > 2.5, "never on top of you")


## Two computers a side. How the ball is shared and how long rallies last.
func _test_pairs() -> void:
	print("--- two against two, all computers ---")
	var wins := [0, 0]
	var crossings: Array = []
	var twice := [0]
	var most := [0]
	var passes := [0]
	for seed_value in range(80):
		var game := Match.new(2)
		var world: SimWorld = game.world
		var claims := [Claim.new(), Claim.new()]
		var ais: Array = []
		for i in range(4):
			ais.append(AiController.new(i, claims[i % 2]))
			ais[i].rng.seed = seed_value * 4 + i
		var seen := {"last": -1, "crossed": 0}
		world.ball_crossed.connect(func(_wide: bool) -> void: seen["crossed"] += 1)
		world.touched.connect(func(i: int, _zone: String) -> void:
			if i == seen["last"]:
				twice[0] += 1
			elif seen["last"] >= 0 and i % 2 == seen["last"] % 2:
				passes[0] += 1
			seen["last"] = i
			most[0] = maxi(most[0], world.team_touches))
		game.start()
		if seed_value % 2 == 1:
			game._begin_serve(1)
		for tick in range(60 * 90):
			if game.state == Match.State.POINT:
				break
			game.step(DT, ais.map(func(ai: AiController) -> PlayerIntent: return ai.read(world, DT)))
		if game.state == Match.State.POINT:
			wins[game.referee.winner] += 1
		crossings.append(seen["crossed"])
	crossings.sort()
	print("  wins %s, median crossings %d, longest %d, passes %d" % [wins, crossings[40], crossings[-1], passes[0]])
	_check(wins[0] + wins[1] == 80, "every rally ends")
	_check(wins[0] >= 20 and wins[1] >= 20, "both sides win points")
	_check(crossings[40] >= 3, "a typical rally crosses the net 3+ times")
	_check(passes[0] > 80, "partners pass to each other")
	_check(twice[0] == 0 and most[0] <= 3, "nobody plays it twice in a row, 3 touches at most (%d)" % most[0])


## The real game with a person who stands on the left: the teammate still plays its share.
func _test_with_person() -> void:
	print("--- teammate next to a person ---")
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	main.set_physics_process(false)
	_check(not main.swappable, "swapping is off unless Rules says so")
	var game: Match = main.game
	var sim: SimWorld = game.world
	for index: int in main.computers:
		main.computers[index].rng.seed = 10 + index
	var touches := [0, 0, 0, 0]
	var called := [true]
	sim.touched.connect(func(i: int, _zone: String) -> void:
		touches[i] += 1
		if i == main.TEAMMATE:
			called[0] = called[0] and main.field.caller == main.TEAMMATE)
	_press_swap(main)
	for rally in range(20):
		game._begin_serve(1)
		sim.players[main.HUMAN].pos = Vector3(-4.4, -2, 0)
		_run_until(main, func() -> bool: return game.state == Match.State.POINT, 60 * 60)
	print("  touches per player: ", touches)
	_check(main.field.active == main.HUMAN and touches[main.HUMAN] == 0, "E does nothing and the keys stay with you")
	_check(touches[main.TEAMMATE] >= 5, "the teammate receives balls on its side")
	_check(called[0], "and always calls them")
	game._serving_team = 1
	game._server_of[0] = main.HUMAN
	game._begin_serve(0)
	_check(sim.server == main.TEAMMATE and _run_until(main, func() -> bool: return sim.server < 0),
			"it takes its own turn to serve")
	main.queue_free()
