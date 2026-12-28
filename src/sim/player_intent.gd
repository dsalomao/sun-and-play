class_name PlayerIntent
extends RefCounted
## What a controller wants this tick. Humans and AI both produce one.

## x = along the court (toward the net is +), y = across. Length <= 1.
var move := Vector2.ZERO
var jump := false


func has_input() -> bool:
	return not move.is_zero_approx() or jump


## Direction used to steer a touch. Zero when no direction is held.
func aim() -> Vector2:
	return move.normalized()
