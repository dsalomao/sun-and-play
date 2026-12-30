class_name Passe
extends RefCounted
## The one ball action: control touch, pass to a partner and attack are all a passe,
## and a saque uses the same charge and direction (see Serve).
## Hold to charge, release to play the ball. Which keys do that is the controller's
## business: this only sees PlayerIntent.passe and PlayerIntent.aim. Every rule about how a
## passe behaves belongs here; SimWorld only asks "does it fire?" and launches.
## Each player owns one. Spec: docs/specs/passe.md

## 0..1, how long the button has been held.
var charge := 0.0
## Direction held this tick, for the view. Zero when none.
var aim := Vector2.ZERO

# what the last passe that fired looked like, for the HUD
var last_strength := 0.0
var last_position := 0.0

var _held := false
var _armed := 0.0          # > 0: released, waiting for the ball to come into reach
var _release_aim := Vector2.ZERO


## Advance the button. Call once per tick, before asking can_fire().
func update(intent: PlayerIntent, delta: float) -> void:
	aim = intent.aim_direction()
	if intent.cancel:
		reset()
	elif intent.passe:
		if not _held:
			reset()  # a new press always starts from zero
		_held = true
		_release_aim = aim
		charge = minf(charge + delta / Rules.PASSE_CHARGE_TIME, 1.0)
	elif _held:
		_held = false
		_armed = Rules.PASSE_BUFFER
		# when the arrows are the button, aim is already gone on the release tick:
		# keep the one from the tick before
		if not aim.is_zero_approx():
			_release_aim = aim
	elif _armed > 0.0:
		_armed -= delta
		if _armed <= 0.0:
			reset()  # released too early: the swing missed


func is_charging() -> bool:
	return _held


func can_fire() -> bool:
	return _armed > 0.0


func reset() -> void:
	charge = 0.0
	_held = false
	_armed = 0.0
	_release_aim = Vector2.ZERO


## Play the ball: returns where it should land, and spends the charge.
func fire(player_pos: Vector3, facing: float, ball_pos: Vector3,
		rng: RandomNumberGenerator) -> Vector3:
	last_position = position_quality(player_pos, ball_pos)
	last_strength = charge * last_position
	var shot_direction: Vector2 = direction()
	reset()
	return target(player_pos, facing, shot_direction, last_strength, rng)


## The same button as a saque. The ball is in hand, so position is always perfect.
func fire_serve(player_pos: Vector3, facing: float) -> Vector3:
	last_position = 1.0
	last_strength = charge
	var shot_direction: Vector2 = direction()
	reset()
	return Serve.target(player_pos, facing, shot_direction, last_strength)


## A direction held at the moment of contact wins, else the one held at release.
func direction() -> Vector2:
	return aim if not aim.is_zero_approx() else _release_aim


## 1 when the ball is right over the player, down to 0 at the edge of reach.
static func position_quality(player_pos: Vector3, ball_pos: Vector3) -> float:
	var off: float = Vector2(ball_pos.x - player_pos.x, ball_pos.y - player_pos.y).length()
	return 1.0 - clampf(inverse_lerp(Rules.PASSE_SWEET_SPOT, Rules.PASSE_POSITION_EDGE, off), 0.0, 1.0)


## Metres an aimed passe travels at this strength (0..1).
static func distance(strength: float) -> float:
	return lerpf(Rules.PASSE_DISTANCE_MIN, Rules.PASSE_DISTANCE_MAX, strength)


## `toward` is as the player sees it; the result is on the court.
static func target(player_pos: Vector3, facing: float, toward: Vector2, strength: float,
		rng: RandomNumberGenerator) -> Vector3:
	var offset: Vector2 = toward * facing * distance(strength)
	if toward.is_zero_approx():
		offset = _neutral_drift(player_pos, facing, rng)
	return Vector3(player_pos.x + offset.x, player_pos.y + offset.y, 0.12)


## No direction held: a short random step away, whatever the strength. Mirrored where
## it would leave their half, so it stays reachable without shrinking back into reach.
static func _neutral_drift(player_pos: Vector3, facing: float, rng: RandomNumberGenerator) -> Vector2:
	var length: float = rng.randf_range(Rules.NEUTRAL_DRIFT_MIN, Rules.NEUTRAL_DRIFT_MAX)
	var drift: Vector2 = Vector2.from_angle(rng.randf() * TAU) * length
	var x: float = (player_pos.x + drift.x) * facing
	if x < -Rules.COURT_HALF_LENGTH or x > 0.0:
		drift.x = -drift.x
	if absf(player_pos.y + drift.y) > Rules.COURT_HALF_WIDTH:
		drift.y = -drift.y
	return drift
