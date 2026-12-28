extends Node2D
## Game flow and HUD. Becomes the Match state machine in WP2.
## Saque -> rally -> the ball lands -> saque by the side that won it. No score yet.

const HUMAN := 0
const COMPUTER := 1

@onready var field: FieldView = $Field
@onready var label: Label = $HUD/Label

var sim := SimWorld.new()
var human := HumanController.new()
var computer := ComputerServer.new()

var touches := 0
var best := 0
var last_shot := "-"
var next_server := HUMAN
var serve_timer := -1.0  # < 0 means the rally is still on

var _intents: Array = [null, null]


func _ready() -> void:
	sim.players.append(PlayerSim.new(1.0))
	sim.players.append(PlayerSim.new(-1.0))
	sim.touched.connect(_on_touched)
	sim.served.connect(_on_served)
	sim.ball_landed.connect(_on_ball_landed)
	computer.rng.randomize()
	sim.rng.randomize()
	field.sim = sim
	label.add_theme_font_size_override("font_size", 22)
	_restart()


## Back to our own saque. Nothing moves until the player serves.
func _restart() -> void:
	touches = 0
	last_shot = "-"
	for player in sim.players:
		player.passe.reset()
	_begin_serve(HUMAN)


func _begin_serve(index: int) -> void:
	serve_timer = -1.0
	sim.begin_serve(index)
	if index == COMPUTER:
		computer.begin(sim.players[COMPUTER])
	_update_label()


func _physics_process(delta: float) -> void:
	_intents[HUMAN] = human.read()
	_intents[COMPUTER] = computer.read(sim.players[COMPUTER], sim.server == COMPUTER, delta)
	sim.step(delta, _intents)

	if serve_timer >= 0.0:
		serve_timer -= delta
		if serve_timer < 0.0:
			_begin_serve(next_server)


func _on_served(player_index: int) -> void:
	last_shot = _describe("saque", player_index)
	_update_label()


func _on_touched(player_index: int, zone: String) -> void:
	touches += 1
	best = maxi(best, touches)
	last_shot = _describe(zone, player_index)
	_update_label()


func _on_ball_landed() -> void:
	if not sim.ball_live:
		return  # still bouncing after the rally was decided
	sim.ball_live = false
	var won: bool = _good_on_far_half(sim.ball.pos)
	if not won:
		touches = 0
	next_server = HUMAN if won else COMPUTER
	serve_timer = Rules.SERVE_DELAY
	_update_label()


static func _good_on_far_half(p: Vector3) -> bool:
	return p.x > 0.0 and p.x <= Rules.COURT_HALF_LENGTH + Rules.BALL_RADIUS \
			and absf(p.y) <= Rules.COURT_HALF_WIDTH + Rules.BALL_RADIUS


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("reset_ball"):
		_restart()


func _describe(what: String, player_index: int) -> String:
	var passe: Passe = sim.players[player_index].passe
	return "%s  strength %d%%  position %d%%" % [what,
			roundi(passe.last_strength * 100.0), roundi(passe.last_position * 100.0)]


func _update_label() -> void:
	var help := "WASD move    SPACE jump    hold an ARROW to charge a passe that way, release at the ball    R reset"
	if sim.server == HUMAN:
		help = "YOUR SAQUE    A D choose the spot    hold an ARROW for direction and strength, release to serve"
	elif sim.server == COMPUTER:
		help = "COMPUTER'S SAQUE    get ready to receive"
	label.text = "TOUCHES  %d      BEST  %d      LAST  %s\n%s" % [touches, best, last_shot, help]
