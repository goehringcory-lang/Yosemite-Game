class_name ClimberStyle
extends RefCounted
## What the v2 climber wears: the player's own look (PlayerLook: skin, hair
## and its style, beard, glasses, hat and its color, shirt style and color,
## legs style and color) as color ramps the painter shades with, plus the
## climbing kit that never changes (shoes, harness, chalk bag).
##
## While the player wears the shipped look the colors are the old climbing
## screen's (ClimbSprites.DEFAULT_COLORS), so the climber you knew stays the
## same person. Every color goes through Palette32, the game's palette.
##
##   var style := ClimberStyle.current()     # cached until the look changes
##   style.shirt[ClimberStyle.BASE]

## Ramp slots, dark to light.
const OUTLINE := 0
const SHADE := 1
const BASE := 2
const LIGHT := 3
const HI := 4

var skin: PackedColorArray
var hair: PackedColorArray
var hat: PackedColorArray
var shirt: PackedColorArray
## Plaid lines, stripes, a vest's back panel, a jacket's yoke.
var shirt2: PackedColorArray
var pants: PackedColorArray
var shoe: PackedColorArray
var rubber: PackedColorArray
var harness: PackedColorArray
var chalk_bag: PackedColorArray
var steel: PackedColorArray
var tape: PackedColorArray
var rope: PackedColorArray

## short, long, braid, bun, wild, bald
var hair_style := "short"
## none, mustache, goatee, short, long
var beard := "none"
var glasses := false
## wide, campaign, cap, beanie, fedora, headband, none
var hat_kind := "wide"
## shirt, plaid, stripes, sweater, vest, jacket, suspenders
var top_style := "shirt"
## pants, knickers, skirt
var bottom_style := "pants"
## Tied in with the rope round the waist instead of a harness (the partners
## from before harnesses): a plain belt, no leg loops or chalk bag.
var waist_rope := false
## The PlayerLook.version this was made for.
var version := -1

static var _current: ClimberStyle


## The style for the look the player wears now.
static func current() -> ClimberStyle:
	if _current == null or _current.version != PlayerLook.version:
		_current = make()
	return _current


static func make() -> ClimberStyle:
	var s := ClimberStyle.new()
	s.version = PlayerLook.version
	var shipped := PlayerLook.is_default()
	var d: Dictionary = ClimbSprites.DEFAULT_COLORS
	s.skin = ramp(d.skin if shipped else _pick("skin"), 0.9)
	s.hair_style = str(PlayerLook.chosen_value("hair_style"))
	s.hair = ramp(d.hair if shipped else _pick("hair"))
	s.beard = str(PlayerLook.chosen_value("beard"))
	s.glasses = bool(PlayerLook.chosen_value("glasses"))
	s.hat_kind = str(PlayerLook.chosen_value("hat"))
	# what you can wear (Wardrobe) but not choose, drawn as the nearest kind
	s.hat_kind = {"crown": "beanie", "helmet": "beanie", "toboggan": "beanie", "trapper": "beanie",
		"tassel": "beanie", "bucket": "wide", "scarf": "beanie"}.get(s.hat_kind, s.hat_kind)
	s.hat = ramp(d.hat if shipped else _pick("hat_color"))
	s.top_style = str(PlayerLook.chosen_value("top_style"))
	s.top_style = {"puffy": "jacket", "blouse": "shirt"}.get(s.top_style, s.top_style)
	var top: Color = d.shirt if shipped else _pick("top")
	s.shirt = ramp(top)
	var second := top.lightened(0.45) if top.get_luminance() < 0.3 else top.darkened(0.4)
	if s.top_style == "vest":
		second = Color("e4ddcc") if top.get_luminance() < 0.6 else Color("6a6a70")
	s.shirt2 = ramp(Palette32.nearest(second))
	s.bottom_style = str(PlayerLook.chosen_value("bottom_style"))
	s.bottom_style = {"dress": "skirt"}.get(s.bottom_style, s.bottom_style)
	s.pants = ramp(d.pants if shipped else _pick("bottom"))
	var worn := Wardrobe.look()
	s.shoe = ramp(Palette32.nearest(Color(str(worn.get("climb_shoe", "b3362b")))))
	s.rubber = ramp(Color("2b2a30"))
	s.harness = ramp(Palette32.nearest(Color(str(worn.harness))) if worn.has("harness") else ClimbSprites.DEFAULT_HARNESS)
	s.chalk_bag = ramp(Color("6f5aa6"))
	s.steel = ramp(ClimbSprites.STEEL)
	s.tape = ramp(Color("f5eee0"))
	s.rope = ramp(ClimbSprites.ROPE_C)
	return s


## How a partner dresses on the wall, by their id in ClimbProfiles.BELAYERS:
## shirt and legs styles, and the shirt's second color. Their colors come
## from their look there.
const PEOPLE := {
	"wren_alvarez": {},
	"dick_leonard": {"top": "sweater", "bottom": "knickers", "old": true},
	"jules_eichorn": {"top": "sweater", "bottom": "knickers", "old": true},
	"royal_robbins": {},
	"bestor_robinson": {"top": "sweater", "old": true},
	"john_salathe": {"top": "suspenders", "second": "5a3a22", "old": true},
	"beverly_johnson": {"top": "stripes", "second": "e4ddcc"},
	"warren_harding": {"top": "plaid", "second": "2a1b14"},
	"george_anderson": {"top": "vest", "second": "3a3a48", "old": true},
	"john_muir": {"top": "jacket", "old": true},
}


## The style for a partner: [param look] is ClimbProfiles.belayer_look's.
static func for_person(look: Dictionary) -> ClimberStyle:
	var s := ClimberStyle.new()
	var dress: Dictionary = PEOPLE.get(str(look.get("id", "")), {})
	var col := func(key: String, or_else: String) -> Color:
		var v := str(look.get(key, ""))
		return Palette32.nearest(Color(v if v != "" else or_else))
	s.skin = ramp(col.call("skin", "e0ac7e"), 0.9)
	s.hair = ramp(col.call("hair", "5a3a22"))
	s.hair_style = "bald" if look.get("bald", false) else ("long" if look.get("long", false) else "short")
	s.beard = "long" if look.get("long_beard", false) else ("short" if str(look.get("beard", "")) != "" else "none")
	s.glasses = bool(look.get("glasses", false))
	s.hat_kind = str(look.get("hat_kind", "none")) if str(look.get("hat", "")) != "" else "none"
	if s.hat_kind == "bandana":
		s.hat_kind = "headband"
	s.hat = ramp(col.call("hat", "5a3a22"))
	s.top_style = str(dress.get("top", "shirt"))
	var top: Color = col.call("top", "8a4a6a")
	s.shirt = ramp(top)
	s.shirt2 = ramp(Palette32.nearest(Color(str(dress.second)) if dress.has("second") else top.darkened(0.4)))
	s.bottom_style = str(dress.get("bottom", "pants"))
	s.pants = ramp(col.call("bottom", "4a4a58"))
	s.waist_rope = bool(dress.get("old", false))
	s.shoe = ramp(Color("47301f") if s.waist_rope else Palette32.nearest(Color("3a4a6a")))
	s.rubber = ramp(Color("2b2a30"))
	s.harness = ramp(Color("b0925f") if s.waist_rope else ClimbSprites.DEFAULT_HARNESS)
	s.chalk_bag = ramp(Color("4f9a3a"))
	s.steel = ramp(ClimbSprites.STEEL)
	s.tape = ramp(col.call("socks", "f5eee0"))
	s.rope = ramp(ClimbSprites.ROPE_C)
	return s


static func _pick(part: String) -> Color:
	return Palette32.nearest(Color(str(PlayerLook.chosen_value(part))))


## Five tones from [param c]: an outline, a shade, the base, a light and a
## highlight. Shades lean cool and lights warm, the way the game's painted
## art is shaded. [param contrast] under 1 flattens skin a little.
static func ramp(c: Color, contrast := 1.0) -> PackedColorArray:
	var cool := Color(0.16, 0.18, 0.32)
	var warm := Color(1.0, 0.93, 0.72)
	var out := PackedColorArray()
	out.append(c.lerp(cool, 0.35).darkened(0.62))
	out.append(c.lerp(cool, 0.12 * contrast).darkened(0.26 * contrast))
	out.append(c)
	out.append(c.lerp(warm, 0.12 * contrast).lightened(0.14 * contrast))
	out.append(c.lerp(warm, 0.25).lightened(0.32 * contrast))
	return out


## [param r] one step darker (a limb on the far side of the body).
static func far(r: PackedColorArray) -> PackedColorArray:
	var out := PackedColorArray()
	out.append(r[OUTLINE])
	out.append(r[SHADE].darkened(0.18))
	out.append(r[SHADE])
	out.append(r[BASE])
	out.append(r[LIGHT])
	return out
