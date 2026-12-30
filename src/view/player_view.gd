class_name PlayerView
extends RefCounted

const P = preload("res://src/view/court_projection.gd")


## The ring under the player the keyboard is driving.
static func draw_active(ci: CanvasItem, player: PlayerSim) -> void:
	ci.draw_set_transform(P.ground_point(player.pos.x, player.pos.y), 0.0, Vector2(1.0, 0.42))
	ci.draw_arc(Vector2.ZERO, Rules.PLAYER_WIDTH * 0.95 * P.scale_at(player.pos.x), 0.0, TAU, 32,
			Color(1.0, 0.85, 0.2), 6.0)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## "MINE!" beside the head, clear of the ball, so you know to leave it.
static func draw_call(ci: CanvasItem, player: PlayerSim) -> void:
	var from: Vector2 = P.project(player.pos + Vector3(0.0, Rules.PLAYER_WIDTH * 0.7, 1.4))
	var font: Font = ThemeDB.fallback_font
	ci.draw_string_outline(font, from, "MINE!", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 24, 8, Color(0.1, 0.1, 0.15, 0.9))
	ci.draw_string(font, from, "MINE!", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 24, Color(1.0, 0.85, 0.2))


## `second`: the other player of a team, in a lighter shirt.
static func draw(ci: CanvasItem, player: PlayerSim, second := false) -> void:
	var pos: Vector3 = player.pos
	var f: float = P.scale_at(pos.x)
	var width: float = Rules.PLAYER_WIDTH * f
	var base: Vector2 = P.project(pos)
	var top: Vector2 = P.project(pos + Vector3(0.0, 0.0, Rules.PLAYER_HEIGHT))

	var shadow: Vector2 = P.project(Vector3(pos.x, pos.y, 0.0))
	ci.draw_set_transform(shadow, 0.0, Vector2(1.0, 0.42))
	var shrink: float = 1.0 - clampf(pos.z / 2.0, 0.0, 0.45)
	ci.draw_circle(Vector2.ZERO, width * 0.55 * shrink, Color(0.0, 0.0, 0.0, 0.22))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	var body := Rect2(top.x - width * 0.5, top.y, width, maxf(base.y - top.y, 4.0))
	var shirt := Color(0.16, 0.38, 0.72) if player.facing > 0.0 else Color(0.74, 0.24, 0.20)
	ci.draw_rect(body, shirt.lightened(0.35) if second else shirt)
	ci.draw_circle(Vector2(top.x, top.y + width * 0.16), width * 0.30, Color(0.93, 0.80, 0.66))
