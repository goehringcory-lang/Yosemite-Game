class_name SlackPose
extends RefCounted
## The slackliner's pose: a plain Dictionary of named numbers so the walk,
## trick, fall and mount code can build poses without knowing the skeleton.
## Every key is optional; anything left out takes its value from [method
## stand]. Blend two poses with [method blend] and make one from a few keys
## with [method make].
##
## SPACE: pixels of the 480x270 slackline screen, figure space: origin at the
## middle of the feet where they meet the line, +x to the screen's right, +y
## DOWN. A standing person is about 40 px tall.
##
## KEYS (angles in radians)
##   drop        px the pelvis sinks below standing (0..24; 18.4 puts it on the
##               line, for sitting). The knees bend for it by themselves; a
##               trick's crouch is just drop. Folded legs: aim foot targets
##               in front (and knee_*), they may cross the body.
##   roll        the whole body turns about the point on the line under the
##               pelvis (lying down, sunbathing), radians, applied last.
##   sway        px the pelvis shifts sideways over the feet (+ = right).
##   lean        the whole body tips about the feet (+ = to screen right).
##   torso       the spine leans from the pelvis (+ right), on top of lean;
##               use the opposite sign to lean to keep the head over the line.
##   shoulders   extra tilt of the shoulder line (+ = right shoulder lower).
##   yaw         body turn: 0 face-on, 1 side-on facing right, -1 side-on
##               facing left. Between is the three-quarter look. The walk
##               uses about +-0.75 (the way you are going): the line runs
##               left-right, so feet go one ahead of the other along x.
##   back        true to show the back (walking away).
##   arm_l/arm_r shoulder angle out from hanging down: 0 down, PI/2 straight
##               out, PI straight up. Left/right are the PERSON's own sides.
##               Face-on (yaw 0) the person's left is the screen's right; at
##               yaw 1 (facing right) the right limbs are the near ones.
##   fore_l/fore_r  elbow bend, 0 straight .. 2.6 folded.
##   hand_l/hand_r  optional Vector2 hand target in figure space; when set it
##               replaces arm/fore for that arm (the elbow is solved).
##   foot_l/foot_r  Vector2 foot targets in figure space (default under the
##               hips, one a touch ahead). y is the lift: negative = up off
##               the line. The knee is solved, bending forward and outward.
##   knee_l/knee_r  extra knee bend bias, -1..1 (+ = more outward).
##   inline      true when the line runs away from us, not across: the toes
##               point along it, so shoes are seen from the heel (or the toe).
##   plant       "hands" to stand on the hands: with roll PI and the arms
##               overhead, the body is moved so the hands are at the origin.
##   head        head tilt (+ right), relative to the shoulders.
##   gaze        Vector2, where the eyes look (-1..1 each).
##   flex        0..1 how much the figure is straining (tightens the grip,
##               a worried brow); the face and hands read it.
##
## The result of [method SlackRig.solve] is the skeleton; [method
## SlackFigure.draw] paints it.

const KEYS := ["drop", "roll", "sway", "lean", "torso", "shoulders", "yaw", "back", "arm_l", "arm_r",
	"fore_l", "fore_r", "hand_l", "hand_r", "foot_l", "foot_r", "knee_l", "knee_r", "inline", "plant", "head", "gaze", "flex"]


## Relaxed standing: arms hanging a little out, feet together on the line.
static func stand() -> Dictionary:
	return {"drop": 0.0, "roll": 0.0, "sway": 0.0, "lean": 0.0, "torso": 0.0, "shoulders": 0.0, "yaw": 0.0, "back": false,
		"arm_l": 0.22, "arm_r": 0.22, "fore_l": 0.25, "fore_r": 0.25,
		"foot_l": Vector2(-1.6, 0.0), "foot_r": Vector2(1.6, 0.0), "knee_l": 0.0, "knee_r": 0.0,
		"head": 0.0, "gaze": Vector2.ZERO, "flex": 0.0}


## [param overrides] on top of [method stand].
static func make(overrides := {}) -> Dictionary:
	var p := stand()
	for k in overrides:
		p[k] = overrides[k]
	return p


## [param a] to [param b] by [param t] (0..1). hand_* targets only count when
## both poses have them, or fade in/out from the other pose's solved hand
## (left to the rig: see SlackRig). Booleans switch at the half.
static func blend(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var out := {}
	var keys := {}
	for k in a:
		keys[k] = true
	for k in b:
		keys[k] = true
	for k in keys:
		var va = a.get(k)
		var vb = b.get(k)
		if va == null:
			va = stand().get(k)
		if vb == null:
			vb = stand().get(k)
		if va == null:
			out[k] = vb
		elif vb == null:
			out[k] = va
		elif va is bool or va is String:
			out[k] = vb if t >= 0.5 else va
		else:
			out[k] = lerp(va, vb, t)
	return out
