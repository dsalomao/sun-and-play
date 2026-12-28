extends Node2D
## The ball: a custom projectile, deliberately not a RigidBody.
## Contact with a player is solved in main.gd, never bounced.

## Emitted on every ground impact, but not while rolling or at rest.
signal landed

var court: Node2D = null

var pos := Vector3(-4.0, 0.0, 3.2)
var vel := Vector3.ZERO


func reset() -> void:
	pos = Vector3(-4.0, 0.0, 3.2)
	vel = Vector3.ZERO


func tick(delta: float) -> void:
	vel.z += Rules.GRAVITY * delta
	# Drag is horizontal only. It keeps arcs slightly floaty to look at, while
	# leaving the vertical solve exact — which is what the AI will aim with later.
	vel.x *= 1.0 - Rules.BALL_DRAG * delta
	vel.y *= 1.0 - Rules.BALL_DRAG * delta
	pos += vel * delta

	if pos.z <= Rules.BALL_RADIUS:
		pos.z = Rules.BALL_RADIUS
		if absf(vel.z) > 0.4:
			vel.z = -vel.z * Rules.GROUND_RESTITUTION
			vel.x *= Rules.SAND_FRICTION
			vel.y *= Rules.SAND_FRICTION
			landed.emit()
		else:
			vel.z = 0.0
			vel.x = move_toward(vel.x, 0.0, 6.0 * delta)
			vel.y = move_toward(vel.y, 0.0, 6.0 * delta)

	# keep it inside the world for now; out-of-bounds is a v0.2 rule
	pos.x = clampf(pos.x, -Rules.COURT_HALF_LENGTH - 1.0,
			Rules.COURT_HALF_LENGTH + 1.0)
	pos.y = clampf(pos.y, -Rules.COURT_HALF_WIDTH - 1.0,
			Rules.COURT_HALF_WIDTH + 1.0)

	queue_redraw()


## Send the ball to `target`, arriving in `flight_time` seconds.
func launch_to(target: Vector3, flight_time: float) -> void:
	vel = launch_velocity(pos, target, flight_time)


## Exact ballistic solve, including the horizontal drag that tick() applies.
## Horizontal: d = v0 * (1 - e^-kt) / k, so v0 = d * k / (1 - e^-kt).
## Vertical:   h = vz * t - 0.5 * g * t^2, so vz = (h + 0.5 * g * t^2) / t.
func launch_velocity(from: Vector3, to: Vector3, t: float) -> Vector3:
	var g: float = Rules.GRAVITY
	var k: float = Rules.BALL_DRAG
	var flat := Vector3(to.x - from.x, to.y - from.y, 0.0)
	var dist: float = flat.length()
	var speed := 0.0
	if dist > 0.0001:
		var decay: float = 1.0 - exp(-k * t)
		speed = dist * k / maxf(decay, 0.0001)
	var dir: Vector3 = (flat / dist) if dist > 0.0001 else Vector3.ZERO
	var vz: float = (to.z - from.z - 0.5 * g * t * t) / t
	return Vector3(dir.x * speed, dir.y * speed, vz)


func _draw() -> void:
	if court == null:
		return

	var f: float = court.scale_at(pos.x)
	var radius: float = Rules.BALL_RADIUS * f
	var lift: float = clampf(pos.z / 4.0, 0.0, 1.0)

	# shadow: shrinks and fades as the ball climbs, which is the only height cue
	var shadow: Vector2 = court.project(Vector3(pos.x, pos.y, 0.0))
	draw_set_transform(shadow, 0.0, Vector2(1.0, 0.42))
	draw_circle(Vector2.ZERO, radius * (1.9 - 0.6 * lift),
			Color(0.0, 0.0, 0.0, 0.26 * (1.0 - 0.55 * lift)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	var screen: Vector2 = court.project(pos)
	draw_circle(screen, radius, Color(0.98, 0.98, 0.94))
	draw_arc(screen, radius, 0.0, TAU, 20, Color(0.25, 0.25, 0.30), 1.5)
