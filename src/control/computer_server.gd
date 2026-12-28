class_name ComputerServer
extends RefCounted
## The computer's saque: draws a direction and a strength at random, then charges and
## releases them through a PlayerIntent exactly as a human would. It only serves; it
## does not play the ball. The opponent AI (WP3) replaces it.

var rng := RandomNumberGenerator.new()

var _intent := PlayerIntent.new()
var _aim := Vector2.ZERO
var _strength := 0.0
var _wait := 0.0


## Draw the next serve.
func begin(server: PlayerSim) -> void:
	var wanted := Vector3(
			server.facing * rng.randf_range(Rules.COMPUTER_SERVE_X_MIN, Rules.COMPUTER_SERVE_X_MAX),
			rng.randf_range(-1.0, 1.0) * (Rules.COURT_HALF_WIDTH - 0.8), 0.0)
	var shot: Dictionary = Serve.solve(server.pos, server.facing, wanted)
	_aim = shot["aim"]
	_strength = shot["strength"]
	_wait = Rules.COMPUTER_SERVE_PAUSE


func read(server: PlayerSim, serving: bool, delta: float) -> PlayerIntent:
	_intent.aim = Vector2.ZERO
	_intent.passe = false
	if not serving:
		return _intent
	if _wait > 0.0:
		_wait -= delta
		return _intent
	_intent.aim = _aim
	_intent.passe = server.passe.charge < _strength or not server.passe.is_charging()
	return _intent
