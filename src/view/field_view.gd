class_name FieldView
extends Node2D
## The one drawing node. Ground first, then the net, ball and players sorted by
## depth so anything nearer the camera paints over anything further away.

const NET := -1
const BALL := -2

var sim: SimWorld = null
var active := -1  ## the player being controlled, ringed on the sand
var caller := -1  ## the teammate who is taking this ball and says so


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if sim == null:
		return

	CourtView.draw_ground(self)
	if not sim.ball_live and sim.ball.landing.is_finite():
		BallView.draw_landing(self, sim.ball.landing)
	if active >= 0:
		PlayerView.draw_active(self, sim.players[active])
	for i in sim.players.size():
		PasseView.draw_aim(self, sim.players[i], i == sim.server)

	# [x, id] pairs; far (large x) first
	var items: Array = [[0.0, NET], [sim.ball.pos.x, BALL]]
	for i in sim.players.size():
		items.append([sim.players[i].pos.x, i])
	items.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])

	for item in items:
		match int(item[1]):
			NET:
				CourtView.draw_net(self)
			BALL:
				BallView.draw(self, sim.ball)
			_:
				PlayerView.draw(self, sim.players[int(item[1])], int(item[1]) >= 2)
				PasseView.draw_charge(self, sim.players[int(item[1])])
	if caller >= 0:
		PlayerView.draw_call(self, sim.players[caller])
	BallView.draw_above_screen(self, sim.ball)
