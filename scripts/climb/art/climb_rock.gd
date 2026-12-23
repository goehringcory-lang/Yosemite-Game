class_name ClimbRock
extends RefCounted
## The colors of each route's granite, lit by the time of day: five named tones
## and the fine ramp between them that the wall's painter (ClimbWall) works in.

## Daylight ramps, dark to light: deep, shade, base, lit, highlight.
const ROCKS := {
	"apron": ["45455f", "7c7b8f", "b0a9ad", "d5cdc4", "f0e8d8"],
	"polished": ["455068", "74809a", "a9b0ba", "d3d3cd", "f0eee2"],
	"golden": ["4c415c", "887070", "bf9f7c", "ddc096", "f2dfb8"],
	"orange": ["483752", "85584f", "b88765", "dcae82", "f4d4a4"],
	"dark": ["2b2b44", "50526e", "83818f", "b3aca8", "ddd4c6"],
	"pale": ["544a62", "937b78", "c6aa8a", "e4cda4", "f8ecca"],
	"roof": ["2b2b44", "4e5070", "77768c", "a39fa6", "ccc4bc"],
	"elcap": ["353650", "6c6d88", "a8a5a8", "d6cdbc", "f1e9d6"],
	"arches": ["3d3a55", "726b7e", "a89c94", "d3c3a6", "efe2c4"],
	"dome": ["55546e", "8c8a9c", "bdb7b8", "e0dacf", "f7f2e4"],
	"knobby": ["4f4760", "88798a", "b8a590", "dcc8a4", "f4e8c8"],
	"columbia": ["30314c", "5c5d78", "8b8a96", "b6b1ac", "dfd8ca"],
	"ice": ["4a6ca8", "7a9ccc", "b0cce6", "dcecf8", "f8fcff"],
}

const STREAK := Color("2b2a30")
const LICHEN_ORANGE := Color("f7a64a")
const LICHEN_YELLOW := Color("f1cf6a")
const LICHEN_GREEN := Color("84b04a")
const MOSS := Color("437f45")


## The rock colors for [param rock_key] lit by [param pal] (ClimbSky.palette):
## deep, shade, base, lit, hi, plus seam (dark joints) and stain colors.
static func colors(rock_key: String, pal: Dictionary) -> Dictionary:
	var hexes: Array = ROCKS.get(rock_key, ROCKS.apron)
	var tint: Color = pal.get("tint", Color.WHITE)
	var lum: float = pal.get("lum", 1.0)
	var out := {}
	var names := ["deep", "shade", "base", "lit", "hi"]
	for i in names.size():
		out[names[i]] = _light(Color(hexes[i]), tint, lum)
	# Alpenglow lights the sunlit tones (base, lit, highlight) more than the shade.
	var glow: float = pal.get("glow", 0.0)
	if glow > 0.0:
		var glow_col: Color = pal.get("glow_col", Color.WHITE)
		for i in range(2, 5):
			var col: Color = out[names[i]]
			var v := col.r * 0.3 + col.g * 0.55 + col.b * 0.15
			out[names[i]] = col.lerp(Color(glow_col.r * v * 1.3, glow_col.g * v * 1.3, glow_col.b * v * 1.3).clamp(), glow * [0.18, 0.32, 0.45][i - 2])
	# Hue shift: the shadows drift toward blue-violet and the lights toward
	# warm cream, so the granite reads as lit stone rather than grey paint.
	# The violet is kept to the deepest tone; mid-tones stay neutral granite.
	out["deep"] = (out["deep"] as Color).lerp(Color("2d3050"), 0.3)
	out["shade"] = (out["shade"] as Color).lerp(Color("2d3050"), 0.08)
	out["lit"] = (out["lit"] as Color).lerp(_light(Color("d6bd88"), tint, lum), 0.1)
	out["hi"] = (out["hi"] as Color).lerp(_light(Color("f5eee0"), tint, lum), 0.18)
	out["seam"] = _light(Color(hexes[0]).darkened(0.35), tint, lum)
	out["streak"] = _light(STREAK, tint, lum)
	out["lichen_o"] = _light(LICHEN_ORANGE, tint, lum)
	out["lichen_y"] = _light(LICHEN_YELLOW, tint, lum)
	out["lichen_g"] = _light(LICHEN_GREEN, tint, lum)
	out["moss"] = _light(MOSS, tint, lum)
	out["chalk"] = _light(Color("f5eee0"), tint, minf(lum + 0.1, 1.1))
	out["tint"] = tint
	out["lum"] = lum
	out["hour"] = float(pal.get("hour", 12.0))
	out["ramp"] = _ramp(out)
	return out


## How many tones the fine granite ramp has (see [method _ramp]).
const RAMP_STEPS := 20


## The rock's fine ramp, dark to light: RAMP_STEPS tones running from the
## seam color through deep, shade, base and lit to the highlight, each an
## exact 8-bit color. ClimbWall paints in these tones by number, so
## the stone shades in twenty even steps instead of jumping between the
## house palette's few greys and tans.
static func _ramp(c: Dictionary) -> PackedColorArray:
	var out := PackedColorArray()
	var dark: Color = c.seam
	# A warm cream above the highlight, for sunlit lips and polish.
	var top: Color = (c.hi as Color).lerp(_light(Color("fbf4e2"), c.tint, minf(c.lum, 1.0)), 0.45)
	for i in RAMP_STEPS:
		# -1 is the seam, 0..4 the five tones, 5 the cream.
		var t := -1.0 + 6.0 * i / float(RAMP_STEPS - 1)
		var col: Color = dark.lerp(c.deep, t + 1.0) if t < 0.0 else (tone(c, t) if t <= 4.0 else (c.hi as Color).lerp(top, t - 4.0))
		out.append(Color8(col.r8, col.g8, col.b8))
	return out


static func _light(c: Color, tint: Color, lum: float) -> Color:
	var t := c.lerp(Color(c.r * tint.r, c.g * tint.g, c.b * tint.b), 0.75)
	# By moonlight the eye loses colour: warm rock (the Nutcracker's gold,
	# Astroman's orange) goes the same cool grey as the Apron instead of
	# staying brown under a navy sky. Fades in after dusk, full by night.
	var night := clampf((0.9 - lum) / 0.3, 0.0, 1.0)
	if night > 0.0:
		var v := t.r * 0.3 + t.g * 0.55 + t.b * 0.15
		t = t.lerp(Color(v * 0.72, v * 0.88, v * 1.36), night * 0.85)
	return Color(clampf(t.r * lum, 0, 1), clampf(t.g * lum, 0, 1), clampf(t.b * lum, 0, 1), 1.0)


## A ramp color by index 0..4 with an optional nudge: the painters pick
## tones by number so a whole wall stays within a few colors.
static func tone(c: Dictionary, index: float) -> Color:
	var names := ["deep", "shade", "base", "lit", "hi"]
	var i := clampi(floori(index), 0, 4)
	var j := clampi(i + 1, 0, 4)
	var f := index - floorf(index)
	return (c[names[i]] as Color).lerp(c[names[j]], f)
