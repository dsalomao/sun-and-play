# Footvolley — game brief and build plan

**Engine:** Godot 4.x · **Language:** GDScript · **Platform:** Windows desktop first
**Target:** 2v2, human controls one team, AI controls the other
**Status:** v1.1 — view and contact locked (§9); v0.1 spec in §12 is ready to build

---

## 1. The honest scope verdict

Breakout is ~8 hours. **A playable 2v2 footvolley against AI is ~50 hours**, and a demo you'd show
someone is ~200. That's fine — it's a good first real project, because it contains three genuine
problems (arc physics, contact resolution, team AI) instead of one toy problem.

But the risk profile is different, so the plan below is a ladder, not a feature list. **v0.1 decides
whether the game is worth building at all**, and it costs one evening.

---

## 2. The sport, reduced to rules the code cares about

Footvolley is beach volleyball with the hands and arms removed — feet, head, chest and shoulders only.

| Rule | Why the code cares |
|---|---|
| Court 16 × 8 m, net across the middle | Gives you the coordinate system and in/out tests |
| Ball may not touch the ground | Your loss condition, and your core tension |
| **Max 3 touches per side** | A *stateful* constraint that must live outside the physics |
| Block at the net counts as one touch | Two entities can touch within one "touch" |
| No hands or arms | Contact zones are a design constraint, not an art choice |
| Serve from behind the end line | A distinct match state with its own camera and input |
| Net contact / crossing the centre line is a fault | Needs a net-collision layer and a player bounds check |
| Rally scoring, sets | `MatchState` machine with `Serve → Rally → Point → Reset` |

Exact numbers (net height, set length, court padding) vary by competition. **Treat every one as a
constant in a `Rules` resource, and confirm them against an official ruleset before hard-coding.**
Getting the feel right matters more than matching FIVB to the centimetre.

---

## 3. The one architectural decision that saves the project

**Simulate in 3D. Render in 2.5D.**

The world is `x` = along the court length (net at `x = 0`), `y` = across the court width, `z` = height
above the sand. Every calculation — gravity, arcs, net plane, in/out bounds — happens in those three
axes, exactly as it would in a 3D game.

The *view* projects that to the screen: a fixed, slightly elevated camera behind one end line, so the
court reads as a trapezoid, players scale with depth, the ball's height is conveyed by its shadow
plus its offset from that shadow.

Why this and not full 3D: you keep the sport's real geometry (the net is a line, in/out is real,
depth is real) while spending zero time on a 3D asset pipeline, rigging, lighting and camera work.
Why this and not a pure side view: a side view hides the depth axis, so you cannot tell in from out,
and footvolley's best moments are exactly those.

The payoff: the simulation layer stays in 3D, so a later move to a real 3D renderer replaces the
view, not the game. **This is not a dead end.**

---

## 4. The one insight that determines whether it's fun

**Do not let the ball bounce off players with rigid-body physics.**

It is the obvious approach and it produces chaos: rallies die because the ball ricocheted off a knee
at an unreadable angle. Real arcade volleyball — and real footvolley — is a game of *placed* arcs.
Teams deliberately send the ball to a spot.

So, a **hybrid**:

- The **ball** is custom-simulated. Not a `RigidBody`. A projectile with position, velocity and
  optional spin, integrated in `_physics_process(delta)`. Gravity, light drag, ground bounce with
  restitution and sand friction, and a net plane it can hit.
- **Contact is a solver, not a collision.** When the ball enters a player's reach and that player has
  a touch available, you *compute* a launch velocity that sends the ball to a chosen target, using
  the type of touch (foot, chest, head, spike, set) to constrain arc height and speed.

The formula you will use constantly — "throw this from here to there, arriving in T seconds":

```gdscript
# Δhorizontal = d (in x,y), Δheight = h (z), gravity g (negative)
func launch_velocity(from: Vector3, to: Vector3, flight_time: float, g: float) -> Vector3:
    var flat := Vector3(to.x - from.x, to.y - from.y, 0.0) / flight_time
    var vz := (to.z - from.z - 0.5 * g * flight_time * flight_time) / flight_time
    return Vector3(flat.x, flat.y, vz)
```

And its inverse, "where and when will this land" — the AI's entire perception system:

```gdscript
func predict_landing(pos: Vector3, vel: Vector3, ground_z: float, g: float) -> Dictionary:
    var a := -0.5 * g
    var b := vel.z
    var c := pos.z - ground_z
    var disc := b * b - 4.0 * a * c
    if disc < 0.0:
        return {"time": -1.0, "point": pos}
    var t := (-b - sqrt(disc)) / (2.0 * a)
    return {"time": t, "point": Vector3(pos.x + vel.x * t, pos.y + vel.y * t, ground_z)}
```

Choose `flight_time` from the desired pace: `t = clamp(d / touch_speed, min_t, max_t)`. Then clamp
the resulting velocity for a per-touch-type speed cap and you're done. Touch types become data:

| Touch | Speed cap | Min flight time | Allowed contact zone |
|---|---|---|---|
| Serve | 12 m/s | 1.2 s | foot, behind end line |
| Receive / dig | 9 m/s | 1.0 s | feet, chest |
| Set | 7 m/s | 1.4 s | any legal zone |
| Spike | 18 m/s | 0.45 s | head/foot, airborne, forward |
| Block | 10 m/s | 0.3 s | chest/head at net |

Numbers are placeholders to tune, not realism. **Readability beats accuracy every time** — if a spike
looks unfair, slow it down.

---

## 5. Control scheme

> **Superseded 2026-12-28** by the manual passe: [docs/specs/passe.md](docs/specs/passe.md).
> Kept for the reasoning.

Recommended: **auto-contact with directional intent.**

- Move the active player in the court plane (WASD / left stick).
- Jump (Space / A).
- The ball auto-contacts when it enters the player's zone and the touch budget allows — no "kick"
  button, because timing a button press on a 0.4 s window against an arc is miserable at first.
- **Direction held at the moment of contact aims the return.** Hold left → the ball goes left. Neutral
  → it goes forward to the middle of the far court.
- Modifier for a deliberate spike: jump + direction toward the net.

Why: footvolley is about *positioning and anticipation*, not about dexterity timing. Auto-contact
keeps the skill in the movement, and it's dramatically easier to make feel good. Add a manual
"power" modifier in v0.5 if the auto version feels too passive.

**Partner control:** you control whichever of your two players is closer to the predicted landing
point; a swap button lets you override. This is how every team sports game solves it, and it's the
only scheme that survives 2v2.

---

## 6. Architecture

Small and boring on purpose. Six nodes, one state machine.

```
Match (Node)                 # owns the state machine, score, serve order
├── Court (Node2D)           # lines, sand, projection helpers, in/out tests
├── Net (Node2D)             # a plane at x = 0 with a height; collision for the ball
├── Ball (Node2D)            # custom simulation, not a physics body
├── TeamHome (Node2D)
│   ├── Player (CharacterBody2D)   # movement + contact zones + touch cooldown
│   └── Player
└── TeamAway (Node2D)
    ├── Player
    └── Player
```

| Script | Responsibility |
|---|---|
| `match.gd` | FSM: `Serve → Rally → Point → Reset`. Owns score and who serves. |
| `rules.gd` (`Resource`) | Every constant: court size, net height, gravity, touch limits, speeds. |
| `ball.gd` | Integrate, bounce, net collision, expose `predict_landing()`. |
| `player.gd` | Move, jump, expose contact zones, emit `touched(ball, zone)`, cooldown. |
| `team.gd` | Touch budget, "who takes it" resolver, active-player selection. |
| `ai_controller.gd` | Per-team: perceive → choose target → move → request touch. |
| `court.gd` | World↔screen projection, `is_in_bounds()`, `is_our_side()`. |

**The 3-touch rule belongs in `team.gd`, not in the ball or the player.** It's a rule about a team's
*attempt*, not about physics. Contacts are events; the team increments a counter and the match resets
it. Keep that layer pure and synchronous — it's the one part you can genuinely unit-test.

**Do not build:** an ECS, a DI container, a generic event bus, a plugin system, or a "footvolley
framework". Four players and one ball. If you catch yourself writing `abstract_base_contact_strategy`,
delete it.

---

## 7. AI design

2v2 with a net is a coordination problem, and a naive "everyone chases the ball" AI looks broken
immediately. Three layers, each small:

1. **Claim.** Each AI player scores how far it is from the predicted landing point and how good its
   angle is. Highest score takes the ball; the other player *goes to its role position* and stops
   competing. This one mechanism fixes 80% of the "AI looks stupid" problem.
2. **Role.** With a claim in place, roles are positional: the player nearest the net becomes the
   attacker, the deep one receives. Assign roles per rally from the claim, not statically.
3. **Intent.** With the ball claimed: move to the landing point, wait for the ball to enter the
   contact zone, then choose a target (open court, deep corner, or over the block) and touch.

Difficulty is three scalar dials, not different code paths:

| Dial | Easy | Medium | Hard |
|---|---|---|---|
| Reaction delay | 0.35 s | 0.18 s | 0.08 s |
| Positional error | 1.2 m | 0.6 m | 0.2 m |
| Target error | 2.0 m | 0.9 m | 0.3 m |
| Plays a spike | rarely | sometimes | often |

Ship `medium`, keep `hard` as the thing that beats you. **Tune difficulty last** — it's meaningless
until the ball feels right.

---

## 8. The ladder

Each rung is playable and each one answers a question. Do not skip.

| Version | Build | Hours | Answers | Done when |
|---|---|---|---|---|
| **v0.1** | Court, net, ball physics, one player, keepy-uppy counter | 6–8 | *Is the ball fun to touch at all?* | You can keep it up 10 times and it feels good |
| **v0.2** | Serve, net collision, in/out, two players, swap, scoring | 8–10 | *Does the rally loop work?* | You can play a point against nobody |
| **v0.3** | One opponent AI (claim + chase + return) | 10–12 | *Is beating something satisfying?* | 4+ exchange rallies, AI both wins and loses points |
| **v0.4** | Partner AI, roles, swap policy | 10–12 | *Does 2v2 cohere?* | Your partner stops being an obstacle |
| **v0.5** | 3-touch enforcement, spike, block, target aiming | 12–15 | *Is there depth?* | You can construct receive → set → spike |
| **v0.6** | Menus, audio, art pass, difficulty, game feel | 40–80 | *Would a stranger play this?* | Someone plays 10 minutes unprompted |

**≈47–60 hours to v0.5.** That's the real answer to "how much work": roughly two months at 8 h/week
for a game that looks like a prototype. Budget the other half for v0.6 if you want to show it.

---

## 9. Decisions — locked 2026-10-26

**A. View — 2.5D, elevated camera behind your end line.** Chosen over side view (hides the depth
axis, so in/out becomes guesswork) and over full 3D (3× the work, not viable as a first project).
The simulation stays 3D (§3), so a later renderer swap touches `court.gd`'s projection and nothing
else.

**B. Contact — auto-contact with directional aim.** *(Changed 2026-12-28 to a manual passe, see
[docs/specs/passe.md](docs/specs/passe.md).)* Chosen over a timing button: the skill lives in
positioning and anticipation, which is what footvolley actually rewards, and it keeps the 3-touch
structure about intent rather than reflexes.

Both were cheap before v0.1 and become expensive at v0.4. If a later experiment wants to revisit B,
add it as an *optional* modifier — never as a replacement for the default.

---

## 10. Risks, in order of how likely they are to kill the project

1. **Unreadable arcs.** If you can't tell where the ball is going, nothing else matters. Fix: shadow
   decal, a landing-spot marker for the AI's claim, and a slightly exaggerated gravity feel.
2. **Contact feels random.** Fix: generous contact zones, a touch cooldown so you can't double-tap,
   and never let a touch produce a velocity the player didn't intend.
3. **AI coordination looks broken.** Fix: the claim mechanism in §7 — build it at v0.3, not v0.5.
4. **Net collision edge cases.** The ball intersecting the net plane while below net height is a
   special case that will eat a weekend. Use a swept check, not overlap.
5. **Scope creep at v0.4.** By then you'll want a season mode, a career, and a referee. Write them
   in a `LATER.md` and don't open it.

---

## 11. Asset policy for now

Placeholder only, until v0.6: flat colour rectangles for players, a circle with a shadow for the
ball, lines for the court, two rectangles for the net. **A footvolley prototype with grey boxes that
feels good is 90% of the project.** Art is a purchase, not a phase — Kenney or an itch.io beach pack
later, when the game is worth skinning.

---

## 12. v0.1 implementation spec

Goal: court, net, ball, one player, keepy-uppy counter. No rules, no AI, no art.

**Projection.** One function on `court.gd`; every drawable goes through it. As built:

```gdscript
const VIEW_SIZE := Vector2(1280.0, 720.0)   # design resolution, not the live viewport
const FOCAL := 2140.0
const CAM_HEIGHT := 8.0     # metres above the sand
const CAM_DIST := 16.0      # metres behind our baseline

func project(p: Vector3) -> Vector2:
    var depth: float = maxf(p.x - cam_x, 0.5)   # cam_x = -(COURT_HALF_LENGTH + CAM_DIST)
    var f: float = FOCAL / depth
    return Vector2(VIEW_SIZE.x * 0.5 + p.y * f, horizon_y() + (CAM_HEIGHT - p.z) * f)
```

Derive `horizon_y` from `VIEW_SIZE`, never from `get_viewport_rect()` — a headless run reports a
square viewport and the whole court silently jumps off screen.

Draw in ascending `project(p).y` so the far side of the court is painted first, then the near side,
then the ball and players by depth.

**Constants for v0.1 (`rules.gd`):** court 16 × 8 m · net 2.2 m · gravity −18 m/s² (heavier than
real gravity; it reads far better on screen) · ball radius 0.11 m · horizontal drag 0.15 · ground
restitution 0.62 · sand friction 0.85 · leave 0.15 s between touches.

**What the build changed, and why** — four things the plan got wrong or left implicit:

1. **Drag has to be horizontal-only, or the solver lies.** Applying drag to all three axes while
   solving analytically lands the ball 47 cm short and 34 cm high on a 1.4 s flight. Restricting
   drag to `x`/`y` makes the vertical solve exact, and horizontal decay has a closed form worth
   using: `d = v₀(1 − e^(−kt))/k`, so `v₀ = d·k/(1 − e^(−kt))`. As built, `launch_to()` lands within
   1 cm — verified, not assumed.
2. **The camera at 6 m made the net a wall.** With a 2.2 m net at 20 m depth, the sight line over
   the net only reaches the sand at 31.6 m — past the opponent's baseline. Raise to 8 m and keep the
   net body almost transparent (5% fill), or the far court is unreadable.
3. **The ball has to spawn on the player.** A ball that drops 1 m away demonstrates nothing on the
   first run. Spawn it directly above, so the first thing you feel is a touch.
4. **A neutral touch can't return to the player.** Aimed back at your own feet, the ball headers
   itself forever with no input. Neutral touches now land 1.0–1.8 m away in a random direction;
   aimed touches stay exact, so aiming is what earns control.

**Ball** (`_physics_process`): `vel.z += g * delta`, `vel *= 1.0 - drag * delta`, `pos += vel *
delta`, ground bounce when `pos.z < radius` (reflect z, apply restitution, damp horizontal by
friction), then draw the shadow at `project(Vector3(pos.x, pos.y, 0.0))`.

**Player:** `CharacterBody2D` for (x, y) movement, with z tracked by hand for jumps — do not use
3D physics. Contact zones are three spheres in world space: feet at z ≈ 0.3, chest at z ≈ 1.2, head
at z ≈ 1.75, each radius ≈ 0.45. Contact fires the solver from §4, then a 0.15 s cooldown.

**Acceptance criteria — v0.1 is done when all of these are true:**

- [ ] The court draws as a correct trapezoid, net on the x = 0 line
- [ ] The ball arcs, lands, bounces, and comes to rest without jitter
- [ ] The shadow makes the ball's height readable at a glance, at any depth
- [ ] Walking into the ball pops it up off foot / chest / head with visibly different arcs
- [ ] The keepy-uppy counter increments, and doing 10 in a row is satisfying rather than fiddly
- [ ] Steady 60 fps, with no per-frame allocation inside the ball or player update

That last item is the gate for the whole project. If 10 keepy-uppies feel good, build v0.2. If they
feel like fighting the game, fix contact zones and arc speeds before writing another system.
