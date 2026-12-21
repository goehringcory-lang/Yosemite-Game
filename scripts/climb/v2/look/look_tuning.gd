class_name LookTuning
extends RefCounted
## Every number thread 10's look (camera, wall, light, sound) is tuned by, in
## one place. Metres and seconds unless it says pixels.

# ---------------------------------------------------------------- camera
## Zoom stops. The climber and wall are pixel art, so the camera rests only
## on these (it eases between them); 0.5 shows the whole pitch to read it.
const ZOOM_CLOSE := 1.0
const ZOOM_WIDE := 0.5
## Where the camera looks while climbing: this far above the hips, so there
## is more rock to come on screen than rock behind you...
const CLIMB_LIFT := 1.3
## ...plus this share of the way toward the aimed hold, at most LEAD_MAX.
const LEAD_SHARE := 0.35
const LEAD_MAX := 1.2
## The hips can drift this far (half-width, half-height) before the frame
## moves; then it glides to frame them afresh.
const DEAD_ZONE := Vector2(0.2, 0.3)
## How quickly the view gets where it's going (1/s; higher = quicker). The
## view is on a spring, so it starts as gently as it stops.
const RATE_CLIMB := 7.5
const RATE_LEAD := 5.0
const RATE_WORK := 5.0
const RATE_READ := 6.0
const RATE_LOOK := 5.0
const RATE_BELAY := 2.2
const RATE_RESULT := 1.6
const RATE_ZOOM := 4.5
const RATE_ZOOM_SLOW := 2.2
## The place it heads for is softened too, at this many times its rate.
const SOFTEN := 1.4
## With Camera moves off everything runs at this share of its rate.
const CALM_RATE := 0.6
## Reading the pitch: a moment on you, a glide up the line to the anchor at
## about READ_SPEED (m/s), a moment there, and back down.
const READ_START_HOLD := 0.7
const READ_TOP_HOLD := 1.1
const READ_SPEED := 5.0
const READ_MIN_TIME := 1.3
const READ_MAX_TIME := 3.5
## Scanning by hand: metres for a tap, then metres a second while held.
const SCAN_STEP := 1.5
const SCAN_SPEED := 7.0
const SCAN_AFTER := 0.2
## Looking up (or down) from the wall: the view centres this far off the hips.
const LOOK_AHEAD := 6.0
## The belay: a moment close in on the anchor, then back to show the whole
## pitch under you, centred this far below the hips.
const BELAY_HOLD := 1.0
const BELAY_DROP := 5.0
## A rest on a good stance lets the view breathe out for this long, once for
## every REST_EVERY metres of climbing.
const REST_TIME := 3.5
const REST_EVERY := 4.0
## A fall: the view hangs back this long, picking up from RATE_FALL_START to
## RATE_FALL as the climber drops away...
const FALL_HANG := 0.35
const RATE_FALL_START := 2.0
const RATE_FALL := 10.0
## ...looking this far below them, never letting them further than FALL_KEEP
## from the middle of the screen...
const FALL_BIAS := 1.0
const FALL_KEEP := 3.4
## ...runs on past the catch (m/s for each metre dropped, at most)...
const CATCH_PUSH := 0.8
const CATCH_PUSH_MAX := 4.0
## ...then, this long after, settles on you and the piece that held.
const FALL_SETTLE := 0.7
const RATE_FALL_SETTLE := 3.0
## The catch shakes (vertical only) by min(SHAKE_MAX, SHAKE_BASE +
## SHAKE_PER_M x drop) pixels, dying away over SHAKE_TIME.
const SHAKE_BASE := 3.0
const SHAKE_PER_M := 2.0
const SHAKE_MAX := 10.0
const SHAKE_TIME := 0.25
## A committed move settles the view down a touch (pixels, seconds).
const SETTLE_PX := 2.5
const SETTLE_TIME := 0.12
## One pitch dissolves into the next over this many seconds.
const DISSOLVE_TIME := 0.6
## At most this much sky (m) shows past each side of the wall's painted rock.
const SIDE_SKY := 1.5
## Where the climber sits across the screen (0 left .. 1 right), so the
## valley shows past the arete on the right.
const FRAME_X := 0.44

# ---------------------------------------------------------------- wall
## Painted rock around the climbable face (m): to the left, to the right
## (then the arete and sky), below the start, above the top anchor.
const MARGIN_LEFT := 7.0
const MARGIN_RIGHT := 2.2
const MARGIN_BELOW := 2.5
const MARGIN_ABOVE := 4.0
## Crack width on the Camalot scale (0..7) -> drawn width in pixels.
const CRACK_PX_MIN := 1.5
const CRACK_PX_PER := 0.9
## Holds within this distance of the hips get a faint chalk tick (reach + 1 m).
const TICK_RANGE := 2.4
## Pixels a still frame is drawn at (the wall paints at PX_PER_M).
const PX := 60.0

# ---------------------------------------------------------------- light
## Headlamp radius (m) and how far toward the aimed hold it points.
const LAMP_RADIUS := 3.1
## The lantern at a bivouac reaches further (m), and a portaledge hangs this
## far below its anchor (m).
const LANTERN_RADIUS := 4.2
const PORTALEDGE_BELOW := 1.9
const LAMP_LEAN := 0.5
## The lamp follows the head and the eyes at this rate (1/s).
const RATE_LAMP := 7.0
## The light glides after the clock at this rate (1/s), unless the clock has
## jumped more than LIGHT_JUMP hours, when it cuts.
const RATE_LIGHT := 1.2
const LIGHT_JUMP := 3.0
## Rock goes wet or dries this fast (share a second).
const RATE_WET := 0.12
## Raking sun never gets weaker than this on a lit face, so holds read.
const SUN_MIN := 0.25

# ---------------------------------------------------------------- sound
## A sound id never plays twice within this many seconds.
const SOUND_GAP := 0.08
## Breathing starts at this pump and is loudest at 1.
const BREATH_FROM := 0.4
## Seconds the beds and breathing duck on a fall, and by how many dB.
const DUCK_TIME := 0.6
const DUCK_DB := -6.0
## A route this tall (m) is fully exposed (the beds turn to wind).
const EXPOSED_M := 460.0
