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

# --- our team ---
## true: you play both players of your team and swap between them with E.
## false: you play one, and the computer plays your teammate.
const SWAPPABLE_PLAYERS := false
const TEAMMATE_LEVEL := "medium"  ## a row of AI_LEVELS
const TEAMMATE_YIELD := 0.5       ## metres nearer to the ball it must be than you to take it
const TEAM_HOME_X := 4.4          ## metres from the net where players of a pair wait
const TEAM_HOME_Y := 2.0          ## and to the side; the two stand twice this apart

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

# --- computer player --- (see src/control/ai_controller.gd)
## Difficulty is only these numbers, never different code.
##   reaction  seconds before it reads a new ball
##   speed     share of PLAYER_SPEED it runs at
##   position  metres it can misjudge where to stand; costs strength, like for anyone
##   target    metres its shot can miss the spot it wanted
##   ideas     shots it thinks of before taking the best; more finds the open court
const AI_LEVELS := {
	"easy": {"reaction": 0.35, "speed": 0.75, "position": 0.60, "target": 2.0, "ideas": 1},
	"medium": {"reaction": 0.18, "speed": 0.85, "position": 0.45, "target": 0.9, "ideas": 3},
	"hard": {"reaction": 0.08, "speed": 1.0, "position": 0.25, "target": 0.3, "ideas": 10},
}
const AI_LEVEL := "medium"
const AI_HOME_X := 4.4            ## metres from the net where it waits
const AI_CONTROL_CHANCE := 0.5    ## how often it settles a deep ball first instead of returning it
const AI_CONTROL_DEPTH := 4.0     ## "deep": further from the net than this
## A pair moves as one: whoever is not playing the ball goes as deep as their partner and
## stays this far across, on the emptier side.
const PAIR_GAP := 4.0
const PAIR_SWITCH_Y := 1.0        ## partner this far past the middle: change sides
const PAIR_EDGE_Y := 3.0          ## never wider than this
const PAIR_NET_X := 2.0           ## never nearer the net...
const PAIR_BACK_X := 6.5          ## ...or deeper
const AI_PASS_FIRST := 0.8        ## how often it plays its team's first touch to the partner
const AI_PASS_SECOND := 0.4       ## and the second, instead of returning the ball
const AI_MAX_TOUCHES := 3         ## it keeps to the real limit although nobody calls it yet
const AI_NET_MARGIN := 0.25       ## metres of air it wants between ball and tape
const AI_LEAVE_MARGIN := 0.35     ## it lets a ball go that looks this far out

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
