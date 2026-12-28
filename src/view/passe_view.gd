class_name PasseView
extends RefCounted
## Feedback while a passe is being charged: where it would land, and how strong it is.

const P = preload("res://src/view/court_projection.gd")
const BAR := Vector2(64.0, 8.0)


## On the sand, under the actors. Assumes perfect positioning.
static func draw_aim(ci: CanvasItem, player: PlayerSim, serving: bool) -> void:
	var passe: Passe = player.passe
	if not passe.is_charging() or passe.aim.is_zero_approx():
		return
	var spot: Vector3
	if serving:
		spot = Serve.target(player.pos, player.facing, passe.aim, passe.charge)
	else:
		spot = Passe.target(player.pos, player.facing, passe.aim, passe.charge, null)
	spot.z = 0.0
	var from: Vector2 = P.ground_point(player.pos.x, player.pos.y)
	var to: Vector2 = P.project(spot)
	var color := Color(0.85, 0.20, 0.15, 0.75)
	ci.draw_line(from, to, color, 2.0)
	ci.draw_set_transform(to, 0.0, Vector2(1.0, 0.42))
	ci.draw_arc(Vector2.ZERO, 0.35 * P.scale_at(spot.x), 0.0, TAU, 24, color, 3.0)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Above the player's head.
static func draw_charge(ci: CanvasItem, player: PlayerSim) -> void:
	var passe: Passe = player.passe
	if not passe.is_charging():
		return
	var top: Vector2 = P.project(player.pos + Vector3(0.0, 0.0, Rules.PLAYER_HEIGHT + 0.35))
	var origin := top - Vector2(BAR.x * 0.5, BAR.y)
	origin.y = maxf(origin.y, 6.0)  # the far end line touches the top of the screen
	ci.draw_rect(Rect2(origin, BAR), Color(0.0, 0.0, 0.0, 0.45))
	ci.draw_rect(Rect2(origin, Vector2(BAR.x * passe.charge, BAR.y)),
			Color(1.0, 0.85, 0.2).lerp(Color(0.9, 0.2, 0.1), passe.charge))
