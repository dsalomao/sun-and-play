class_name HumanController
extends RefCounted
## Keyboard -> PlayerIntent, through InputMap actions only.

var _intent := PlayerIntent.new()


func read() -> PlayerIntent:
	# x = along the court (forward is toward the net), y = across
	_intent.move = Input.get_vector("move_back", "move_forward", "move_left", "move_right")
	_intent.jump = Input.is_action_pressed("jump")
	return _intent
