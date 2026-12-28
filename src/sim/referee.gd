class_name Referee
extends RefCounted
## Decides who won a rally and why. Pure rules: it is told what happened (served, touched,
## net, crossed, landed) and knows nothing about physics, score or drawing.
## Spec: docs/specs/net-faults-scoring.md
##
## Team 0 plays our half (x < 0) and team 1 the far half.

const NOBODY := -1

var winner := NOBODY       ## NOBODY while the rally is on
## Why it ended: "ace" or "down" (landed in on the loser's half), "out", "net" (into the net
## and back down on the hitter's half), "short" (never reached the net), "wide" (crossed
## outside the posts) or "double" (the server's team touched its own saque).
var reason := ""
var serve_fault := false   ## the losing shot was the saque itself

var _last_team := NOBODY   # who played the ball last
var _is_serve := false     # nobody has touched the ball since the saque
var _crossed := false      # since the last touch
var _net := false          # since the last touch


static func team_of(player: PlayerSim) -> int:
	return 0 if player.facing > 0.0 else 1


static func team_at(p: Vector3) -> int:
	return 0 if p.x < 0.0 else 1


## A ball that touches any part of the line is in.
static func in_bounds(p: Vector3) -> bool:
	return absf(p.x) <= Rules.COURT_HALF_LENGTH + Rules.BALL_RADIUS \
			and absf(p.y) <= Rules.COURT_HALF_WIDTH + Rules.BALL_RADIUS


func ball_served(team: int) -> void:
	winner = NOBODY
	reason = ""
	serve_fault = false
	_new_shot(team)
	_is_serve = true


func ball_touched(team: int) -> void:
	if winner != NOBODY:
		return
	if _is_serve and team == _last_team and not _crossed:
		_lost_by(team, "double")
		return
	_new_shot(team)
	_is_serve = false


func ball_hit_net() -> void:
	_net = true


## `wide`: outside the posts, at any height.
func ball_crossed(wide: bool) -> void:
	if winner != NOBODY:
		return
	_crossed = true
	if wide:
		_lost_by(_last_team, "wide")


func ball_landed(p: Vector3) -> void:
	if winner != NOBODY:
		return  # still bouncing after the rally was decided
	var half: int = team_at(p)
	if half != _last_team and in_bounds(p):
		_lost_by(half, "ace" if _is_serve else "down")
	elif half == _last_team and _net:
		_lost_by(_last_team, "net")
	elif not in_bounds(p):
		_lost_by(_last_team, "out")
	else:
		_lost_by(_last_team, "short" if _is_serve else "down")


func _new_shot(team: int) -> void:
	_last_team = team
	_crossed = false
	_net = false


func _lost_by(team: int, why: String) -> void:
	winner = 1 - team
	reason = why
	serve_fault = _is_serve and team == _last_team
