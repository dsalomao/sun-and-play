extends Node2D
## Owns the world -> screen projection, and draws the court and net.

# Camera sits behind our own baseline (our half runs from -COURT_HALF_LENGTH to 0).
var cam_x: float = -(Rules.COURT_HALF_LENGTH + Rules.CAM_DIST)


func _process(_delta: float) -> void:
	queue_redraw()


# --- projection -------------------------------------------------------------

func depth_at(x: float) -> float:
	return maxf(x - cam_x, 0.5)


func scale_at(x: float) -> float:
	return Rules.FOCAL / depth_at(x)


func horizon_y() -> float:
	# Design-resolution based, not viewport based: headless runs report a square
	# viewport, and the projection must not depend on that. Stretch mode scales
	# this canvas to whatever the real window is.
	return Rules.VIEW_SIZE.y * 0.94 - Rules.CAM_HEIGHT * (Rules.FOCAL / Rules.CAM_DIST)


func project(p: Vector3) -> Vector2:
	var f: float = scale_at(p.x)
	var half_w: float = Rules.VIEW_SIZE.x * 0.5
	return Vector2(half_w + p.y * f, horizon_y() + (Rules.CAM_HEIGHT - p.z) * f)


func ground_point(x: float, y: float) -> Vector2:
	return project(Vector3(x, y, 0.0))


# --- drawing ----------------------------------------------------------------

func _draw() -> void:
	var half_l: float = Rules.COURT_HALF_LENGTH
	var half_w: float = Rules.COURT_HALF_WIDTH

	# sand: our half, then the opponent's
	_poly([Vector3(0, -half_w, 0), Vector3(0, half_w, 0),
			Vector3(-half_l, half_w, 0), Vector3(-half_l, -half_w, 0)],
			Color(0.87, 0.78, 0.56))
	_poly([Vector3(half_l, -half_w, 0), Vector3(half_l, half_w, 0),
			Vector3(0, half_w, 0), Vector3(0, -half_w, 0)],
			Color(0.81, 0.72, 0.51))

	# boundary lines
	var line := Color(0.98, 0.97, 0.92)
	draw_line(ground_point(-half_l, -half_w), ground_point(-half_l, half_w), line, 3.0)
	draw_line(ground_point(half_l, -half_w), ground_point(half_l, half_w), line, 3.0)
	draw_line(ground_point(-half_l, -half_w), ground_point(half_l, -half_w), line, 3.0)
	draw_line(ground_point(-half_l, half_w), ground_point(half_l, half_w), line, 3.0)

	_draw_net(half_w)


func _draw_net(half_w: float) -> void:
	var top_l: Vector2 = project(Vector3(0, -half_w, Rules.NET_HEIGHT))
	var top_r: Vector2 = project(Vector3(0, half_w, Rules.NET_HEIGHT))
	var bot_l: Vector2 = project(Vector3(0, -half_w, 0))
	var bot_r: Vector2 = project(Vector3(0, half_w, 0))

	# mesh body, then posts and the white band along the top.
	# Keep the body almost transparent: the opponent's court has to stay readable
	# through it, or the net reads as a wall.
	draw_colored_polygon(PackedVector2Array([top_l, top_r, bot_r, bot_l]),
			Color(0.10, 0.11, 0.14, 0.05))
	for i in range(1, 17):
		var t: float = float(i) / 17.0
		var y: float = lerpf(-half_w, half_w, t)
		draw_line(project(Vector3(0, y, Rules.NET_HEIGHT)),
				project(Vector3(0, y, 0)), Color(1, 1, 1, 0.10), 1.0)
	for i in range(1, 5):
		var z: float = Rules.NET_HEIGHT * float(i) / 5.0
		draw_line(project(Vector3(0, -half_w, z)), project(Vector3(0, half_w, z)),
				Color(1, 1, 1, 0.10), 1.0)

	draw_line(top_l, bot_l, Color(0.92, 0.92, 0.95), 6.0)
	draw_line(top_r, bot_r, Color(0.92, 0.92, 0.95), 6.0)
	draw_line(top_l, top_r, Color(1, 1, 1), 4.0)


func _poly(points: Array, color: Color) -> void:
	var out := PackedVector2Array()
	for p in points:
		out.append(project(p))
	draw_colored_polygon(out, color)
