class_name PlayerSim
extends RefCounted
## One player. Contact is not a collision: it reports which zone was hit and how
## long the resulting arc should take, and SimWorld solves the launch.

# pos.x = along court, pos.y = across court, pos.z = height above sand
var pos := Vector3(-3.0, 0.0, 0.0)
var vz := 0.0
var cooldown := 0.0

# contact zones in metres above the sand. order matters: highest first.
const ZONES := [
	{"name": "head", "offset": 1.72, "radius": 0.42, "flight": 1.05},
	{"name": "chest", "offset": 1.15, "radius": 0.48, "flight": 1.30},
	{"name": "feet", "offset": 0.30, "radius": 0.52, "flight": 1.60},
]


func step(intent: PlayerIntent, delta: float) -> void:
	cooldown = maxf(cooldown - delta, 0.0)

	pos.x += intent.move.x * Rules.PLAYER_SPEED * delta
	pos.y += intent.move.y * Rules.PLAYER_SPEED * delta

	# stay on our own half
	pos.x = clampf(pos.x, -Rules.COURT_HALF_LENGTH, -0.05)
	pos.y = clampf(pos.y, -Rules.COURT_HALF_WIDTH, Rules.COURT_HALF_WIDTH)

	if intent.jump and pos.z <= 0.001 and vz <= 0.0:
		vz = Rules.PLAYER_JUMP
	vz += Rules.GRAVITY * delta
	pos.z += vz * delta
	if pos.z <= 0.0:
		pos.z = 0.0
		vz = 0.0


## Which contact zone, if any, the ball is inside right now.
func contact(ball_pos: Vector3) -> Dictionary:
	for zone in ZONES:
		var center: Vector3 = pos + Vector3(0.0, 0.0, float(zone["offset"]))
		var reach: float = float(zone["radius"]) + Rules.BALL_RADIUS
		if ball_pos.distance_to(center) <= reach:
			return {"hit": true, "zone": zone["name"], "flight": float(zone["flight"])}
	return {"hit": false, "zone": "", "flight": 0.0}
