# Footvolley — architecture and delivery plan

Status: **draft 1, 2026-10-28.** Companion to [FOOTVOLLEY.md](../FOOTVOLLEY.md) (game design) —
this file owns *how it is built*. Each work package has its own spec under
[docs/specs/](specs/); a package is not started until its spec exists, and it is not done until
its acceptance criteria pass.

## 1. Principles

1. **Simulate in 3D, render in 2.5D.** `x` along the court (net at 0), `y` across, `z` height.
2. **The ball is hand-integrated and contact is solved**, never a rigid-body bounce.
3. **Simulation never touches the scene tree or `Input`.** It is plain `RefCounted` code that can
   run headless, in a test, at any speed.
4. **One clock.** Everything advances by the same `delta`. No per-object time scales.
5. **Controllers produce intents; players consume them.** A human, an AI and a replay are
   interchangeable.
6. **Views only read state.** They never mutate the simulation.
7. **No frameworks.** No ECS, DI container or generic event bus (FOOTVOLLEY.md §6).

## 2. Layers

```
src/
  rules.gd              every tunable number (const)
  sim/                  pure logic, no nodes, no Input
    ball_sim.gd         BallSim      integrate, bounce, launch solver
    player_sim.gd       PlayerSim    movement, jump, contact zones, cooldown
    passe.gd            Passe        charge, direction, strength, target of every ball touch
    player_intent.gd    PlayerIntent what a controller wants this tick
    sim_world.gd        SimWorld     one clock: steps players + ball, resolves touches, emits events
    serve.gd            Serve        saque: direction + strength -> landing spot
    referee.gd          Referee      what happened -> who won the rally, and why
    match_score.gd      MatchScore   points, sets, match
    match.gd            Match        SERVE -> RALLY -> POINT -> OVER; owns world, referee, score
  control/
    human_controller.gd HumanController   InputMap actions -> PlayerIntent
    team_controller.gd  TeamController    gives the keyboard to one of our two players; swap
    claim.gd            Claim             which player of a pair takes the ball
    computer_server.gd  ComputerServer    random saque -> PlayerIntent; used by AiController
    ai_controller.gd    AiController      the opponent: reads the ball, runs, plays -> PlayerIntent
  view/                 reads sim state, draws with _draw()
    court_projection.gd CourtProjection   world -> screen (static)
    court_view.gd       CourtView    sand, lines, net
    ball_view.gd        BallView     ball + shadow
    player_view.gd      PlayerView   body + shadow
    passe_view.gd       PasseView    charge bar + landing marker
    field_view.gd       FieldView    the one node: draws ground, then actors sorted by depth
  main.gd               wires controllers, Match and views; HUD
tests/                  headless tests
docs/                   specs and decisions
```

Dependency direction is one-way: `view → sim`, `control → sim`, `main → everything`.
`sim` depends only on `Rules`.

### Per-tick flow

```
TeamController.read()   ─┐
AiController.read()      ├─> PlayerIntent ─> SimWorld.step(dt, intents)
                         ┘                    ├─ PlayerSim.step(intent, dt)
                                              ├─ BallSim.tick(dt)
                                              ├─ Passe fires + contact -> BallSim.launch_to(...)
                                              └─ emits served / touched / ball_hit_net / ball_crossed / ball_landed
Match passes those to Referee, scores the rally and decides who serves
main.gd listens to Match and SimWorld signals (HUD)
FieldView._process -> queue_redraw -> draws from SimWorld state
```

## 3. Decisions

| # | Decision | Date | Why |
|---|---|---|---|
| D1 | Test framework: **gdUnit4** | 2026-10-28 | Scene runner + CLI for CI. Installed in WP1. |
| D2 | Rendering: **keep `_draw()`**, add depth sorting | 2026-10-28 | Grey-box policy (FOOTVOLLEY.md §11). Sprites are a v0.6 purchase. |
| D3 | **Remove the ball time-scale workaround** | 2026-10-28 | The "too fast" report was a missing `queue_redraw()`, not simulation speed. One clock only. |
| D4 | Opponent AI comes **after** rally/scoring; until then a random direct-pass **Feeder** | 2026-10-28 | Lets the loop be played and tuned without building AI first. |
| D5 | Gitflow: `main` ← `develop` ← `feature/*` / `bugfix/*` | 2026-10-28 | Project standard. |
| D6 | Contact is a **manual passe** (hold to charge, release at the ball), one module for touch, pass and attack | 2026-12-28 | Replaces auto-contact (FOOTVOLLEY.md §5, §9 B). Spec: [passe.md](specs/passe.md). |
| D7 | A **saque reuses the passe's direction and strength**, for human and computer alike; replaces the Feeder of D4 | 2026-12-28 | One mechanic to learn and tune. Spec: [saque.md](specs/saque.md). |
| D8 | WP2 is split: **net, faults and scoring**, then the opponent AI (WP3), then the second player and swap | 2026-12-28 | Points come first, then someone to play them against. |
| D9 | The computer **plays through `PlayerIntent` and the same passe**, with no hidden help; difficulty is numbers in `Rules.AI_LEVELS` | 2026-12-28 | It can be beaten the way a person can. Spec: [opponent-ai.md](specs/opponent-ai.md). |
| D10 | Swap is **manual** (`E`) and the other player only waits; automatic swap comes with the partner AI (WP4) | 2026-12-29 | Shows what the partner has to do before writing it. Spec: [teammate-swap.md](specs/teammate-swap.md). |
| D11 | You play **one player**; swapping is an option, off by default. Teammate and both opponents share one AI | 2026-12-30 | Swapping and passing at once was too hard, and real pairs move together. Spec: [partner-ai.md](specs/partner-ai.md). |

## 4. Work packages

| # | Package | Est. h | Spec | Done when |
|---|---|---|---|---|
| WP0 | Foundation refactor + Feeder stand-in | 6–8 | [wp0-foundation.md](specs/wp0-foundation.md) | Behaviour preserved, layers split, asserting self-test green |
| WP1 | gdUnit4 + CI | 3–4 | _to write_ | CI green on `develop`; `predict_landing` tested against the integrator |
| WP2 | v0.2 rally loop: swept net collision, in/out, serve, 2 players + swap, scoring, `Match` FSM | 8–10 | [net-faults-scoring.md](specs/net-faults-scoring.md) + [teammate-swap.md](specs/teammate-swap.md) | A point can be played against nobody |
| WP3 | v0.3 opponent AI: perception, chase, target choice, difficulty dials (claim moves to WP4, it needs a partner) | 10–12 | [opponent-ai.md](specs/opponent-ai.md) | 4+ exchange rallies; AI wins and loses points |
| WP4 | v0.4 partner AI, two against two | 10–12 | [partner-ai.md](specs/partner-ai.md) | Partner stops being an obstacle |
| WP5 | v0.5 depth: 3-touch rule (`Team`), spike, block, touch types as data | 12–15 | _to write_ | receive → set → spike is playable |
| WP6 | v0.6 product: menus, audio, art, feel, settings, export, playtests | 40–80 | _to write_ | A stranger plays 10 minutes unprompted |

WP0–WP5 ≈ 50–60 h. Specs for later packages are written when the previous one finishes.

## 5. Known debt and risks

- **Launch solver error ≈ 1.1 cm** (continuous equations vs discrete integrator). Acceptable for
  gameplay; AI aiming (WP3) must tolerate it, or the integrator becomes semi-analytic.
- **`predict_landing` must model horizontal drag.** The closed form in FOOTVOLLEY.md §4 assumes none.
  Done in WP3: `BallSim.predict()` steps the real integrator and is tested against the real ball.
- **The net stops low shots, but the aim marker does not know it.** A saque or passe aimed just past the
  net can hit it.
