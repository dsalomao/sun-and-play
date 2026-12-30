class_name AiController
extends RefCounted
## A computer player, opponent or teammate: SimWorld -> PlayerIntent. It has no powers a human lacks: it runs,
## charges and releases the same Passe, and pays for standing in the wrong place.
## Difficulty is a row of numbers in Rules.AI_LEVELS. Specs: docs/specs/opponent-ai.md
## and docs/specs/partner-ai.md for how a pair plays together.
##
## Once per course of the ball (see BallSim.course) it reads the flight and makes a plan:
## where to stand, when to play the ball and where to send it. Every tick it acts on that.
##
## Works on either half. Points called "seen" are as the player sees them, like an intent:
## x < 0 is their own half, the net is at 0 and the opponents are at x > 0.

var rng := RandomNumberGenerator.new()
var level: Dictionary = Rules.AI_LEVELS[Rules.AI_LEVEL]

var _index := 0
var _intent := PlayerIntent.new()
var _saque := ComputerServer.new()
var _serving := false

var _course := -1        # the ball.course already noticed
var _reaction := 0.0     # > 0: noticed but not understood yet
var _claim: Claim
var _side := 0.0         # across the court from the partner, +1 or -1; 0 = not chosen yet

# the plan
var _has_plan := false
var _stand := Vector2.ZERO    # seen
var _target := Vector2.ZERO   # seen
var _time_left := 0.0         # until the ball is to be played


## Two computers on one team must share a Claim; a teammate of a person gets Claim.new(person).
func _init(index: int, claim: Claim = null) -> void:
	_index = index
	_claim = claim if claim != null else Claim.new()
	_saque.rng = rng


## It is playing the ball: "mine!"
func has_ball() -> bool:
	return _has_plan


func read(world: SimWorld, delta: float) -> PlayerIntent:
	var me: PlayerSim = world.players[_index]
	_intent.move = Vector2.ZERO
	_intent.aim = Vector2.ZERO
	_intent.passe = false

	if world.server == _index:
		if not _serving:
			_saque.begin(me)
		_serving = true
		return _saque.read(me, true, delta)
	_serving = false

	if world.server >= 0 or not world.ball_live:
		_has_plan = false
		_course = world.ball.course
		_support(world, me, delta)
		return _intent

	_watch(world, me, delta)
	if not _has_plan:
		_support(world, me, delta)
		return _intent

	_time_left -= delta
	_run_to(me, _stand, delta)
	if _time_left < -Rules.PASSE_BUFFER:
		_has_plan = false  # missed it
		return _intent
	# Aim from where we really are. The charge runs until the moment of the passe, so it
	# has to start exactly as long before as the distance asks for.
	var way: Vector2 = _target - _seen(me, me.pos)
	_intent.aim = way.normalized()
	_intent.passe = _time_left > 0.0 \
			and (me.passe.is_charging() or _time_left <= _charge_for(way.length()) * Rules.PASSE_CHARGE_TIME)
	return _intent


## Notice a new course, and plan once the reaction time has passed.
func _watch(world: SimWorld, me: PlayerSim, delta: float) -> void:
	var ours: bool = world.last_player == _index
	if world.ball.course != _course:
		_course = world.ball.course
		_has_plan = false
		# no surprise in our own touch
		_reaction = 0.0 if ours and not world.ball.hit_net else float(level["reaction"])
	elif _reaction <= 0.0:
		return
	_reaction -= delta
	if _reaction <= 0.0:
		_reaction = 0.0
		_make_plan(world, me, delta)


func _make_plan(world: SimWorld, me: PlayerSim, delta: float) -> void:
	if _claim.taker(world, me.facing, delta) != _index:
		return
	var ours: bool = world.last_player >= 0 and world.players[world.last_player].facing == me.facing
	var touches: int = world.team_touches if ours else 0
	var path: PackedVector3Array = world.ball.predict(delta)
	var misread: Vector2 = _error(level["position"])
	var landing: Vector2 = _seen(me, path[path.size() - 1])
	if landing.x > 0.0:
		return  # not coming down on our side
	if ours and touches == 0:
		return  # our own saque fell short; playing it is a fault as well
	if touches >= Rules.AI_MAX_TOUCHES and _claim.human == Claim.NOBODY:
		return  # with a person it plays on: nobody calls the limit on them yet
	if not ours and _looks_out(landing + misread):
		return

	var options: Array = _contacts(path, me, delta)
	if options.is_empty():
		return
	var shot: Dictionary = {}
	var partner: int = Claim.partner_of(world, _index)
	if partner != Claim.NOBODY:
		var chance: float = [Rules.AI_PASS_FIRST, Rules.AI_PASS_SECOND, 0.0][mini(touches, 2)]
		if rng.randf() < chance:
			shot = _pass_to(options, _seen(me, world.players[partner].pos))
	elif touches == 0 and landing.x < -Rules.AI_CONTROL_DEPTH and rng.randf() < Rules.AI_CONTROL_CHANCE:
		shot = _control(options)
	if shot.is_empty():
		shot = _attack(options, world, me)
	if shot.is_empty() and touches < Rules.AI_MAX_TOUCHES - 1:
		shot = _control(options) if partner == Claim.NOBODY \
				else _pass_to(options, _seen(me, world.players[partner].pos))
	if shot.is_empty():  # nothing good left: as hard as possible over the middle
		shot = {"contact": options[-1], "target": Vector2(4.0, 0.0)}

	_has_plan = true
	_stand = _on_our_half(shot["contact"]["spot"] + misread)
	_target = shot["target"] + _error(level["target"])
	_time_left = shot["contact"]["time"]


## The moments at which this ball can be played, one per contact zone, highest first:
## {spot (seen), height, flight, time}. When none can be reached in time it still tries
## for the last one.
func _contacts(path: PackedVector3Array, me: PlayerSim, delta: float) -> Array:
	var all: Array = []
	var in_time: Array = []
	for zone: Dictionary in PlayerSim.ZONES:
		var i: int = path.size() - 1  # the last moment at which the ball is this high
		while i >= 0 and path[i].z < float(zone["offset"]):
			i -= 1
		if i < 0:
			continue
		var spot: Vector2 = _seen(me, path[i])
		if spot.x > -Rules.BALL_RADIUS:
			continue  # still beyond the net
		var contact := {"spot": spot, "height": path[i].z, "flight": zone["flight"], "time": (i + 1) * delta}
		all.append(contact)
		var run: float = spot.distance_to(_seen(me, me.pos)) - Rules.PASSE_SWEET_SPOT
		if run <= Rules.PLAYER_SPEED * float(level["speed"]) * float(contact["time"]):
			in_time.append(contact)
	return in_time if not in_time.is_empty() else all.slice(-1)


## The best of a few random shots over the net: the one that leaves the nearest opponent
## furthest from the ball. Empty when none of them would work.
func _attack(options: Array, world: SimWorld, me: PlayerSim) -> Dictionary:
	var best: Dictionary = {}
	var best_score := -INF
	var ideas := 0
	for i in range(40):
		if ideas == int(level["ideas"]):
			break
		var contact: Dictionary = options[rng.randi() % options.size()]
		var target := Vector2(rng.randf_range(1.8, Rules.COURT_HALF_LENGTH - 0.8),
				rng.randf_range(-1.0, 1.0) * (Rules.COURT_HALF_WIDTH - 0.7))
		if not _possible(contact, target) or not _clears_net(contact, target):
			continue
		ideas += 1
		var free := INF
		for player in world.players:
			if player.facing != me.facing:
				free = minf(free, _seen(me, player.pos).distance_to(target))
		var score: float = free - Rules.PLAYER_SPEED * float(contact["flight"])
		if score > best_score:
			best_score = score
			best = {"contact": contact, "target": target}
	return best


## Settle the ball: a high one to ourselves, nearer the net.
func _control(options: Array) -> Dictionary:
	for i in range(options.size() - 1, -1, -1):  # lowest first: feet send it highest
		var contact: Dictionary = options[i]
		var from: Vector2 = contact["spot"]
		var target := Vector2(minf(from.x + Rules.PASSE_DISTANCE_MIN + 0.3, -2.0), from.y * 0.6)
		if _possible(contact, target):
			return {"contact": contact, "target": target}
	return {}


## A ball the partner can play: the best of some random spots around a step ahead of them.
func _pass_to(options: Array, partner: Vector2) -> Dictionary:
	var ahead := Vector2(clampf(partner.x + 1.0, -5.0, -1.8), partner.y)
	var best: Dictionary = {}
	var best_miss := INF
	for i in range(40):
		var contact: Dictionary = options[rng.randi() % options.size()]
		var target := Vector2(rng.randf_range(-5.5, -1.8),
				rng.randf_range(-1.0, 1.0) * (Rules.COURT_HALF_WIDTH - 1.0))
		var miss: float = target.distance_to(ahead)
		if miss < best_miss and _possible(contact, target):
			best_miss = miss
			best = {"contact": contact, "target": target}
	return best


## Within the distances a passe can travel, with the time there is to charge it.
func _possible(contact: Dictionary, target: Vector2) -> bool:
	var way: float = contact["spot"].distance_to(target)
	return way >= Rules.PASSE_DISTANCE_MIN and way <= Rules.PASSE_DISTANCE_MAX \
			and _charge_for(way) * Rules.PASSE_CHARGE_TIME <= float(contact["time"])


func _clears_net(contact: Dictionary, target: Vector2) -> bool:
	var spot: Vector2 = contact["spot"]
	var from := Vector3(spot.x, spot.y, contact["height"])
	var flight: float = contact["flight"]
	var v: Vector3 = BallSim.launch_velocity(from, Vector3(target.x, target.y, 0.12), flight)
	# undo the drag to find when it is at x = 0
	var t: float = -log(1.0 + from.x * Rules.BALL_DRAG / v.x) / Rules.BALL_DRAG
	var height: float = from.z + v.z * t + 0.5 * Rules.GRAVITY * t * t
	return height > Rules.NET_HEIGHT + Rules.BALL_RADIUS + Rules.AI_NET_MARGIN


static func _charge_for(distance: float) -> float:
	return clampf(inverse_lerp(Rules.PASSE_DISTANCE_MIN, Rules.PASSE_DISTANCE_MAX, distance), 0.0, 1.0)


static func _looks_out(landing: Vector2) -> bool:
	return -landing.x > Rules.COURT_HALF_LENGTH + Rules.AI_LEAVE_MARGIN \
			or absf(landing.y) > Rules.COURT_HALF_WIDTH + Rules.AI_LEAVE_MARGIN


## Not playing the ball. A pair shifts together: next to a person always, next to a computer
## while that one is on the ball. Otherwise wait at home.
func _support(world: SimWorld, me: PlayerSim, delta: float) -> void:
	var partner: int = Claim.partner_of(world, _index)
	if partner == Claim.NOBODY:
		_run_to(me, Vector2(-Rules.AI_HOME_X, 0.0), delta)
		return
	var in_rally: bool = world.server < 0 and world.ball_live
	var follow: bool = partner != world.server if _claim.human == partner \
			else in_rally and _claim.taker(world, me.facing, delta) == partner
	if follow:
		# at a player's full speed, or it would trail behind instead of moving along
		_run_to(me, _beside(_seen(me, world.players[partner].pos), _seen(me, me.pos)), delta, 1.0)
	else:
		_run_to(me, TeamController.home(0 if _index < partner else 1), delta)


## The spot that mirrors the partner. It only changes sides once they are well across.
func _beside(partner: Vector2, here: Vector2) -> Vector2:
	if _side == 0.0:
		_side = 1.0 if here.y > partner.y else -1.0
	if partner.y * _side > Rules.PAIR_SWITCH_Y:
		_side = -_side
	return Vector2(clampf(partner.x, -Rules.PAIR_BACK_X, -Rules.PAIR_NET_X),
			clampf(partner.y + _side * Rules.PAIR_GAP, -Rules.PAIR_EDGE_Y, Rules.PAIR_EDGE_Y))


static func _on_our_half(p: Vector2) -> Vector2:
	return Vector2(clampf(p.x, -Rules.COURT_HALF_LENGTH, -0.05),
			clampf(p.y, -Rules.COURT_HALF_WIDTH, Rules.COURT_HALF_WIDTH))


static func _seen(me: PlayerSim, p: Vector3) -> Vector2:
	return Vector2(p.x, p.y) * me.facing


## A random miss of up to `size` metres.
func _error(size: float) -> Vector2:
	return Vector2.from_angle(rng.randf() * TAU) * size * sqrt(rng.randf())


## Full speed, easing into the last step so it stops on the spot instead of shaking.
func _run_to(me: PlayerSim, spot: Vector2, delta: float, speed := float(level["speed"])) -> void:
	var step: Vector2 = (spot - _seen(me, me.pos)) / (Rules.PLAYER_SPEED * delta)
	_intent.move = step.limit_length(speed)
