# Saque — serving with direction and strength

Branch: `feature/saque` (on top of `feature/passe`). See [passe.md](passe.md) and
[ARCHITECTURE.md](../ARCHITECTURE.md), D7.

## Goal

A saque uses the same direction and strength as a passe, whoever is serving. This replaces the
Feeder and the opening "waiting" state (WP0 R9, R10; passe P10).

## Requirements

**S1 — Same button.** The server charges and releases their `Passe`. `Serve` (`src/sim/serve.gd`)
only turns direction and strength into a landing spot, so nothing about charging is duplicated.

**S2 — In hand.** `SimWorld.begin_serve(i)` puts player `i` on their end line with the ball beside
them. They can only slide along the line. Nothing is in play until they release.

**S3 — Strength.** `SERVE_DISTANCE_MIN` (a tap, short of the net) to `SERVE_DISTANCE_MAX` (just
inside the far line). Position always counts as perfect.

**S4 — Direction.** Aim is squeezed into a fan of ±`SERVE_ANGLE_MAX`: up is straight, a diagonal is
half the angle, a sideways arrow alone is all of it. A controller can pass any angle in between.

**S5 — Any server.** `PlayerSim.facing` turns a player around; intents are always as the player sees
them. `ComputerServer` draws a random direction and strength that land in, then plays them through a
`PlayerIntent`. Its marker is visible while it charges.

**S6 — Who serves.** The human starts, and after `R`. Good on the far half: the human serves again.
Anything else (dropped, short, out): the computer serves. `SERVE_DELAY` after the ball lands. Once
it lands the rally is over and nobody can play the ball.

## Not here yet

The computer only serves; receiving and returning is the opponent AI (WP3). Net collision, serve
faults, score and serve rotation are WP2: a saque that is too low still passes through the net.

## Acceptance criteria

- [x] `tests/selftest.tscn` passes, covering S1–S6 on both sides, with 100 seeded computer saques.
- [ ] It feels good to play (manual).
