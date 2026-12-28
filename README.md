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
| `W` `A` `S` `D` | move — also aims your next touch in the direction you hold |
| `Space` | jump |
| `R` | back to the waiting state |

Contact is automatic: walk into the ball (or let it fall on you) and it comes off your
feet, chest or head with a different arc. Hold a direction as you touch to steer it
exactly; with no direction held, it drifts 1.0–1.8 m in a random direction, so you have to chase it.
The ball waits on the far side until you press a move key or `Space`, then a stand-in
opponent throws a random pass at you. It throws another when the ball lands or crosses the net.

## Layout

Details and rationale: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md). Specs: [docs/specs/](docs/specs).

```
project.godot          renderer, window, input actions
main.tscn              Main / Field / HUD
src/rules.gd           every tunable number, in one place
src/sim/               pure logic, no nodes: BallSim, PlayerSim, SimWorld, PlayerIntent, Feeder
src/control/           HumanController: InputMap -> PlayerIntent
src/view/              read-only drawing: CourtProjection, CourtView, BallView, PlayerView, FieldView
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
resolution, the feeder, and a 20 s run of the game flow. Exits non-zero on any failure.

## Next

WP1 — gdUnit4 and CI, then v0.2 rally loop. See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) §4.
