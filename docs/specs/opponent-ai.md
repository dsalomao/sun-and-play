# Opponent AI — the computer returns the ball

Branch: `feature/opponent-ai` (from `feature/net-faults-scoring`). WP3 in
[ARCHITECTURE.md](../ARCHITECTURE.md), D9. Design background: [FOOTVOLLEY.md](../../FOOTVOLLEY.md) §7.

## Goal

The red player receives, chases and returns the ball, so points are rallies. It should win some and
lose some, for reasons a player can see.

## Requirements

**A1 — No hidden help.** `AiController` only fills a `PlayerIntent`. It runs no faster than a player,
charges the same `Passe`, and loses strength for standing in the wrong place.

**A2 — Reads the flight.** Each time the ball changes course (`BallSim.course`) it waits its reaction
time, then predicts the flight with the real integrator (`BallSim.predict`), net included.

**A3 — Chooses the contact.** Head, chest or feet, whichever it can reach in time. When it can reach
none it still runs for the last one.

**A4 — Chooses the shot.** It thinks of a few random spots that a passe from there can reach over the
net, and takes the one hardest for the nearest opponent to get to.

**A5 — Settles the ball.** A deep ball is sometimes played up to itself first, nearer the net. At most
three touches, the real limit, although the referee does not call it yet (WP5).

**A6 — Lets it go.** It leaves a ball that looks out, and can be wrong about it by its own misreading.
It never plays its own short saque.

**A7 — Waits in the middle** of its half, `AI_HOME_X` from the net, when there is nothing to play.

**A8 — Levels are numbers** (`Rules.AI_LEVELS`): reaction, speed, misjudged position, missed target,
ideas per shot. The game ships on `medium` (`Rules.AI_LEVEL`).

**A9 — A high ball is not lost.** Above about 3 m on the far half it is off the top of the screen, so an
arrow on the edge follows it.

## Differences from FOOTVOLLEY.md §7

- Position errors are smaller (0.60 / 0.45 / 0.25 m, not 1.2 / 0.6 / 0.2): the manual passe is worth
  nothing 0.7 m from the ball.
- Running speed is an extra dial. At full speed a player gets to nearly every ball.
- Claim and roles need a partner, so they come with WP4.

## Not here yet

Jumping and spikes, blocking, choosing the level in the game, partner AI.

## Acceptance criteria

- [x] `tests/selftest.tscn` passes, covering A1–A6 and A8 on both halves.
- [x] Two medium computers: most rallies cross the net four times or more, and both sides win points.
- [ ] It feels good to play against (manual).
