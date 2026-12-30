class_name Match
extends RefCounted
## The match: SERVE -> RALLY -> POINT -> SERVE ... -> OVER. Owns the world, the referee and
## the score, and decides who serves. No nodes, so a whole match can run in a test.
## Players 0 and 1 are one per team, and their teammates follow: the team is always index % 2.

signal serve_started(player_index: int)
signal rally_ended(winner: int)

enum State { SERVE, RALLY, POINT, OVER }

var world := SimWorld.new()
var referee := Referee.new()
var score := MatchScore.new()
var state := State.SERVE
var next_server := 0  ## a team, like every winner here

var _first_server := 0  # of the current set
var _pause := 0.0
var _serving_team := -1
var _server_of: Array[int] = [0, 1]  # the player whose turn it is, per team
var _has_served: Array[bool] = [false, false]


func _init(per_team := 1) -> void:
	world.players.append(PlayerSim.new(1.0))
	world.players.append(PlayerSim.new(-1.0))
	if per_team == 2:
		for side: float in [1.0, -1.0]:
			var mate := PlayerSim.new(side)
			mate.pos = Vector3(-Rules.TEAM_HOME_X, Rules.TEAM_HOME_Y, 0.0) * side
			world.players.append(mate)
	world.served.connect(_on_served)
	world.touched.connect(func(i: int, _zone: String) -> void:
		referee.ball_touched(Referee.team_of(world.players[i])))
	world.ball_hit_net.connect(referee.ball_hit_net)
	world.ball_crossed.connect(referee.ball_crossed)
	world.ball_landed.connect(func() -> void: referee.ball_landed(world.ball.landing))


## New match, our saque.
func start() -> void:
	score = MatchScore.new()
	_first_server = 0
	_serving_team = 0
	_server_of = [0, 1]
	_has_served = [false, false]
	for player in world.players:
		player.passe.reset()
	_begin_serve(0)


func step(delta: float, intents: Array) -> void:
	world.step(delta, intents)
	match state:
		State.RALLY:
			if referee.winner != Referee.NOBODY:
				_end_rally(referee.winner)
		State.POINT:
			_pause -= delta
			if _pause <= 0.0:
				if score.set_winner != MatchScore.NOBODY:
					score.start_next_set()
				_begin_serve(next_server)


## A player keeps serving while their team wins. When a team gets the serve back, it is the
## other player's turn.
func _begin_serve(team: int) -> void:
	state = State.SERVE
	if team != _serving_team:
		var partner: int = (_server_of[team] + 2) % 4
		if partner < world.players.size() and _has_served[team]:
			_server_of[team] = partner
	_serving_team = team
	_has_served[team] = true
	var index: int = _server_of[team]
	world.begin_serve(index)
	serve_started.emit(index)


func _on_served(index: int) -> void:
	state = State.RALLY
	referee.ball_served(Referee.team_of(world.players[index]))


func _end_rally(winner: int) -> void:
	world.ball_live = false
	score.add_point(winner)
	next_server = winner
	_pause = Rules.POINT_PAUSE
	state = State.POINT
	if score.match_winner != MatchScore.NOBODY:
		state = State.OVER
	elif score.set_winner != MatchScore.NOBODY:
		# the teams take turns serving first in a set
		_first_server = 1 - _first_server
		next_server = _first_server
		_pause = Rules.SET_PAUSE
	rally_ended.emit(winner)
