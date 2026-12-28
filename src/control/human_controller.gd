class_name HumanController
extends RefCounted
## Keyboard -> PlayerIntent, through InputMap actions only.
## The arrows are the passe buttons: holding one charges a passe in that direction,
## letting go plays the ball. To try a separate passe button, change only this file.

## Two fingers never let go on the same tick. For this many ticks after one arrow of a
## diagonal goes up the diagonal still counts, so diagonal passes do not turn straight.
const DIAGONAL_GRACE_TICKS := 5

var _intent := PlayerIntent.new()
var _diagonal := Vector2.ZERO
var _grace := 0


func read() -> PlayerIntent:
	# x = along the court (forward is toward the net), y = across
	_intent.move = Input.get_vector("move_back", "move_forward", "move_left", "move_right")
	_intent.jump = Input.is_action_pressed("jump")
	_intent.aim = _steady(Input.get_vector("passe_back", "passe_forward", "passe_left", "passe_right"))
	_intent.passe = not _intent.aim.is_zero_approx()
	return _intent


func _steady(aim: Vector2) -> Vector2:
	if aim.is_zero_approx():
		_grace = 0
		return aim
	if not is_zero_approx(aim.x) and not is_zero_approx(aim.y):
		_diagonal = aim
		_grace = DIAGONAL_GRACE_TICKS
		return aim
	if _grace > 0 and aim.dot(_diagonal) > 0.0:
		_grace -= 1
		return _diagonal
	return aim
