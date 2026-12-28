# Net, faults and scoring

Branch: `feature/net-faults-scoring` (from `develop`). First part of WP2, see
[ARCHITECTURE.md](../ARCHITECTURE.md). Rules checked against the
[official footvolley rules](https://footvolleyeurope.com/official-footvolley-rules-2025);
the numbers in brackets are its sections.

## Goal

A rally ends for a reason, the reason is shown, and it is worth a point.

## Requirements

**N1 — Solid net.** The ball bounces off both faces and the top edge. The check is swept
(`BallSim._sweep_net`), so no speed skips through. The net gives (`NET_RESTITUTION`), so a ball into
it mostly drops. It is solid down to the sand, so nothing passes under it.

**N2 — Playable.** A ball off the net can still be played, and one that clips the tape and goes over
is good, on a saque too (10.2). Nobody can play a ball that is beyond the net.

**N3 — In and out.** The ball is no longer clamped inside the world. It is in if any part of it
touches the line (8.3). `BallSim.landing` is the exact spot between ticks, and it is marked on the
sand once the rally is over.

**N4 — Who loses the rally** (`src/sim/referee.gd`):

| Call | When | Loser |
|---|---|---|
| ace, ball down | lands in | the team whose half it is |
| out | lands outside | last team to play it |
| net | hits the net and lands on the hitter's half | the hitter |
| outside the posts | crosses beyond a post, at any height (8.4) | last team to play it |
| short | a saque that lands on the server's half without reaching the net | the server |
| double touch | the server plays their own saque before it crosses | the server |

The last four, and out, are a **saque fault** when nobody has touched the ball since the saque.

**N5 — Score** (`src/sim/match_score.gd`). Every rally is a point. Sets to 18, the third to 15, two
clear points, best of three (6.2, 6.3).

**N6 — Who serves** (`src/sim/match.gd`). The winner of the rally (6.1.3). Teams take turns serving
first in a set. The human opens the match. `R` starts a new match.

## Not here yet

- **Touch limits.** Three touches per team (9.1), and the ban on one player touching twice in a row
  (9.1.1), would end every rally while each side has one player. WP5.
- **Player touching the net** (11.3.1). Players are stopped just short of it.
- **Playing back a ball that went outside the posts** (10.1.2). It is called at once.
- **Changing ends.** The camera stays behind our baseline.
- **Second player, swap, opponent AI.** The computer still only serves.

## Acceptance criteria

- [x] `tests/selftest.tscn` passes, covering N1–N6, with 3000 random shots at the net and one whole match.
- [ ] It feels good to play (manual).
