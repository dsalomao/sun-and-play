class_name PlayerSim
extends RefCounted
## One player. Contact is not a collision: it reports which zone was hit and how
## long the resulting arc should take, and SimWorld solves the launch.

# pos.x = along court, pos.y = across court, pos.z = height above sand
var pos := Vector3(-3.0, 0.0, 0.0)
## +1 plays our half and faces +x, -1 the far half. Intents are always as the player
## sees them, so controllers never care which side they are on.
var facing := 1.0
var vz := 0.0
var cooldown := 0.0
var passe := Passe.new()

# contact zones in metres above the sand
const ZONES := [
	{"name": "head", "offset": 1.72, "radius": 0.42, "flight": 1.05},
	{"name": "chest", "offset": 1.15, "radius": 0.48, "flight": 1.30},
	{"name": "feet", "offset": 0.30, "radius": 0.52, "flight": 1.60},
]


func _init(side := 1.0) -> void:
	facing = side
	pos.x *= side


func step(intent: PlayerIntent, delta: float) -> void:
	cooldown = maxf(cooldown - delta, 0.0)

	pos.x += intent.move.x * facing * Rules.PLAYER_SPEED * delta
	pos.y += intent.move.y * facing * Rules.PLAYER_SPEED * delta

	# stay on their own half
	pos.x = clampf(pos.x * facing, -Rules.COURT_HALF_LENGTH, -0.05) * facing
	pos.y = clampf(pos.y, -Rules.COURT_HALF_WIDTH, Rules.COURT_HALF_WIDTH)

	if intent.jump and pos.z <= 0.001 and vz <= 0.0:
		vz = Rules.PLAYER_JUMP
	vz += Rules.GRAVITY * delta
	pos.z += vz * delta
	if pos.z <= 0.0:
		pos.z = 0.0
		vz = 0.0


## Which contact zone, if any, can play the ball right now. Zones overlap, so the
## nearest one wins: the moment of the passe picks head, chest or feet.
func contact(ball_pos: Vector3) -> Dictionary:
	var best: Dictionary = {"hit": false, "zone": "", "flight": 0.0}
	if ball_pos.x * facing > 0.0:
		return best  # nobody reaches through the net
	var best_distance := INF
	for zone in ZONES:
		var center: Vector3 = pos + Vector3(0.0, 0.0, float(zone["offset"]))
		var reach: float = float(zone["radius"]) + Rules.BALL_RADIUS + Rules.PASSE_REACH_BONUS
		var d: float = ball_pos.distance_to(center)
		if d <= reach and d < best_distance:
			best_distance = d
			best = {"hit": true, "zone": zone["name"], "flight": float(zone["flight"])}
	return best
