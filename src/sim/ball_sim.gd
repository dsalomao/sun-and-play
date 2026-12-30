class_name BallSim
extends RefCounted
## The ball: a custom projectile, deliberately not a RigidBody.
## Contact with a player is solved in SimWorld, never bounced.

var pos := Vector3.ZERO
var vel := Vector3.ZERO

## True for the one tick in which the ball arrives on the sand from the air.
var landed := false
## Where it first touched the sand since the last launch. INF until it does.
var landing := Vector3.INF
## True for a tick in which the ball touched the net.
var hit_net := false
## True for the one tick in which the ball changed sides...
var crossed := false
## ...and whether that was outside the posts.
var crossed_wide := false
## Goes up whenever the ball takes a new course: a launch or the net. Tells a watcher
## that what it predicted no longer holds.
var course := 0

var _airborne := true
var _net_normal := Vector3.ZERO  # of the contact _sweep_net() just found


func tick(delta: float) -> void:
	landed = false
	hit_net = false
	var from: Vector3 = pos
	vel.z += Rules.GRAVITY * delta
	# Drag is horizontal only. It keeps arcs slightly floaty to look at, while
	# leaving the vertical solve exact — which is what the AI will aim with later.
	vel.x *= 1.0 - Rules.BALL_DRAG * delta
	vel.y *= 1.0 - Rules.BALL_DRAG * delta
	_move(delta)

	crossed = (from.x < 0.0) != (pos.x < 0.0)
	crossed_wide = crossed and absf(lerpf(from.y, pos.y,
			from.x / (from.x - pos.x))) > Rules.COURT_HALF_WIDTH

	if pos.z <= Rules.BALL_RADIUS:
		if not landing.is_finite():
			# back up to the exact spot: a tick is up to 25 cm, enough to turn in into out
			landing = pos
			if vel.z < 0.0:
				landing -= vel * ((pos.z - Rules.BALL_RADIUS) / vel.z)
		pos.z = Rules.BALL_RADIUS
		if _airborne:
			_airborne = false
			landed = true
		if absf(vel.z) > 0.4:
			vel.z = -vel.z * Rules.GROUND_RESTITUTION
			vel.x *= Rules.SAND_FRICTION
			vel.y *= Rules.SAND_FRICTION
		else:
			vel.z = 0.0
			vel.x = move_toward(vel.x, 0.0, 6.0 * delta)
			vel.y = move_toward(vel.y, 0.0, 6.0 * delta)
	else:
		_airborne = true


## Move for `time` seconds, bouncing off the net on the way. Swept, never an overlap test:
## a fast ball covers more than its own size in a tick and would skip through.
func _move(time: float) -> void:
	for i in range(4):  # a tick can touch the tape and then the mesh; never more in practice
		var step: Vector3 = vel * time
		var t: float = _sweep_net(step)
		if t > 1.0:
			pos += step
			return
		pos += step * t
		time *= 1.0 - t
		hit_net = true
		course += 1
		vel -= _net_normal * vel.dot(_net_normal) * (1.0 + Rules.NET_RESTITUTION)
		if _net_normal.z == 0.0:
			vel.y *= Rules.NET_FRICTION
			vel.z *= Rules.NET_FRICTION


## How far along `step` (0..1) the ball first touches the net, or INF. The net is the wall
## x = 0 from the sand to NET_HEIGHT, so the ball meets either its face or its top edge.
func _sweep_net(step: Vector3) -> float:
	var r: float = Rules.BALL_RADIUS
	if minf(pos.x, pos.x + step.x) > r or maxf(pos.x, pos.x + step.x) < -r:
		return INF
	var best := INF

	var side: float = 1.0 if pos.x > 0.0 else -1.0
	var inward: float = -step.x * side
	if inward > 0.0:
		var t: float = maxf((absf(pos.x) - r) / inward, 0.0)
		if t <= 1.0 and pos.z + step.z * t <= Rules.NET_HEIGHT:
			best = t
			_net_normal = Vector3(side, 0.0, 0.0)

	# top edge, seen along y: a point the ball's circle can run into
	var above: float = pos.z - Rules.NET_HEIGHT
	var b: float = pos.x * step.x + above * step.z
	if b < 0.0:
		var a: float = step.x * step.x + step.z * step.z
		var c: float = pos.x * pos.x + above * above - r * r
		var disc: float = b * b - a * c
		if disc >= 0.0:
			var t: float = maxf((-b - sqrt(disc)) / a, 0.0)
			var dz: float = above + step.z * t
			if t <= 1.0 and t < best and dz > 0.0:
				best = t
				_net_normal = Vector3(pos.x + step.x * t, 0.0, dz).normalized()

	if best <= 1.0 and absf(pos.y + step.y * best) > Rules.COURT_HALF_WIDTH:
		return INF  # past the posts
	return best


## Send the ball to `target`, arriving in `flight_time` seconds.
func launch_to(target: Vector3, flight_time: float) -> void:
	vel = launch_velocity(pos, target, flight_time)
	_airborne = true
	landing = Vector3.INF
	course += 1


## Where the ball will be after each tick from now until it lands (at most 5 s). Runs the
## real integrator, so drag and the net are included.
func predict(delta: float) -> PackedVector3Array:
	var path := PackedVector3Array()
	var ghost := BallSim.new()
	ghost.pos = pos
	ghost.vel = vel
	for i in range(300):
		ghost.tick(delta)
		path.append(ghost.pos)
		if ghost.landed:
			break
	return path


## Exact ballistic solve, including the horizontal drag that tick() applies.
## Horizontal: d = v0 * (1 - e^-kt) / k, so v0 = d * k / (1 - e^-kt).
## Vertical:   h = vz * t - 0.5 * g * t^2, so vz = (h + 0.5 * g * t^2) / t.
static func launch_velocity(from: Vector3, to: Vector3, t: float) -> Vector3:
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
