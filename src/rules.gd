class_name Rules
extends RefCounted
## Every tunable number in one place. Nothing here is sacred — the point of
## v0.1 is to play with these until touching the ball feels good.

# --- court geometry (metres) ---
const COURT_HALF_LENGTH := 8.0
const COURT_HALF_WIDTH := 4.0
const NET_HEIGHT := 2.2

# --- ball ---
const GRAVITY := -18.0          ## heavier than real gravity; reads better on screen
const BALL_RADIUS := 0.11
const BALL_DRAG := 0.15         ## horizontal only, per second (vertical stays exact)
const GROUND_RESTITUTION := 0.62
const SAND_FRICTION := 0.85

# --- player ---
const PLAYER_HEIGHT := 1.8
const PLAYER_WIDTH := 0.62
const PLAYER_SPEED := 5.0
const PLAYER_JUMP := 6.0
const TOUCH_COOLDOWN := 0.15

# --- touch targeting (metres from the player) ---
const AIM_DISTANCE := 2.5       ## direction held: exact, no scatter
const NEUTRAL_DRIFT_MIN := 1.0  ## no direction held: must exceed contact reach, or
const NEUTRAL_DRIFT_MAX := 1.8  ## standing still juggles forever

# --- camera ---
const VIEW_SIZE := Vector2(1280.0, 720.0)  ## design resolution; stretch mode scales it
const CAM_HEIGHT := 8.0         ## high enough to look over the net, not through it
const CAM_DIST := 16.0          ## metres behind our own baseline
const FOCAL := 2140.0
