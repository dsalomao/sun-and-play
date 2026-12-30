class_name SimWorld
extends RefCounted
## One clock for the whole simulation: steps players, then the ball, then
## resolves passes (see Passe). No nodes, no Input — safe to run headless at any speed.

signal touched(player_index: int, zone: String)
signal served(player_index: int)
signal ball_landed
signal ball_hit_net
signal ball_crossed(wide: bool)

var ball := BallSim.new()
var players: Array[PlayerSim] = []
var rng := RandomNumberGenerator.new()  # neutral-touch drift; seed it in tests

var server := -1       # index of the player about to serve, -1 during a rally
var last_player := -1  # who served or played the ball last
var team_touches := 0  # in a row by the team of last_player; a saque is not one
var ball_live := true  # false once a rally is decided: nobody can play the ball


## Put the ball in a player's hands. It stays there until they release a passe.
func begin_serve(index: int) -> void:
	server = index
	team_touches = 0
	ball_live = true
	var player: PlayerSim = players[index]
	player.passe.reset()
	player.pos = Serve.spot(0.0, player.facing)
	player.vz = 0.0
	_hold_ball(player)


## `intents[i]` drives `players[i]`.
func step(delta: float, intents: Array) -> void:
	for i in players.size():
		players[i].step(intents[i], delta)
		players[i].passe.update(intents[i], delta)

	if server >= 0:
		_step_serve()
		return

	ball.tick(delta)
	if ball.hit_net:
		ball_hit_net.emit()
	if ball.crossed:
		ball_crossed.emit(ball.crossed_wide)
	if ball.landed:
		ball_landed.emit()

	if not ball_live:
		return
	for i in players.size():
		var player: PlayerSim = players[i]
		if player.cooldown > 0.0 or not player.passe.can_fire():
			continue
		var c: Dictionary = player.contact(ball.pos)
		if c["hit"]:
			ball.launch_to(player.passe.fire(player.pos, player.facing, ball.pos, rng), float(c["flight"]))
			player.cooldown = Rules.TOUCH_COOLDOWN
			var same_team: bool = last_player >= 0 and players[last_player].facing == player.facing
			team_touches = team_touches + 1 if same_team else 1
			last_player = i
			touched.emit(i, String(c["zone"]))
			return  # one touch per tick


func _step_serve() -> void:
	var player: PlayerSim = players[server]
	player.pos.x = Serve.spot(0.0, player.facing).x  # only sideways along the end line
	player.pos.z = 0.0
	player.vz = 0.0
	_hold_ball(player)
	if not player.passe.can_fire():
		return
	ball.launch_to(player.passe.fire_serve(player.pos, player.facing), Rules.SERVE_FLIGHT)
	player.cooldown = Rules.TOUCH_COOLDOWN
	var index := server
	server = -1
	last_player = index
	served.emit(index)


func _hold_ball(player: PlayerSim) -> void:
	ball.pos = Serve.ball_spot(player.pos, player.facing)
	ball.vel = Vector3.ZERO
