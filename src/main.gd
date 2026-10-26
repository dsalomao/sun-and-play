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
			var target: Vector3 = player.pos + player.aim() * 2.5
			target.z = 0.12
			ball.launch_to(target, float(c["flight"]))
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
	label.text = "JUGGLES  %d      BEST  %d      LAST TOUCH  %s\nWASD move    SPACE jump    hold a direction while touching to steer    R reset" % [juggles, best, last_zone]
