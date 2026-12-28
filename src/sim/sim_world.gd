class_name SimWorld
extends RefCounted
## One clock for the whole simulation: steps players, then the ball, then
## resolves touches. No nodes, no Input — safe to run headless at any speed.

signal touched(player_index: int, zone: String)
signal ball_landed

var ball := BallSim.new()
var players: Array[PlayerSim] = []
var rng := RandomNumberGenerator.new()  # neutral-touch drift; seed it in tests


## `intents[i]` drives `players[i]`.
func step(delta: float, intents: Array) -> void:
	for i in players.size():
		players[i].step(intents[i], delta)

	ball.tick(delta)
	if ball.landed:
		ball_landed.emit()

	for i in players.size():
		var player: PlayerSim = players[i]
		if player.cooldown > 0.0:
			continue
		var c: Dictionary = player.contact(ball.pos)
		if c["hit"]:
			ball.launch_to(touch_target(player, intents[i]), float(c["flight"]))
			player.cooldown = Rules.TOUCH_COOLDOWN
			touched.emit(i, String(c["zone"]))
			return  # one touch per tick


## Where a touch sends the ball: a held direction steers it exactly; with none it
## drifts a random step away, so keeping it up always takes aim or movement.
func touch_target(player: PlayerSim, intent: PlayerIntent) -> Vector3:
	var offset: Vector2 = intent.aim() * Rules.STEERED_TOUCH_REACH
	if offset.is_zero_approx():
		offset = _neutral_drift(player)
	return Vector3(player.pos.x + offset.x, player.pos.y + offset.y, 0.12)


## Mirrored where it would leave our half: stays reachable without shrinking back
## into the player's own contact reach.
func _neutral_drift(player: PlayerSim) -> Vector2:
	var distance: float = rng.randf_range(Rules.NEUTRAL_DRIFT_MIN, Rules.NEUTRAL_DRIFT_MAX)
	var drift: Vector2 = Vector2.from_angle(rng.randf() * TAU) * distance
	var x: float = player.pos.x + drift.x
	if x < -Rules.COURT_HALF_LENGTH or x > 0.0:
		drift.x = -drift.x
	if absf(player.pos.y + drift.y) > Rules.COURT_HALF_WIDTH:
		drift.y = -drift.y
	return drift
