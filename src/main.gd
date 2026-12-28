extends Node2D
## v0.1 harness: wire the pieces up and count juggles. No rules, no AI, no scoring.

@onready var court: Node2D = $Court
@onready var ball: Node2D = $Ball
@onready var player: Node2D = $Player
@onready var label: Label = $HUD/Label

var juggles := 0
var best := 0
var last_zone := "-"


func _ready() -> void:
	ball.court = court
	player.court = court
	ball.landed.connect(_on_ball_landed)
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
	_update_label()


func _physics_process(delta: float) -> void:
	player.tick(delta)
	ball.tick(delta)

	if player.cooldown <= 0.0:
		var c: Dictionary = player.contact(ball.pos)
		if c["hit"]:
			ball.launch_to(_touch_target(), float(c["flight"]))
			player.cooldown = Rules.TOUCH_COOLDOWN
			juggles += 1
			best = maxi(best, juggles)
			last_zone = String(c["zone"])
			_update_label()


## Aimed touches go exactly where you point. Neutral ones drift a step or two away,
## so keeping the ball up always takes either aim or movement.
func _touch_target() -> Vector3:
	var offset: Vector3 = player.aim() * Rules.AIM_DISTANCE
	if offset.is_zero_approx():
		offset = _neutral_drift()
	var target: Vector3 = player.pos + offset
	target.z = 0.12
	return target


## Random step, mirrored where it would leave our half, so it stays reachable
## without shrinking back into the player's own reach.
func _neutral_drift() -> Vector3:
	var distance: float = randf_range(Rules.NEUTRAL_DRIFT_MIN, Rules.NEUTRAL_DRIFT_MAX)
	var drift: Vector3 = Vector3.RIGHT.rotated(Vector3.BACK, randf() * TAU) * distance
	var landing: Vector3 = player.pos + drift
	if landing.x < -Rules.COURT_HALF_LENGTH or landing.x > 0.0:
		drift.x = -drift.x
	if absf(landing.y) > Rules.COURT_HALF_WIDTH:
		drift.y = -drift.y
	return drift


func _on_ball_landed() -> void:
	if juggles == 0:
		return
	juggles = 0
	_update_label()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R:
			_reset_ball()


func _update_label() -> void:
	label.text = "JUGGLES  %d      BEST  %d      LAST TOUCH  %s\nWASD move    SPACE jump    hold a direction while touching to steer    R reset" % [juggles, best, last_zone]
