extends Node2D
## Wires the controllers, the Match and the views together, and writes the HUD.

# teams, and the first player of each
const HUMAN := 0
const COMPUTER := 1
const TEAMMATE := 2
const COMPUTER_MATE := 3

const CALLS := {
	"ace": "ACE", "down": "BALL DOWN", "out": "OUT", "net": "NET", "short": "SHORT",
	"wide": "OUTSIDE THE POSTS", "double": "DOUBLE TOUCH",
}

@onready var field: FieldView = $Field
@onready var label: Label = $HUD/Label
@onready var help_label: Label = $HUD/Help  # at the bottom: the far player and the ball are at the top
@onready var score_label: Label = $HUD/Score
@onready var call_label: Label = $HUD/Call

var swappable := Rules.SWAPPABLE_PLAYERS  # set before entering the tree
var game := Match.new(2)
var computers := {}  # player index -> AiController

# ours: `team` when swappable, else `human` and an AiController in `computers`
var team := TeamController.new([HUMAN, TEAMMATE])
var human := HumanController.new()

var touches := 0  # ours, this rally
var best := 0
var last_shot := "-"

var _intents: Array = [null, null, null, null]


func _ready() -> void:
	game.world.touched.connect(_on_touched)
	game.world.served.connect(_on_served)
	game.serve_started.connect(_on_serve_started)
	game.rally_ended.connect(_on_rally_ended)
	var claim := Claim.new()
	computers[COMPUTER] = AiController.new(COMPUTER, claim)
	computers[COMPUTER_MATE] = AiController.new(COMPUTER_MATE, claim)
	if not swappable:
		computers[TEAMMATE] = AiController.new(TEAMMATE, Claim.new(HUMAN))
		computers[TEAMMATE].level = Rules.AI_LEVELS[Rules.TEAMMATE_LEVEL]
	for index: int in computers:
		computers[index].rng.randomize()
	game.world.rng.randomize()
	field.sim = game.world
	label.add_theme_font_size_override("font_size", 22)
	help_label.add_theme_font_size_override("font_size", 22)
	score_label.add_theme_font_size_override("font_size", 30)
	call_label.add_theme_font_size_override("font_size", 40)
	for each: Label in [label, help_label, score_label, call_label]:
		each.add_theme_color_override("font_outline_color", Color(0.1, 0.1, 0.15, 0.9))
		each.add_theme_constant_override("outline_size", 8)
	_restart()


func _restart() -> void:
	last_shot = "-"
	game.start()


func _physics_process(delta: float) -> void:
	if swappable:
		team.read(game.world, delta, _intents)
	else:
		_intents[HUMAN] = human.read()
	for index: int in computers:
		_intents[index] = computers[index].read(game.world, delta)
	field.active = team.active if swappable else HUMAN
	field.caller = TEAMMATE if not swappable and computers[TEAMMATE].has_ball() else -1
	game.step(delta, _intents)


func _on_serve_started(_index: int) -> void:
	touches = 0
	call_label.text = ""
	_update_hud()


func _on_served(player_index: int) -> void:
	last_shot = _describe("saque", player_index)
	_update_hud()


func _on_touched(player_index: int, zone: String) -> void:
	if player_index % 2 == HUMAN:
		touches += 1
		best = maxi(best, touches)
	last_shot = _describe(zone, player_index)
	_update_hud()


func _on_rally_ended(winner: int) -> void:
	call_label.text = _call_text(winner)
	_update_hud()


func _call_text(winner: int) -> String:
	var ours: bool = winner == HUMAN
	var why: String = CALLS[game.referee.reason]
	if game.referee.serve_fault:
		why = "SAQUE FAULT: " + why
	var what: String = "YOUR POINT" if ours else "COMPUTER'S POINT"
	if game.score.match_winner != MatchScore.NOBODY:
		what = ("YOU WIN THE MATCH" if ours else "THE COMPUTER WINS THE MATCH") + "    R to play again"
	elif game.score.set_winner != MatchScore.NOBODY:
		what = "YOU WIN THE SET" if ours else "THE COMPUTER WINS THE SET"
	return "%s\n%s" % [why, what]


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("reset_ball"):
		_restart()
	elif event.is_action_pressed("swap_player"):
		team.swap()


func _describe(what: String, player_index: int) -> String:
	var passe: Passe = game.world.players[player_index].passe
	return "%s  strength %d%%  position %d%%" % [what,
			roundi(passe.last_strength * 100.0), roundi(passe.last_position * 100.0)]


func _update_hud() -> void:
	var help := "WASD move%s    SPACE jump    hold an ARROW to charge a passe, release at the ball    R new match" \
			% ("    E swap player" if swappable else "")
	if game.world.server == HUMAN or (swappable and game.world.server == TEAMMATE):
		help = "YOUR SAQUE    A D choose the spot    hold an ARROW for direction and strength, release to serve"
	elif game.world.server == TEAMMATE:
		help = "YOUR TEAMMATE'S SAQUE    get into position"
	elif game.world.server >= 0:
		help = "COMPUTER'S SAQUE    get ready to receive"
	label.text = "TOUCHES  %d      BEST  %d      LAST  %s" % [touches, best, last_shot]
	help_label.text = help
	score_label.text = "YOU  %d\nCOMPUTER  %d" % [game.score.points[HUMAN], game.score.points[COMPUTER]]
	score_label.text += "\nSETS  %d - %d" % [game.score.sets[HUMAN], game.score.sets[COMPUTER]]
