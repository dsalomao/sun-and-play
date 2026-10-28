class_name CourtView
extends RefCounted
## Draws the sand, lines and net onto a CanvasItem. Reads nothing but Rules.

const P = preload("res://src/view/court_projection.gd")


static func draw_ground(ci: CanvasItem) -> void:
	var half_l: float = Rules.COURT_HALF_LENGTH
	var half_w: float = Rules.COURT_HALF_WIDTH

	# sand: our half, then the opponent's
	_poly(ci, [Vector3(0, -half_w, 0), Vector3(0, half_w, 0),
			Vector3(-half_l, half_w, 0), Vector3(-half_l, -half_w, 0)],
			Color(0.87, 0.78, 0.56))
	_poly(ci, [Vector3(half_l, -half_w, 0), Vector3(half_l, half_w, 0),
			Vector3(0, half_w, 0), Vector3(0, -half_w, 0)],
			Color(0.81, 0.72, 0.51))

	var line := Color(0.98, 0.97, 0.92)
	ci.draw_line(P.ground_point(-half_l, -half_w), P.ground_point(-half_l, half_w), line, 3.0)
	ci.draw_line(P.ground_point(half_l, -half_w), P.ground_point(half_l, half_w), line, 3.0)
	ci.draw_line(P.ground_point(-half_l, -half_w), P.ground_point(half_l, -half_w), line, 3.0)
	ci.draw_line(P.ground_point(-half_l, half_w), P.ground_point(half_l, half_w), line, 3.0)


static func draw_net(ci: CanvasItem) -> void:
	var half_w: float = Rules.COURT_HALF_WIDTH
	var top_l: Vector2 = P.project(Vector3(0, -half_w, Rules.NET_HEIGHT))
	var top_r: Vector2 = P.project(Vector3(0, half_w, Rules.NET_HEIGHT))
	var bot_l: Vector2 = P.project(Vector3(0, -half_w, 0))
	var bot_r: Vector2 = P.project(Vector3(0, half_w, 0))

	# Keep the mesh body almost transparent: the opponent's court has to stay
	# readable through it, or the net reads as a wall.
	ci.draw_colored_polygon(PackedVector2Array([top_l, top_r, bot_r, bot_l]),
			Color(0.10, 0.11, 0.14, 0.05))
	for i in range(1, 17):
		var y: float = lerpf(-half_w, half_w, float(i) / 17.0)
		ci.draw_line(P.project(Vector3(0, y, Rules.NET_HEIGHT)),
				P.project(Vector3(0, y, 0)), Color(1, 1, 1, 0.10), 1.0)
	for i in range(1, 5):
		var z: float = Rules.NET_HEIGHT * float(i) / 5.0
		ci.draw_line(P.project(Vector3(0, -half_w, z)),
				P.project(Vector3(0, half_w, z)), Color(1, 1, 1, 0.10), 1.0)

	ci.draw_line(top_l, bot_l, Color(0.92, 0.92, 0.95), 6.0)
	ci.draw_line(top_r, bot_r, Color(0.92, 0.92, 0.95), 6.0)
	ci.draw_line(top_l, top_r, Color(1, 1, 1), 4.0)


static func _poly(ci: CanvasItem, points: Array, color: Color) -> void:
	var out := PackedVector2Array()
	for p in points:
		out.append(P.project(p))
	ci.draw_colored_polygon(out, color)
