extends Node2D
## Game flow and HUD. Becomes the Match state machine in WP2.
## Waits for the first input, then the Feeder (temporary opponent) throws passes.

@onready var field: FieldView = $Field
@onready var label: Label = $HUD/Label

var sim := SimWorld.new()
var feeder := Feeder.new()
var human := HumanController.new()

var juggles := 0
var best := 0
var last_zone := "-"
var waiting := true
var feed_timer := -1.0  # < 0 means no feed pending

var _intents: Array = []


func _ready() -> void:
	sim.players.append(PlayerSim.new())
	sim.touched.connect(_on_touched)
	sim.ball_landed.connect(_on_ball_landed)
	feeder.rng.randomize()
	sim.rng.randomize()
	field.sim = sim
	label.add_theme_font_size_override("font_size", 22)
	_reset_ball()


## Park the ball on the far side and wait, so nothing moves until the player is ready.
func _reset_ball() -> void:
	sim.ball.pos = Vector3(5.0, 0.0, 2.0)
	sim.ball.vel = Vector3.ZERO
	sim.players[0].passe.reset()
	juggles = 0
	last_zone = "-"
	waiting = true
	feed_timer = -1.0
	_update_label()


func _physics_process(delta: float) -> void:
	var intent: PlayerIntent = human.read()
	_intents.resize(1)
	_intents[0] = intent

	if waiting:
		sim.players[0].step(intent, delta)
		if intent.has_input():
			waiting = false
			_feed()
			_update_label()
		return

	sim.step(delta, _intents)

	if feed_timer >= 0.0:
		feed_timer -= delta
		if feed_timer < 0.0:
			_feed()


func _feed() -> void:
	feed_timer = -1.0
	feeder.feed(sim.ball, sim.players[0].pos)


func _on_touched(player_index: int, zone: String) -> void:
	juggles += 1
	best = maxi(best, juggles)
	var passe: Passe = sim.players[player_index].passe
	last_zone = "%s  strength %d%%  position %d%%" % [zone,
			roundi(passe.last_strength * 100.0), roundi(passe.last_position * 100.0)]
	_update_label()


func _on_ball_landed() -> void:
	# landing on the far half is a passe over the net, not a dropped ball
	if sim.ball.pos.x <= 0.0:
		juggles = 0
	if feed_timer < 0.0:
		feed_timer = Rules.FEED_DELAY
	_update_label()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("reset_ball"):
		_reset_ball()


func _update_label() -> void:
	if waiting:
		label.text = "PRESS ANY CONTROL FOR THE FIRST BALL\nBEST  %d" % best
		return
	label.text = "TOUCHES  %d      BEST  %d      LAST  %s\nWASD move    SPACE jump    hold an ARROW to charge a passe that way, release at the ball    R reset" % [juggles, best, last_zone]
