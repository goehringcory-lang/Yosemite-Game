class_name FallsTuning
extends RefCounted
## The numbers behind falls and the partner (thread 7). One place to tune.
## Fable advised the shape of every rule here (2026-11-26).

# --- move risk: a floor-gated sum of named causes, multiplied by pump
## Weights of the base causes (each squared or powered so small flaws stay small).
const W_SECURITY := 0.55
const W_STRAIN := 0.25
const W_HOLD := 0.15
## Pump multiplies the base, never adds: x PUMP_FRESH when fresh, up to
## x (PUMP_FRESH + PUMP_GAIN) near pumped out. Pump below PUMP_FROM barely counts.
const PUMP_FRESH := 0.25
const PUMP_GAIN := 1.6
const PUMP_FROM := 0.45
## Flat adds.
## Wet rock (V2Modifiers.wet 0..1, or a wet streak on the wall): up to WET on
## the hold you move to, by how much its kind leans on friction and how small
## it is, plus up to WET_FEET as the feet get less secure.
const WET := 0.10
const WET_FEET := 0.10
const WET_ZONE := 0.8
const WET_KIND := {
	&"jug": 0.1, &"horn": 0.1, &"jam": 0.15, &"stance": 0.0, &"edge": 0.55, &"sidepull": 0.55,
	&"undercling": 0.5, &"pocket": 0.5, &"pinch": 0.75, &"gaston": 0.8, &"crimp": 0.9, &"sloper": 1.0,
}
const OUT_OF_SEQUENCE := 0.15
const DYNO := 0.10
## A sloppy stance can slip even fresh: SLOPPY * (BodyTuning.SECURE_FROM -
## security), times (1 + pump factor), on moves the ring shows amber for
## "insecure". Reading the wall for a better stance takes it away (2026-12-20).
const SLOPPY := 0.6
const DYNO_OVERSHOOT := 0.25
## With thread 4's effort: small holds get this much riskier as
## hold_factor() drops from 1 (reliable) to 0 (full pump).
const SMALL_HOLD_PUMP := 0.2
## Runout fear (thread 4's ClimbFear): sewing-machine leg. W_FEAR * fear^2,
## less with good feet (x 1 - FEAR_SECURITY * security), plus FEAR_PER_M a
## metre past full fear (so jug ground can't be run out for ever; the Light
## setting still gets at least FEAR_FLOOR_SCALE of it). Fable 2026-11-30.
const W_FEAR := 0.22
const FEAR_SECURITY := 0.5
const FEAR_PER_M := 0.06
const FEAR_FLOOR_SCALE := 0.5
## Coming off boxed at this much fear: the partner says fear did it.
const FEAR_CAUSE := 0.5
## Below this a move is solid: it never fails (a 2% fall on a jug reads as a bug).
const DEAD_ZONE := 0.08
## The highest risk short of being pumped out.
const RISK_CAP := 0.85
## The "relaxed" assist scales risk by this.
const RELAXED := 0.6

# --- the hidden meter (no streaks of bad luck): each risky move adds its
# risk; you come off when the meter passes a threshold drawn after each fall.
const THRESHOLD_MIN := 0.35
const THRESHOLD_MAX := 1.65
## A solid move calms you: the meter is multiplied by this.
const CALM := 0.6
## A shake-out calms it too.
const CALM_REST := 0.7

# --- fair warning: you slip and catch yourself before you fall. The first time
# the meter gets this close (a share of the threshold) or passes it, a foot or
# a hand slips and holds, the partner sees it, and moves with any risk in them
# look it until you've calmed down. Only then can one take you off.
const EDGE_FROM := 0.7
const EDGE_CLEAR := 0.4
## A move shown at least this risky needs no other warning.
const SURE_RISK := 0.6
## From here a move's ring says so (amber), and from here loudly (orange).
const SHOW_RISK := 0.12
const SHOW_BIG_RISK := 0.35

# --- pulling back up the rope to the piece that held you
## Worth it only from this far below, metres; you stop this far under it.
const PULL_FROM_M := 1.2
const PULL_UNDER_M := 0.5
## Pump, gas and minutes: a base, plus this much a metre.
const PULL_PUMP := [0.02, 0.012, 0.12]
const PULL_GAS := [0.004, 0.003]
const PULL_M_PER_MINUTE := 4.0

# --- does a piece hold?
## severity = BASE + FF_WEIGHT * fall factor + DROP_WEIGHT * drop metres
const SEVERITY_BASE := 0.35
const SEVERITY_FF := 0.5
const SEVERITY_DROP := 0.02
## A belay device gives a soft catch; no device is a hard one.
const SOFT_CATCH := 0.85
const HARD_CATCH := 1.1
## Sideways load (a swing over a metre) is harder on a piece.
const SIDEWAYS := 1.1
const SIDEWAYS_FROM_M := 1.0
## Each pop takes energy out of the fall: the next piece sees this much.
const ZIPPER_DAMP := 0.75
## Quality - severity above +BAND holds, below -BAND pops, between is a coin
## weighted by the margin.
const BAND := 0.10
## Pieces that pop (or unclip) before one must hold: story, and other routes.
const MAX_POPS_STORY := 2
const MAX_POPS := 3
## A back-clipped draw lets the rope out in a fall this often when the fall
## pulls across the gate (sideways), else this often.
const BACK_CLIP_ACROSS := 0.35
const BACK_CLIP_STRAIGHT := 0.10
const ACROSS_DX := 0.3
## A cam that held a fall walks (its quality as the partner sees it drops);
## a nut that held gets welded in (better, but slow to clean).
const CAM_WALK := 0.12
const NUT_WELD := 0.05

# --- where you end up
## The rope stretches by this share of the drop, then you bounce back up half.
const STRETCH := 0.06
## How far below a ledge's top you stop (your feet hit it).
const LEDGE_STOP_M := 0.2
## On a story route a would-be ground fall: the partner runs back and takes
## in up to this much rope; you stop at least FLOOR_M off the ground.
const TAKE_IN_M := 3.0
const FLOOR_M := 0.6
## Hanging below the catching piece, you swing toward it; this share of the
## sideways distance stays.
const SWING_LEFT := 0.15
## A fall this long (metres) gets the "big one" line.
const BIG_FALL_M := 6.0

# --- the partner during the lead
## At most one line every this many moves (safety lines may come sooner).
const CHATTER_GAP := 7
## A runout warning when the fall from here would be this long, metres.
const RUNOUT_M := 8.0
## "Get a piece in!" once per top piece when fear reaches this (before the
## worst of it, so the warning comes first).
const SCARED_CALL := 0.3
## A placement under this (as the partner sees it) gets one "...you sure?".
const JUNK := 0.2
## Chance of a flavour line when the partner has nothing else to say.
const FLAVOUR := 0.08

# --- cleaning at the belay
const CLEAN_MINUTES := 1
const STUCK_MINUTES := 4
const WELDED_MINUTES := 2
## Grade bands, by quality as the partner sees it.
const BOMBER := 0.8
const GOOD := 0.6
const WALKED := 0.4
const MARGINAL := 0.2
