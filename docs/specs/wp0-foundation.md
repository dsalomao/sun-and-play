# WP0 — Foundation refactor and Feeder stand-in

Branch: `feature/foundation` (from `develop`). Architecture: [ARCHITECTURE.md](../ARCHITECTURE.md).

## Goal

Split the v0.1 prototype into sim / control / view layers with a single clock, so WP2+ can add
rules and AI without rewriting it. Game behaviour stays the same except for the two items in
"Intentional changes".

## Requirements

**R1 — Simulation is headless.** `BallSim`, `PlayerSim`, `PlayerIntent`, `SimWorld`, `Feeder`
extend `RefCounted`, do not reference `Input`, `Node` or the scene tree, and use only `Rules`.

**R2 — Intent seam.** `PlayerSim.step(intent, dt)` takes a `PlayerIntent`
(`move: Vector2` — `x` along court, `y` across, length ≤ 1 — and `jump: bool`).
`PlayerIntent.aim()` returns the move direction used to steer a touch.
`HumanController.read()` builds the intent from InputMap actions only. No other file reads keys.

**R3 — InputMap.** Actions defined in `project.godot`: `move_forward` (W), `move_back` (S),
`move_left` (A), `move_right` (D), `jump` (Space), `reset_ball` (R). Physical keycodes.

**R4 — One clock.** `SimWorld.step(dt, intents)` advances players and ball by the same `dt`.
`Rules.BALL_TIME_SCALE` is removed.

**R5 — Touch resolution lives in `SimWorld`.** On contact it calls `BallSim.launch_to`, sets the
player cooldown, and emits `touched(player_index, zone)`. At most one touch per tick.
Touch target: held direction × `Rules.STEERED_TOUCH_REACH`; no direction → a random
direction, `NEUTRAL_DRIFT_MIN`–`NEUTRAL_DRIFT_MAX` away, mirrored to stay on our half. Target height 0.12 m.

**R6 — Ball events.** `BallSim` exposes `landed` (true for the tick the ball arrives on the sand
after being airborne). `SimWorld` emits `ball_landed` when it is set.

**R7 — Views are read-only.** `CourtProjection` (static; `Projection` is a built-in Godot type),
`CourtView`, `BallView`, `PlayerView` draw
onto a `CanvasItem` passed in. `FieldView` is the only drawing node: it draws the ground, then the
net, ball and players **sorted by depth, far to near** (descending `x`). No sim object is a `Node`.

**R8 — Scene.** `main.tscn` is `Main / Field / HUD / Label`. `Court`, `Ball`, `Player` nodes and
`ball.gd`, `court.gd`, `player.gd` are removed.

**R9 — Feeder (temporary, D4).** `Feeder.feed(ball, receiver_pos)` places the ball at a random
point on the far half (`x` in `[FEED_FROM_X_MIN, FEED_FROM_X_MAX]`, `|y|` within the court, `z` 1 m)
and launches it so it arrives near the receiver (random offset up to `FEED_JITTER`, chest height
1.15 m) after `FEED_FLIGHT` seconds, clearing the net. Takes an injectable
`RandomNumberGenerator` so tests are deterministic.

**R10 — Game flow (`main.gd`).**
- Starts in *waiting*: ball parked on the far side, not simulating; player can move.
- First move or jump input feeds the first pass.
- Feed again `FEED_DELAY` seconds after the ball lands, or after it crosses `x > FEED_RETURN_X`
  (the "opponent" playing it back). Only one feed pending at a time.
- Touch count ("juggles") resets when the ball lands; best is kept.
- `reset_ball` returns to *waiting*.

**R11 — Tests.** `tests/selftest.gd` asserts (does not just print) and exits non-zero on any
failure. Covers the criteria below.

## Intentional changes from v0.1

1. Ball time-scale removed (D3): the ball runs at real speed.
2. The ball now arrives from the far side (Feeder) instead of hovering over the player, and a
   landing ends the current touch streak.
3. A neutral touch drifts in a random direction, so standing still no longer keeps the ball up.

## Acceptance criteria

- [x] `godot_console --headless --path . res://tests/selftest.tscn` exits 0 and prints no `FAIL`.
- [x] Projection: near baseline y ≈ 676.8, net x = 640 (±0.5).
- [x] Drop test: no NaN, ball rests at `BALL_RADIUS`, ≥ 3 bounces in 10 s.
- [x] `launch_to` error < 2 cm over a 1.4 s flight.
- [x] Neutral touch drifts 1.0–1.8 m and stays on our half; standing still gets one touch, chasing
      sustains 10+.
- [x] All six InputMap actions exist.
- [x] `SimWorld`: a ball dropped on the player produces exactly one `touched` within the cooldown
      window; `ball_landed` fires once per ground arrival.
- [x] Feeder: ball starts at `x > 0`, lands on the near half within `FEED_JITTER` + 1 m of the
      receiver, and clears the net at `x = 0` (z > `NET_HEIGHT`) — checked over 50 seeded feeds.
- [x] `grep` finds no `Input.` use outside `src/control/`, no `Node` base in `src/sim/`.
- [ ] Game starts, waits, feeds a pass on first input, ball and shadow animate (manual).
