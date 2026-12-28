class_name Rules
extends RefCounted
## Every tunable number in one place. Nothing here is sacred — the point of
## v0.1 is to play with these until touching the ball feels good.

# --- court geometry (metres) ---
const COURT_HALF_LENGTH := 8.0
const COURT_HALF_WIDTH := 4.0
const NET_HEIGHT := 2.2          ## solid down to the sand, posts on the sidelines

# --- ball ---
const GRAVITY := -18.0          ## heavier than real gravity; reads better on screen
const BALL_RADIUS := 0.11
const BALL_DRAG := 0.15         ## horizontal only, per second (vertical stays exact)
const GROUND_RESTITUTION := 0.62
const SAND_FRICTION := 0.85
const NET_RESTITUTION := 0.25   ## the net gives: a ball into it mostly drops
const NET_FRICTION := 0.6       ## speed along the mesh kept on a hit

# --- player ---
const PLAYER_HEIGHT := 1.8
const PLAYER_WIDTH := 0.62
const PLAYER_SPEED := 5.0
const PLAYER_JUMP := 6.0
const TOUCH_COOLDOWN := 0.15
const NEUTRAL_DRIFT_MIN := 1.0    ## no direction held: random drift. Must exceed contact
const NEUTRAL_DRIFT_MAX := 1.8    ## reach, or standing still juggles forever

# --- passe ---
const PASSE_CHARGE_TIME := 0.8    ## seconds of holding for full strength
const PASSE_BUFFER := 0.15        ## release this early and it still fires when the ball arrives
const PASSE_REACH_BONUS := 0.20   ## added to every contact zone; higher = easier to time
const PASSE_DISTANCE_MIN := 2.5   ## metres an aimed passe travels on a tap...
const PASSE_DISTANCE_MAX := 9.0   ## ...and at full strength
const PASSE_SWEET_SPOT := 0.25    ## ball this close (seen from above) keeps the whole charge
const PASSE_POSITION_EDGE := 0.70 ## at this distance the charge is worth nothing

# --- saque ---
const SERVE_DISTANCE_MIN := 6.0   ## a tap falls short of the net (8 m away)...
const SERVE_DISTANCE_MAX := 15.3  ## ...full strength lands just inside the far line
const SERVE_ANGLE_MAX := deg_to_rad(24.0)  ## sideways arrow alone; a diagonal is half of it
const SERVE_FLIGHT := 1.5
const SERVE_BALL_HEIGHT := 0.25
const COMPUTER_SERVE_PAUSE := 0.6 ## the computer stands still this long before charging
const COMPUTER_SERVE_X_MIN := 1.8 ## it aims this far past the net...
const COMPUTER_SERVE_X_MAX := 6.5 ## ...up to here

# --- scoring --- (footvolleyeurope.com/official-footvolley-rules-2025, 6.2)
const SET_POINTS := 18
const LAST_SET_POINTS := 15       ## the deciding set
const SET_MARGIN := 2
const SETS_TO_WIN := 2
const POINT_PAUSE := 1.6          ## from the end of a rally to the next saque
const SET_PAUSE := 4.0

# --- camera ---
const VIEW_SIZE := Vector2(1280.0, 720.0)  ## design resolution; stretch mode scales it
const CAM_HEIGHT := 8.0         ## high enough to look over the net, not through it
const CAM_DIST := 16.0          ## metres behind our own baseline
const FOCAL := 2140.0
