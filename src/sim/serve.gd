class_name Serve
extends RefCounted
## The saque: where a serve goes for a given direction and strength, both taken from
## the server's Passe. Anyone who fills a PlayerIntent can serve. Spec: docs/specs/saque.md
##
## `facing` is +1 for a player on our half and -1 on the far half; `aim` is seen from
## the player, x toward the net and y to their right.


## Where the server stands: on their end line, free to choose y.
static func spot(y: float, facing: float) -> Vector3:
	return Vector3(-Rules.COURT_HALF_LENGTH * facing, y, 0.0)


## The ball waits on a small mound of sand beside the server.
static func ball_spot(server_pos: Vector3, facing: float) -> Vector3:
	return server_pos + Vector3(0.2 * facing, 0.45 * facing, Rules.SERVE_BALL_HEIGHT)


## Metres a serve travels at this strength (0..1).
static func distance(strength: float) -> float:
	return lerpf(Rules.SERVE_DISTANCE_MIN, Rules.SERVE_DISTANCE_MAX, strength)


## The whole half-circle of aim is squeezed into a narrow fan, or every diagonal serve
## would leave the court. Straight ahead is 0; backward counts as straight.
static func angle(aim: Vector2) -> float:
	var forward := Vector2(maxf(aim.x, 0.0), aim.y)
	if forward.is_zero_approx():
		return 0.0
	return forward.angle() / (PI * 0.5) * Rules.SERVE_ANGLE_MAX


static func target(server_pos: Vector3, facing: float, aim: Vector2, strength: float) -> Vector3:
	var offset: Vector2 = Vector2.from_angle(angle(aim)) * distance(strength) * facing
	return Vector3(server_pos.x + offset.x, server_pos.y + offset.y, 0.12)


## The inverse, for a computer that knows where it wants the ball: {aim, strength}.
## Limited to what a player could do, so far corners come back as the nearest angle.
static func solve(server_pos: Vector3, facing: float, spot_wanted: Vector3) -> Dictionary:
	var flat := Vector2(spot_wanted.x - server_pos.x, spot_wanted.y - server_pos.y) * facing
	var fan: float = clampf(flat.angle() / Rules.SERVE_ANGLE_MAX, -1.0, 1.0)
	return {
		"aim": Vector2.from_angle(fan * PI * 0.5),
		"strength": clampf(inverse_lerp(Rules.SERVE_DISTANCE_MIN, Rules.SERVE_DISTANCE_MAX,
				flat.length()), 0.0, 1.0),
	}
