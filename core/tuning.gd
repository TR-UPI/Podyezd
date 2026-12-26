class_name Tuning
extends RefCounted
## Single source of gameplay numbers (AGENTS.md §3). Change values here, not in scenes.

# --- Player movement (m/s) ---
const WALK_SPEED: float = 3.0
const SPRINT_SPEED: float = 5.5
const CROUCH_SPEED: float = 1.5

# --- Movement feel (m/s², m, deg) ---
const ACCELERATION: float = 14.0            # walk speed reached in ~0.2 s
const DECELERATION: float = 18.0            # stops from walk in ~0.17 s
const AIR_ACCELERATION: float = 3.0
const HEADBOB_STEP_LENGTH: float = 1.4      # metres per step (one bob dip)
const HEADBOB_WALK: float = 0.035           # vertical amplitude; sideways is half
const HEADBOB_SPRINT: float = 0.06
const HEADBOB_CROUCH: float = 0.02
const CAMERA_FOV: float = 70.0
const SPRINT_FOV_BONUS: float = 6.0

# --- Player body (m, s) ---
const STAND_HEIGHT: float = 1.8
const CROUCH_HEIGHT: float = 1.1
const EYE_BELOW_TOP: float = 0.2            # camera = capsule height - this (1.6 standing)
const CROUCH_TRANSITION_TIME: float = 0.2   # seconds to go fully down or up

# --- Stamina ---
const STAMINA_SPRINT_TIME: float = 6.0      # seconds of sprint from full
const STAMINA_RECOVER_TIME: float = 8.0     # seconds from empty to full
const STAMINA_RESUME_FRACTION: float = 0.3  # may sprint again once above this
const STAMINA_REGEN_DELAY: float = 1.0           # pause after sprinting before recovery starts (B1)
const SPRINT_START_COST: float = 0.05            # fraction spent when starting a sprint burst (B1)
const STAMINA_MIN_START_FRACTION: float = 0.15   # below this, starting/releasing locks until RESUME_FRACTION
const STAMINA_HIDDEN_RECOVER_FACTOR: float = 0.5 # slower recovery while hidden in a closet (B3)

# --- Camera / input ---
const MOUSE_SENSITIVITY: float = 0.002      # rad per pixel, multiplied by settings
const MOUSE_MULTIPLIER_MIN: float = 0.25
const MOUSE_MULTIPLIER_MAX: float = 3.0
const BRIGHTNESS_MIN: float = 0.5           # gamma for fx/psx_post.gdshader; 1.0 = as authored
const BRIGHTNESS_MAX: float = 1.5
const CALIBRATION_VISIBLE: float = 0.045    # calibration figure that should stay barely visible...
const CALIBRATION_HIDDEN: float = 0.015     # ...and the one that should disappear (grey before gamma)
const INTERACT_DISTANCE: float = 2.0
const CODE_READ_DISTANCE: float = 3.0       # the door code counts as read from this close...
const CODE_READ_ANGLE_DEG: float = 20.0     # ...within this angle of the view centre

# --- Noise radii (m) ---
const NOISE_STEP: float = 3.0
const NOISE_SPRINT: float = 10.0
const NOISE_CROUCH: float = 0.0
const NOISE_DOOR: float = 10.0
const NOISE_KNOCK: float = 6.5
const NOISE_BOTTLE: float = 14.0

# --- Bottle (m/s, m, s) ---
const BOTTLE_THROW_SPEED: float = 8.0
const BOTTLE_STUN_TIME: float = 2.5
const BOTTLE_SPAWN_AHEAD: float = 0.4       # in front of the camera, so it does not start inside the player
const BOTTLE_LIFETIME: float = 10.0         # removed if it never hits anything

# --- Doors (deg, s) ---
const DOOR_OPEN_ANGLE_DEG: float = 90.0
const DOOR_OPEN_TIME: float = 0.4

# --- Monster (m/s, m, deg, s) ---
const MONSTER_PATROL_SPEED: float = 1.8
const MONSTER_INVESTIGATE_SPEED: float = 2.5
const MONSTER_CHASE_SPEED: float = 4.8
const MONSTER_SIGHT_RANGE: float = 15.0
const MONSTER_SIGHT_ANGLE_DEG: float = 90.0
const SNEAK_SIGHT_RANGE: float = 4.0
const SNEAK_SIGHT_ANGLE_DEG: float = 60.0
const MONSTER_FLASHLIGHT_RANGE: float = 25.0
const MONSTER_KILL_DISTANCE: float = 1.2
const MONSTER_CLOSET_DISTANCE: float = 4.0
const MONSTER_WAIT_MIN: float = 2.0
const MONSTER_WAIT_MAX: float = 4.0
const MONSTER_LOOK_AROUND_TIME: float = 3.0
const MONSTER_SEARCH_TIME: float = 8.0

# --- Flashlight ---
const FLASHLIGHT_CHARGE: float = 120.0
const FLASHLIGHT_BATTERY_BONUS: float = 60.0
const FLASHLIGHT_FLICKER_FRACTION: float = 0.2

# --- Death scare ---
const SCARE_DURATION: float = 1.5
const SCARE_FADE_DURATION: float = 1.0
const SCARE_TURN_TIME: float = 0.15         # camera snaps to the face this fast
const SCARE_SHAKE: float = 0.04             # camera shake amplitude, m
const SCARE_FOV: float = 40.0               # narrower FOV so the face fills the screen
const SCARE_LUNGE_FOV: float = 28.0         # keeps narrowing during the scare: the face pushes in
const SCARE_FLASH_TIME: float = 0.12        # white flash at the moment of capture
const SCARE_JOLT_TIME: float = 0.3          # the shake is three times stronger at first
const SCARE_DROPOUT_TIME: float = 0.05      # a black dropout, like a failing tape...
const SCARE_DROPOUT_GAP_MIN: float = 0.2    # ...repeated at random intervals during the scream
const SCARE_DROPOUT_GAP_MAX: float = 0.5

# --- End screens (s) ---
const DEATH_SCREEN_TIME: float = 3.0        # "You died", then the menu
const WIN_FADE_TIME: float = 1.0            # the exit door opens while the screen goes black
const WIN_SCREEN_TIME: float = 4.0          # "You got out", then the menu

# --- Navigation agent ---
const NAV_AGENT_RADIUS: float = 0.4
const NAV_AGENT_HEIGHT: float = 1.9
const NAV_AGENT_MAX_CLIMB: float = 0.35
const NAV_AGENT_MAX_SLOPE_DEG: float = 40.0

# --- Rendering ---
const RENDER_WIDTH: int = 320
const RENDER_HEIGHT: int = 240
