# Footvolley

A 2v2 footvolley game in Godot 4 — being built in public, one playable rung at a time.
**Project version: 0.1.1. Current state: v0.1**, the contact prototype. No rules, no AI, no opponents yet.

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
| `R` | reset the ball above you |

Contact is automatic: walk into the ball (or let it fall on you) and it comes off your
feet, chest or head with a different arc. Hold a direction as you touch to steer it exactly;
with no direction held it drifts a step or two away, so you have to chase it. The juggle
count resets when the ball hits the sand.

## Layout

```
project.godot      renderer + window; GL Compatibility (right choice for 2D)
main.tscn          Court / Ball / Player / HUD, nothing else
src/rules.gd       every tunable number, in one place
src/court.gd       world -> screen projection, draws sand and net
src/ball.gd        custom projectile + the exact launch solver
src/player.gd      movement, jump, the three contact zones
src/main.gd        wires it up, solves contacts, counts juggles
tests/selftest.tscn headless numeric check
```

## Two things that are load-bearing

**1. The ball is not a physics body.** It is integrated by hand, and contact is *solved*:
on touch we compute the velocity that lands the ball on a chosen target. Rigid-body
bounces off players produce unreadable chaos; this does not.

**2. The world is 3D, the view is 2.5D.** `x` = along the court (net at 0, our half
negative), `y` = across, `z` = height. `court.gd:project()` maps that through a pinhole
camera behind our baseline. Swapping in a real 3D renderer later replaces the projection,
not the game.

## Verify

```powershell
godot_console --headless --path . res://tests/selftest.tscn
```

Checks the projection puts the court on screen, the ball simulates without exploding,
`launch_to()` arrives within 2 cm of its target, the ball redraws, drops reset the count, and
juggling needs movement but stays playable. Exits non-zero if any check fails.

## Next

v0.2 — serve, net collision, in/out, two players, scoring. See `FOOTVOLLEY.md` §8.
