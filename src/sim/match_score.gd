class_name MatchScore
extends RefCounted
## Rally scoring: every rally is a point. Sets and the match follow from the points.

const NOBODY := -1

var points: Array[int] = [0, 0]
var sets: Array[int] = [0, 0]
var set_winner := NOBODY    ## set when a point ends the set, until start_next_set()
var match_winner := NOBODY


func add_point(team: int) -> void:
	points[team] += 1
	if points[team] < set_target() or points[team] - points[1 - team] < Rules.SET_MARGIN:
		return
	set_winner = team
	sets[team] += 1
	if sets[team] >= Rules.SETS_TO_WIN:
		match_winner = team


func start_next_set() -> void:
	points = [0, 0]
	set_winner = NOBODY


## Points needed in the set being played. The deciding one is shorter.
func set_target() -> int:
	var played: int = sets[0] + sets[1] - (1 if set_winner != NOBODY else 0)
	return Rules.LAST_SET_POINTS if played == 2 * (Rules.SETS_TO_WIN - 1) else Rules.SET_POINTS
