class_name Feeder
extends RefCounted
## TEMPORARY stand-in for the opponent (see docs/ARCHITECTURE.md D4): throws a
## random direct pass from the far half toward the receiver. Deleted when the
## opponent AI lands in WP3.

var rng := RandomNumberGenerator.new()


func feed(ball: BallSim, receiver: Vector3) -> void:
	var half_w: float = Rules.COURT_HALF_WIDTH - 0.5
	ball.pos = Vector3(
			rng.randf_range(Rules.FEED_FROM_X_MIN, Rules.FEED_FROM_X_MAX),
			rng.randf_range(-half_w, half_w), 1.0)
	ball.vel = Vector3.ZERO

	var target := Vector3(
			clampf(receiver.x + rng.randf_range(-Rules.FEED_JITTER, Rules.FEED_JITTER),
					-Rules.COURT_HALF_LENGTH + 0.5, -1.0),
			clampf(receiver.y + rng.randf_range(-Rules.FEED_JITTER, Rules.FEED_JITTER),
					-half_w, half_w),
			1.15)
	ball.launch_to(target, Rules.FEED_FLIGHT)
