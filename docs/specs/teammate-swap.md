# Teammate and swap

Branch: `feature/teammate-swap` (from `feature/opponent-ai`). Last part of WP2, see
[ARCHITECTURE.md](../ARCHITECTURE.md). Design background: [FOOTVOLLEY.md](../../FOOTVOLLEY.md) §5.

## Goal

Two players on our half, both playable: passe to your teammate, swap, and play the ball with them.

## Requirements

**T1 — One keyboard, two players.** `TeamController` gives the keys to the active player. `E` swaps.
The active one has a yellow ring on the sand; the second player wears a lighter shirt.

**T2 — The other one waits.** They walk back to their spot (`Rules.TEAM_HOME_X`, `TEAM_HOME_Y`) and stand
there, so you know where to send the ball. They never play it.

**T3 — A swap never plays the ball.** An arrow held while swapping drops the old player's charge
(`PlayerIntent.cancel`) and starts a new one, from zero, for the new player.

**T4 — Saque.** The player whose turn it is becomes the active one, and there is no swap until the ball
is served. A player keeps serving while the team wins; when the team gets the serve back, it is the
other one's turn.

**T5 — Players and teams.** Players 0 and 1 are one per team and 2 is the teammate, so the team is always
`index % 2`. `Match.next_server` is a team.

## Not here yet

- **Automatic swap** to whoever is closer to the ball, and a teammate who moves and plays: WP4.
- **A second red player.** Two computers need to agree on who takes the ball, also WP4.
- **Touch limits**, and no player twice in a row: WP5.

## Acceptance criteria

- [x] `tests/selftest.tscn` passes, covering T1–T4, with one rally won by a passe, a swap and a passe.
- [ ] Swapping in the middle of a rally feels quick enough (manual).
