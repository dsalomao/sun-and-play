class_name TeamController
extends RefCounted
## One human playing a whole team: the keyboard drives the active player, and swap() hands it
## to the other one. Whoever is not active only walks back to their waiting spot and never
## plays the ball; a partner that thinks is WP4. Spec: docs/specs/teammate-swap.md

## Index in SimWorld.players of the one being controlled.
var active: int

var _members: Array[int]
var _human := HumanController.new()
var _swap_asked := false
var _waiting: Array[PlayerIntent] = []  # one per member, for when they are not active


func _init(members: Array[int]) -> void:
	_members = members
	active = members[0]
	for i in members:
		_waiting.append(PlayerIntent.new())


## Takes effect on the next read().
func swap() -> void:
	_swap_asked = true


## Fill `intents` for every member of the team.
func read(world: SimWorld, delta: float, intents: Array) -> void:
	var before: int = active
	if world.server in _members:
		active = world.server  # the saque belongs to whoever has the ball in hand
	elif _swap_asked:
		active = _members[(_members.find(active) + 1) % _members.size()]
	_swap_asked = false

	for slot in _members.size():
		var index: int = _members[slot]
		if index == active:
			continue
		var player: PlayerSim = world.players[index]
		var intent: PlayerIntent = _waiting[slot]
		# an arrow still held on a swap would otherwise count as let go, and play the ball
		intent.cancel = index == before and player.passe.is_charging()
		var way: Vector2 = home(slot) - Vector2(player.pos.x, player.pos.y) * player.facing
		intent.move = (way / (Rules.PLAYER_SPEED * delta)).limit_length(1.0)
		intents[index] = intent
	intents[active] = _human.read()


## Where a member waits, as the player sees it: side by side, each on their own half of the width.
static func home(slot: int) -> Vector2:
	return Vector2(-Rules.TEAM_HOME_X, Rules.TEAM_HOME_Y * (-1.0 if slot == 0 else 1.0))
