class_name BallView
extends RefCounted

const P = preload("res://src/view/court_projection.gd")


static func draw(ci: CanvasItem, ball: BallSim) -> void:
	var f: float = P.scale_at(ball.pos.x)
	var radius: float = Rules.BALL_RADIUS * f
	var lift: float = clampf(ball.pos.z / 4.0, 0.0, 1.0)

	# shadow: shrinks and fades as the ball climbs, which is the only height cue
	var shadow: Vector2 = P.project(Vector3(ball.pos.x, ball.pos.y, 0.0))
	ci.draw_set_transform(shadow, 0.0, Vector2(1.0, 0.42))
	ci.draw_circle(Vector2.ZERO, radius * (1.9 - 0.6 * lift),
			Color(0.0, 0.0, 0.0, 0.26 * (1.0 - 0.55 * lift)))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	var screen: Vector2 = P.project(ball.pos)
	ci.draw_circle(screen, radius, Color(0.98, 0.98, 0.94))
	ci.draw_arc(screen, radius, 0.0, TAU, 20, Color(0.25, 0.25, 0.30), 1.5)


## The mark the ball left on the sand, so an in or out call can be checked.
static func draw_landing(ci: CanvasItem, spot: Vector3) -> void:
	ci.draw_set_transform(P.ground_point(spot.x, spot.y), 0.0, Vector2(1.0, 0.42))
	ci.draw_circle(Vector2.ZERO, Rules.BALL_RADIUS * 1.6 * P.scale_at(spot.x), Color(0.35, 0.22, 0.10, 0.75))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## A high ball leaves the top of the screen, sooner on the far half. This arrow on the edge
## keeps showing where it is; it is smaller the higher the ball.
static func draw_above_screen(ci: CanvasItem, ball: BallSim) -> void:
	var p: Vector2 = P.project(ball.pos)
	if p.y > 0.0:
		return
	var size: float = lerpf(20.0, 9.0, clampf(-p.y / 300.0, 0.0, 1.0))
	var arrow := PackedVector2Array([Vector2(p.x, 3.0), Vector2(p.x + size, 3.0 + size * 1.3),
			Vector2(p.x - size, 3.0 + size * 1.3)])
	ci.draw_colored_polygon(arrow, Color(1.0, 0.85, 0.2))
	arrow.append(arrow[0])
	ci.draw_polyline(arrow, Color(0.1, 0.1, 0.15), 2.0)
