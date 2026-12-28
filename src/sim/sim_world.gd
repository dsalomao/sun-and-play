class_name SimWorld
extends RefCounted
## One clock for the whole simulation: steps players, then the ball, then
## resolves passes (see Passe). No nodes, no Input — safe to run headless at any speed.

signal touched(player_index: int, zone: String)
signal ball_landed

var ball := BallSim.new()
var players: Array[PlayerSim] = []
var rng := RandomNumberGenerator.new()  # neutral-touch drift; seed it in tests


## `intents[i]` drives `players[i]`.
func step(delta: float, intents: Array) -> void:
	for i in players.size():
		players[i].step(intents[i], delta)
		players[i].passe.update(intents[i], delta)

	ball.tick(delta)
	if ball.landed:
		ball_landed.emit()

	for i in players.size():
		var player: PlayerSim = players[i]
		if player.cooldown > 0.0 or not player.passe.can_fire():
			continue
		var c: Dictionary = player.contact(ball.pos)
		if c["hit"]:
			ball.launch_to(player.passe.fire(player.pos, ball.pos, rng), float(c["flight"]))
			player.cooldown = Rules.TOUCH_COOLDOWN
			touched.emit(i, String(c["zone"]))
			return  # one touch per tick
