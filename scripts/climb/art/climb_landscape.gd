class_name ClimbLandscape
extends RefCounted
## What you see past the edge of the wall: the real skyline of each route,
## painted as layers of ridgelines and landmarks (Half Dome, El Capitan, the
## Three Brothers, Cathedral Peak's neighbors...) with haze that grows with
## distance, and the valley floor far below. The layers slide at different
## speeds as you climb, so height feels like height.
##
## Granite is painted in five flat tones (cream, tan, body, blue shade, deep
## shade) laid down a column at a time, with a narrow ordered-dither seam where
## one tone gives way to the next, vertical fluting, ledge lines, forest bands
## with conifer tops, and snow on the high peaks.

const P := preload("res://scripts/climb/art/climb_paint.gd")
## The landmarks' real skylines, measured from the USGS's lidar heights
## (tools/art32/walls32/skylines.py).
const Shapes := preload("res://scripts/climb/art/landmark_shapes.gd")
const SCREEN := Vector2i(480, 270)
## Extra picture above each layer, so tall landmarks aren't cut off as the
## layers sink.
const PAD := 110

## Base line of each depth layer (0 far .. 2 near) in the layer's picture,
## and how much haze it carries.
const LAYER_BASE := [176, 198, 220]
const LAYER_HAZE := [0.4, 0.24, 0.09]
## Warm granite, lit to deep shade: cream, tan, body, blue shade, deep.
const GRANITE := ["f6e2b0", "dcb886", "b09478", "7f7ea0", "524f78"]
## The red metamorphic rock of the crest east of Tuolumne (Dana, Gibbs).
const RED_ROCK := ["f0c8a4", "cf9272", "a86c5a", "74587a", "4c4468"]
## How much of the sky's tint each tone takes.
const GRANITE_TINT := [0.32, 0.22, 0.12, 0.08, 0.06]
## How much taller than true a landmark with a real skyline is drawn (as
## the cliff walls are), within its box in LANDMARKS.
const EXAGGERATE := 1.7

## width and height in pixels at scale 1 (the most it's drawn), and the
## painter that shapes the landmark. One with a real skyline in Shapes takes
## that shape and its true proportions; see shape_of() and _profile().
const LANDMARKS := {
	"half_dome": {"w": 120, "h": 104, "trees": true, "lr": 1.0, "t0": 0.6, "flute": 0.3},
	"north_dome": {"w": 110, "h": 58, "trees": true},
	"basket_dome": {"w": 72, "h": 40, "trees": true},
	"liberty_cap": {"w": 56, "h": 70, "trees": true},
	"mt_broderick": {"w": 100, "h": 44, "trees": true},
	"glacier_point": {"w": 150, "h": 96, "trees": true, "rail": true, "lr": 1.5},
	"royal_arches": {"w": 150, "h": 82, "trees": true, "arches": true, "lr": 1.3},
	"washington_column": {"w": 76, "h": 96, "trees": true, "lr": 1.8},
	"sentinel_rock": {"w": 64, "h": 130, "trees": true, "fall": true, "lr": 1.8},
	"cathedral_rocks": {"w": 150, "h": 100, "trees": true, "gully": true},
	"el_capitan": {"w": 176, "h": 150, "streaks": true, "trees": true, "lr": 1.6, "t0": 1.1, "flute": 0.4},
	"three_brothers": {"w": 140, "h": 108, "trees": true, "lr": 1.2},
	"yosemite_falls": {"w": 130, "h": 140, "trees": true, "fall": true, "lr": 1.3, "t0": 1.0},
	"bridalveil": {"w": 84, "h": 100, "trees": true, "fall": true, "lr": 1.3, "t0": 1.0},
	"nevada_fall": {"w": 90, "h": 78, "trees": true, "fall": true, "lr": 1.3},
	"clouds_rest": {"w": 220, "h": 78, "trees": true, "lr": 1.8},
	"cockscomb": {"w": 130, "h": 80, "trees": false, "lr": 1.8, "flute": 0.7},
	"unicorn_peak": {"w": 76, "h": 118, "trees": false, "snow": true, "lr": 1.8, "flute": 0.7},
	"echo_peaks": {"w": 130, "h": 96, "trees": false, "snow": true, "lr": 1.8, "flute": 0.7},
	"matthes_crest": {"w": 170, "h": 70, "trees": false, "lr": 1.6, "flute": 0.7},
	"mt_lyell": {"w": 150, "h": 128, "trees": false, "snow": true, "glacier": true, "lr": 1.8, "flute": 0.6},
	# Seen from Olmsted Point's viewer (BinocularView "olmsted_point").
	"tenaya_peak": {"w": 150, "h": 84, "trees": false, "lr": 1.6, "flute": 0.5},
	"mt_maclure": {"w": 116, "h": 104, "trees": false, "snow": true, "glacier": true, "lr": 1.8, "flute": 0.6},
	"donohue_pass": {"w": 200, "h": 56, "trees": false, "snow": true, "lr": 1.8},
	"sierra_crest": {"w": 480, "h": 70, "trees": false, "snow": true, "lr": 1.6, "flute": 0.6},
	# Seen from Glacier Point's viewers (BinocularView).
	"north_rim": {"w": 170, "h": 96, "trees": true, "lr": 1.3, "t0": 0.95},
	"mt_hoffmann": {"w": 170, "h": 60, "trees": false, "snow": true, "lr": 1.6, "flute": 0.6},
	"mt_watkins": {"w": 110, "h": 62, "trees": true, "lr": 1.4},
	"mt_starr_king": {"w": 90, "h": 84, "trees": true, "lr": 1.3, "flute": 0.4},
	"mt_clark": {"w": 120, "h": 84, "trees": false, "snow": true, "lr": 1.8, "flute": 0.7},
	"mt_florence": {"w": 140, "h": 90, "trees": false, "snow": true, "glacier": true, "lr": 1.8, "flute": 0.6},
	"vernal_fall": {"w": 80, "h": 50, "trees": true, "fall": true, "lr": 1.3},
	"illilouette_fall": {"w": 90, "h": 66, "trees": true, "fall": true, "lr": 1.3},
	# Seen from Cathedral Pass and Hetch Hetchy viewers (BinocularView).
	"cathedral_peak": {"w": 116, "h": 132, "trees": false, "snow": true, "lr": 1.8, "flute": 0.75},
	"kolana_rock": {"w": 144, "h": 118, "trees": true, "lr": 1.6, "flute": 0.4},
	"wapama_falls": {"w": 130, "h": 124, "trees": true, "fall": true, "lr": 1.4, "t0": 1.0},
	"hetch_hetchy_dome": {"w": 148, "h": 92, "trees": true, "lr": 1.5, "flute": 0.35},
	# Seen from the vistas (Vistas, VistaView).
	"lembert_dome": {"w": 160, "h": 72, "trees": true, "lr": 1.3, "flute": 0.25},
	"fairview_dome": {"w": 92, "h": 88, "trees": true, "lr": 1.4, "flute": 0.3},
	"pothole_dome": {"w": 120, "h": 30, "trees": true, "lr": 1.2, "flute": 0.2},
	"sentinel_dome": {"w": 120, "h": 44, "trees": true, "lr": 1.3, "flute": 0.25},
	"wawona_dome": {"w": 130, "h": 64, "trees": true, "lr": 1.3, "flute": 0.3},
	"leaning_tower": {"w": 70, "h": 110, "trees": true, "lr": 1.7, "flute": 0.4},
	"mt_dana": {"w": 190, "h": 104, "trees": false, "snow": true, "rock": "red", "lr": 1.7, "flute": 0.5},
	"mt_gibbs": {"w": 180, "h": 86, "trees": false, "snow": true, "rock": "red", "lr": 1.6, "flute": 0.4},
	"mammoth_peak": {"w": 140, "h": 84, "trees": false, "snow": true, "lr": 1.7, "flute": 0.6},
	"mt_conness": {"w": 150, "h": 96, "trees": false, "snow": true, "glacier": true, "lr": 1.8, "flute": 0.7},
	"high_sierra": {"w": 480, "h": 62, "trees": false, "snow": true, "lr": 1.6, "flute": 0.4},
	"tueeulala_fall": {"w": 110, "h": 110, "trees": true, "fall": true, "lr": 1.4, "t0": 1.0},
}


## The real skyline of [param kind] as seen from [param vantage] (or from
## the routes' side, when there's none from there), or {} for one drawn by
## _profile().
static func shape_of(kind: String, vantage := "", rich := false) -> Dictionary:
	# (The vistas and viewers draw Half Dome by hand, the way everyone knows
	# it, and turn it to face the right way: see turned().)
	if rich and kind == "half_dome":
		return {}
	# Sentinel Dome stands a mile back from Glacier Point, and sees the same
	# skylines.
	if vantage == "sentinel_dome":
		vantage = "glacier_point"
	if vantage != "" and SAME_AS.has(kind + "@" + vantage):
		return Shapes.SHAPES[SAME_AS[kind + "@" + vantage]]
	if vantage != "" and Shapes.SHAPES.has(kind + "@" + vantage):
		return Shapes.SHAPES[kind + "@" + vantage]
	if vantage != "" and MIRRORED.has(kind + "@" + vantage):
		return mirrored(Shapes.SHAPES[MIRRORED[kind + "@" + vantage]])
	return Shapes.SHAPES.get(kind, {})


## Landmarks seen from the far side of where a measured skyline was taken
## from, drawn as that skyline flipped left to right: Half Dome from Olmsted
## Point is Half Dome from Glacier Point turned round, the rounded back on
## the left and the sheer face in profile on the right.
const MIRRORED := {"half_dome@olmsted_point": "half_dome@glacier_point", "half_dome@clouds_rest": "half_dome@glacier_point"}
## And from the same side: Tunnel View looks up the Valley at Half Dome's
## sheer face on the left and its round back on the right, as Glacier Point
## does.
const SAME_AS := {"half_dome@tunnel_view": "half_dome@glacier_point"}


## [param shape] flipped left to right: its faces that took the light from
## the upper left now turn away from it.
static func mirrored(shape: Dictionary) -> Dictionary:
	var out := shape.duplicate(true)
	for key: String in ["top", "steep"]:
		(out[key] as Array).reverse()
	var tone: Array = out.tone
	tone.reverse()
	for i in tone.size():
		tone[i] = clampf(1.05 - float(tone[i]), 0.15, 0.95)
	var falls: Array = []
	for f: float in shape.falls:
		falls.append(1.0 - f)
	out.falls = falls
	var marks := {}
	for m: String in shape.marks:
		marks[m] = 1.0 - float(shape.marks[m])
	out.marks = marks
	return out


## A shape's [param key] row (0..1 across) at [param f], eased between steps.
static func sample(shape: Dictionary, key: String, f: float) -> float:
	var row: Array = shape[key]
	var x := clampf(f, 0.0, 1.0) * (row.size() - 1)
	var i := mini(int(x), row.size() - 2)
	return lerpf(row[i], row[i + 1], x - i)


## The widest run across [param shape] (0..1) where [param key] is over
## [param at_least], as [from, to]; [] if there's none.
static func span_of(shape: Dictionary, key: String, at_least: float) -> Array:
	var row: Array = shape[key]
	var best := []
	var start := -1
	for i in row.size() + 1:
		var on := i < row.size() and float(row[i]) > at_least
		if on and start < 0:
			start = i
		elif not on and start >= 0:
			if best.is_empty() or i - start > (best[1] - best[0]) * (row.size() - 1):
				best = [start / float(row.size() - 1), (i - 1) / float(row.size() - 1)]
			start = -1
	return best


## True when a rich view from [param vantage] sees [param kind] the other
## way round from how _profile() draws it. Half Dome is drawn with its sheer
## northwest face on the right, which is how Olmsted Point and Clouds Rest
## (north-east of it) see it; from the Valley, its rims and the west the
## face is on the left.
static func turned(kind: String, vantage: String) -> bool:
	return kind == "half_dome" and vantage not in ["olmsted_point", "clouds_rest"]


## Paints a landmark turned left to right (see turned()).
static func _paint_turned(im: Image, kind: String, info: Dictionary, cx: int, s: float, l: int, into: int, pal: Dictionary, rng: RandomNumberGenerator, peak: Dictionary, shape: Dictionary) -> Array[Dictionary]:
	var w := int(info.w * s)
	var pad := 8
	var tmp := P.make(w + pad * 2, im.get_height())
	var found := _paint_landmark(tmp, kind, info, pad + w / 2, s, l, into, pal, rng, peak, shape)
	tmp.flip_x()
	var ox := cx - w / 2 - pad
	var last := tmp.get_width() - 1
	im.blend_rect(tmp, Rect2i(0, 0, tmp.get_width(), tmp.get_height()), Vector2i(ox, 0))
	peak.merge({"x": ox + last - int(peak.x), "x0": ox + last - int(peak.x1), "x1": ox + last - int(peak.x0)}, true)
	for f: Dictionary in found:
		f.x = ox + last - int(f.x)
	return found


## Where across [param kind] (0 left .. 1 right) the eye goes to it: a
## waterfall's fall, the Royal Arches' arches, or its summit. [param rich]
## as the vistas and viewers paint it.
static func anchor_across(kind: String, vantage := "", rich := false) -> float:
	if rich and turned(kind, vantage):
		return 1.0 - anchor_across(kind, "olmsted_point", true)
	var shape := shape_of(kind, vantage, rich)
	if not shape.is_empty():
		var a_fall := kind.ends_with("_fall") or kind.ends_with("_falls") or kind == "bridalveil"
		if a_fall and not (shape.falls as Array).is_empty():
			return shape.falls[0]
		if (shape.marks as Dictionary).has("arches"):
			return shape.marks.arches
	var rng := RandomNumberGenerator.new()
	var best := -1.0
	var at := 0.0
	for k in 201:
		var u := k / 100.0 - 1.0
		var v := sample(shape, "top", (u + 1.0) / 2.0) if not shape.is_empty() else _profile(kind, u, k, rng)
		if v > best:
			best = v
			at = u
	return (at + 1.0) / 2.0


## The landscape for [param route_id]'s profile, as layers back to front:
## [{"image": Image, "sink": float}] (sink = pixels the layer drops over the
## whole climb) plus "falls": waterfalls to shimmer {"x", "y0", "y1", "layer"}
## and "peaks": where each landmark's summit was painted {"k", "x", "y",
## "x0", "x1", "layer"}. [param width] paints a panorama wider than the screen.
## The profile's "vantage" (say "glacier_point") picks the landmarks' skylines
## as seen from there. [param climb] builds it for the climbing screen, where
## the country falls away as you climb (CLIMB_SINKS) and the pines you start
## among are a layer of their own ("foreground") that drops out of sight;
## [param feet] (how high this pitch starts) thins the floor's treetops to
## a fine stipple, a long way down.
static func build(profile: Dictionary, pal: Dictionary, seed_value: int, width := SCREEN.x, climb := false, feet := 0.0) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var layers: Array[Dictionary] = []
	var falls: Array[Dictionary] = []
	var peaks: Array[Dictionary] = []
	var sinks: Array = CLIMB_SINKS if climb else [8.0, 18.0, 34.0]
	var images: Array[Image] = []
	for l in 3:
		images.append(P.make(width, SCREEN.y + 150 + PAD))
	# A faint generic ridge in each layer so the horizon is never empty.
	# (A "rich" profile, the vistas' and the viewers', is finished by VistaArt:
	# forested ridges where the country is forest, haze toward each layer's
	# foot, and a floor that is really something.)
	var rich: bool = profile.get("rich", false)
	var alpine: bool = profile.get("alpine", profile.get("weather", "") == "alpine")
	var ridges: Variant = profile.get("ridges", "granite" if alpine or not rich else ["granite", "forest", "forest"])
	for l in 3:
		var style: String = ridges[l] if ridges is Array else str(ridges)
		if rich and style == "forest":
			VistaArt.forest_ridge(images[l], l, pal, rng)
		elif style != "none":
			_ridge(images[l], l, pal, rng, alpine)
	# The far Sierra crest goes in first and rides the farthest layer, so
	# nearer landmarks stand in front of it.
	var specs: Array[Dictionary] = []
	for spec: Dictionary in profile.get("view", []):
		if spec.k in ["sierra_crest", "high_sierra"]:
			specs.append(spec)
	for spec: Dictionary in profile.get("view", []):
		if spec.k not in ["sierra_crest", "high_sierra"]:
			specs.append(spec)
	for spec: Dictionary in specs:
		var kind: String = spec.k
		var l := int(spec.get("l", 1))
		var info: Dictionary = LANDMARKS.get(kind, {})
		if info.is_empty():
			continue
		var into := 0 if kind in ["sierra_crest", "high_sierra"] else l
		var peak := {"k": kind, "layer": into}
		var shape := shape_of(kind, profile.get("vantage", ""), rich)
		var found: Array[Dictionary]
		if rich and turned(kind, profile.get("vantage", "")):
			found = _paint_turned(images[into], kind, info, int(spec.x), float(spec.get("s", 1.0)), l, into, pal, rng, peak, shape)
		else:
			found = _paint_landmark(images[into], kind, info, int(spec.x), float(spec.get("s", 1.0)), l, into, pal, rng, peak, shape)
		peaks.append(peak)
		for f: Dictionary in found:
			f["layer"] = into
			falls.append(f)
	for l in 3:
		if rich:
			if (ridges[l] if ridges is Array else str(ridges)) == "forest":
				VistaArt.forest_apron(images[l], l, pal, rng)
			VistaArt.haze_layer(images[l], l, pal)
		layers.append({"image": images[l], "sink": sinks[l], "pad": PAD})
	# The valley floor, far below.
	var ground := P.make(width, SCREEN.y + 200 + PAD)
	var ground_kind: String = profile.get("ground", "valley_forest")
	if rich and ground_kind != "moraine":
		VistaArt.floor(ground, ground_kind, pal, rng, int(profile.get("floor_x", 0)), profile.get("floor_marks", []), peaks)
	else:
		_floor(ground, ground_kind, pal, rng, int(profile.get("floor_x", 0)), clampf(1.0 - (feet - 200.0) / 1000.0, 0.0, 1.0) if climb else 1.0, climb)
	# On the climbing screen the floor's far edge keeps to the foot of the
	# near ridge, and opens out below it as you rise.
	var floor_layer := {"image": ground, "sink": CLIMB_FLOOR_SINK if climb else 150.0, "pad": PAD}
	if climb:
		floor_layer["edge"] = FLOOR_TOP + PAD
	layers.append(floor_layer)
	if climb:
		var near := P.make(width, SCREEN.y + int(CLIMB_TREES_SINK) + PAD)
		_eye_level_trees(near, ground_kind, pal, rng)
		layers.append({"image": near, "sink": CLIMB_TREES_SINK, "pad": PAD, "foreground": true})
	return {"layers": layers, "falls": falls, "peaks": peaks}


## The [param most] commonest colours in [param images], most used first.
## The climbing screen's palette snap lets these through untouched, so the
## valley keeps its real dawn, dusk and night tints rather than snapping to
## the house palette's few greys.
static func main_colors(images: Array, most: int) -> PackedColorArray:
	var counts := {}
	for im: Image in images:
		var data := im.get_data()
		# Every other pixel of every other row is plenty to rank them.
		var w := im.get_width()
		for y in range(0, im.get_height(), 3):
			var row := y * w * 4
			for x in range(0, w, 3):
				var i := row + x * 4
				if data[i + 3] < 200:
					continue
				var key := data[i] << 16 | data[i + 1] << 8 | data[i + 2]
				counts[key] = counts.get(key, 0) + 1
	var keys := counts.keys()
	keys.sort_custom(func(a: int, b: int) -> bool: return counts[a] > counts[b])
	var out := PackedColorArray()
	for key: int in keys.slice(0, most):
		out.append(Color8(key >> 16 & 255, key >> 8 & 255, key & 255))
	return out


## On the climbing screen: how far (px) each ridge layer, far to near, sinks
## over the whole view height (ClimbMinigame.VIEW_FT). The horizon stays at
## eye level, so the far skyline barely moves while the near walls' feet drop
## well below you.
const CLIMB_SINKS := [14.0, 32.0, 58.0]
## The floor sinks with the near ridge so their seam holds.
const CLIMB_FLOOR_SINK := 58.0
## Where the floor's far edge is painted (above PAD) in its picture.
const FLOOR_TOP := 130
## How much taller the floor is drawn at the top of the view: the higher you
## are the more steeply you look down on it, so it opens out below its far
## edge (which stays put against the near ridge).
const FLOOR_SPREAD := 0.35


## Where to draw a climbing-screen layer of logical [param size] (its picture
## with PAD) at view [param height] 0..1: the floor ("edge") spreads out below
## its far edge as you rise; the rest slide down by their sink.
static func layer_rect(layer: Dictionary, size: Vector2, height: float) -> Rect2:
	var y := roundf(height * float(layer.sink)) - float(layer.pad)
	if not layer.has("edge"):
		return Rect2(Vector2(0, y), size)
	var scale := 1.0 + FLOOR_SPREAD * height
	var edge_y := y + float(layer.edge)
	return Rect2(Vector2(0, roundf(edge_y - float(layer.edge) * scale)), Vector2(size.x, roundf(size.y * scale)))
## The climbing screen's haze band: rows above and below the floor's far edge.
const HAZE_ABOVE := 22
const HAZE_BELOW := 10


## The haze where the far walls' feet meet the valley floor on the climbing
## screen, [param width] wide: the sky's two lowest bands, dithered thickest
## just above the floor's far edge (row HAZE_ABOVE) and thinning up the walls
## and down over the far woods. Sky band colours pass the palette snap, so it
## stays clean. Fainter at night.
static func climb_haze(pal: Dictionary, width: int) -> Image:
	var h := HAZE_ABOVE + HAZE_BELOW
	var im := P.make(width, h)
	var bands := ClimbSky.band_colors(pal)
	var low: Color = bands[bands.size() - 1]
	var near: Color = bands[bands.size() - 2]
	var most := 0.14 if pal.get("night", false) else 0.34
	var peak := HAZE_ABOVE - 4
	for y in h:
		var d: float
		if y < peak:
			d = pow(float(y) / peak, 2.0)
		else:
			d = 1.0 - float(y - peak) / (h - peak)
		d *= most
		var col := low if y > peak - 6 else near
		for x in width:
			if ClimbSky.BAYER[y % 4][x % 4] / 16.0 < d:
				im.set_pixel(x, y, col)
	return im


## The pines at the foot of the wall: at eye level when you start, gone below
## the edge of the screen a few hundred feet up.
const CLIMB_TREES_SINK := 300.0


## The trees around the foot of the climb, seen from among them: a rank of
## tall conifers (or, on a moraine, boulders) whose tips stand up into the
## valley view, shaded on the side away from the sun.
static func _eye_level_trees(im: Image, kind: String, pal: Dictionary, rng: RandomNumberGenerator) -> void:
	var w := im.get_width()
	var h := im.get_height()
	var dk := _lit(Color("12291d"), pal, 0.06, 0.0)
	var body := _lit(Color("1d3f2b"), pal, 0.08, 0.0)
	var mid := _lit(Color("2c5c37"), pal, 0.12, 0.0)
	var lit := _lit(Color("437f45"), pal, 0.22, 0.0)
	var hour: float = pal.get("hour", 12.0)
	var sun_left := hour >= 12.5
	var ground := 196 + PAD
	if kind == "moraine":
		var rock := _body(pal, 2)
		for x in w:
			var y := ground - 6 + int(sin(x * 0.05) * 4.0 + P.noise(x / 6, 3, 9) * 6.0)
			im.fill_rect(Rect2i(x, y, 1, h - y), rock.shade)
			_px(im, x, y, rock.lit)
		for i in 26:
			var bx := rng.randi_range(0, w)
			var by := ground + rng.randi_range(-12, 10)
			var r := rng.randi_range(5, 13)
			_ell(im, bx, by, r, r * 2 / 3, rock.deep)
			_ell(im, bx - 1, by - 1, r - 1, r * 2 / 3 - 1, rock.body)
			_ell(im, bx - r / 3, by - r / 3, r / 2, maxi(r / 3, 1), rock.lit)
		return
	var hi := _lit(Color("84b04a"), pal, 0.25, 0.0)
	# Below the trees' feet, more boughs: a slab would show as the ranks
	# sink.
	im.fill_rect(Rect2i(0, ground + 30, w, h - ground - 30), dk)
	# Back rank short and lighter, then the main rank, then a few big dark
	# trees right in front, at three sizes and spaced unevenly.
	var ranks := [
		{"tall": Vector2i(26, 44), "lift": 0, "body": mid, "lit": lit, "w": 0.24, "gap": 1.3},
		{"tall": Vector2i(46, 80), "lift": 0, "body": body, "lit": mid, "w": 0.2, "gap": 1.15},
		{"tall": Vector2i(60, 90), "lift": -34, "body": dk, "lit": body, "w": 0.22, "gap": 2.6},
	]
	for rank: Dictionary in ranks:
		var x := -rng.randi_range(0, 12)
		while x < w + 20:
			var size: float = [0.7, 1.0, 1.3][rng.randi_range(0, 2)]
			var tall := int(rng.randi_range(rank.tall.x, rank.tall.y) * size)
			var tip := ground - tall + rng.randi_range(-4, 6) - int(rank.lift)
			var half_w: float = tall * float(rank.w)
			_pine(im, x, tip, mini(ground + 40, h), half_w, rank.body, rank.lit, dk, hi, sun_left)
			x += int(half_w * float(rank.gap) * rng.randf_range(0.6, 1.4)) + rng.randi_range(1, 6)


## One tall conifer: tiers of drooping boughs widening downward, each tier
## lit along its sunny edge and shaded under its tips.
static func _pine(im: Image, cx: int, tip: int, foot: int, half_w: float, body: Color, lit: Color, dark: Color, hi: Color, sun_left: bool) -> void:
	var n := foot - tip
	var tier_h := maxi(int(n / 7.0), 4)
	for r in n:
		var t := float(r) / float(n)
		# Within a tier a bough droops out to its tip, then the next tier
		# starts tucked in under it.
		var k := float(r % tier_h) / float(tier_h)
		var half := int(half_w * (0.1 + 0.9 * t) * (0.55 + 0.45 * k))
		var y := tip + r
		im.fill_rect(Rect2i(cx - half, y, half * 2 + 1, 1), body)
		if half < 1:
			continue
		var tip_x := cx - half if sun_left else cx + half
		var far_x := cx + half if sun_left else cx - half
		var lit_w := maxi(int(half * 0.45), 1)
		if k > 0.25 and k < 0.9:
			im.fill_rect(Rect2i(tip_x if sun_left else tip_x - lit_w + 1, y, lit_w, 1), lit)
			if k > 0.5 and k < 0.75:
				_px(im, tip_x, y, hi)
		if k >= 0.85:
			# The shadow under a bough's tip.
			im.fill_rect(Rect2i(cx - half, y, half * 2 + 1, 1), dark)
		_px(im, far_x, y, dark)


# ------------------------------------------------------------------ colors

## Lights a base color for the time of day: dimmed, tinted by the sky, and
## faded toward the haze.
static func _lit(col: Color, pal: Dictionary, tint: float, fade: float) -> Color:
	var lum: float = pal.get("lum", 1.0)
	var out := Color(col.r * lum, col.g * lum, col.b * lum)
	out = out.lerp(pal.tint, tint * minf(lum, 1.0))
	# Distance is bluer as well as paler: the haze leans toward sky blue.
	var haze: Color = _haze(pal)
	return out.lerp(haze, fade)


## The air between the valley and the far walls: pale, and a little blue.
static func _haze(pal: Dictionary) -> Color:
	return (pal.low as Color).lerp(pal.mid, 0.45).lerp(Color("63b3c6"), 0.22)


## The haze color a layer fades toward, and the rock tones at that depth.
static func _body(pal: Dictionary, l: int, rock: Array = GRANITE) -> Dictionary:
	var haze: Color = _haze(pal)
	var fade: float = LAYER_HAZE[l]
	var ramp: Array[Color] = []
	for k in 5:
		var col := _lit(Color(rock[k]), pal, GRANITE_TINT[k], fade)
		# Alpenglow on the sunlit faces, less on the distant ones.
		var glow: float = pal.get("glow", 0.0)
		if glow > 0.0 and k < 3:
			var glow_col: Color = pal.get("glow_col", Color.WHITE)
			var v := col.r * 0.3 + col.g * 0.55 + col.b * 0.15
			col = col.lerp(Color(glow_col.r * v * 1.3, glow_col.g * v * 1.3, glow_col.b * v * 1.3).clamp(), glow * [0.65, 0.5, 0.3][k] * (1.0 - fade * 0.6))
		if k == 0:
			col = col.lerp(pal.rim, 0.3 * (1.0 - fade))
		ramp.append(col)
	return {
		"ramp": ramp,
		"hi": ramp[0], "lit": ramp[1], "body": ramp[2], "shade": ramp[3], "deep": ramp[4],
		"tree_dk": _lit(Color("1d3f2b"), pal, 0.06, fade * 0.6),
		"tree": _lit(Color("2c5c37"), pal, 0.08, fade * 0.6),
		"tree_lit": _lit(Color("437f45"), pal, 0.2, fade * 0.6),
		"snow": _lit(Color("f5eee0"), pal, 0.3, fade * 0.4),
		"snow_shade": _lit(Color("9fd8d9"), pal, 0.1, fade * 0.45),
		"ice": _lit(Color("63b3c6"), pal, 0.1, fade * 0.45),
		"ice_dk": _lit(Color("3a86a8"), pal, 0.05, fade * 0.45),
		"water": _lit(Color("d6f1ee"), pal, 0.3, fade * 0.5),
		"water_edge": _lit(Color("9fd8d9"), pal, 0.1, fade * 0.5),
		"haze": haze,
		"fade": fade,
		"rich": pal.get("rich", false),
	}


# ------------------------------------------------------------ painting kit

## One column of rock from [param y0] to [param y1], its tone running from
## [param t0] at the top to [param t1] at the bottom (0 = cream .. 4 = deep).
## Tones are flat; where one gives way to the next a narrow band dithers.
static func _band_col(im: Image, x: int, y0: int, y1: int, t0: float, t1: float, ramp: Array[Color]) -> void:
	var n := y1 - y0
	if n <= 0 or x < 0 or x >= im.get_width():
		return
	var slope := (t1 - t0) / float(n)
	var ys: Array[int] = [y0]
	if absf(slope) > 0.0001:
		var lo := clampf(minf(t0, t1), -0.4, 4.4)
		var hi := clampf(maxf(t0, t1), -0.4, 4.4)
		var cuts: Array[int] = []
		var m := floori(lo) - 1
		while m <= ceili(hi):
			for off: float in [0.35, 0.65]:
				var tv: float = m + off
				if tv > lo and tv < hi:
					cuts.append(y0 + roundi((tv - t0) / slope))
			m += 1
		if slope < 0.0:
			cuts.reverse()
		ys.append_array(cuts)
	ys.append(y1)
	for j in ys.size() - 1:
		var a := ys[j]
		var b := ys[j + 1]
		if b <= a:
			continue
		var tm := clampf(t0 + slope * ((a + b) * 0.5 - y0), 0.0, 4.0)
		var k := int(tm)
		var f := tm - k
		if f < 0.35:
			im.fill_rect(Rect2i(x, a, 1, b - a), ramp[k])
		elif f > 0.65:
			im.fill_rect(Rect2i(x, a, 1, b - a), ramp[mini(k + 1, 4)])
		else:
			var ratio := (f - 0.35) / 0.3
			var kk := mini(k + 1, 4)
			for y in range(maxi(a, 0), mini(b, im.get_height())):
				im.set_pixel(x, y, ramp[kk] if P.dither(x, y, ratio) else ramp[k])


static func _px(im: Image, x: int, y: int, col: Color) -> void:
	if x >= 0 and y >= 0 and x < im.get_width() and y < im.get_height():
		im.set_pixel(x, y, col)


static func _rect(im: Image, x: int, y: int, w: int, h: int, col: Color) -> void:
	im.fill_rect(Rect2i(x, y, w, h), col)


## A filled ellipse, one fill_rect per row.
static func _ell(im: Image, cx: int, cy: int, rx: int, ry: int, col: Color) -> void:
	for dy in range(-ry, ry + 1):
		var k := 1.0 - (float(dy) * dy) / maxf(float(ry) * ry, 1.0)
		var half := int(rx * sqrt(maxf(k, 0.0)) + 0.5)
		im.fill_rect(Rect2i(cx - half, cy + dy, half * 2 + 1, 1), col)


## A little conifer: tip at ([param cx], [param ty]), [param th] rows tall.
static func _conifer(im: Image, cx: int, ty: int, th: int, c: Dictionary, lit_side: bool) -> void:
	for r in th:
		var half := r / 2
		im.fill_rect(Rect2i(cx - half, ty + r, half * 2 + 1, 1), c.tree if r < th - 1 else c.tree_dk)
		if lit_side and r >= 1 and r < th - 1:
			_px(im, cx - half, ty + r, c.tree_lit)


## The forest at a landmark's foot: a solid canopy from [param treeline]
## down, darker toward the bottom, with conifer tips against the rock.
static func _forest(im: Image, x0: int, tops: PackedInt32Array, treeline: PackedInt32Array, base: int, c: Dictionary, th: int, rng: RandomNumberGenerator) -> void:
	var n := tops.size()
	var bottom := base + 26
	for i in n:
		var x := x0 + i
		if x < 0 or x >= im.get_width() or tops[i] >= base:
			continue
		var tl := maxi(treeline[i], tops[i] + 2)
		if tl >= bottom:
			continue
		var mid := tl + (bottom - tl) * 2 / 5
		im.fill_rect(Rect2i(x, tl, 1, mid - tl), c.tree)
		im.fill_rect(Rect2i(x, mid, 1, bottom - mid), c.tree_dk)
	var i := 1
	while i < n - 1:
		var x := x0 + i
		if tops[i] < base and x >= 0 and x < im.get_width():
			var tl := maxi(treeline[i], tops[i] + 2)
			var t := th - 1 + rng.randi_range(0, 2)
			_conifer(im, x, tl - t + 1, t + 1, c, true)
			# A lit tuft low in the canopy.
			if i % 3 == 0:
				_px(im, x + 1, tl + t / 2 + 2, c.tree_lit)
				_px(im, x - 1, tl + t + 3, c.tree_lit)
		i += rng.randi_range(2, 4)


## Shapes a treeline for a landmark: trees climb higher where the ground is
## gentle and stop short of steep granite.
static func _treeline(tops: PackedInt32Array, base: int, h: int, rise: float) -> PackedInt32Array:
	var n := tops.size()
	var out := PackedInt32Array()
	out.resize(n)
	for i in n:
		var a := tops[maxi(i - 3, 0)]
		var b := tops[mini(i + 3, n - 1)]
		var steep := clampf(absf(a - b) / 6.0, 0.0, 1.0)
		var line := float(base) - h * (0.10 + rise * (1.0 - steep))
		line += (P.noise(i / 2, 3, 17) - 0.5) * h * 0.07 - (i % 5) * 0.4
		out[i] = int(line)
	return out


## Horizontal ledge lines on a face: a dark crack with a lit lip above it on
## the sunny side.
static func _ledges(im: Image, x0: int, tops: PackedInt32Array, base: int, h: int, c: Dictionary, rng: RandomNumberGenerator, count: int, ymin: float, ymax: float, len_lo: int, len_hi: int) -> void:
	var w := tops.size()
	for k in count:
		var i0 := rng.randi_range(2, maxi(w - 3, 3))
		var ln := rng.randi_range(len_lo, len_hi)
		var y := base - int(h * rng.randf_range(ymin, ymax))
		var sunny := i0 < w * 0.6
		for j in range(i0, mini(i0 + ln, w - 2)):
			if tops[j] + 4 >= y:
				break
			if (j + k) % 6 == 0:
				continue
			var yy := y + (1 if (j / 6 + k) % 3 == 0 else 0)
			_px(im, x0 + j, yy, c.body.darkened(0.2) if sunny else c.deep)
			if sunny:
				_px(im, x0 + j, yy - 1, c.lit)


## Dark vertical streaks (water stains) as broken runs.
static func _streaks(im: Image, x0: int, tops: PackedInt32Array, base: int, c: Dictionary, rng: RandomNumberGenerator, from_i: int, to_i: int, count: int, col: Color, reach_lo: float, reach_hi: float, wide: bool) -> void:
	var w := tops.size()
	for k in count:
		var i := clampi(rng.randi_range(from_i, to_i), 0, w - 1)
		var y := tops[i] + rng.randi_range(2, 8)
		var bottom := base - int((base - tops[i]) * rng.randf_range(1.0 - reach_hi, 1.0 - reach_lo))
		var wd := 2 if (wide and k % 3 == 0) else 1
		while y < bottom:
			var run := rng.randi_range(5, 16)
			_rect(im, x0 + i, y, wd, mini(run, bottom - y), col)
			if wd == 1 and k % 2 == 0:
				_px(im, x0 + i + 1, y + 1, col.lerp(c.body, 0.5))
			y += run + rng.randi_range(1, 2)


## A waterfall ribbon. Returns its shimmer entry.
static func _fall(im: Image, x: int, y0: int, y1: int, c: Dictionary, drift: float, wide: int, mist: bool) -> Dictionary:
	var span := maxi(y1 - y0, 1)
	var rich: bool = c.get("rich", false)
	for y in range(y0, y1):
		var xx := x + int(drift * (y - y0) / span) + int(sin(y * 0.07) * 0.8)
		var wd := wide if y - y0 > span / 5 else 1
		if rich:
			# (the vistas' falls: wet, dark rock either side, so the white reads)
			_rect(im, xx - 2, y, wd + 4, 1, c.shade if y % 5 else c.deep)
			_rect(im, xx, y, wd, 1, Color.WHITE.lerp(c.water, 0.35))
			_px(im, xx + wd, y, c.water_edge)
			continue
		_rect(im, xx, y, wd, 1, c.water)
		_px(im, xx + wd, y, c.water_edge if y % 4 < 3 else c.haze)
		if wd > 1 and y % 3 == 0:
			_px(im, xx - 1, y, c.water_edge)
	if mist and rich:
		var mx2 := x + int(drift)
		for k in 4:
			_rect(im, mx2 - 3 - k * 2, y1 - 3 + k, 7 + k * 4 + wide, 1, (c.haze as Color).lerp(Color.WHITE, 0.7 - k * 0.15))
	elif mist:
		var mx := x + int(drift)
		_rect(im, mx - 2, y1, 5, 1, c.water)
		_rect(im, mx - 4, y1 + 1, 9, 1, c.water_edge)
		_rect(im, mx - 6, y1 + 2, 13, 1, c.haze.lerp(c.water, 0.5))
	return {"x": x, "y0": y0, "y1": y1}


# ------------------------------------------------------------- ridge lines

static func _ridge(im: Image, l: int, pal: Dictionary, rng: RandomNumberGenerator, alpine: bool) -> void:
	var c := _body(pal, l)
	var wd := im.get_width()
	var ramp: Array[Color] = c.ramp
	var base: int = LAYER_BASE[l] + 6 + PAD
	var amp: float = [30.0, 22.0, 14.0][l]
	var p1 := rng.randf() * TAU
	var p2 := rng.randf() * TAU
	var f: float = [0.011, 0.018, 0.028][l]
	var tops := PackedInt32Array()
	tops.resize(wd)
	for x in wd:
		var top: float = base - amp * (0.55 + 0.3 * sin(x * f + p1) + 0.18 * sin(x * f * 2.7 + p2) + 0.08 * sin(x * f * 6.3))
		if l == 2:
			top += 8.0
		tops[x] = int(top)
	var bottom := im.get_height()
	for x in wd:
		var top := tops[x]
		var d := tops[maxi(x - 2, 0)] - tops[mini(x + 2, wd - 1)]
		var t0 := 1.9 - clampf(d * 0.35, -1.0, 1.0) + (P.noise(x / 2, l, 5) - 0.5) * 0.5
		_band_col(im, x, top, base + 12, t0, t0 + 0.9, ramp)
		im.fill_rect(Rect2i(x, base + 12, 1, bottom - base - 12), ramp[3])
		_px(im, x, top, ramp[0] if d > 0 else ramp[1])
	if l >= 1 and not alpine:
		var tl := PackedInt32Array()
		tl.resize(wd)
		for x in wd:
			tl[x] = tops[x] + 5 + int(P.noise(x / 3, 9, l) * 3.0) + l * 2
		_forest(im, 0, tops, tl, base + 4, c, 3 + l, rng)
	elif l == 0 and not alpine:
		# The far ridge: a thin band of forest low on the slope.
		for x in wd:
			var y := base - 6 + int(P.noise(x / 4, 4, 2) * 3.0)
			_rect(im, x, y, 1, 24, c.tree)
	elif alpine and l >= 1:
		# Talus and a few snow patches high up.
		for x in range(0, wd, 3):
			if P.noise(x, l, 71) > 0.62:
				_rect(im, x, tops[x] + 2, 2 + int(P.noise(x, 3, 3) * 3.0), 1, c.snow)


# --------------------------------------------------------------- landmarks

## [param peak] is filled with where the summit landed: {"x", "y", "x0", "x1"}.
static func _paint_landmark(im: Image, kind: String, info: Dictionary, cx: int, s: float, l: int, into: int, pal: Dictionary, rng: RandomNumberGenerator, peak := {}, shape := {}) -> Array[Dictionary]:
	var c := _body(pal, maxi(into, 0))
	if kind in ["sierra_crest", "high_sierra"]:
		c = _body(pal, 0)
	if info.get("rock", "") == "red":
		c = _body(pal, maxi(into, 0), RED_ROCK)
	var rich: bool = pal.get("rich", false)
	var w := int(info.w * s)
	var h := int(info.h * s)
	if not shape.is_empty():
		# its true proportions, a little taller, within its box
		h = int(clampf(info.w / float(shape.aspect) * EXAGGERATE, info.h * 0.6, info.h) * s)
	var base: int = LAYER_BASE[l] + 10 + PAD
	var x0 := cx - w / 2
	var tops := PackedInt32Array()
	tops.resize(w)
	for i in w:
		var u := (float(i) / maxf(w - 1, 1)) * 2.0 - 1.0
		var v := sample(shape, "top", (u + 1.0) / 2.0) if not shape.is_empty() else _profile(kind, u, int(i / s), rng)
		tops[i] = base - int(v * h)
	var summit := 0
	for i in w:
		if tops[i] < tops[summit]:
			summit = i
	peak.merge({"x": x0 + summit, "y": tops[summit] if w > 0 else base, "x0": x0, "x1": x0 + w}, true)
	var falls: Array[Dictionary] = []
	var tree_h := 3 + int(s * 1.6) + (1 if l == 2 else 0)
	var treeline := _treeline(tops, base, h, 0.14 if kind != "glacier_point" else 0.3)
	_mass(im, kind, x0, w, h, tops, base, c, info, rng, shape)
	if rich and not info.get("trees", false):
		VistaArt.alpine_faces(im, x0, w, tops, base, c)
	_details(im, kind, x0, w, h, tops, base, c, info, rng, shape)
	if rich:
		VistaArt.rock_details(im, kind, info, x0, w, h, tops, base, c, rng)
	if info.get("snow", false):
		# (the vistas' snow follows the season: patches in summer, deep in winter)
		_snow(im, x0, w, tops, base, c, info.get("glacier", false), rng, VistaArt.snow_amount(pal) if rich else 1.0)
	elif rich and int(pal.get("season", 1)) == VistaArt.WINTER:
		_snow(im, x0, w, tops, base, c, false, rng, 0.5)
	if info.get("trees", false):
		_forest(im, x0, tops, treeline, base, c, tree_h, rng)
	_after_trees(im, kind, x0, w, h, tops, base, c, info, rng, falls, shape)
	return falls


## Lights a landmark: tones from sunny left to shaded right (or, with a real
## skyline, as its faces really take the light from the upper left), darker
## toward the foot, lit and shaded flanks where the outline rises and falls,
## a rim light on top and fluting down the face.
static func _mass(im: Image, kind: String, x0: int, w: int, h: int, tops: PackedInt32Array, base: int, c: Dictionary, info: Dictionary, rng: RandomNumberGenerator, shape := {}) -> void:
	var ramp: Array[Color] = c.ramp
	var lr: float = info.get("lr", 1.9)
	var t_start: float = info.get("t0", 0.85)
	var flute: float = info.get("flute", 0.5)
	var bottom := base + 26
	var seed_value := 11 + kind.length()
	for i in w:
		var x := x0 + i
		if x < 0 or x >= im.get_width():
			continue
		var top := tops[i]
		if top >= base:
			continue
		var f := float(i) / maxf(w - 1, 1)
		var d := 0
		if i > 2 and i < w - 3:
			d = tops[i - 2] - tops[i + 2]
		var hfrac := float(base - top) / maxf(h, 1)
		var t0 := t_start + f * lr - clampf(d * 0.10, -1.0, 1.0)
		if not shape.is_empty():
			t0 = t_start + (0.62 - sample(shape, "tone", f)) * 4.4 - clampf(d * 0.06, -0.6, 0.6)
		# Fluting: columns that catch the light or sink into shadow.
		t0 += (P.noise(i / 3, 0, seed_value) - 0.5) * flute * 1.5 + (P.noise(i, 1, seed_value) - 0.5) * flute * 0.5
		if shape.is_empty():
			t0 += _extra_tone(kind, f, hfrac)
		var dk := 1.15 if hfrac > 0.3 else 0.8
		var t1 := t0 + dk * float(bottom - top) / maxf(base - top, 1)
		_band_col(im, x, top, bottom, t0, minf(t1, 4.6), ramp)
		# Crisp rim: bright on lit slopes, a quieter edge on shaded ones.
		_px(im, x, top, ramp[0] if t0 < 1.6 else ramp[1])
		if t0 < 1.0:
			_px(im, x, top + 1, ramp[1])


## Shape-specific shading, added to the tone of the whole column (0..1 across).
static func _extra_tone(kind: String, f: float, hfrac: float) -> float:
	match kind:
		"half_dome":
			# The sheer face: a shaded plane that begins at a soft curved edge.
			return smoothstep(0.50, 0.54, f) * 1.9
		"el_capitan":
			# A bright prow, then the shadow it throws, then the long sunlit wall.
			if f < 0.05:
				return -1.0
			if f < 0.095:
				return 0.9
			return -0.2 * smoothstep(0.1, 0.4, f)
		"cathedral_rocks", "three_brothers":
			return clampf(0.4 - hfrac, 0.0, 1.0) * 1.3
		"yosemite_falls", "bridalveil":
			return 0.35 * smoothstep(0.7, 1.0, f)
		"sentinel_rock":
			return 0.6 * smoothstep(0.55, 0.75, f)
		"washington_column":
			return 0.6 * smoothstep(0.62, 0.8, f)
	return 0.0


## Strata, stains and other marks laid over the granite.
static func _details(im: Image, kind: String, x0: int, w: int, h: int, tops: PackedInt32Array, base: int, c: Dictionary, info: Dictionary, rng: RandomNumberGenerator, shape := {}) -> void:
	match kind:
		"half_dome":
			# Dark water streaks down the sheer face, from the lip.
			var face := [0.515, 0.73]
			if not shape.is_empty():
				var sheer := span_of(shape, "steep", 0.45)
				face = sheer if not sheer.is_empty() else [0.3, 0.6]
			var a := int(w * (face[0] + 0.035))
			var b := int(w * face[1])
			_streaks(im, x0, tops, base, c, rng, a, maxi(b, a + 2), 10, c.deep.darkened(0.25), 0.1, 0.6, true)
			# A pale crack down the face edge, and gentle ledges on the back.
			var edge := x0 + int(w * face[0])
			for y in range(maxi(base - int(h * 0.9), tops[clampi(edge - x0, 0, w - 1)] + 2), base - int(h * 0.2)):
				if y % 4 != 0:
					_px(im, edge + int(sin(y * 0.09) * 1.0), y, c.hi.lerp(c.lit, 0.4))
			_ledges(im, x0, tops, base, h, c, rng, 5, 0.3, 0.8, 5, 14)
			# Reflected light down the face's far edge.
			var fe := x0 + int(w * face[1]) - 1
			for y in range(tops[clampi(fe - x0 + 1, 0, w - 1)] + 3, base):
				if y % 5 != 0:
					_px(im, fe, y, c.shade.lerp(c.lit, 0.35))
		"el_capitan":
			# The black stains: long streaks from the roof of the wall.
			_streaks(im, x0, tops, base, c, rng, int(w * 0.15), w - 8, 15, c.deep.darkened(0.3), 0.1, 0.5, true)
			_streaks(im, x0, tops, base, c, rng, int(w * 0.2), w - 8, 8, c.shade, 0.2, 0.7, false)
			_ledges(im, x0, tops, base, h, c, rng, 8, 0.25, 0.85, 6, 18)
			# A bright edge down the prow, with its crack just inside.
			var prow := 0.047
			if not shape.is_empty() and (shape.marks as Dictionary).has("prow"):
				prow = shape.marks.prow
			var px := clampi(int(w * prow), 0, w - 1)
			for y in range(tops[px] + 1, base - 2):
				_px(im, x0 + px, y, c.hi if y % 9 != 0 else c.lit)
		"yosemite_falls", "bridalveil", "sentinel_rock", "washington_column", "glacier_point", "three_brothers", "cathedral_rocks", "royal_arches", "clouds_rest", "north_dome", "liberty_cap", "nevada_fall", "mt_watkins", "mt_starr_king", "vernal_fall", "illilouette_fall", "north_rim":
			var n := 4 if kind != "north_dome" else 2
			_ledges(im, x0, tops, base, h, c, rng, n, 0.25, 0.8, 5, 16)
			if kind in ["yosemite_falls", "bridalveil", "sentinel_rock", "glacier_point"]:
				_streaks(im, x0, tops, base, c, rng, int(w * 0.1), int(w * 0.9), 5, c.shade, 0.15, 0.5, false)
		"cockscomb", "unicorn_peak", "echo_peaks", "matthes_crest", "mt_lyell", "mt_maclure", "mt_hoffmann", "mt_clark", "mt_florence":
			# Gullies and joints between the spires.
			_streaks(im, x0, tops, base, c, rng, 4, w - 5, 7 + w / 30, c.deep, 0.1, 0.5, false)
			_ledges(im, x0, tops, base, h, c, rng, 4, 0.2, 0.7, 4, 10)
	if info.get("arches", false) and not shape.is_empty():
		# The Royal Arches: great curved overhangs nested one inside the next
		# across the face, each a dark band of shade under a lit lip.
		var ax := x0 + int(w * float((shape.marks as Dictionary).get("arches", 0.5)))
		var ay := base - int(h * 0.12)
		for k in 5:
			var rx := w * (0.15 + 0.06 * k)
			var ry := h * (0.2 + 0.07 * k)
			var thick := 2 if k < 3 else 1
			for a in range(30 + k * 3, 151 - k * 3, 1):
				# each shell has come away in pieces: the arch is broken
				if P.noise(a / 7, k, 47) < 0.22:
					continue
				var t := deg_to_rad(a)
				var x := ax + int(cos(t) * rx)
				var y := ay - int(sin(t) * ry)
				if x < x0 or x >= x0 + w or y <= tops[clampi(x - x0, 0, w - 1)] + 2:
					continue
				_px(im, x, y - 1, c.hi.lerp(c.lit, 0.4))
				for j in thick:
					_px(im, x, y + j, c.deep if j == 0 else c.shade)
	elif info.get("arches", false):
		# Royal Arches: great stacked arches in the wall, each a recess with a
		# lit lip and a dark inner curve.
		for k in 3:
			var ax := x0 + int(w * (0.28 + 0.24 * k))
			var ay := base - int(h * (0.42 + 0.05 * k))
			for j in 3:
				var rx := 16.0 - j * 4.5 + k * 2.0
				var col: Color = [c.body.darkened(0.1), c.shade, c.deep][j]
				for y in range(int(ay - rx), ay + 16 + j * 3):
					var half := rx
					if y < ay:
						half = rx * sqrt(maxf(1.0 - pow((ay - y) / rx, 2.0), 0.0))
					var hw := int(half)
					_rect(im, ax - hw, y, hw * 2 + 1, 1, col)
					if y >= ay and (y - ay) % 4 == 0:
						_px(im, ax - hw, y, c.hi.lerp(c.lit, 0.5))
				# A lit lip along the upper-left curve of each recess.
				for t in range(60, 181, 4):
					_px(im, int(ax + cos(deg_to_rad(t)) * rx), int(ay - sin(deg_to_rad(t)) * rx) - 1, c.hi if j == 0 else c.lit)
	if info.get("rail", false):
		# Glacier Point's rim: a dark line, a lit lip and a tiny railing.
		var point := 0.69
		if not shape.is_empty() and (shape.marks as Dictionary).has("point"):
			point = shape.marks.point
		var i0 := int(w * maxf(point - 0.5, 0.02))
		for i in range(i0, int(w * minf(point + 0.07, 0.98))):
			var x := x0 + i
			var top := tops[clampi(i, 0, w - 1)]
			if top < base:
				_px(im, x, top - 1, c.deep)
				if i % 3 != 2:
					_px(im, x, top - 2, c.deep)
		# The little hut on the point.
		var hx := x0 + int(w * (point - 0.03))
		var hy := tops[clampi(hx - x0, 0, w - 1)]
		_rect(im, hx, hy - 4, 5, 3, c.shade)
		_rect(im, hx - 1, hy - 5, 7, 1, c.deep)


## Forest-hiding finishing: water ribbons and anything that sits in front of
## the trees.
static func _after_trees(im: Image, kind: String, x0: int, w: int, h: int, tops: PackedInt32Array, base: int, c: Dictionary, info: Dictionary, rng: RandomNumberGenerator, falls: Array[Dictionary], shape := {}) -> void:
	if not info.get("fall", false):
		return
	# where the fall really leaves the rim, with a real skyline
	var at := -1.0
	if not shape.is_empty() and not (shape.falls as Array).is_empty():
		at = shape.falls[0]
	match kind:
		"yosemite_falls":
			# Upper fall from the rim, a run of cascades, then the lower fall.
			var fx := x0 + int(w * (0.46 if at < 0.0 else at))
			var rim := tops[clampi(fx - x0, 0, w - 1)]
			var top := rim + int(h * 0.04)
			var ledge := base - int(h * 0.42)
			var low_top := base - int(h * 0.3)
			# The wet streak the fall leaves on the wall.
			_rect(im, fx + 2, top + 4, 1, ledge - top, c.shade)
			falls.append(_fall(im, fx, top, ledge, c, 1.0, 2, false))
			# Cascades between: a zigzag of short pale strokes.
			var cx_ := fx + 1
			for y in range(ledge, low_top, 2):
				cx_ += 1 if (y / 4) % 2 == 0 else -1
				_rect(im, cx_, y, 1, 2, c.water)
				_px(im, cx_ + 1, y, c.water_edge)
			falls.append(_fall(im, cx_, low_top, base - int(h * 0.04), c, 0.0, 1, true))
		"bridalveil":
			var fx2 := x0 + int(w * (0.5 if at < 0.0 else at))
			var ft := tops[clampi(fx2 - x0, 0, w - 1)] + int(h * 0.03)
			# A single drop that the wind blows to the side, spreading as it falls.
			_rect(im, fx2 - 1, ft - 1, 3, 2, c.shade)
			falls.append(_fall(im, fx2, ft, base - int(h * 0.04), c, -2.0, 2, true))
		"sentinel_rock":
			var fx3 := x0 + int(w * (0.76 if at < 0.0 else at))
			var ft3 := tops[clampi(fx3 - x0, 0, w - 1)] + int(h * 0.08)
			falls.append(_fall(im, fx3, ft3, base - int(h * 0.06), c, 1.0, 1, true))
		"nevada_fall":
			var fx4 := x0 + int(w * (0.52 if at < 0.0 else at))
			var lip := tops[clampi(fx4 - x0, 0, w - 1)]
			# The river reaches the lip, then drops with a bend halfway.
			_rect(im, fx4 - 10, lip - 1, 11, 1, c.water_edge)
			falls.append(_fall(im, fx4, lip, base - int(h * 0.04), c, 2.0, 2, true))
		"vernal_fall":
			# A broad curtain over a square-cut lip.
			var fx5 := x0 + int(w * (0.5 if at < 0.0 else at))
			var lip5 := tops[clampi(fx5 - x0, 0, w - 1)]
			_rect(im, fx5 - 6, lip5 - 1, 9, 1, c.water_edge)
			falls.append(_fall(im, fx5 - 1, lip5, base - int(h * 0.06), c, 0.0, 3, true))
		"wapama_falls":
			# Falls Creek, down three steps to the reservoir: a free leap, a
			# long slide across the ledges, and a last wide fan.
			var fx7 := x0 + int(w * 0.5)
			var ft7 := tops[clampi(fx7 - x0, 0, w - 1)] + 1
			var step1 := ft7 + int(h * 0.3)
			var step2 := ft7 + int(h * 0.55)
			falls.append(_fall(im, fx7, ft7, step1, c, 2.0, 2, true))
			falls.append(_fall(im, fx7 + 4, step1 + 2, step2, c, 5.0, 3, true))
			falls.append(_fall(im, fx7 + 10, step2 + 2, base - int(h * 0.04), c, 3.0, 4, true))
		"tueeulala_fall":
			# A thin veil that drifts off the rim and slides down the slabs.
			var fx8 := x0 + int(w * 0.5)
			var ft8 := tops[clampi(fx8 - x0, 0, w - 1)] + 1
			falls.append(_fall(im, fx8, ft8, ft8 + int(h * 0.5), c, 3.0, 1, false))
			falls.append(_fall(im, fx8 + 3, ft8 + int(h * 0.5), base - int(h * 0.1), c, 6.0, 2, true))
		"illilouette_fall":
			# Down the back of its cleft, half hidden by the gorge's walls.
			var fx6 := x0 + int(w * (0.5 if at < 0.0 else at))
			var ft6 := tops[clampi(fx6 - x0, 0, w - 1)] + 1
			falls.append(_fall(im, fx6, ft6, base - int(h * 0.12), c, 1.0, 2, true))


## A sawtooth ridge: pointed teeth of random heights, 0..1.
static func _teeth(i: int, period: float, seed_value: int) -> float:
	var cell := floori(i / period)
	var f := fmod(i, period) / period
	var peak := 0.35 + 0.65 * P.noise(cell, seed_value, 12)
	return peak * (1.0 - absf(f * 2.0 - 1.0)) + 0.15 * P.noise(i, seed_value, 13)


## A single rounded hump of half-width [param r] centered at [param c0].
static func _hump(u: float, c0: float, r: float, power: float) -> float:
	var d := absf(u - c0) / r
	if d >= 1.0:
		return 0.0
	return pow(1.0 - pow(d, 2.4), power)


## How tall a landmark is at normalized position [param u] (-1..1), 0..1.
static func _profile(kind: String, u: float, i: int, rng: RandomNumberGenerator) -> float:
	match kind:
		"half_dome":
			# A long rounded back that rises to the summit, then the sheer face.
			if u > 0.46:
				return 0.0
			var d := (u + 1.0) / 1.46
			var back := pow(1.0 - pow(1.0 - d, 2.3), 0.7)
			return clampf(back, 0.0, 1.0) * (1.0 - 0.03 * smoothstep(0.8, 1.0, d) - 0.1 * pow(smoothstep(0.92, 1.0, d), 3.0))
		"north_dome", "basket_dome":
			return sqrt(maxf(1.0 - u * u, 0.0)) * (0.92 + 0.08 * sin(u * 9.0))
		"liberty_cap":
			# A smooth bullet, steeper on the right.
			var lc := pow(maxf(1.0 - pow(absf(u + 0.1), 2.0 if u < -0.1 else 3.0), 0.0), 0.65)
			return lc
		"mt_broderick":
			return pow(maxf(1.0 - u * u, 0.0), 0.8) * (0.9 + 0.1 * sin(u * 7.0))
		"glacier_point":
			if u > 0.55:
				return 0.0
			var q := clampf((u + 1.0) / 1.05, 0.0, 1.0)
			return pow(q, 0.8) * (0.95 + 0.05 * sin(u * 11.0))
		"nevada_fall":
			if u > 0.55:
				return 0.0
			var q2 := clampf((u + 1.0) / 0.9, 0.0, 1.0)
			return smoothstep(0.0, 1.0, q2) * (0.82 + 0.18 * q2) * (0.97 + 0.03 * sin(u * 9.0))
		"royal_arches":
			return clampf((u + 1.0) * 3.0, 0.0, 1.0) * (0.84 + 0.16 * smoothstep(-1.0, 0.5, u)) * (1.0 if u < 0.92 else 0.0) * (0.97 + 0.03 * sin(u * 15.0))
		"washington_column":
			var e := clampf(1.0 - pow(absf(u), 6.0), 0.0, 1.0)
			return pow(e, 0.4) * (0.95 + 0.05 * u) * (0.97 + 0.03 * sin(u * 8.0))
		"sentinel_rock":
			# Tall and slender: a steep rounded left side and a sheer right.
			var su := (u + 0.1) * (1.0 if u < -0.1 else 1.5)
			var s := clampf(1.0 - pow(absf(su), 3.0), 0.0, 1.0)
			return pow(s, 0.5) * (0.82 + 0.18 * (u * 0.5 + 0.5))
		"cathedral_rocks":
			# Rounded buttresses, shouldered into one another.
			var hh := maxf(_hump(u, -0.62, 0.42, 0.55) * 0.72, maxf(_hump(u, -0.08, 0.5, 0.55), _hump(u, 0.62, 0.42, 0.55) * 0.82))
			return maxf(hh, 0.3 * clampf(1.0 - absf(u) * 0.95, 0.0, 1.0))
		"el_capitan":
			if u < -0.97:
				return 0.0
			var prow := smoothstep(-0.99, -0.9, u)
			var run_ := (0.98 - 0.03 * u) * (1.0 - 0.06 * smoothstep(0.82, 1.0, u))
			return prow * run_ * (1.0 if u < 0.97 else 0.0)
		"three_brothers":
			# Three stepped summits rising to the east: each a tilted block with
			# a steep west face.
			var seg := clampf((u + 1.0) / 2.0 * 3.0, 0.0, 2.999)
			var bi := floorf(seg)
			var within := seg - bi
			var hts := [0.5, 0.74, 0.98]
			var ht: float = hts[int(bi)]
			var shape := ht - 0.1 + 0.1 * smoothstep(0.0, 0.85, within)
			shape *= smoothstep(0.0, 0.05, within) * 0.15 + 0.85
			if u > 0.93:
				return 0.0
			return clampf(shape, 0.0, 1.0)
		"yosemite_falls":
			# The north rim: a stepped plateau with a notch where the creek spills.
			var plateau := smoothstep(-1.0, -0.85, u) * (1.0 - smoothstep(0.85, 1.0, u))
			var notch := 0.07 * (1.0 - smoothstep(0.0, 0.12, absf(u + 0.08)))
			var step := 0.96 - 0.07 * smoothstep(0.3, 0.45, u) + 0.03 * smoothstep(-0.8, -0.6, u)
			return maxf(plateau * step - notch, 0.0) * (0.97 + 0.03 * sin(u * 8.0))
		"bridalveil":
			# Cathedral rocks to the left, the Leaning Tower slab to the right,
			# and the notch where the creek leaps.
			var left := smoothstep(-1.0, -0.78, u)
			var right := 1.0 - smoothstep(0.78, 1.0, u)
			var lean := 0.92 + 0.08 * smoothstep(0.3, 0.7, u)
			var notch2 := 0.09 * (1.0 - smoothstep(0.0, 0.14, absf(u)))
			return maxf(left * right * lean * (0.98 - 0.06 * smoothstep(-0.3, -0.9, u)) - notch2, 0.0)
		"clouds_rest":
			# A long whaleback that climbs to a rounded summit and breaks off in a
			# sheer face to the east.
			var cr := pow(maxf(1.0 - absf(u - 0.35) * 0.9, 0.0), 1.6) * (0.9 + 0.1 * sin(u * 13.0))
			if u > 0.5:
				cr *= 1.0 - 0.55 * smoothstep(0.5, 0.62, u) * 0.5
				if u > 0.78:
					cr *= 1.0 - 0.5 * smoothstep(0.78, 0.84, u)
			return cr
		"cockscomb":
			# A comb of narrow needles.
			var cc := 0.28 + 0.6 * _teeth(i, 14.0, 3) + 0.08 * sin(u * 5.0)
			return clampf(cc, 0.0, 1.0) * clampf((1.0 - absf(u)) * 6.0, 0.0, 1.0)
		"unicorn_peak":
			# One slender horn: concave flanks and a sharp tip, a smaller horn at its foot.
			var uh := pow(maxf(1.0 - absf(u) * 1.1, 0.0), 1.9)
			var small := pow(maxf(1.0 - absf(u + 0.55) * 4.0, 0.0), 1.4) * 0.38
			return maxf(uh, small)
		"echo_peaks":
			var p1 := pow(maxf(1.0 - absf(u + 0.5) * 2.4, 0.0), 1.5) * 0.8
			var p2 := pow(maxf(1.0 - absf(u - 0.05) * 2.0, 0.0), 1.5) * 1.0
			var p3 := pow(maxf(1.0 - absf(u - 0.6) * 2.6, 0.0), 1.5) * 0.7
			return maxf(maxf(p1, p2), maxf(p3, 0.16))
		"matthes_crest":
			return clampf(0.38 + 0.5 * _teeth(i, 15.0, 8) + 0.1 * sin(u * 9.0), 0.0, 1.0) * clampf((1.0 - absf(u)) * 3.0, 0.0, 1.0) + 0.06
		"mt_lyell":
			# The park's highest peak: a broad glaciated summit with a shoulder.
			var ly := pow(maxf(1.0 - absf(u - 0.1) * 1.05, 0.0), 1.15) * (0.93 + 0.07 * sin(u * 17.0))
			var sh := pow(maxf(1.0 - absf(u + 0.5) * 2.0, 0.0), 1.2) * 0.62
			return maxf(ly, sh)
		"mt_maclure":
			return pow(maxf(1.0 - absf(u + 0.1) * 1.1, 0.0), 1.2) * (0.92 + 0.08 * sin(u * 15.0))
		"donohue_pass":
			return pow(maxf(1.0 - u * u, 0.0), 0.9) * (0.7 + 0.3 * sin(u * 5.0 + 1.0))
		"north_rim":
			# The Valley's north wall east of the falls: a long rim that rises
			# to Yosemite Point, with Indian Canyon's notch further east.
			var walls := smoothstep(-1.0, -0.85, u) * (1.0 - smoothstep(0.85, 1.0, u))
			var level := 0.84 + 0.12 * _hump(u, 0.12, 0.5, 1.0) - 0.2 * (1.0 - smoothstep(0.0, 0.1, absf(u - 0.62)))
			return maxf(walls * level * (0.98 + 0.02 * sin(u * 19.0)), 0.0)
		"mt_hoffmann":
			# A broad granite table with a craggy crest at its west end.
			var body := pow(maxf(1.0 - pow(absf(u + 0.05), 2.2), 0.0), 0.6) * 0.82
			var crag := pow(maxf(1.0 - absf(u + 0.38) * 3.2, 0.0), 1.3) * (0.22 + 0.12 * _teeth(i, 9.0, 4))
			return clampf(body + crag, 0.0, 1.0)
		"mt_watkins":
			# A round crown over the sheer granite it shows Tenaya Canyon.
			return pow(maxf(1.0 - pow(absf(u + 0.12), 2.2), 0.0), 0.7) * (0.94 + 0.06 * sin(u * 6.0))
		"mt_starr_king":
			# A smooth, steep bald dome with two smaller ones at its foot.
			var main := pow(maxf(1.0 - pow(absf(u - 0.1), 1.7), 0.0), 0.85)
			var low := pow(maxf(1.0 - absf(u + 0.62) * 2.8, 0.0), 0.8) * 0.42
			return maxf(main, low)
		"mt_clark":
			# A sharp fin of the Clark Range, a ragged ridge falling away.
			var fin := pow(maxf(1.0 - absf(u - 0.05) * 1.1, 0.0), 1.15) * (0.96 + 0.04 * sin(u * 23.0))
			var arete := (0.3 + 0.12 * _teeth(i, 8.0, 6)) * clampf(1.0 - absf(u) * 0.75, 0.0, 1.0)
			return maxf(fin, arete)
		"mt_florence":
			return pow(maxf(1.0 - absf(u), 0.0), 1.05) * (0.94 + 0.06 * sin(u * 13.0)) + 0.06 * _teeth(i, 11.0, 5) * (1.0 - absf(u))
		"vernal_fall":
			# A squared-off granite step, the river spilling over its middle.
			var step2 := smoothstep(-1.0, -0.7, u) * (1.0 - smoothstep(0.7, 1.0, u))
			return maxf(step2 * (0.96 + 0.04 * sin(u * 7.0)) - 0.06 * (1.0 - smoothstep(0.0, 0.16, absf(u))), 0.0)
		"illilouette_fall":
			# Two shoulders of the gorge and the deep cleft between them.
			var walls := smoothstep(-1.0, -0.6, u) * (1.0 - smoothstep(0.6, 1.0, u))
			var cleft := 0.5 * (1.0 - smoothstep(0.0, 0.3, absf(u)))
			return maxf(walls * (0.9 + 0.1 * u) - cleft, 0.0)
		"tenaya_peak":
			# A broad granite peak, its north face steep above the lake.
			var tp := pow(maxf(1.0 - absf(u - 0.15) * (1.0 if u < 0.15 else 1.35), 0.0), 1.1) * (0.94 + 0.06 * sin(u * 15.0))
			return maxf(tp, 0.12 * (1.0 - absf(u)))
		"cathedral_peak":
			# A sharp fluted spire with two flanking pinnacles (Eichorn Pinnacle on the left).
			var spire := pow(maxf(1.0 - absf(u - 0.08) * 1.45, 0.0), 1.6)
			var eichorn := 0.72 * pow(maxf(1.0 - absf(u + 0.42) * 3.0, 0.0), 1.4)
			var shoulder := 0.58 * pow(maxf(1.0 - absf(u - 0.52) * 2.2, 0.0), 1.2)
			return clampf(maxf(spire, maxf(eichorn, shoulder)) + 0.05 * _teeth(i, 9.0, 4) * (1.0 - absf(u)), 0.0, 1.0)
		"kolana_rock":
			# A sheer, bold granite dome rising cleanly above the reservoir.
			var body := pow(maxf(1.0 - pow(absf(u + 0.05), 1.85), 0.0), 0.65)
			return maxf(body * (0.95 + 0.05 * sin(u * 11.0)), 0.0)
		"wapama_falls":
			# Broad canyon rim cliff notched by the cascade chute.
			var rim := smoothstep(-1.0, -0.65, u) * (1.0 - smoothstep(0.65, 1.0, u))
			var notch := 0.12 * (1.0 - smoothstep(0.0, 0.2, absf(u)))
			return maxf(rim * (0.94 + 0.06 * sin(u * 9.0)) - notch, 0.0)
		"hetch_hetchy_dome":
			# High broad granite dome above the upper canyon.
			var dome := pow(maxf(1.0 - absf(u) * 0.95, 0.0), 0.72)
			return maxf(dome * (0.93 + 0.07 * sin(u * 10.0)), 0.0)
		"lembert_dome":
			# A roche moutonnee: the ice rode up its long east back and plucked
			# the west end steep.
			if u < -0.9:
				return 0.0
			var rise := smoothstep(-0.9, -0.42, u)
			var back := pow(maxf(1.0 - maxf(u + 0.3, 0.0) / 1.3, 0.0), 0.75)
			return clampf(pow(rise, 0.6) * back, 0.0, 1.0) * (0.96 + 0.04 * sin(u * 12.0))
		"fairview_dome":
			# The biggest dome in Tuolumne: a tall bullet, steepest on the north.
			var fd := pow(maxf(1.0 - pow(absf(u - 0.05), 2.0 if u > 0.05 else 2.6), 0.0), 0.62)
			return fd
		"pothole_dome", "sentinel_dome":
			return pow(maxf(1.0 - u * u, 0.0), 0.7) * (0.92 + 0.08 * sin(u * 5.0 + 0.6))
		"wawona_dome":
			var wd := pow(maxf(1.0 - pow(absf(u + 0.1), 1.9), 0.0), 0.75)
			return maxf(wd, 0.34 * clampf(1.0 - absf(u) * 0.8, 0.0, 1.0)) * (0.95 + 0.05 * sin(u * 9.0))
		"leaning_tower":
			# A slab that overhangs to the west, its top cut off flat.
			if u < -0.8 or u > 0.72:
				return 0.0
			return clampf(0.82 + 0.18 * smoothstep(-0.8, 0.3, u), 0.0, 1.0) * smoothstep(-0.82, -0.7, u) * (0.98 + 0.02 * sin(u * 13.0))
		"mt_dana":
			# A great red pyramid, its north side cut by the Dana Glacier's cirque.
			var da := pow(maxf(1.0 - absf(u - 0.05) * 1.02, 0.0), 1.05)
			var plateau := 0.4 * clampf(1.0 - absf(u + 0.55) * 2.0, 0.0, 1.0)
			return maxf(da, plateau) * (0.97 + 0.03 * sin(u * 21.0)) + 0.03 * _teeth(i, 13.0, 9) * (1.0 - absf(u))
		"mt_gibbs":
			# Broad and round-shouldered, a red whaleback beside Dana.
			return pow(maxf(1.0 - pow(absf(u), 1.5), 0.0), 0.9) * (0.95 + 0.05 * sin(u * 8.0 + 1.0))
		"mammoth_peak":
			var mp := pow(maxf(1.0 - absf(u + 0.1) * 1.1, 0.0), 1.1)
			return maxf(mp, (0.34 + 0.14 * _teeth(i, 10.0, 7)) * clampf(1.0 - absf(u - 0.3) * 1.2, 0.0, 1.0))
		"mt_conness":
			# A sharp summit over a long serrated west ridge.
			var co := pow(maxf(1.0 - absf(u - 0.3) * 1.5, 0.0), 1.3)
			return maxf(co, (0.42 + 0.2 * _teeth(i, 9.0, 3)) * clampf(1.0 - absf(u + 0.1) * 0.9, 0.0, 1.0))
		"high_sierra":
			# The crest as a range, not a comb: broad massifs, a few sharp summits.
			var hs := 0.3 + 0.2 * sin(u * 5.0 + 0.7) + 0.12 * sin(u * 11.0 + 1.0) + 0.3 * _teeth(i, 38.0, 2) + 0.12 * _teeth(i, 15.0, 5)
			return clampf(hs, 0.08, 1.0)
		"tueeulala_fall":
			var tr := smoothstep(-1.0, -0.7, u) * (1.0 - smoothstep(0.7, 1.0, u))
			return maxf(tr * (0.9 + 0.1 * sin(u * 6.0 + 1.0)) - 0.05 * (1.0 - smoothstep(0.0, 0.12, absf(u))), 0.0)
		"sierra_crest":
			var t := 0.42 + 0.22 * sin(u * 7.0) + 0.12 * sin(u * 17.0 + 1.0) + 0.2 * _teeth(i, 17.0, 2)
			return clampf(t, 0.05, 1.0)
	return 0.0


## Snow lying on the high ground: thick on lit slopes near the crest, thinner
## and bluer on the shaded side, running down the gullies, with glacier ice
## on the north faces.
static func _snow(im: Image, x0: int, w: int, tops: PackedInt32Array, base: int, c: Dictionary, glacier: bool, rng: RandomNumberGenerator, amount := 1.0) -> void:
	for i in w:
		var x := x0 + i
		if x < 0 or x >= im.get_width() or tops[i] >= base:
			continue
		var depth := base - tops[i]
		var d := 0
		if i > 2 and i < w - 3:
			d = tops[i - 2] - tops[i + 2]
		var cap := int(depth * (0.11 if not glacier else 0.09) * (0.5 + 1.0 * P.noise(i / 3, 2, 31)) * amount)
		if amount < 0.8 and P.noise(i / 4, 9, 37) > amount + 0.15:
			cap = 0
		if d > 1:
			cap = int(cap * 1.3)
		elif d < -1:
			cap = int(cap * 0.6)
		var gully := P.noise(i, 7, 33) > 0.9
		if gully:
			cap = int(depth * 0.3 * minf(amount + 0.3, 1.2))
		if cap < 1:
			continue
		var f := float(i) / maxf(w - 1, 1)
		var col: Color = c.snow if f < 0.6 else c.snow_shade
		_rect(im, x, tops[i] + 1, 1, cap, col)
		if f < 0.6 and cap > 3:
			_rect(im, x, tops[i] + cap - 1, 1, 2, c.snow_shade)
		elif cap > 2:
			_px(im, x, tops[i] + cap, c.snow_shade)
		if gully:
			_px(im, x, tops[i] + cap + 1, c.snow_shade)
		if glacier and i > w * 0.14 and i < w * 0.52:
			# A tongue of blue ice down the north face, crevassed.
			var gt := tops[i] + int(depth * 0.4)
			var gl := int(depth * 0.26 * (0.6 + 0.4 * sin(i * 0.25)))
			_rect(im, x, gt, 1, gl, c.ice if i % 5 != 0 else c.snow)
			_px(im, x, gt, c.snow)
			if i % 7 < 3:
				for k in range(4 + (i / 7) % 3 * 2, gl, 9):
					_px(im, x, gt + k, c.ice_dk)


# ---------------------------------------------------------------- the floor

## The valley floor (or high-country basin) far below: forest canopy, meadow,
## river glints, roads, buildings. Painted as seen from a long way up: small
## and hazy at the far edge, bigger and richer toward the bottom.
## [param ox] slides the village and its meadows along a wide panorama.
## [param detail] 1 paints the treetops as seen from nearby, 0 as a fine
## stipple from far above; [param band] puts a dark band of conifers along
## the far edge, at the foot of the cliffs across the valley.
static func _floor(im: Image, kind: String, pal: Dictionary, rng: RandomNumberGenerator, ox := 0, detail := 1.0, band := false) -> void:
	var w := im.get_width()
	var h := im.get_height()
	var top := FLOOR_TOP + PAD
	var alpine := kind in ["tuolumne", "moraine"]
	var night: bool = pal.get("lum", 1.0) < 0.8
	# Colors, far (hazy) to near (rich).
	# The far forest is the lightest green, not a hazed one: in-between greens
	# snap to the palette's greys and read as a band of pavement.
	var f_far := _lit(Color("437f45"), pal, 0.15, 0.12)
	var f_mid := _lit(Color("2c5c37"), pal, 0.12, 0.12)
	var f_near := _lit(Color("1d3f2b"), pal, 0.1, 0.04)
	var f_lit := _lit(Color("437f45"), pal, 0.22, 0.14)
	var f_dk := _lit(Color("12291d"), pal, 0.08, 0.06)
	var meadow := _lit(Color("aecb62"), pal, 0.3, 0.16)
	var meadow_lit := _lit(Color("d3e48a"), pal, 0.35, 0.12)
	var meadow_dk := _lit(Color("5c8f3c"), pal, 0.2, 0.12)
	var water := _lit(Color("3a86a8"), pal, 0.2, 0.15)
	var water_dk := _lit(Color("3a86a8"), pal, 0.1, 0.1)
	var spark := _lit(Color("d6f1ee"), pal, 0.3, 0.08)
	var sand := _lit(Color("d6bd88"), pal, 0.3, 0.12)
	if alpine:
		# Thinner, paler lodgepole country, still green through the snap.
		f_far = _lit(Color("437f45"), pal, 0.15, 0.14)
		f_mid = _lit(Color("2c5c37"), pal, 0.12, 0.12)
		f_near = _lit(Color("1d3f2b"), pal, 0.1, 0.08)
		f_lit = _lit(Color("437f45"), pal, 0.2, 0.14)
		meadow = _lit(Color("aecb62"), pal, 0.3, 0.16)
		meadow_lit = _lit(Color("d3e48a"), pal, 0.35, 0.12)
		meadow_dk = _lit(Color("5c8f3c"), pal, 0.2, 0.12)
	if kind == "moraine":
		f_far = _lit(Color("93918f"), pal, 0.2, 0.4)
		f_mid = _lit(Color("6a6a70"), pal, 0.15, 0.22)
		f_near = _lit(Color("6a6a70"), pal, 0.1, 0.08)
		f_lit = _lit(Color("bdb8ae"), pal, 0.3, 0.14)
		f_dk = _lit(Color("47464d"), pal, 0.08, 0.06)
		meadow = _lit(Color("bdb8ae"), pal, 0.25, 0.16)
		meadow_lit = _lit(Color("e4ddcc"), pal, 0.3, 0.12)
		meadow_dk = _lit(Color("93918f"), pal, 0.15, 0.12)
	# The forest floor, in depth bands, over an undulating far edge.
	var edges := PackedInt32Array()
	edges.resize(w)
	for x in w:
		var edge := top + int(sin(x * 0.02) * 10.0 + sin(x * 0.07) * 4.0)
		edges[x] = edge
		var span := h - edge
		var b1 := edge + span / 6
		var b2 := edge + span / 2
		im.fill_rect(Rect2i(x, edge, 1, b1 - edge), f_far)
		im.fill_rect(Rect2i(x, b1, 1, b2 - b1), f_mid)
		im.fill_rect(Rect2i(x, b2, 1, h - b2), f_near)
		im.fill_rect(Rect2i(x, edge, 1, 1), f_lit)
	# The valley's far wall base: a darker, bluer line where forest meets haze.
	# Meadows (drawn before canopy so trees ring them).
	var meadow_list: Array[Vector3i] = []
	match kind:
		"el_cap_meadow":
			meadow_list = [Vector3i(250, top + 62, 150), Vector3i(400, top + 84, 100), Vector3i(330, top + 120, 90)]
		"tuolumne":
			meadow_list = [Vector3i(110, top + 55, 110), Vector3i(250, top + 70, 130), Vector3i(390, top + 56, 100), Vector3i(230, top + 120, 90)]
		"moraine":
			meadow_list = [Vector3i(120, top + 90, 40), Vector3i(330, top + 120, 50)]
		"curry", "camp4", "ahwahnee":
			meadow_list = [Vector3i(320 + ox, top + 90, 60), Vector3i(300 + ox, top + 52, 50), Vector3i(430 + ox, top + 100, 50), Vector3i(120 + ox, top + 70, 60)]
		_:
			for i in 4:
				meadow_list.append(Vector3i(rng.randi_range(40, w - 80), rng.randi_range(top + 40, top + 110), rng.randi_range(30, 64)))
	for m: Vector3i in meadow_list:
		var sc := 0.6 + float(m.y - top) / 140.0
		var ry := maxi(int(m.z * 0.13 * sc) + 3, 4)
		_ell(im, m.x, m.y, m.z, ry, meadow_dk)
		_ell(im, m.x - 1, m.y - 1, m.z - 2, ry - 1, meadow)
		_ell(im, m.x - m.z / 4, m.y - ry / 2, m.z / 2, maxi(ry / 2 - 1, 1), meadow_lit)
		# Grass tufts and wildflowers.
		for k in m.z / 3:
			var gx := m.x + rng.randi_range(-m.z, m.z) * 3 / 4
			var gy := m.y + rng.randi_range(-ry, ry) * 2 / 3
			_px(im, gx, gy, meadow_dk if k % 3 else meadow_lit)
			if k % 9 == 0 and not alpine:
				_px(im, gx, gy - 1, _lit(Color("f1cf6a") if k % 2 == 0 else Color("f5eee0"), pal, 0.2, 0.1))
	# Canopy: round treetops, small and hazy far, big and dark near.
	var count := int((500 + w * (h - top) / 180) * (1.6 - 0.6 * detail))
	for i in count:
		var x := rng.randi_range(0, w - 2)
		var y := rng.randi_range(edges[x] + 3, h - 2)
		# (Depth in three steps, so the floor keeps to a few colours the
		# climbing screen's snap can let through.)
		var depth := roundf(clampf(float(y - top) / 170.0, 0.0, 1.0) * 2.0) / 2.0
		var r := 1 + int((1.0 + depth * 2.5) * detail) + rng.randi_range(0, 1)
		var body: Color = f_mid.lerp(f_near, depth) if rng.randf() < 0.7 else f_near.lerp(f_dk, depth * 0.5)
		_rect(im, x + 1, y, r - 1, r - 1, body)
		_rect(im, x, y + 1, r + 1, maxi(r - 2, 1), body)
		_px(im, x + 1, y + 1, f_lit)
		if r > 3:
			_px(im, x + 2, y, f_lit)
		_rect(im, x + 1, y + r - 1, r - 1, 1, f_dk.lerp(body, 0.4))
	if band:
		# The dark conifers at the foot of the far cliffs.
		var trees := {"tree": f_near, "tree_dk": f_dk, "tree_lit": f_mid}
		for x in w:
			im.fill_rect(Rect2i(x, edges[x], 1, 4 + int(P.noise(x / 3, 7, 2) * 3.0)), f_near)
		var x := rng.randi_range(0, 3)
		while x < w:
			var th := rng.randi_range(6, 11)
			_conifer(im, x, edges[x] - th + 4, th, trees, true)
			x += rng.randi_range(2, 5)
	# Tree trunks' shadows and clearings near meadows are implied by canopy
	# gaps; now the river.
	var river_y := top + 74
	var amp := 14.0 if kind != "tuolumne" else 26.0
	var rw := 3 if kind != "tuolumne" else 4
	var last_y := 0
	for x in w:
		var y := river_y + int(sin(x * 0.03 + 1.0) * 9.0 + sin(x * 0.011) * amp)
		if kind == "el_cap_meadow":
			y = river_y + 26 + int(sin(x * 0.022 + 0.6) * 12.0)
		var dy := absi(y - last_y) if x > 0 else 0
		var hh := rw + mini(dy, 3)
		_px(im, x, y - 1, sand if P.noise(x, 1, 5) > 0.5 else meadow_dk)
		im.fill_rect(Rect2i(x, y, 1, hh), water)
		im.fill_rect(Rect2i(x, y + hh - 1, 1, 1), water_dk)
		if P.noise(x, 2, 9) > 0.84 or x % 17 == 0:
			_px(im, x, y + 1, spark)
		if x % 29 == 0 and not night:
			_px(im, x + 1, y, spark)
		last_y = y
	if kind == "tuolumne":
		# A second oxbow channel.
		for x in range(60, w - 60):
			var y2 := top + 126 + int(sin(x * 0.05 + 2.0) * 6.0)
			_px(im, x, y2, water)
			_px(im, x, y2 + 1, water_dk)
	match kind:
		"curry":
			_roads(im, top + 38, pal, w)
			_curry(im, top, pal, night, rng, ox)
		"camp4":
			_roads(im, top + 38, pal, w)
			_camp4(im, top, pal, night, rng)
		"ahwahnee":
			_roads(im, top + 40, pal, w)
			_ahwahnee(im, top, pal, night, rng)
		"el_cap_meadow":
			_roads(im, top + 48, pal, w)
			_el_cap_meadow(im, top, pal, rng)
		"tuolumne":
			_roads(im, top + 28, pal, w)
			# A scatter of tents at a campground edge.
			for i in 7:
				_tent(im, 330 + i * 9, top + 24 + (i % 2) * 3, [Color("b3362b"), Color("d8a63b"), Color("6f5aa6"), Color("e4ddcc")][i % 4], pal, night)
		"moraine":
			# Meltwater pools and boulders.
			for i in 16:
				var px_ := rng.randi_range(20, w - 20)
				var py_ := rng.randi_range(top + 30, top + 150)
				var tarn := i % 4 == 0
				if tarn:
					_ell(im, px_, py_, 7, 3, water_dk)
					_ell(im, px_, py_, 6, 2, water)
					_px(im, px_ - 2, py_ - 1, spark)
				else:
					_rect(im, px_, py_, 3, 2, f_lit)
					_rect(im, px_ + 1, py_ + 2, 2, 1, f_dk)
		"bridalveil_talus":
			# Boulders spilled from the cliffs.
			for i in 90:
				var tx := rng.randi_range(0, w - 5)
				var ty := rng.randi_range(top + 20, top + 150)
				var tz := rng.randi_range(2, 4)
				_rect(im, tx, ty, tz, tz - 1, _lit(Color("93918f"), pal, 0.25, 0.1))
				_rect(im, tx + 1, ty + tz - 1, tz, 1, _lit(Color("6a6a70"), pal, 0.1, 0.08))
		"mist_wall":
			# Spray drifting through the dark trees.
			for i in 22:
				var mx := rng.randi_range(0, w - 40)
				var my := rng.randi_range(top + 20, top + 140)
				_ell(im, mx, my, rng.randi_range(14, 30), 1, spark.lerp(f_mid, 0.55))
		"half_dome_forest":
			# Granite boulders in the pines.
			for i in 40:
				var bx := rng.randi_range(0, w - 5)
				var by := rng.randi_range(top + 30, top + 150)
				_rect(im, bx, by, 3, 2, _lit(Color("bdb8ae"), pal, 0.3, 0.1))
				_rect(im, bx + 1, by + 2, 3, 1, _lit(Color("6a6a70"), pal, 0.1, 0.08))
	# Cloud shadows drifting over the floor, by day.
	if not night and pal.get("lum", 1.0) > 0.9:
		var sh := P.make(110, 24)
		var dark := Color(0.078, 0.184, 0.278, 0.16)
		for dy in range(-10, 11):
			var k := 1.0 - float(dy * dy) / 100.0
			var half := int(52.0 * sqrt(maxf(k, 0.0)))
			sh.fill_rect(Rect2i(55 - half, 12 + dy, half * 2, 1), dark)
		for pos: Vector2i in [Vector2i(60, top + 60), Vector2i(300, top + 112)]:
			im.blend_rect(sh, Rect2i(0, 0, 110, 24), pos)


## Two roads along the valley, the Southside and Northside Drives.
static func _roads(im: Image, y0: int, pal: Dictionary, w: int) -> void:
	var road := _lit(Color("93918f"), pal, 0.25, 0.14)
	var edge := _lit(Color("6a6a70"), pal, 0.1, 0.1)
	for x in w:
		var y := y0 + int(sin(x * 0.015 + 0.5) * 6.0)
		_px(im, x, y, road)
		_px(im, x, y + 1, edge)
		if x % 8 < 3:
			_px(im, x, y, _lit(Color("d6bd88"), pal, 0.3, 0.1))


static func _roof_cols(pal: Dictionary) -> Array[Color]:
	return [_lit(Color("a84a1c"), pal, 0.2, 0.12), _lit(Color("7e531c"), pal, 0.15, 0.1), _lit(Color("92693d"), pal, 0.2, 0.12), _lit(Color("86694b"), pal, 0.15, 0.1)]


## A tiny tent-cabin or cabin: roof ridge, roof shade, wall and a door.
static func _cabin(im: Image, x: int, y: int, roof: Color, wall: Color, night: bool, pal: Dictionary) -> void:
	_rect(im, x + 1, y, 4, 1, roof.lightened(0.18))
	_rect(im, x, y + 1, 6, 1, roof)
	_rect(im, x, y + 2, 6, 3, wall)
	_rect(im, x + 5, y + 2, 1, 3, wall.darkened(0.25))
	_px(im, x + 2, y + 3, _lit(Color("47301f"), pal, 0.1, 0.05) if not night else Color("f1cf6a"))
	_rect(im, x + 1, y + 5, 6, 1, _lit(Color("12291d"), pal, 0.1, 0.05))


static func _tent(im: Image, x: int, y: int, col: Color, pal: Dictionary, night: bool) -> void:
	var c := _lit(col, pal, 0.2, 0.1)
	_px(im, x + 1, y, c.lightened(0.15))
	_rect(im, x, y + 1, 3, 1, c)
	_rect(im, x, y + 2, 3, 1, c.darkened(0.25))
	if night:
		_px(im, x + 1, y + 2, Color("f1cf6a"))


## Curry Village: tidy rows of canvas tent-cabins under the pines, with the
## dining pavilion and a lit window or two at night.
static func _curry(im: Image, top: int, pal: Dictionary, night: bool, rng: RandomNumberGenerator, ox := 0) -> void:
	var roofs := _roof_cols(pal)
	var canvas := _lit(Color("e4ddcc"), pal, 0.3, 0.1)
	var tan := _lit(Color("d6bd88"), pal, 0.2, 0.1)
	for row in 3:
		for k in 8:
			var x := ox + 300 + k * 9 + row * 3
			var y := top + 56 + row * 12
			var rc: Color = roofs[(k + row) % 4]
			_cabin(im, x, y, rc, canvas if (k + row) % 2 == 0 else tan, night, pal)
		# Paths between the rows.
		_rect(im, ox + 297 + row * 3, top + 62 + row * 12, 84, 1, _lit(Color("d6bd88"), pal, 0.25, 0.12))
	# The pavilion and the Village store, bigger roofs near the road.
	_rect(im, ox + 392, top + 44, 16, 2, roofs[1])
	_rect(im, ox + 390, top + 46, 20, 4, tan)
	_rect(im, ox + 394, top + 47, 2, 2, Color("f1cf6a") if night else _lit(Color("235679"), pal, 0.1, 0.1))
	_rect(im, ox + 398, top + 47, 2, 2, Color("f1cf6a") if night else _lit(Color("235679"), pal, 0.1, 0.1))
	_rect(im, ox + 390, top + 50, 20, 1, _lit(Color("12291d"), pal, 0.1, 0.05))
	# Parked cars.
	for k in 5:
		_rect(im, ox + 420 + k * 5, top + 52, 3, 2, [Color("b3362b"), Color("e4ddcc"), Color("6f5aa6"), Color("47464d"), Color("d8a63b")][k])


## Camp 4: a clearing of small colorful tents, picnic tables and fire pits.
static func _camp4(im: Image, top: int, pal: Dictionary, night: bool, rng: RandomNumberGenerator) -> void:
	var cols := [Color("b3362b"), Color("d8a63b"), Color("6f5aa6"), Color("e4ddcc"), Color("5c8f3c"), Color("d9772a")]
	# The clearing.
	var clear := _lit(Color("b0925f"), pal, 0.25, 0.14)
	_ell(im, 365, top + 66, 66, 10, clear)
	for i in 22:
		var x := 310 + rng.randi_range(0, 110)
		var y := top + 58 + rng.randi_range(0, 16)
		_tent(im, x, y, cols[i % cols.size()], pal, night)
		if i % 4 == 0:
			_px(im, x + 4, y + 2, Color("f7a64a") if night else _lit(Color("5e4a38"), pal, 0.1, 0.1))
	for i in 4:
		var rc: Color = _roof_cols(pal)[i % 4]
		_cabin(im, 410 + i * 11 - 20 * (i / 3), top + 48 + (i % 2) * 3 + (i / 3) * 14, rc, _lit(Color("b0925f"), pal, 0.2, 0.1), night, pal)


## The Ahwahnee: a long, many-gabled lodge of stone and timber with its
## lawns, and an avenue of pines.
static func _ahwahnee(im: Image, top: int, pal: Dictionary, night: bool, rng: RandomNumberGenerator) -> void:
	var lawn := _lit(Color("84b04a"), pal, 0.3, 0.12)
	var roof := _lit(Color("86694b"), pal, 0.2, 0.1)
	var roof_lit := _lit(Color("92693d"), pal, 0.25, 0.1)
	var stone := _lit(Color("b0925f"), pal, 0.25, 0.1)
	var stone_dk := _lit(Color("5e4a38"), pal, 0.12, 0.08)
	var win := Color("f1cf6a") if night else _lit(Color("235679"), pal, 0.1, 0.1)
	var x := 306
	var y := top + 50
	_ell(im, x + 40, y + 12, 70, 9, lawn)
	_ell(im, x + 36, y + 11, 48, 5, lawn.lightened(0.1))
	# Main block, two wings and the gables.
	_rect(im, x + 12, y - 1, 56, 2, roof)
	_rect(im, x + 12, y - 2, 56, 1, roof_lit)
	_rect(im, x + 10, y + 1, 60, 6, stone)
	_rect(im, x + 10, y + 6, 60, 1, stone_dk)
	_rect(im, x, y + 3, 18, 4, stone)
	_rect(im, x - 1, y + 2, 20, 1, roof)
	_rect(im, x + 62, y + 3, 18, 4, stone)
	_rect(im, x + 61, y + 2, 20, 1, roof)
	for k in 12:
		var wx := x + 12 + k * 5
		_rect(im, wx, y + 3, 2, 2, win)
	for k in 3:
		_rect(im, x + 22 + k * 14, y - 4, 6, 3, roof)
		_px(im, x + 24 + k * 14, y - 5, roof_lit)
	# A shadow along the foot and pines flanking it.
	_rect(im, x - 1, y + 7, 82, 1, _lit(Color("12291d"), pal, 0.1, 0.05))
	for k in 6:
		_conifer(im, x - 8 + k * 2, y - 2 + (k % 2), 7, _body(pal, 2), true)
		_conifer(im, x + 88 - k * 2, y - 2 + (k % 2), 7, _body(pal, 2), true)
	# Parking.
	for k in 8:
		_rect(im, x + 14 + k * 4, y + 17, 3, 2, [Color("b3362b"), Color("e4ddcc"), Color("6f5aa6"), Color("47464d")][k % 4])


## El Cap Meadow: the long road with a line of tiny cars pulled over, and
## the boardwalk with little people looking up.
static func _el_cap_meadow(im: Image, top: int, pal: Dictionary, rng: RandomNumberGenerator) -> void:
	var cols := [Color("b3362b"), Color("e4ddcc"), Color("6f5aa6"), Color("47464d"), Color("d8a63b"), Color("5c8f3c")]
	var glass := _lit(Color("235679"), pal, 0.1, 0.08)
	for x in range(10, 470, 1):
		var y := top + 48 + int(sin(x * 0.015 + 0.5) * 6.0)
		if x % 24 == 5:
			var cc := _lit(cols[(x / 24) % cols.size()], pal, 0.2, 0.08)
			_rect(im, x, y - 2, 4, 2, cc)
			_px(im, x + 1, y - 2, glass)
			_px(im, x + 2, y - 2, glass)
			_px(im, x, y, _lit(Color("2a1b14"), pal, 0.05, 0.05))
	# The boardwalk and the people on it.
	var wood := _lit(Color("b0925f"), pal, 0.25, 0.1)
	for x in range(180, 360):
		var y2 := top + 76 + int(sin(x * 0.04) * 3.0)
		_px(im, x, y2, wood)
	for i in 12:
		var x2 := 190 + i * 14 + rng.randi_range(-3, 3)
		var y3 := top + 75 + int(sin(x2 * 0.04) * 3.0)
		_px(im, x2, y3 - 1, _lit(cols[i % cols.size()], pal, 0.2, 0.08))
		_px(im, x2, y3 - 2, _lit(Color("d6bd88"), pal, 0.2, 0.08))
