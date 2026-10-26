extends Node2D
## One player. Contact is not a collision: it reports which zone was hit and how
## long the resulting arc should take, and main.gd solves the launch.

var court: Node2D = null

# pos.x = along court, pos.y = across court, pos.z = height above sand
var pos := Vector3(-3.0, 0.0, 0.0)
var vz := 0.0
var cooldown := 0.0

const ZONE_RADIUS_PAD := 0.0

# contact zones in metres above the sand. order matters: highest first.
const ZONES := [
	{"name": "head", "offset": 1.72, "radius": 0.42, "flight": 1.05},
	{"name": "chest", "offset": 1.15, "radius": 0.48, "flight": 1.30},
	{"name": "feet", "offset": 0.30, "radius": 0.52, "flight": 1.60},
]


## Held direction, used both to move and to aim a touch.
func aim() -> Vector3:
	var a := Vector3.ZERO
	if Input.is_key_pressed(KEY_W):
		a.x += 1.0
	if Input.is_key_pressed(KEY_S):
		a.x -= 1.0
	if Input.is_key_pressed(KEY_D):
		a.y += 1.0
	if Input.is_key_pressed(KEY_A):
		a.y -= 1.0
	if a.length() < 0.01:
		return Vector3.ZERO
	return a.normalized()


func tick(delta: float) -> void:
	cooldown = maxf(cooldown - delta, 0.0)

	var move: Vector3 = aim()
	pos.x += move.x * Rules.PLAYER_SPEED * delta
	pos.y += move.y * Rules.PLAYER_SPEED * delta

	# stay on our own half
	pos.x = clampf(pos.x, -Rules.COURT_HALF_LENGTH, -0.05)
	pos.y = clampf(pos.y, -Rules.COURT_HALF_WIDTH, Rules.COURT_HALF_WIDTH)

	if Input.is_key_pressed(KEY_SPACE) and pos.z <= 0.001 and vz <= 0.0:
		vz = Rules.PLAYER_JUMP
	vz += Rules.GRAVITY * delta
	pos.z += vz * delta
	if pos.z <= 0.0:
		pos.z = 0.0
		vz = 0.0

	queue_redraw()


## Which contact zone, if any, the ball is inside right now.
func contact(ball_pos: Vector3) -> Dictionary:
	for zone in ZONES:
		var center: Vector3 = pos + Vector3(0.0, 0.0, float(zone["offset"]))
		var reach: float = float(zone["radius"]) + Rules.BALL_RADIUS + ZONE_RADIUS_PAD
		if ball_pos.distance_to(center) <= reach:
			return {"hit": true, "zone": zone["name"], "flight": float(zone["flight"])}
	return {"hit": false, "zone": "", "flight": 0.0}


func world_height() -> float:
	return float(Rules.PLAYER_HEIGHT)


func _draw() -> void:
	if court == null:
		return

	var f: float = court.scale_at(pos.x)
	var width: float = Rules.PLAYER_WIDTH * f
	var base: Vector2 = court.project(Vector3(pos.x, pos.y, pos.z))
	var top: Vector2 = court.project(Vector3(pos.x, pos.y, pos.z + Rules.PLAYER_HEIGHT))

	var shadow: Vector2 = court.project(Vector3(pos.x, pos.y, 0.0))
	draw_set_transform(shadow, 0.0, Vector2(1.0, 0.42))
	var shrink: float = 1.0 - clampf(pos.z / 2.0, 0.0, 0.45)
	draw_circle(Vector2.ZERO, width * 0.55 * shrink, Color(0.0, 0.0, 0.0, 0.22))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	var body := Rect2(top.x - width * 0.5, top.y, width, maxf(base.y - top.y, 4.0))
	draw_rect(body, Color(0.16, 0.38, 0.72))
	draw_circle(Vector2(top.x, top.y + width * 0.16), width * 0.30, Color(0.93, 0.80, 0.66))
