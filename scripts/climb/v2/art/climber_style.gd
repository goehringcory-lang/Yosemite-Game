class_name ClimberStyle
extends RefCounted
## What the v2 climber wears: the player's own look (PlayerLook: skin, hair
## and its style, beard, glasses, hat, shirt, legs) and what they've put on
## over it (Wardrobe: shoes, harness, hats, scarf, patch), as color ramps the
## painter shades with, plus the climbing kit (chalk bag, steel, rope) and,
## for snow and ice, gloves and boots.
##
## Every ramp is one of the people palette's (PersonPass.RAMPS), the same
## tones the walking sheet and the portrait are painted from, so the climber
## on the wall is plainly the person you walked up with.
##
##   var style := ClimberStyle.current()     # cached until the look changes
##   style.shirt[ClimberStyle.BASE]

## Ramp slots, dark to light, then the tone between OUTLINE and SHADE.
const OUTLINE := 0
const SHADE := 1
const BASE := 2
const LIGHT := 3
const HI := 4
const DEEP := 5

## PersonPass.RAMPS starts with five skin ramps of six tones.
const SKIN_TONES := 30
## Snow and ice kit: leather gloves with knit cuffs, and mountain boots.
const GLOVE := "a4703e"
const GLOVE_CUFF := "343e56"
const BOOT := "7e5030"

var skin: PackedColorArray
var hair: PackedColorArray
var hat: PackedColorArray
## The hat's band, fold, fur or pom-pom.
var hat_band: PackedColorArray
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
var glove: PackedColorArray
var glove_cuff: PackedColorArray
var boot: PackedColorArray
var wood: PackedColorArray
## A bandana or scarf round the neck, and a patch on the sleeve; empty for none.
var neckwear := PackedColorArray()
var patch := PackedColorArray()

## short, long, braid, bun, wild, bald
var hair_style := "short"
## none, mustache, goatee, short, long
var beard := "none"
var glasses := false
## Dark lenses (sunglasses, glacier glasses).
var shades := false
## wide, campaign, cap, beanie, fedora, headband, none
var hat_kind := "wide"
## The hat exactly: [member hat_kind]'s, or one only the Wardrobe has
## (crown, helmet, toboggan, trapper, tassel, bucket, scarf).
var hat_shape := "wide"
## shirt, plaid, stripes, sweater, vest, jacket, suspenders
var top_style := "shirt"
## The top exactly: [member top_style]'s, or puffy or blouse.
var top_cut := "shirt"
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
	var look := PlayerLook.look()
	s.skin = skin_ramp(_col("skin"))
	s.hair_style = str(PlayerLook.chosen_value("hair_style"))
	s.hair = hair_ramp(_col("hair"))
	s.beard = str(PlayerLook.chosen_value("beard"))
	s.glasses = bool(PlayerLook.chosen_value("glasses"))
	s.shades = look.has("shades")
	s.hat_shape = str(PlayerLook.chosen_value("hat"))
	# what you can wear (Wardrobe) but not choose, as the nearest kind
	s.hat_kind = {"crown": "beanie", "helmet": "beanie", "toboggan": "beanie", "trapper": "beanie",
		"tassel": "beanie", "bucket": "wide", "scarf": "beanie"}.get(s.hat_shape, s.hat_shape)
	s.hat = ramp(_col("hat_color"))
	s.hat_band = ramp(Color(str(look.get("hat_band", "3a2a20"))))
	s.top_cut = str(PlayerLook.chosen_value("top_style"))
	s.top_style = {"puffy": "jacket", "blouse": "shirt"}.get(s.top_cut, s.top_cut)
	var top := _col("top")
	s.shirt = ramp(top)
	var second := top.lightened(0.45) if top.get_luminance() < 0.3 else top.darkened(0.4)
	if s.top_style == "vest":
		second = Color("e4ddcc") if top.get_luminance() < 0.6 else Color("6a6a70")
	elif Wardrobe.look().has("top2"):
		second = Color(str(look.top2))
	s.shirt2 = ramp(second)
	s.bottom_style = str(PlayerLook.chosen_value("bottom_style"))
	s.bottom_style = {"dress": "skirt"}.get(s.bottom_style, s.bottom_style)
	s.pants = ramp(_col("bottom"))
	var worn := Wardrobe.look()
	s.shoe = ramp(Color(str(worn.get("climb_shoe", "b3362b"))))
	s.rubber = ramp(Color("2b2a30"))
	s.harness = ramp(Color(str(worn.harness)) if worn.has("harness") else ClimbSprites.DEFAULT_HARNESS)
	s.chalk_bag = ramp(Color("5a80bc"))
	s.steel = ramp(ClimbSprites.STEEL)
	s.tape = ramp(Color("f5eee0"))
	s.rope = ramp(ClimbSprites.ROPE_C)
	s.glove = ramp(Color(GLOVE))
	s.glove_cuff = ramp(Color(GLOVE_CUFF))
	s.boot = ramp(Color(BOOT))
	s.wood = ramp(Color("c89a5e"))
	if worn.has("bandana"):
		s.neckwear = ramp(Color(str(worn.bandana)))
	if worn.has("patch"):
		s.patch = ramp(Color(str(worn.patch)))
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
		return Color(v if v != "" else or_else)
	s.skin = skin_ramp(col.call("skin", "e0ac7e"))
	s.hair = hair_ramp(col.call("hair", "5a3a22"))
	s.hair_style = "bald" if look.get("bald", false) else ("long" if look.get("long", false) else "short")
	s.beard = "long" if look.get("long_beard", false) else ("short" if str(look.get("beard", "")) != "" else "none")
	s.glasses = bool(look.get("glasses", false))
	s.hat_kind = str(look.get("hat_kind", "none")) if str(look.get("hat", "")) != "" else "none"
	if s.hat_kind == "bandana":
		s.hat_kind = "headband"
	s.hat_shape = s.hat_kind
	s.hat = ramp(col.call("hat", "5a3a22"))
	s.hat_band = ramp(Color("3a2a20"))
	s.top_style = str(dress.get("top", "shirt"))
	s.top_cut = s.top_style
	var top: Color = col.call("top", "8a4a6a")
	s.shirt = ramp(top)
	s.shirt2 = ramp(Color(str(dress.second)) if dress.has("second") else top.darkened(0.4))
	s.bottom_style = str(dress.get("bottom", "pants"))
	s.pants = ramp(col.call("bottom", "4a4a58"))
	s.waist_rope = bool(dress.get("old", false))
	s.shoe = ramp(Color("47301f") if s.waist_rope else Color("3a4a6a"))
	s.rubber = ramp(Color("2b2a30"))
	s.harness = ramp(Color("b0925f") if s.waist_rope else ClimbSprites.DEFAULT_HARNESS)
	s.chalk_bag = ramp(Color("4f9a3a"))
	s.steel = ramp(ClimbSprites.STEEL)
	s.tape = ramp(col.call("socks", "f5eee0"))
	s.rope = ramp(ClimbSprites.ROPE_C)
	s.glove = ramp(Color(GLOVE))
	s.glove_cuff = ramp(Color(GLOVE_CUFF))
	s.boot = ramp(Color(BOOT))
	s.wood = ramp(Color("c89a5e"))
	return s


static func _col(part: String) -> Color:
	return Color(str(PlayerLook.chosen_value(part)))


## The people-palette ramp for cloth, leather or metal of color [param c].
static func ramp(c: Color) -> PackedColorArray:
	if maxf(c.r, maxf(c.g, c.b)) < 0.18 and c.s < 0.6:
		return _tones(_nearest(Color("1e1824"), SKIN_TONES))
	var i := PersonPass.index_of(c)
	return _tones(i if i >= SKIN_TONES else _nearest(c, SKIN_TONES))


static func skin_ramp(c: Color) -> PackedColorArray:
	return _tones(_nearest(c, 0, SKIN_TONES))


## Hair is matched to the color as given, near-black to the black ramp.
static func hair_ramp(c: Color) -> PackedColorArray:
	if maxf(c.r, maxf(c.g, c.b)) < 0.18 and c.s < 0.6:
		return _tones(_nearest(Color("1e1824"), SKIN_TONES))
	# auburn keeps the livelier match, or it would settle on brown
	if c.h < 0.06 and c.s > 0.6 and c.v > 0.4:
		return ramp(c)
	return _tones(_nearest(c, SKIN_TONES))


## The palette index from [param from] up to [param to] nearest [param c] (Lab).
static func _nearest(c: Color, from: int, to := -1) -> int:
	PersonPass._build()
	var lab := Palette32._lab(c.r8, c.g8, c.b8)
	var best := from
	for i in range(from, PersonPass._labs.size() if to < 0 else to):
		if lab.distance_squared_to(PersonPass._labs[i]) < lab.distance_squared_to(PersonPass._labs[best]):
			best = i
	return best


## The slots round palette index [param i]: its ramp's ink for the outline,
## and the tones either side of it, kept off the ends of the ramp so there is
## always a tone to light it and one to shade it.
static func _tones(i: int) -> PackedColorArray:
	var all := PersonPass.colors()
	var first: int = PersonPass._start[i]
	var last: int = PersonPass._len[i] - 1
	var at := clampi(PersonPass._step[i], 1, last - 1)
	var ink := all[first]
	var shade := all[first + at - 1] if at >= 2 else ink.lerp(all[first + 1], 0.55)
	var deep := all[first + at - 2] if at >= 3 else ink.lerp(shade, 0.45)
	return PackedColorArray([ink, shade, all[first + at], all[first + at + 1],
		all[first + mini(at + 2, last)], deep])


## [param r] one step darker (a limb on the far side of the body).
static func far(r: PackedColorArray) -> PackedColorArray:
	return PackedColorArray([r[OUTLINE], r[DEEP], r[SHADE], r[BASE], r[LIGHT], r[OUTLINE].lerp(r[DEEP], 0.5)])
