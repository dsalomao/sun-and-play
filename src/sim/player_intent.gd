class_name PlayerIntent
extends RefCounted
## What a controller wants this tick. Humans and AI both produce one.

## x = along the court (toward the net is +), y = across. Length <= 1.
var move := Vector2.ZERO
var jump := false
## Where the ball should go, same axes as `move`. Independent of movement.
var aim := Vector2.ZERO
## Held = charging a passe, released = play the ball.
var passe := false


func has_input() -> bool:
	return not move.is_zero_approx() or jump or passe


## Unit direction of the next passe. Zero when no direction is held.
func aim_direction() -> Vector2:
	return aim.normalized()
