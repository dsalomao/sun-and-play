# Partner AI: two against two

Branch: `feature/partner-ai` (from `feature/teammate-swap`). WP4 in
[ARCHITECTURE.md](../ARCHITECTURE.md). Design background: [FOOTVOLLEY.md](../../FOOTVOLLEY.md) §7.

## Goal

You play one player. Your teammate and both opponents are the computer.

## Requirements

**B1 — Swapping is an option.** `Rules.SWAPPABLE_PLAYERS`, off by default. On, you play both of yours, as in
[teammate-swap.md](teammate-swap.md). The red pair is the computer either way.

**B2 — The pair moves as one.** Your teammate mirrors you at full speed: as deep as you, `PAIR_GAP` across. When
you cross well over the middle they take the side you left. The red pair does the same around whichever of
them is on the ball.

**B3 — One of them takes it** (`src/control/claim.gd`), decided once, when the ball changes course: never whoever
just played it, otherwise the nearest to where it lands. Your teammate leaves you the close ones
(`TEAMMATE_YIELD`).

**B4 — They say so.** "MINE!" beside your teammate means leave it.

**B5 — They pass.** A computer usually plays its team's first touch to the partner and sometimes the second
(`AI_PASS_FIRST`, `AI_PASS_SECOND`), aiming a step ahead of them. It misses by as much as its level says.

**B6 — Same player as the opponent.** The teammate is an `AiController` at `Rules.TEAMMATE_LEVEL`, with the same
limits, and serves when it is their turn.

## Not here yet

- The referee calling a fourth touch, or one player twice in a row: WP5. The red pair already keeps to both.
  Your teammate never plays twice in a row but will play a fourth touch, since nobody calls yours.
- Fixed attacker and receiver roles.

## Acceptance criteria

- [x] `tests/selftest.tscn` passes, covering B1–B6, with 80 rallies between two computer pairs.
- [ ] Playing next to the teammate feels natural (manual).
