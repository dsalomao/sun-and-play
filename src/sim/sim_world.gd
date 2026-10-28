class_name SimWorld
extends RefCounted
## One clock for the whole simulation: steps players, then the ball, then
## resolves touches. No nodes, no Input — safe to run headless at any speed.

signal touched(player_index: int, zone: String)
signal ball_landed

var ball := BallSim.new()
var players: Array[PlayerSim] = []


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


## Where a touch sends the ball: held direction steers it, no direction drifts it
## toward the net so the next touch is easy to follow.
static func touch_target(player: PlayerSim, intent: PlayerIntent) -> Vector3:
	var direction: Vector2 = intent.aim()
	var reach: float = Rules.STEERED_TOUCH_REACH
	if direction.is_zero_approx():
		direction = Vector2.RIGHT
		reach = Rules.NEUTRAL_TOUCH_REACH
	return Vector3(player.pos.x + direction.x * reach,
			player.pos.y + direction.y * reach, 0.12)
