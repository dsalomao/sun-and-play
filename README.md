# Footvolley

A 2v2 footvolley game in Godot 4 — being built in public, one playable rung at a time.
**Project version: 0.1.0. Current state: v0.1**, the contact prototype. No rules, no AI, no opponents yet.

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
| `Space` | jump |
| `R` | back to your saque |

You have to play the ball yourself. Run to it holding an arrow; the longer you hold, the further
the passe goes, and the marker on the sand shows where. Let go as the ball reaches you: early plays
it off the head, late off the feet. The charge only counts in full if you are right under the ball.

You start with the saque: `A` / `D` pick the spot on the end line, then hold an arrow for direction
and strength and let go. Up is straight, a diagonal is angled, a sideways arrow alone is wider. If
the ball lands in on the far half you serve again; otherwise the computer serves, drawing its own
direction and strength. The computer does not play the ball yet.

## Layout

Details and rationale: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md). Specs: [docs/specs/](docs/specs).

```
project.godot          renderer, window, input actions
main.tscn              Main / Field / HUD
src/rules.gd           every tunable number, in one place
src/sim/               pure logic, no nodes: BallSim, PlayerSim, Passe, Serve, SimWorld, PlayerIntent
src/control/           HumanController, ComputerServer -> PlayerIntent
src/view/              read-only drawing: CourtProjection, CourtView, BallView, PlayerView, PasseView, FieldView
src/main.gd            game flow and HUD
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
resolution, the passe, the saque from both sides, and the game flow. Exits non-zero on any failure.

## Next

WP1 — gdUnit4 and CI, then v0.2 rally loop. See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) §4.
