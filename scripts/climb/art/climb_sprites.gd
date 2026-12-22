class_name ClimbSprites
extends RefCounted
## The climber, the belayers and the hardware on the climbing screen, in the
## game's 32px people style, one art pixel to a screen pixel. This class holds
## the poses and caches the frames; the climber is painted by ClimberHD, with
## a hand shape for the hold each hand is on ("gr"/"gl") and a foot technique
## ("ftr"/"ftl", see HoldShape), the belayers and the chimney climber by
## ClimbPartner, and the hardware by ClimbGearArt.
##
## The climber shows what you own: red climbing shoes, a chalk bag, a harness
## with a rack of cams (colored by size) and quickdraws, a belay device, aiders,
## a rolled portaledge, an ice axe and crampons.
##
## POSES are Dictionaries with keys hr / hl / fr / fl (hand and foot targets,
## offsets from the torso center), lean, tilt, chalk and mode ("wall" is the
## default, "chimney" paints a face-on back-and-feet chimney climber). Use the
## factory functions: stance(step), fall_pose(), hang_pose(), cheer_pose(),
## chalk_pose(step), protect_pose(step), eat_pose(), rest_pose(), roof_pose(step),
## chimney_pose(side), stand_pose(), style_pose(style, step) (jams and laybacks)
## and mantle_pose(). Blend two poses with blend_pose().
##
## BELAYER modes: "belay" (standing, braced, device and rope; frames 0 neutral,
## 1 pay out, 2 take in), "look_up" (same, head tipped back to watch the
## leader), "sit" (relaxed, rope in the lap), "anchor" (seated and clipped to the
## anchor, belaying; frames 0/1/2 like "belay"), "spot" (a boulderer's spotter,
## no rope, both hands up), "cheer" (arms up; frame 1 hops), and for games
## with no rope (VolleyballScreen) "ready" (hands out at the waist) and
## "bump" (forearms together, low). A look with "no_harness" goes without
## the harness; one with an "apron" color wears one.

const P := preload("res://scripts/climb/art/climb_paint.gd")
const SIZE := Vector2i(56, 64)
## Where the torso's center sits in a figure image.
const ORIGIN := Vector2(28, 38)
const BSIZE := Vector2i(48, 56)

## The climber's colors: the shipped look's unless you chose your own
## (PlayerLook.climb_colors, taken up by _wear).
const DEFAULT_COLORS := {
	"skin": Color("d6bd88"), "skin_shade": Color("b0925f"), "hat": Color("7e531c"),
	"shirt": Color("b3362b"), "pants": Color("2d3050"), "hair": Color("6b4829"), "hat_kind": "brim",
}
static var SKIN: Color = DEFAULT_COLORS.skin
static var SKIN_LIT: Color = DEFAULT_COLORS.skin
static var SKIN_SHADE: Color = DEFAULT_COLORS.skin_shade
static var HAT: Color = DEFAULT_COLORS.hat
static var SHIRT: Color = DEFAULT_COLORS.shirt
static var PANTS: Color = DEFAULT_COLORS.pants
static var HAIR: Color = DEFAULT_COLORS.hair
## "brim" (a brimmed hat with a band), "dome" (a cap or beanie) or "none".
static var HAT_KIND: String = DEFAULT_COLORS.hat_kind
## The PlayerLook.version the colors above were taken from.
static var _worn := -1
## The harness and climbing shoes: gold and red, unless you wear others
## (Wardrobe "harness" and "climb_shoe"), taken up by _wear.
const DEFAULT_HARNESS := Color("d8a63b")
const DEFAULT_SHOE := Color("b3362b")
static var HARNESS: Color = DEFAULT_HARNESS
static var SHOE: Color = DEFAULT_SHOE
## A cam's size color, in rack order (CamSizes): #0.75 green, #1 red, #2 yellow, #3 blue.
const CAM_COLORS := [Color("4f9a3a"), Color("c8382e"), Color("dcaa2c"), Color("2f6cc0")]
const STEEL := Color("bdb8ae")
const STEEL_LIT := Color("f5eee0")
const STEEL_DARK := Color("6a6a70")
const ROPE_C := Color("b3362b")
const ROPE_D := Color("b3362b")

static var _cache: Dictionary = {}
## The climber pictures in [member _cache], oldest first. One is painted for
## every pose, kit and weather it's seen in (hundreds on a big wall), and
## they were kept for the whole session; past CLIMBER_CACHE the oldest go.
static var _climber_keys: Array[String] = []
const CLIMBER_CACHE := 1500


## Shoulder and hip positions relative to the torso center.
const SHOULDER_L := Vector2(-5.5, -6)
const SHOULDER_R := Vector2(5.5, -6)
const HIP_L := Vector2(-2.5, 7)
const HIP_R := Vector2(2.5, 7)
const ARM := 17.0
const LEG := 17.0


# ---------------------------------------------------------------- poses

## The default stance: right hand high on the hold above, left hand low,
## left foot high.
static func stance(step: int) -> Dictionary:
	var a := (step % 2) == 0
	return {
		"hr": Vector2(5, -21) if a else Vector2(9, -9),
		"hl": Vector2(-9, -9) if a else Vector2(-5, -21),
		"fr": Vector2(7, 17) if a else Vector2(7, 22),
		"fl": Vector2(-7, 22) if a else Vector2(-7, 17),
		"lean": 0,
	}


## The stance for a pitch's style: hand jams stacked in a crack, a layback
## up a flake (hands pulling on its edge, feet pushing against the wall
## beside it), or the plain [method stance] on face climbing.
static func style_pose(style: String, step: int) -> Dictionary:
	var a := (step % 2) == 0
	match style:
		"crack":
			return {
				"hr": Vector2(4, -22) if a else Vector2(2, -10),
				"hl": Vector2(-2, -10) if a else Vector2(-4, -22),
				"fr": Vector2(3, 16) if a else Vector2(3, 22),
				"fl": Vector2(-3, 22) if a else Vector2(-3, 16),
				"lean": 0,
			}
		"flake":
			return {
				"hr": Vector2(11, -18) if a else Vector2(11, -9),
				"hl": Vector2(10, -9) if a else Vector2(10, -19),
				"fr": Vector2(12, 11) if a else Vector2(9, 15),
				"fl": Vector2(6, 17) if a else Vector2(10, 10),
				"lean": -2,
			}
	return stance(step)


## Pressing out a mantel onto a ledge: both hands down on the lip, a foot
## coming up.
static func mantle_pose() -> Dictionary:
	return {"hr": Vector2(8, -3), "hl": Vector2(-8, -3), "fr": Vector2(6, 9), "fl": Vector2(-5, 22), "lean": 0}


## Standing on a ledge, arms relaxed.
static func stand_pose() -> Dictionary:
	return {"hr": Vector2(9, 5), "hl": Vector2(-9, 5), "fr": Vector2(5, 24), "fl": Vector2(-5, 24), "lean": 0}


## Mid-fall: arms flung up and out, legs kicked out.
static func fall_pose() -> Dictionary:
	return {"hr": Vector2(12, -21), "hl": Vector2(-12, -19), "fr": Vector2(9, 21), "fl": Vector2(-8, 24), "lean": 0, "tilt": -2}


## Hanging on the rope after a fall: hands up on the rope, legs dangling.
static func hang_pose() -> Dictionary:
	return {"hr": Vector2(6, -14), "hl": Vector2(-6, -16), "fr": Vector2(5, 23), "fl": Vector2(-5, 25), "lean": 0, "tilt": 2}


## Arms up at the top.
static func cheer_pose() -> Dictionary:
	return {"hr": Vector2(12, -24), "hl": Vector2(-12, -24), "fr": Vector2(6, 24), "fl": Vector2(-6, 24), "lean": 0}


## Right hand in the chalk bag (stance feet and left hand).
static func chalk_pose(step: int) -> Dictionary:
	var p := stance(step)
	p["hr"] = Vector2(3, 6)
	p["chalk"] = true
	return p


## Right hand reaching to the rack at the hip; the left holds on.
static func protect_pose(step: int) -> Dictionary:
	var p := stance(step)
	p["hr"] = Vector2(7, 6)
	p["hl"] = Vector2(-9, -19)
	return p


## One hand up to the mouth.
static func eat_pose() -> Dictionary:
	var p := stance(1)
	p["hr"] = Vector2(3, -13)
	return p


## Resting on a good hold, one arm shaking out below.
static func rest_pose() -> Dictionary:
	var p := stance(0)
	p["hl"] = Vector2(-8, 4)
	p["fr"] = Vector2(7, 22)
	p["fl"] = Vector2(-7, 22)
	p["lean"] = -1
	return p


## Hanging under a roof: hands up, feet swung back and out.
static func roof_pose(step: int) -> Dictionary:
	var fwd := 1.0 if (step % 2) == 0 else -1.0
	return {
		"hr": Vector2(13 if fwd > 0 else 4, -24),
		"hl": Vector2(-4 if fwd > 0 else -13, -24),
		"fr": Vector2(-2, 19),
		"fl": Vector2(-11, 15),
		"lean": 2,
	}


## A chicken wing in a flare: the right arm folded into the crack and locked
## against it, the left hand pressing low. [param load] (0..1) is how far
## you've sunk onto the wing, feet drawn up, before you let go and lunge.
static func chicken_wing_pose(load := 0.0) -> Dictionary:
	var sink := Vector2(0, -6) * clampf(load, 0.0, 1.0)
	return {
		"hr": Vector2(5, -8),
		"hl": Vector2(-9, 1),
		"fr": Vector2(7, 19) + sink,
		"fl": Vector2(-6, 22) + sink,
		"lean": 1,
	}


## A chimney climber: back on one wall, feet on the other. [param side] is the
## wall the back is against, -1 left or +1 right. Walls are about 24 px apart:
## the near wall's surface is at ORIGIN.x - 6, the far wall's at ORIGIN.x + 19.
static func chimney_pose(side := -1) -> Dictionary:
	return {"mode": "chimney", "side": 1 if side >= 0 else -1, "hr": Vector2(0, 4), "hl": Vector2(0, 4), "fr": Vector2(18, 10), "fl": Vector2(18, 18), "lean": 0}


## A pose partway between two (keys that are not Vector2 take [param b]'s value).
static func blend_pose(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var out := b.duplicate()
	for k in ["hr", "hl", "fr", "fl"]:
		var va: Vector2 = a.get(k, Vector2.ZERO)
		var vb: Vector2 = b.get(k, Vector2.ZERO)
		out[k] = va.lerp(vb, t)
	out["lean"] = lerpf(float(a.get("lean", 0)), float(b.get("lean", 0)), t)
	return out


# ---------------------------------------------------------------- climber API

## Takes up the look you chose, if it changed since the last climber was
## painted: its colors, and no climber painted in the old ones.
static func _wear() -> void:
	if _worn == PlayerLook.version:
		return
	_worn = PlayerLook.version
	var colors := DEFAULT_COLORS.duplicate()
	colors.merge(PlayerLook.climb_colors(), true)
	var worn := Wardrobe.look()
	var harness := Palette32.nearest(Color(str(worn.harness))) if worn.has("harness") else DEFAULT_HARNESS
	var shoe := Palette32.nearest(Color(str(worn.climb_shoe))) if worn.has("climb_shoe") else DEFAULT_SHOE
	HARNESS = harness
	SHOE = shoe
	SKIN = colors.skin
	SKIN_LIT = colors.skin
	SKIN_SHADE = colors.skin_shade
	HAT = colors.hat
	SHIRT = colors.shirt
	PANTS = colors.pants
	HAIR = colors.hair
	HAT_KIND = colors.hat_kind
	for key: String in _climber_keys:
		_cache.erase(key)
	_climber_keys.clear()


static func climber(pose: Dictionary, kit: Dictionary, flags := {}) -> Texture2D:
	_wear()
	var key := "c|%s|%s|%s" % [_pose_key(pose), _kit_key(kit), str(flags)]
	if _cache.has(key):
		return _cache[key]
	var tex: ImageTexture
	if str(pose.get("mode", "wall")) == "chimney":
		tex = _full_size(ClimbPartner.paint_chimney(pose, kit, flags))
	else:
		tex = _full_size(ClimberHD.paint(pose, kit, flags))
	_cache[key] = tex
	_climber_keys.append(key)
	if _climber_keys.size() > CLIMBER_CACHE:
		_cache.erase(_climber_keys.pop_front())
	return tex


## A texture of [param im], painted at the screen's own pixel, that reports
## half its size: it lands on the menu grid with nothing scaled up.
static func _full_size(im: Image) -> ImageTexture:
	var tex := ImageTexture.create_from_image(im)
	tex.set_size_override(im.get_size() / 2)
	return tex


static func _pose_key(pose: Dictionary) -> String:
	var parts: Array[String] = []
	for k in ["hr", "hl", "fr", "fl"]:
		var v: Vector2 = pose.get(k, Vector2.ZERO)
		parts.append("%d,%d" % [roundi(v.x), roundi(v.y)])
	parts.append(str(roundi(pose.get("lean", 0))))
	parts.append(str(pose.get("mode", "wall")))
	parts.append(str(pose.get("chalk", false)))
	parts.append(str(roundi(pose.get("tilt", 0))))
	parts.append(str(pose.get("side", 0)))
	for k in ["gr", "gl", "ftr", "ftl"]:
		parts.append(str(pose.get(k, "")))
	return "|".join(parts)


static func _kit_key(kit: Dictionary) -> String:
	var parts: Array[String] = []
	for k in ["climbing_shoes", "chalk_bag", "harness", "cam", "quickdraw", "belay_device", "aiders", "portaledge", "ice_axe", "crampons", "rope"]:
		parts.append("%s%d" % [k.substr(0, 3), mini(int(kit.get(k, 0)), 6)])
	return "".join(parts)


## A colored outline: each dark edge takes a deep, saturated shade of the
## color it runs along. The edge on the upper-left (where the light hits the
## figure's outside) is lighter, so the outline breaks up there.
static func _outline(im: Image) -> void:
	if im.get_format() != Image.FORMAT_RGBA8:
		_outline_any(im)
		return
	# The same as _outline_any, reading alpha from the bytes: a figure is
	# painted again on a new pose, often each frame of a move, and a
	# get_pixel for every pixel and its four neighbours took most of it.
	# Alpha > 0.1 is a byte of 26 or more, > 0.5 one of 128 or more.
	var w := im.get_width()
	var h := im.get_height()
	var data := im.get_data()
	var row := w * 4
	var out := {}
	for y in h:
		for x in w:
			var i := y * row + x * 4
			if data[i + 3] >= 26:
				continue
			# The opaque neighbour, in the same order: left, right, up, down.
			var n := Vector2i(-1, -1)
			var lit_side := false
			if x > 0 and data[i - 1] >= 128:
				n = Vector2i(x - 1, y)
			elif x < w - 1 and data[i + 7] >= 128:
				n = Vector2i(x + 1, y)
				lit_side = true
			elif y > 0 and data[i - row + 3] >= 128:
				n = Vector2i(x, y - 1)
			elif y < h - 1 and data[i + row + 3] >= 128:
				n = Vector2i(x, y + 1)
				lit_side = true
			if n.x >= 0:
				var src := im.get_pixelv(n)
				var v := src.v * (0.62 if lit_side else 0.34)
				out[Vector2i(x, y)] = Color.from_hsv(src.h, minf(src.s + 0.2, 1.0), v, 1.0)
	for p: Vector2i in out:
		im.set_pixelv(p, out[p])


## [method _outline] for an image in any format, a pixel at a time.
static func _outline_any(im: Image) -> void:
	var w := im.get_width()
	var h := im.get_height()
	var out := {}
	for y in h:
		for x in w:
			if im.get_pixel(x, y).a > 0.1:
				continue
			# The opaque neighbor this pixel borders, if any (right and below
			# count as lit-side neighbors: the outline is on our upper left).
			var src := Color(0.082, 0.078, 0.11, 0)
			var lit_side := false
			for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var n: Vector2i = Vector2i(x, y) + d
				if n.x < 0 or n.y < 0 or n.x >= w or n.y >= h:
					continue
				var c := im.get_pixel(n.x, n.y)
				if c.a > 0.5:
					src = c
					lit_side = d == Vector2i.RIGHT or d == Vector2i.DOWN
					break
			if src.a > 0.5:
				var v := src.v * (0.62 if lit_side else 0.34)
				out[Vector2i(x, y)] = Color.from_hsv(src.h, minf(src.s + 0.2, 1.0), v, 1.0)
	for p: Vector2i in out:
		im.set_pixelv(p, out[p])


## Two-bone limb: the middle joint for a limb from [param a] reaching toward
## [param t], bending toward [param side] (+1 or -1). Returns [elbow, hand].
static func _limb(a: Vector2, t: Vector2, l1: float, l2: float, side: float) -> Array[Vector2]:
	var d := t - a
	var dist := d.length()
	if dist < 0.01:
		return [a, a]
	dist = clampf(dist, 1.0, l1 + l2 - 0.5)
	var dir := d.normalized()
	var x := (l1 * l1 - l2 * l2 + dist * dist) / (2.0 * dist)
	var h := sqrt(maxf(l1 * l1 - x * x, 0.0))
	var perp := Vector2(-dir.y, dir.x) * side
	return [a + dir * x + perp * h, a + dir * dist]


# ---------------------------------------------------------------- belayer

## A person standing, seen from three-quarters behind, holding a rope.
## [param look] comes from ClimbProfiles.BELAYERS (its "id" picks the period
## clothes). [param mode]: "belay", "look_up", "sit", "anchor", "spot" (a
## boulderer's spotter, hands up) or "cheer", and
## [param frame] 0..2 (see the header).
static func belayer(look: Dictionary, mode := "belay", frame := 0) -> Texture2D:
	# A look with no id (a rescued visitor's, read off their sprite sheet) is
	# told apart by its colours, or every one is drawn as the first one was.
	var id := str(look.get("id", ""))
	var key := "b|%s|%s|%d" % [id if id != "" else "look%d" % look.hash(), mode, frame]
	if _cache.has(key):
		return _cache[key]
	var tex := _full_size(ClimbPartner.paint(look, mode, frame))
	_cache[key] = tex
	return tex


# ---------------------------------------------------------------- hardware

## Small gear pictures for the wall: a cam in its crack, a quickdraw on a bolt
## (or an old piton), an anchor bolt, at their natural sizes. 12 x 20.
static func hardware(kind: String, color_index := 0) -> Texture2D:
	if kind == "cam":
		return ClimbGearArt.picture("cam", CAM_COLORS[color_index % CAM_COLORS.size()])
	return ClimbGearArt.picture(kind)
