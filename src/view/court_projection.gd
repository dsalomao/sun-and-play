class_name CourtProjection
extends RefCounted
## World -> screen. Pinhole camera behind our own baseline, looking down the court.
## Our half runs from -COURT_HALF_LENGTH to 0.
## (Not named Projection: that is a built-in Godot type.)

const CAM_X := -(Rules.COURT_HALF_LENGTH + Rules.CAM_DIST)


static func depth_at(x: float) -> float:
	return maxf(x - CAM_X, 0.5)


static func scale_at(x: float) -> float:
	return Rules.FOCAL / depth_at(x)


## Design-resolution based, not viewport based: headless runs report a square
## viewport, and the projection must not depend on that. Stretch mode scales
## the canvas to whatever the real window is.
static func horizon_y() -> float:
	return Rules.VIEW_SIZE.y * 0.94 - Rules.CAM_HEIGHT * (Rules.FOCAL / Rules.CAM_DIST)


static func project(p: Vector3) -> Vector2:
	var f: float = scale_at(p.x)
	return Vector2(Rules.VIEW_SIZE.x * 0.5 + p.y * f,
			horizon_y() + (Rules.CAM_HEIGHT - p.z) * f)


static func ground_point(x: float, y: float) -> Vector2:
	return project(Vector3(x, y, 0.0))
