extends Node2D
## v0.1 harness: wire the pieces up and count juggles. No rules, no AI, no scoring.

@onready var court: Node2D = $Court
@onready var ball: Node2D = $Ball
@onready var player: Node2D = $Player
@onready var label: Label = $HUD/Label

var juggles := 0
var best := 0
var last_zone := "-"
var waiting := true


func _ready() -> void:
	ball.court = court
	player.court = court
	label.add_theme_font_size_override("font_size", 22)
	_reset_ball()
	_update_label()


## Drop the ball straight onto the player — the first touch should be automatic,
## so the first thing you feel is contact, not a walk across the sand.
func _reset_ball() -> void:
	ball.pos = player.pos + Vector3(0.0, 0.0, 3.0)
	ball.vel = Vector3.ZERO
	juggles = 0
	last_zone = "-"
	waiting = true
	_update_label()


func touch_target() -> Vector3:
	var direction: Vector3 = player.aim()
	var reach: float = Rules.STEERED_TOUCH_REACH
	if direction.is_zero_approx():
		direction = Vector3.RIGHT
		reach = Rules.NEUTRAL_TOUCH_REACH

	return Vector3(player.pos.x + direction.x * reach,
			player.pos.y + direction.y * reach, 0.12)


func _physics_process(delta: float) -> void:
	player.tick(delta)

	# the ball hovers until the player makes their first input
	if waiting:
		if not player.aim().is_zero_approx() or Input.is_key_pressed(KEY_SPACE):
			waiting = false
			_update_label()
		return

	ball.tick(delta * Rules.BALL_TIME_SCALE)

	if player.cooldown <= 0.0:
		var c: Dictionary = player.contact(ball.pos)
		if c["hit"]:
			ball.launch_to(touch_target(), float(c["flight"]))
			player.cooldown = Rules.TOUCH_COOLDOWN
			juggles += 1
			best = maxi(best, juggles)
			last_zone = String(c["zone"])
			_update_label()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R:
			_reset_ball()


func _update_label() -> void:
	if waiting:
		label.text = "PRESS W A S D OR SPACE TO DROP THE BALL\nBEST  %d" % best
		return
	label.text = "JUGGLES  %d      BEST  %d      LAST TOUCH  %s\nWASD move    SPACE jump    hold a direction while touching to steer    R reset" % [juggles, best, last_zone]
