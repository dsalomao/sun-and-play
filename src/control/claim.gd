class_name Claim
extends RefCounted
## Who takes the ball. One per team, shared by its computers so that they agree: decided once
## per course of the ball, the moment it changes. Spec: docs/specs/partner-ai.md
##
## Whoever just played it leaves the next one to the partner, as the real rules demand (one
## player never touches twice in a row). Otherwise the nearest to where it lands takes it.

const NOBODY := -1

## The person on this team, or NOBODY. The computer yields to them when it is close.
var human := NOBODY

var _course := -1
var _taker := NOBODY


func _init(human_index := NOBODY) -> void:
	human = human_index


## Index of the player of `facing`'s team who takes this ball, NOBODY when it is not theirs.
func taker(world: SimWorld, facing: float, delta: float) -> int:
	if world.ball.course != _course:
		_course = world.ball.course
		_taker = _decide(world, facing, delta)
	return _taker


func _decide(world: SimWorld, facing: float, delta: float) -> int:
	var path: PackedVector3Array = world.ball.predict(delta)
	var landing: Vector3 = path[path.size() - 1]
	if landing.x * facing > 0.0:
		return NOBODY
	var best := NOBODY
	var best_distance := INF
	for i in world.players.size():
		var player: PlayerSim = world.players[i]
		if player.facing != facing:
			continue
		if i == world.last_player and partner_of(world, i) != NOBODY:
			continue
		var d: float = Vector2(landing.x - player.pos.x, landing.y - player.pos.y).length()
		if i == human:
			d -= Rules.TEAMMATE_YIELD
		if d < best_distance:
			best_distance = d
			best = i
	return best


static func partner_of(world: SimWorld, index: int) -> int:
	for i in world.players.size():
		if i != index and world.players[i].facing == world.players[index].facing:
			return i
	return NOBODY
