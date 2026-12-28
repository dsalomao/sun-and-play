# Passe — the one ball action

Branch: `feature/passe` (from `develop`). Architecture: [ARCHITECTURE.md](../ARCHITECTURE.md), D6.

## Goal

Control touch, pass to a partner and attack are, for now, the same move: the **passe**. The player
runs to the ball and plays it with a button. Everything about how a passe behaves lives in one
module, `src/sim/passe.gd`, so features can be added there without touching the ball or the player.

Supersedes the automatic contact of WP0 (R5) and the "feed when the ball crosses the net" rule (R10).

## Requirements

**P1 — Manual.** The ball is only played when a passe fires. With no input it falls through.

**P2 — Hold and release.** Holding charges from 0 to 1 over `PASSE_CHARGE_TIME`; releasing plays
the ball if it is in reach. Released up to `PASSE_BUFFER` early, it fires when the ball arrives.
Released earlier than that it misses and the charge is lost.

**P3 — Direction.** The direction held at the moment of the passe, independent of movement.
Diagonals work.

**P4 — Strength.** `charge × position`. It sets distance, from `PASSE_DISTANCE_MIN` to
`PASSE_DISTANCE_MAX`. Flight time still comes from the contact zone, so arc heights are unchanged
and a stronger passe is a faster, flatter-looking one.

**P5 — Position.** Seen from above, a ball within `PASSE_SWEET_SPOT` of the player keeps the whole
charge; it fades to nothing at `PASSE_POSITION_EDGE`.

**P6 — Contact zone.** The nearest zone wins, so timing chooses head (early), chest or feet (late).
Reach is the zone radius + ball radius + `PASSE_REACH_BONUS`.

**P7 — Input.** The arrows are the passe buttons: hold one to charge in that direction, release to
play. `WASD` moves, `Space` jumps. The mapping is only in `HumanController`, which fills
`PlayerIntent.aim` and `PlayerIntent.passe`; a separate button needs no change in `sim/`.

**P8 — No direction.** `Passe` still supports a passe with no direction (random 1.0–1.8 m drift).
The arrow scheme cannot produce one.

**P9 — Feedback.** While charging: a bar over the player and a marker on the sand where the passe
would land with perfect positioning. After it: strength and position in the HUD.

**P10 — Feeder.** *(Replaced by [saque.md](saque.md).)* The next ball is fed after a landing on either side, so a passe over the net can
be watched to the end. Landing on the far half does not reset the touch count.

## Not here yet

Net collision and in/out (WP2), partner as a target, touch types, 3-touch limit (WP5).

## Acceptance criteria

- [x] `tests/selftest.tscn` passes, covering P1–P5, P7, P8 and P10.
- [ ] It feels good to play (manual).
