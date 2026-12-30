# Footvolley

A 2v2 footvolley game in Godot 4 — being built in public, one playable rung at a time.
**Project version: 0.1.0. Current state: v0.1**, the contact prototype, plus the net, faults and scoring of v0.2
and the computer opponent of v0.3. Two against two: you, a computer teammate and two opponents.

![v0.1 court](docs/v0.1-court.png)

## Run it

Godot 4.7.2 is installed for your user and on `PATH`, so from this folder:

```powershell
godot --path .            # editor
godot --path . --headless  # no window — for CI, logs and the self-test
```

`godot` opens the editor (GUI, no console output). Use `godot_console` in a terminal when you want
stdout — headless runs and test output land there.

## Controls

| Key | Action |
|---|---|
| `W` `A` `S` `D` | move |
| Arrows | passe: hold to charge in that direction, release when the ball reaches you |
| `E` | swap to your other player, only when swapping is on |
| `Space` | jump |
| `R` | new match |

You have to play the ball yourself. Run to it holding an arrow; the longer you hold, the further
the passe goes, and the marker on the sand shows where. Let go as the ball reaches you: early plays
it off the head, late off the feet. The charge only counts in full if you are right under the ball.

You control the player with the yellow ring. Your teammate moves along with you, plays the balls nearest
to them and passes to you; when they shout "MINE!", leave it. After you play the ball the next one is
theirs. To play both yourself, set `SWAPPABLE_PLAYERS` to `true` in `src/rules.gd`: the other player
then only waits, and `E` swaps.

You start with the saque: `A` / `D` pick the spot on the end line, then hold an arrow for direction
and strength and let go. Up is straight, a diagonal is angled, a sideways arrow alone is wider. If
the ball lands in on the far half you serve again; otherwise the computer serves, drawing its own
direction and strength.

The computers (red) chase the ball, often pass it to each other first, and return it to where you are not.
While one charges, its marker shows where the ball is going. A yellow arrow at the top of the screen
follows a ball that is too high to see. They misjudge things like anyone; how
much is `AI_LEVEL` in `src/rules.gd`: `easy`, `medium` or `hard`.

Every rally is a point: land the ball in on the far half to win it. You lose it if the ball drops on
your half, goes out, passes outside the posts, or hits the net and falls back. Clipping the net and
going over is fine. Sets go to 18 with two clear points, the third to 15, best of three.

## Layout

Details and rationale: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md). Specs: [docs/specs/](docs/specs).

```
project.godot          renderer, window, input actions
main.tscn              Main / Field / HUD
src/rules.gd           every tunable number, in one place
src/sim/               pure logic, no nodes: BallSim, PlayerSim, Passe, Serve, SimWorld, PlayerIntent,
                       Referee, MatchScore, Match
src/control/           Claim (who takes the ball), HumanController, TeamController (swap), AiController (with ComputerServer for its saque) -> PlayerIntent
src/view/              read-only drawing: CourtProjection, CourtView, BallView, PlayerView, PasseView, FieldView
src/main.gd            wiring and HUD
tests/selftest.tscn    headless asserting test
```

## Two things that are load-bearing

**1. The ball is not a physics body.** It is integrated by hand, and contact is *solved*:
on touch we compute the velocity that lands the ball on a chosen target. Rigid-body
bounces off players produce unreadable chaos; this does not.

**2. The world is 3D, the view is 2.5D.** `x` = along the court (net at 0, our half
negative), `y` = across, `z` = height. `CourtProjection.project()` maps that through a pinhole
camera behind our baseline. Swapping in a real 3D renderer later replaces the view,
not the game.

## Verify

```powershell
godot_console --headless --path . res://tests/selftest.tscn
```

Asserts the projection, ball physics, launch accuracy (within 2 cm), input actions, touch
resolution, the passe, the saque from both sides, the net, faults, score, the computer player (including whole rallies), and the game flow. Exits non-zero on any failure.

## Next

The 3-touch limit, spike and block. See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) §4.
