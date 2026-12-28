class_name Match
extends RefCounted
## The match: SERVE -> RALLY -> POINT -> SERVE ... -> OVER. Owns the world, the referee and
## the score, and decides who serves. No nodes, so a whole match can run in a test.
## One player per team for now, so player index and team are the same number.

signal serve_started(player_index: int)
signal rally_ended(winner: int)

enum State { SERVE, RALLY, POINT, OVER }

var world := SimWorld.new()
var referee := Referee.new()
var score := MatchScore.new()
var state := State.SERVE
var next_server := 0

var _first_server := 0  # of the current set
var _pause := 0.0


func _init() -> void:
	world.players.append(PlayerSim.new(1.0))
	world.players.append(PlayerSim.new(-1.0))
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


func _begin_serve(index: int) -> void:
	state = State.SERVE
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
