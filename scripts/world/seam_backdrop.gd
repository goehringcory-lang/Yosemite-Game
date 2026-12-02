class_name SeamBackdrop
extends Node2D
## The forest past the edges of the maps. Each region is its own rectangle,
## so where two are laid side by side at a seam (see Seam) and one is wider
## than the other, the camera can look past both into the corner between
## them: it sees deep woods there, not the void.
##
## The woods are drawn in two layers. Under the maps (Z): the forest floor in
## deep shade, with trees and understory standing on a jittered grid, darker
## and bluer the further they stand from a map, so the forest falls away into
## shadow. Over everything standing on the maps (FRINGE_Z): the brush along
## each map's edge and the trees whose crowns reach just over it. And on the
## maps' ground (SHADE_Z): the woods' shade, lying a few ragged pixels onto
## it. So a map's ground darkens into ferns and treetops and doesn't end along
## a ruled line.

const SeasonalDressing = preload("res://scripts/world/seasonal_dressing.gd")

## Under everything the regions draw (their lowest is -12).
const Z := -40
## Over the people, trees and props on the maps (and the birds, sparkles and
## spray above them), under the water's reflections, the cloud shadows and
## the weather.
const FRINGE_Z := 8
## On the maps' painted ground and cliffs, under everything standing on them.
const SHADE_Z := -6
## Just over the maps' cliff paintings (theirs is -8).
const BAND_Z := -7
const FLOOR := Color(0.13, 0.17, 0.1)
## The floor's tones in deep shade: needle duff, darker hollows, lighter
## patches and the odd dry fleck; and the same under snow.
const FLOOR_TONES: Array[Color] = [FLOOR, Color(0.112, 0.148, 0.092), Color(0.15, 0.188, 0.11), Color(0.19, 0.17, 0.115)]
const SNOW_TONES: Array[Color] = [Color(0.6, 0.67, 0.78), Color(0.55, 0.62, 0.745), Color(0.66, 0.725, 0.82), Color(0.47, 0.54, 0.67)]
## Lying snow (Seasons.snow_cover) past this whitens the floor.
const SNOW_FLOOR := 0.25
## Trees stand on a jittered grid this many pixels apart.
const SPACING := 44.0
## The tallest tree: one standing this far below the view still reaches
## into it.
const TALLEST := 320.0
## One cell in five has no tree, so the rows behind show through.
const CLEARINGS := 0.2
## And about half have a fern or a shrub.
const UNDERSTORY := 0.55
const SPRITE_DIR := "res://assets/sprites/ahwahnee/"
## The Valley's woods. Higher up the woods past a map are its height's
## instead (see woods_for), each tree the woods of the map it stands nearest.
const TREES: Array[String] = [
	"tree_white_fir", "tree_incense_cedar_a", "tree_incense_cedar_b",
	"tree_sugar_pine_a", "tree_sugar_pine_b", "tree_ponderosa_a",
]
## The red fir belt (Glacier Point Road, the north rim, White Wolf): red
## fir and lodgepole, Jeffrey and western white pine, the last white firs;
## no cedars or ponderosas.
const TREES_FIR: Array[String] = [
	"tree_red_fir_a", "tree_red_fir_b", "tree_lodgepole_a", "tree_jeffrey_b",
	"tree_white_fir_c", "tree_lodgepole_c", "tree_western_white_pine_b",
]
## The high country (Tuolumne and the lake basins): lodgepole, with
## mountain hemlock and western white pine.
const TREES_HIGH: Array[String] = [
	"tree_lodgepole_a", "tree_lodgepole_b", "tree_lodgepole_c", "tree_lodgepole_d",
	"tree_hemlock_a", "tree_western_white_pine_a", "tree_hemlock_b",
]
## Treeline (the passes, Vogelsang): whitebark pine, the last lodgepoles and
## hemlocks.
const TREES_TREELINE: Array[String] = [
	"tree_whitebark_b", "tree_lodgepole_c", "tree_whitebark", "tree_hemlock_c",
	"tree_lodgepole_d", "tree_whitebark_b",
]
## From this height (feet) the woods past the maps are the fir belt's, and
## from the next the high country's (see Climate).
const FIR_FT := 6500
const HIGH_WOODS_FT := 8000
const TREELINE_FT := 9600
## The brush: [picture, clear rows above its art, clear rows below it, clear
## columns either side]. The manzanita keeps its leaves through the winter,
## when the rest is bare twigs.
const BRUSH: Array = [
	["plant_fern_a", 8, 0, 4], ["plant_fern_b", 14, 0, 4], ["plant_shrub_a", 2, 4, 2],
	["plant_shrub_b", 2, 4, 2], ["plant_bracken", 8, 2, 0], ["plant_manzanita", 2, 2, 0],
]
## Up high: wind-flattened whitebark pine and a little low willow, no ferns
## (a name with a slash is a full path under assets/sprites/).
const BRUSH_HIGH: Array = [
	["vogelsang/krummholz_0", 2, 4, 0], ["vogelsang/krummholz_1", 6, 4, 0], ["plant_willow_low_b", 0, 4, 4],
	["vogelsang/krummholz_2", 2, 4, 0],
]
## Brush stands about this far apart along a map's top and bottom edges and
## along its sides (it is wider than it is tall), with gaps: one spot in
## four is bare.
const BRUSH_STEP := 44.0
const BRUSH_STEP_SIDE := 30.0
const BRUSH_GAPS := 0.25
## How far a treetop below a map, a crown beside one, and the brush along
## one may reach over its edge (pixels). Kept small: what stands there hides
## the last of the map.
const TIP_OVER := 56.0
const CROWN_OVER := 24.0
const BRUSH_OVER := 14.0
## The woods' shade on a map's ground along its edge: two flat steps of it,
## each a few pixels deep and ragged, in columns this wide. On snow it is
## the blue of a drift's shadow, and fainter.
const SHADOW := Color(0.04, 0.08, 0.07)
const SHADOW_ON_SNOW := Color(0.33, 0.43, 0.6)
const SHADE_DEEP := 0.5
const SHADE_PALE := 0.24
const SHADE_ON_SNOW := 0.6
const SHADE_COLUMN := 4.0
## The light on what stands at a map's edge, and deep in the woods; the
## woods are as dark as they get this far (pixels) from the nearest map.
const NEAR := Color(0.93, 0.96, 0.91)
const FAR := Color(0.36, 0.45, 0.5)
## The brush along a map's edge stands in the trees' shade.
const BRUSH_LIGHT := Color(0.62, 0.73, 0.61)
const DEEP := 280.0
const SHADES := 5.0

var _rect := Rect2()
## The maps themselves, which hide whatever is drawn under them.
var _maps: Array[Rect2] = []
## Which areas the maps are ([region id, hub id] each, in the same order):
## their trees stand in the woods nearest them, and the snow lying in the
## woods is the deeper of theirs, the same whichever map the player is on.
var _places: Array = []
## Where two maps side by side both end their tops in cliff paintings (or
## one does), a column of woods over the paintings across the join, from
## the map tops down to the paintings' feet: Rect2s, one per map's side of
## it (see [method joints_of]). Two different cliff pictures cut off
## against each other read as a torn picture; woods between them read as a
## wooded gully.
var _joints: Array[Rect2] = []
## What stands in the woods, back to front: [texture, top-left, tint] each.
## Under the maps, and over them.
var _under: Array = []
var _fringe: Array = []
## The child canvas items they're drawn by (see _chunk).
var _under_chunks: Array[Node2D] = []
var _fringe_chunks: Array[Node2D] = []
## Pictures to a child canvas item: nearby ones in the back-to-front order.
const CHUNK := 16
## The shade on the maps' ground along their edges: [rect, alpha] each.
var _shade_rects: Array = []
var _snowy := false
var _area := Rect2()
## The season and snow the woods were last laid out for.
var _look := -1
## The layers besides this node's own (the trees and understory under the
## maps): the floor behind them, what stands over the maps, and the
## shade on the maps' ground.
var _behind := Node2D.new()
var _over := Node2D.new()
var _shadow := Node2D.new()
## Over a map's cliff painting where it ends in sky (BAND_Z): the forest
## floor laid over that sky, and what stands on it.
var _band := Node2D.new()
var _floor: Texture2D
## What each map's cliff painting has of sky along its top (see
## [method skies_of]): Rect2s, in the maps' coordinates.
var _skies: Array = []
## The stretches of that sky the woods face: [rect] each. The floor goes over
## them and trees stand on them, so the woods run down to the cliff tops.
var _bands: Array[Rect2] = []
## What stands on them, back to front: [texture, top-left, tint] each.
var _on_bands: Array = []
var _band_chunks: Array[Node2D] = []
## The woods being worked out a few rows a frame (see [method _lay_rows]),
## or empty.
var _job := {}
## Time for a few rows of trees a frame (at least one row goes each frame),
## and the most time working woods out may take before the rest is done at
## once.
var layout_budget_usec := 2500
const LAYOUT_LATEST_MS := 400
## How many times new woods have been worked out (tests count them: a
## crossing must not work them out again).
var layouts := 0

## Painting -> how deep its sky runs down from its top, column by column
## ([from x, to x, rows] each), written by tools/seams/wall_skies.py (reading
## the paintings here would fetch them back from the graphics card, which
## stalls a frame).
const SKIES_PATH := "res://data/park/wall_skies.json"
static var _wall_skies = null

static var _floors := {}


func _ready() -> void:
	name = "SeamBackdrop"
	z_index = Z
	z_as_relative = false
	# the floor is one small picture, tiled (only its layer repeats: a
	# tree's picture must never wrap round at its edges)
	_behind.name = "Floor"
	_behind.show_behind_parent = true
	_behind.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_behind.draw.connect(_draw_floor)
	add_child(_behind)
	_over.name = "Fringe"
	_over.z_index = FRINGE_Z
	_over.z_as_relative = false
	add_child(_over)
	_shadow.name = "Shade"
	_shadow.z_index = SHADE_Z
	_shadow.z_as_relative = false
	_shadow.draw.connect(_draw_shade)
	add_child(_shadow)
	_band.name = "SkyBand"
	_band.z_index = BAND_Z
	_band.z_as_relative = false
	_band.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_band.draw.connect(_draw_bands)
	add_child(_band)
	set_process(_rect.has_area())


func _notification(what: int) -> void:
	# one that never entered the tree still owns its layers
	if what == NOTIFICATION_PREDELETE:
		for layer: Node2D in [_behind, _over, _shadow, _band]:
			if is_instance_valid(layer) and layer.get_parent() == null:
				layer.free()


## Fills [param rect] (all the camera can see: it stops at rect's edges) with
## woods, or nothing when it's empty. Trees go only where none of
## [param maps] cover the ground.
##
## No sky is drawn above a lower map's cliffs, even where their painting ends
## in sky: the camera only sees above a map beside a higher one, so that sky
## would lie beside the other map's ground and read as a flat blue lake (as
## it did west of Camp 4, above Leidig Meadow). The woods fill it instead,
## and run on down over the painted sky ([param skies], one list of Rect2s
## per map, from [method skies_of]) to the cliff tops, or that band of blue
## between the woods and the cliffs reads as a river.
##
## World lays the woods out from one of the two maps (see World._fit_camera),
## so the same seam gives the same rect and maps from either side: crossing
## it, or walking off and back, finds the woods already there (hidden while
## no seam is open, not thrown away). [param soon] (walking up to a seam,
## the woods still out of view) works new trees out a few rows a frame
## (layout_budget_usec) instead of all at once, which stalled a frame for up
## to 100 ms in Yosemite Village.
func cover(rect: Rect2, maps: Array[Rect2] = [], skies: Array = [], places: Array = [], soon := false, joints: Array[Rect2] = []) -> void:
	if not rect.has_area():
		visible = false
		set_process(false)
		return
	visible = true
	set_process(true)
	if rect == _rect and maps == _maps and skies == _skies and places == _places and joints == _joints \
			and (not _job.is_empty() or _look_key() == _look):
		# wanted now (arriving, the view settling): the rows still to come
		# are laid at once, so the woods aren't seen filling in
		if not soon and not _job.is_empty():
			_lay_rows(_job, 1 << 62)
			_finish_layout(_job)
		return
	_rect = rect
	_maps = maps
	_skies = skies
	_joints = joints
	_places = places
	layouts += 1
	if soon:
		_begin_layout()
	else:
		_lay_out()


## The woods turn with the year: the firs and cedars carry snow while it lies,
## the ferns go gold in fall, and the floor whitens while snow lies (only
## the floor and shade change for that, not the trees). Woods being worked
## out a few rows a frame get their next rows.
func _process(_delta: float) -> void:
	if not _job.is_empty():
		var late := Time.get_ticks_msec() - int(_job.started) > LAYOUT_LATEST_MS
		if _lay_rows(_job, 1 << 62 if late else Time.get_ticks_usec() + layout_budget_usec):
			_finish_layout(_job)
		return
	var look := _look_key()
	if look == _look:
		return
	if look / 2 == _look / 2:
		# only the snow on the floor changed
		_look = look
		_snowy = _snow() > SNOW_FLOOR
		_floor = _floor_texture(_snowy)
		_behind.queue_redraw()
		_shadow.queue_redraw()
		_band.queue_redraw()
		return
	layouts += 1
	_begin_layout()


func _look_key() -> int:
	return _belt() * 8 + clampi(GameClock.season, 0, 3) * 2 + (1 if _snow() > SNOW_FLOOR else 0)


## Which woods ([method woods_for]) the maps stand in, as one number that
## changes when any of them does: the highest belt among them.
func _belt() -> int:
	var most := 0
	for feet in _heights():
		most = maxi(most, 3 if feet >= TREELINE_FT else (2 if feet >= HIGH_WOODS_FT else (1 if feet >= FIR_FT else 0)))
	return most


## How high each map's area is (feet), in the maps' order; where the player
## is when none are named.
func _heights() -> Array[int]:
	var out: Array[int] = []
	for place: Array in _places:
		out.append(Climate.elevation(place[0], place[1]))
	if out.is_empty():
		out.append(Climate.elevation())
	return out


## The snow lying in the woods: the deeper of the two maps' (each lies as
## deep as its height brings), or where the player is when none are named.
func _snow() -> float:
	if _places.is_empty():
		return Seasons.snow_now()
	var most := 0.0
	for place: Array in _places:
		most = maxf(most, Seasons.snow_now(-1.0, place[0], place[1]))
	return most


## The trees and the brush ([trees, brush]) of the woods at [param feet]:
## the Valley's mixed conifers and ferns low down, the fir belt above, and
## lodgepole, whitebark and low willow in the high country, so the woods past
## a map's edge are the same woods as on it. Each tree and bush in the woods
## is of the map it stands nearest, so where a Valley map meets a higher one
## each side's woods are its own, the same whichever the player is on.
static func woods_for(feet: int) -> Array:
	if feet >= TREELINE_FT:
		return [TREES_TREELINE, BRUSH_HIGH]
	if feet >= HIGH_WOODS_FT:
		return [TREES_HIGH, BRUSH_HIGH]
	if feet >= FIR_FT:
		return [TREES_FIR, BRUSH]
	return [TREES, BRUSH]


## The sky painted along the top of [param region]'s cliff wall painting (a
## Sprite2D named "...Wall" drawn from its top-left corner), with the
## region's map at [param bounds]: Rect2s in the same coordinates as bounds,
## from the map's top edge down as far as the sky goes. Empty if its top
## isn't sky.
static func skies_of(region: Region, bounds: Rect2) -> Array[Rect2]:
	if _wall_skies == null:
		_wall_skies = {}
		if FileAccess.file_exists(SKIES_PATH):
			var parsed = JSON.parse_string(FileAccess.get_file_as_string(SKIES_PATH))
			if parsed is Dictionary:
				_wall_skies = parsed
	var found: Array[Rect2] = []
	var shift := bounds.position - region.get_bounds().position
	for child in region.get_children():
		var wall := child as Sprite2D
		if wall == null or wall.texture == null or wall.centered or not String(wall.name).ends_with("Wall") or wall.position.y > 0.5:
			continue
		for span: Array in _wall_skies.get(wall.texture.resource_path, []):
			var x0: float = maxf(wall.position.x + float(span[0]) * wall.scale.x + shift.x, bounds.position.x)
			var x1: float = minf(wall.position.x + float(span[1]) * wall.scale.x + shift.x, bounds.end.x)
			var depth: float = (float(span[2]) * wall.scale.y + wall.position.y + shift.y) - bounds.position.y
			if x1 > x0 and depth > 0.0:
				found.append(Rect2(x0, bounds.position.y, x1 - x0, depth))
		break
	return found


## How far down [param region]'s cliff painting reaches (a Sprite2D at the
## map's top drawn from its top-left corner at the paintings' z, -8, such as
## a "...Wall" or a vista below an overlook), in its own pixels, or 0.0 if it
## has none.
static func painting_depth(region: Region) -> float:
	var deepest := 0.0
	for child in region.get_children():
		var art := child as Sprite2D
		if art == null or art.texture == null or art.centered or art.z_index != -8 or art.position.y > 0.5:
			continue
		deepest = maxf(deepest, art.position.y + _drawn_height(art.texture) * art.scale.y)
	return deepest


## How far down [param tex] has anything drawn: a vista below an overlook is
## a map-sized picture that is clear below the drop (Tunnel View's ends a
## third of the way down), so the woods over a join stop where it does.
static var _drawn_heights := {}
static func _drawn_height(tex: Texture2D) -> float:
	var key: Variant = tex.resource_path if tex.resource_path != "" else tex.get_instance_id()
	if _drawn_heights.has(key):
		return _drawn_heights[key]
	var height := float(tex.get_height())
	var img := tex.get_image()
	if img != null:
		if img.is_compressed():
			img.decompress()
		var used := img.get_used_rect()
		if used.has_area():
			height = float(used.end.y)
	_drawn_heights[key] = height
	return height


## The woods' columns over the joins of [param maps] (Rect2s in one frame,
## as given to cover) where two lie side by side, overlapping by
## Seam.OVERLAP, and at least one has a cliff painting along its top
## ([param depths]: painting_depth of each, in the same order, 0.0 if none):
## a JOINT-wide column on each painted side, from that map's top down to its
## painting's foot.
const JOINT := 112.0
static func joints_of(maps: Array[Rect2], depths: Array) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for i in maps.size():
		for j in maps.size():
			var a := maps[i]
			var b := maps[j]
			# a's right edge over b's left one
			if i == j or absf(a.end.x - b.position.x - Seam.OVERLAP) > 4.0:
				continue
			if minf(a.end.y, b.end.y) <= maxf(a.position.y, b.position.y):
				continue
			if float(depths[i]) <= 0.0 and float(depths[j]) <= 0.0:
				continue
			var x := (a.end.x + b.position.x) / 2.0
			for k in [i, j]:
				var depth := float(depths[k])
				var map := maps[k]
				var from := maxf(x - JOINT, map.position.x)
				var to := minf(x + JOINT, map.end.x)
				if depth > 0.0 and to > from:
					out.append(Rect2(from, map.position.y, to - from, depth))
	return out


## Works out what stands where: the trees and understory on their grid, each
## under the maps or over them, and the brush along the maps' edges.
func _lay_out() -> void:
	_begin_layout()
	if not _job.is_empty():
		_lay_rows(_job, 1 << 62)
		_finish_layout(_job)


## Starts working the woods out: clears the old ones, and lays the floor,
## the bands over painted sky, the shade on the maps' edges and the brush
## along them now (all quick, so the ground past the maps is never bare);
## the trees on their grid come a few rows at a time (see [method _lay_rows]).
func _begin_layout() -> void:
	_job = {}
	_under.clear()
	_fringe.clear()
	_chunk(self, [], _under_chunks)
	_chunk(_over, [], _fringe_chunks)
	_shade_rects.clear()
	_bands.clear()
	_on_bands.clear()
	_chunk(_band, [], _band_chunks)
	_band.queue_redraw()
	_look = _look_key()
	queue_redraw()
	_behind.queue_redraw()
	_over.queue_redraw()
	_shadow.queue_redraw()
	if not _rect.has_area():
		return
	var season := clampi(GameClock.season, 0, 3)
	_snowy = _snow() > SNOW_FLOOR
	_floor = _floor_texture(_snowy)
	# the branches hold snow as the trees on the maps do (SeasonalDressing)
	var laden := SeasonalDressing.snow_on_branches(_snow()) >= SeasonalDressing.TREE_SNOW + 0.5 * SeasonalDressing.TREE_SNOW_SPREAD
	# What the camera can see (it stops at the edges of rect), on the art's
	# two-pixel grain like everything standing on the maps.
	_area = Rect2((_rect.position / 2.0).floor() * 2.0, (_rect.size / 2.0).ceil() * 2.0 + Vector2(2, 2))
	# the painted sky along the map tops that face the woods
	for i in mini(_maps.size(), _skies.size()):
		for stretch: Vector2 in _facing_woods(_maps[i], Vector2i.UP):
			# on into where the next map overlaps this one, since their
			# grounds dither into each other there
			stretch = Vector2(maxf(stretch.x - Seam.OVERLAP, _maps[i].position.x), minf(stretch.y + Seam.OVERLAP, _maps[i].end.x))
			for sky: Rect2 in _skies[i]:
				var from := maxf(sky.position.x, stretch.x)
				var to := minf(sky.end.x, stretch.y)
				if to > from:
					_bands.append(Rect2(from, sky.position.y, to - from, sky.size.y))
	# and the joins between cliff paintings side by side
	for joint in _joints:
		if joint.has_area() and not _bands.has(joint):
			_bands.append(joint)
	# the trees and brush of the woods nearest each map, by its height
	var woods: Array = []
	var brushes: Array = []
	var kinds: Array = []
	for feet in _heights():
		var pair := woods_for(feet)
		var trees: Array[Texture2D] = []
		for tree_name: String in pair[0]:
			trees.append(_picture(tree_name, season, laden))
		var brush: Array[Texture2D] = []
		for plant: Array in pair[1]:
			brush.append(_picture(plant[0], season, laden))
		woods.append(trees)
		brushes.append(brush)
		kinds.append(pair[1])
	# [foot y, texture, top-left, tint] each; the brush along the edges
	# goes over the maps with the trees that reach over them
	var over := []
	for i in _maps.size():
		var m := mini(i, brushes.size() - 1)
		_line_edges(_maps[i], brushes[m], kinds[m], over)
	# The grid: a column past the view either side, and down to where the
	# tallest tree standing below the view still reaches into it. Most of it
	# lies under a map: only the cells off them are looked at.
	var first := Vector2i(floori(_area.position.x / SPACING) - 1, floori(_area.position.y / SPACING))
	var last := Vector2i(floori(_area.end.x / SPACING) + 1, floori((_area.end.y + TALLEST) / SPACING))
	_job = {"started": Time.get_ticks_msec(), "woods": woods, "brushes": brushes, "kinds": kinds, "under": [], "over": over,
			"on_bands": [], "first": first, "last": last, "row": first.y, "below": _below_view(first.x, last.x + 1)}


## Works the grid rows of [param job] out until all are done (true) or the
## clock passes [param until] (usec, Time.get_ticks_usec). At least one row
## goes each call.
func _lay_rows(job: Dictionary, until: int) -> bool:
	var woods: Array = job.woods
	var brushes: Array = job.brushes
	var kinds: Array = job.kinds
	var under: Array = job.under
	var over: Array = job.over
	var on_bands: Array = job.on_bands
	var first: Vector2i = job.first
	var last: Vector2i = job.last
	var below: Array[Vector2i] = job.below
	while job.row <= last.y:
		var row: int = job.row
		job.row = row + 1
		var runs := _open_cells(first.x, row, last.x + 1 - first.x)
		if row * SPACING >= _rect.end.y:
			runs = _both(runs, below)
		for run: Vector2i in runs:
			for col in range(run.x, run.y):
				var cell := Vector2i(col, row)
				var noise := _hash(cell)
				var foot := _snap((Vector2(cell) + Vector2(0.2 + 0.6 * fmod(noise * 7.0, 1.0), 0.2 + 0.6 * fmod(noise * 13.0, 1.0))) * SPACING)
				if _hash(cell + Vector2i(91, 7)) >= CLEARINGS and _in_woods(foot):
					var trees: Array[Texture2D] = woods[mini(_nearest(foot), woods.size() - 1)]
					var tree: Texture2D = trees[int(noise * trees.size()) % trees.size()]
					var size := tree.get_size()
					var at := foot - Vector2(size.x * 0.5, size.y - 8.0)
					if at.y >= _rect.end.y:
						# too short to reach up into the view from there
						continue
					var item := [foot.y, tree, at, _shade(_gap(foot))]
					var layer := 3 if _on_band(foot) else _standing(foot, Rect2(at, size))
					# one standing past the view is never drawn over a map:
					# the camera can't look past that edge, and with no seam
					# open nothing stands there
					if layer == 2 and not _rect.has_point(foot):
						layer = 1
					match layer:
						1: under.append(item)
						2: over.append(item)
						3: on_bands.append(item)
				var pick := _hash(cell + Vector2i(13, 57))
				if pick < UNDERSTORY:
					var m := mini(_nearest(foot), brushes.size() - 1)
					var brush: Array[Texture2D] = brushes[m]
					var kind := int(pick / UNDERSTORY * brush.size()) % brush.size()
					var root := _snap((Vector2(cell) + Vector2(fmod(pick * 31.0, 1.0), fmod(pick * 17.0, 1.0))) * SPACING)
					var plant: Texture2D = brush[kind]
					if root.y - plant.get_height() < _rect.end.y and _in_woods(root):
						(on_bands if _on_band(root) else under).append([root.y, plant, root - Vector2(plant.get_width() * 0.5, plant.get_height() - float(kinds[m][kind][2])), _shade(_gap(root))])
		if Time.get_ticks_usec() >= until:
			break
	return job.row > last.y


## Puts the trees worked out in [param job] in, back to front.
func _finish_layout(job: Dictionary) -> void:
	_job = {}
	_under = _back_to_front(job.under)
	_fringe = _back_to_front(job.over)
	_chunk(self, _under, _under_chunks)
	_chunk(_over, _fringe, _fringe_chunks)
	_on_bands = _back_to_front(job.on_bands)
	_chunk(_band, _on_bands, _band_chunks)


## Hands [param items] to child canvas items of CHUNK each, in order, under
## [param layer] (after its old ones in [param chunks] are freed). The
## renderer leaves out a child whose pictures are all off screen; one item
## drawing them all was sent whole every frame (some 550 pictures in
## Yosemite Village).
func _chunk(layer: Node2D, items: Array, chunks: Array[Node2D]) -> void:
	for old in chunks:
		old.queue_free()
	chunks.clear()
	for from in range(0, items.size(), CHUNK):
		var part := _Chunk.new()
		part.items = items.slice(from, from + CHUNK)
		layer.add_child(part)
		chunks.append(part)


## Some of a layer's trees and brush, back to front.
class _Chunk extends Node2D:
	var items: Array = []

	func _draw() -> void:
		for item: Array in items:
			draw_texture(item[0], item[1], item[2])


## The grid cells of row [param row], from column [param from] for
## [param count], that no map wholly covers, as runs of columns [first,
## past the last].
func _open_cells(from: int, row: int, count: int) -> Array[Vector2i]:
	var runs: Array[Vector2i] = [Vector2i(from, from + count)]
	var top := row * SPACING
	for map in _maps:
		if top < map.position.y or top + SPACING > map.end.y:
			continue
		# the columns whose whole cell lies on this map, less those over the
		# painted sky along its top, where the woods go on
		var covered: Array[Vector2i] = [Vector2i(ceili(map.position.x / SPACING), floori(map.end.x / SPACING))]
		for band in _bands:
			if band.position.y == map.position.y and top < band.end.y:
				covered = _without(covered, Vector2i(floori(band.position.x / SPACING), ceili(band.end.x / SPACING)))
		for gone in covered:
			runs = _without(runs, gone)
	return runs


## The columns from [param from] to [param to] (not included) under which
## the woods come up to the bottom of the view, as runs: trees standing
## below it show there and nowhere else (a map hides the rest).
func _below_view(from: int, to: int) -> Array[Vector2i]:
	var runs: Array[Vector2i] = [Vector2i(from, to)]
	for map in _maps:
		if map.end.y < _rect.end.y - 1.0:
			continue
		# a tree's crown reaches a column and a half either side of its foot
		runs = _without(runs, Vector2i(ceili((map.position.x + SPACING * 1.5) / SPACING), floori((map.end.x - SPACING * 1.5) / SPACING)))
	return runs


## [param runs] without the columns of [param gone].
static func _without(runs: Array[Vector2i], gone: Vector2i) -> Array[Vector2i]:
	var left: Array[Vector2i] = []
	for run in runs:
		if gone.y <= run.x or gone.x >= run.y:
			left.append(run)
			continue
		if gone.x > run.x:
			left.append(Vector2i(run.x, gone.x))
		if gone.y < run.y:
			left.append(Vector2i(gone.y, run.y))
	return left


## The columns in both [param a] and [param b].
static func _both(a: Array[Vector2i], b: Array[Vector2i]) -> Array[Vector2i]:
	var shared: Array[Vector2i] = []
	for run in a:
		for other in b:
			var from := maxi(run.x, other.x)
			var to := mini(run.y, other.y)
			if to > from:
				shared.append(Vector2i(from, to))
	return shared


## [param items] ([foot y, texture, top-left, tint] each) as [texture,
## top-left, tint], sorted by foot so nearer ones overlap the ones behind
## them. Each sorts as one number: its foot, then its place in the list.
static func _back_to_front(items: Array) -> Array:
	var keys: Array[float] = []
	for i in items.size():
		keys.append((float(items[i][0]) + 1000000.0) * 65536.0 + i)
	keys.sort()
	var sorted := []
	for key in keys:
		var item: Array = items[int(fmod(key, 65536.0))]
		sorted.append([item[1], item[2], item[3]])
	return sorted


## Dresses the edges of [param map] that face the woods: the woods' shade
## lying a few ragged pixels onto its ground, and a fern or a shrub every
## so often (BRUSH_STEP), standing just off the map and reaching a few pixels over
## its edge. None where the next map is, or along an edge the
## camera can't look past.
func _line_edges(map: Rect2, brush: Array[Texture2D], kinds: Array, out: Array) -> void:
	for side: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		var across := side.y != 0
		var length := map.size.x if across else map.size.y
		var from := map.position.x if across else map.position.y
		var key := side.x * 3 + side.y * 5 + 1000 + roundi((map.position.y if across else map.position.x) / 7.0)
		# The shade, along each stretch that faces the woods: the deep step
		# changes every other column and the pale one every third, so the
		# columns between changes are one strip.
		for stretch: Vector2 in _facing_woods(map, side):
			var columns := int((stretch.y - stretch.x) / SHADE_COLUMN)
			var run_from := 0
			var deep := 0.0
			var pale := 0.0
			for i in columns + 1:
				var along := stretch.x + i * SHADE_COLUMN
				var now_deep := 4.0 + 2.0 * floorf(4.0 * _hash(Vector2i(floori(along / 8.0), key)))
				var now_pale := 4.0 + 2.0 * floorf(5.0 * _hash(Vector2i(floori(along / 12.0), key + 7)))
				if i == 0:
					deep = now_deep
					pale = now_pale
				if now_deep == deep and now_pale == pale and i < columns:
					continue
				var start := stretch.x + run_from * SHADE_COLUMN
				_shade_rects.append([_strip(map, side, start, along - start, 0.0, deep), SHADE_DEEP])
				_shade_rects.append([_strip(map, side, start, along - start, deep, pale), SHADE_PALE])
				run_from = i
				deep = now_deep
				pale = now_pale
		# and the brush
		var apart := BRUSH_STEP if across else BRUSH_STEP_SIDE
		for step in int(length / apart) + 1:
			var noise := _hash(Vector2i(roundi(from / apart) + step, key))
			var along := from + (step + 0.6 * fmod(noise * 11.0, 1.0)) * apart
			if along > from + length or fmod(noise * 23.0, 1.0) < BRUSH_GAPS or not _faces_woods(map, side, along):
				continue
			var kind := int(noise * kinds.size()) % kinds.size()
			var plant: Texture2D = brush[kind]
			var size := plant.get_size()
			var clear_top := float(kinds[kind][1])
			var clear_bottom := float(kinds[kind][2])
			var clear_side := float(kinds[kind][3])
			var over := 2.0 + (BRUSH_OVER - 2.0) * fmod(noise * 5.0, 1.0)
			var at := Vector2.ZERO
			match side:
				Vector2i.UP:
					# behind the map: its foot a few pixels onto the map's top
					at = Vector2(along - size.x * 0.5, map.position.y + minf(over, 8.0) - (size.y - clear_bottom))
				Vector2i.DOWN:
					at = Vector2(along - size.x * 0.5, map.end.y - over - clear_top)
				Vector2i.LEFT:
					at = Vector2(map.position.x + over - (size.x - clear_side), along - size.y * 0.5)
				Vector2i.RIGHT:
					at = Vector2(map.end.x - over - clear_side, along - size.y * 0.5)
			at = _snap(at)
			out.append([at.y + size.y - clear_bottom, plant, at, BRUSH_LIGHT])


## True if the woods stand just past [param map]'s [param side] at
## [param along] it (x along its top and bottom, y along its sides), where
## the camera can see them.
func _faces_woods(map: Rect2, side: Vector2i, along: float) -> bool:
	for stretch: Vector2 in _facing_woods(map, side):
		if along >= stretch.x and along < stretch.y:
			return true
	return false


## The stretches of [param map]'s [param side] that face the woods, from x
## to y along it each: all of it the camera can look past, less where the
## other maps stand against it.
func _facing_woods(map: Rect2, side: Vector2i) -> Array[Vector2]:
	var across := side.y != 0
	# the line just past the edge
	var past := map.position.y - 6.0
	match side:
		Vector2i.DOWN: past = map.end.y + 6.0
		Vector2i.LEFT: past = map.position.x - 6.0
		Vector2i.RIGHT: past = map.end.x + 6.0
	var stretches: Array[Vector2] = []
	var view_from := _rect.position.y if across else _rect.position.x
	var view_to := _rect.end.y if across else _rect.end.x
	if past < view_from or past >= view_to:
		return stretches
	stretches.append(Vector2(maxf(map.position.x, _rect.position.x), minf(map.end.x, _rect.end.x)) if across
			else Vector2(maxf(map.position.y, _rect.position.y), minf(map.end.y, _rect.end.y)))
	var taken: Array[Rect2] = []
	for other in _maps:
		if other != map:
			taken.append(other)
	for rect in taken:
		var from := rect.position.y if across else rect.position.x
		var to := rect.end.y if across else rect.end.x
		if past < from or past >= to:
			continue
		var gone := Vector2(rect.position.x, rect.end.x) if across else Vector2(rect.position.y, rect.end.y)
		var left: Array[Vector2] = []
		for stretch in stretches:
			if gone.y <= stretch.x or gone.x >= stretch.y:
				left.append(stretch)
				continue
			if gone.x > stretch.x:
				left.append(Vector2(stretch.x, gone.x))
			if gone.y < stretch.y:
				left.append(Vector2(gone.y, stretch.y))
		stretches = left
	return stretches


## A strip of [param map]'s ground from [param along] its [param side] for
## [param length], from [param near] pixels in from the edge and
## [param depth] deep.
func _strip(map: Rect2, side: Vector2i, along: float, length: float, near: float, depth: float) -> Rect2:
	match side:
		Vector2i.UP: return Rect2(along, map.position.y + near, length, depth)
		Vector2i.DOWN: return Rect2(along, map.end.y - near - depth, length, depth)
		Vector2i.LEFT: return Rect2(map.position.x + near, along, depth, length)
	return Rect2(map.end.x - near - depth, along, depth, length)


## True if a tree may stand at [param foot]: off every map, or on the
## painted sky along one's top.
func _in_woods(foot: Vector2) -> bool:
	if _on_band(foot):
		return true
	for map in _maps:
		if map.has_point(foot):
			return false
	return true


## Which map [param foot] is nearest (its index in the maps).
func _nearest(foot: Vector2) -> int:
	var best := 0
	var nearest := INF
	for i in _maps.size():
		var map := _maps[i]
		var off := Vector2(maxf(maxf(map.position.x - foot.x, foot.x - map.end.x), 0.0), maxf(maxf(map.position.y - foot.y, foot.y - map.end.y), 0.0))
		if off.length() < nearest:
			nearest = off.length()
			best = i
	return best


## How far [param foot] is from the nearest map.
func _gap(foot: Vector2) -> float:
	var nearest := INF
	for map in _maps:
		var off := Vector2(maxf(maxf(map.position.x - foot.x, foot.x - map.end.x), 0.0), maxf(maxf(map.position.y - foot.y, foot.y - map.end.y), 0.0))
		nearest = minf(nearest, off.length())
	return nearest


## The light on something that far from the nearest map, in a few flat steps.
func _shade(gap: float) -> Color:
	if gap == INF:
		return NEAR
	var t := clampf((gap - 24.0) / DEEP, 0.0, 1.0)
	return NEAR.lerp(FAR, floorf(t * SHADES + 0.5) / SHADES)


## Where a tree at [param foot], drawn over [param rect], belongs: 1 under
## the maps (they hide what reaches onto them: its top, standing below a
## map, or its roots, standing above one), 2 over them (its top reaches no
## more than TIP_OVER onto the map above it, or its crown CROWN_OVER onto the
## map beside it), or 0 nowhere (it stands so close beside a map that the
## map's edge would slice its crown).
func _standing(foot: Vector2, rect: Rect2) -> int:
	var layer := 1
	var over := false
	for map in _maps:
		if not map.intersects(rect):
			continue
		if foot.y >= map.end.y:
			if map.end.y - rect.position.y <= TIP_OVER:
				over = true
			else:
				return 1
		elif foot.y > map.position.y:
			var reach := map.end.x - rect.position.x if foot.x >= map.end.x else rect.end.x - map.position.x
			if reach > CROWN_OVER:
				return 0
			over = true
	if over:
		layer = 2
	return layer


static func _snap(at: Vector2) -> Vector2:
	return (at / 2.0).round() * 2.0


## [param tex_name]'s picture for [param season] (the conifers' snowy
## drawings while [param snowy] snow lies, in any season, as on the maps;
## the brush turns in fall).
static func _picture(tex_name: String, season: int, snowy := false) -> Texture2D:
	if "/" in tex_name:
		# the high country's krummholz under snow (tools/art32/snow_top.py)
		var winter := "res://assets/sprites/%s/seasons/%s_winter.png" % [tex_name.get_base_dir(), tex_name.get_file()]
		if snowy and ResourceLoader.exists(winter):
			return load(winter)
		return load("res://assets/sprites/" + tex_name + ".png")
	var tex := SeasonalDressing.pick(tex_name, season, 1.0 if snowy else 0.0)
	if tex != null:
		return tex
	return load(SPRITE_DIR + tex_name + ".png")


## The forest floor in deep shade, as a tile: flat tones in small clusters on
## the art's two-pixel grain, bare or under snow.
static func _floor_texture(snowy: bool) -> Texture2D:
	if _floors.has(snowy):
		return _floors[snowy]
	var tones := SNOW_TONES if snowy else FLOOR_TONES
	var cells := 48
	var image := Image.create(cells * 2, cells * 2, false, Image.FORMAT_RGB8)
	for y in cells:
		for x in cells:
			# a few hollows and lighter patches some art pixels across,
			# wrapping at the tile's edge, and the odd fleck
			var band := int(y / 4.0)
			var patch := _hash(Vector2i(int((x + band % 2 * 3) / 6.0) % int(cells / 6.0), band % int(cells / 4.0)) + Vector2i(301, 77))
			var tone: Color = tones[0]
			if patch < 0.16:
				tone = tones[1]
			elif patch > 0.9:
				tone = tones[2]
			if _hash(Vector2i(x, y) + Vector2i(977, 131)) > 0.988:
				tone = tones[3]
			image.fill_rect(Rect2i(x * 2, y * 2, 2, 2), tone)
	_floors[snowy] = ImageTexture.create_from_image(image)
	return _floors[snowy]


## True if [param foot] is on the painted sky along a map's top (and the
## woods stand on it).
func _on_band(foot: Vector2) -> bool:
	for band in _bands:
		if band.has_point(foot):
			return true
	return false


func _draw_bands() -> void:
	for band in _bands:
		_band.draw_texture_rect(_floor, band, true)


func _draw_floor() -> void:
	if not _rect.has_area():
		return
	_behind.draw_texture_rect(_floor, _area, true)


func _draw_shade() -> void:
	var shade := SHADOW_ON_SNOW if _snowy else SHADOW
	var strength := SHADE_ON_SNOW if _snowy else 1.0
	for item: Array in _shade_rects:
		_shadow.draw_rect(item[0], Color(shade, item[1] * strength))


## A steady pseudo-random number in [0, 1) for a grid cell, so the woods
## look the same every time.
static func _hash(cell: Vector2i) -> float:
	var h := (cell.x * 73856093) ^ (cell.y * 19349663)
	h = (h ^ (h >> 13)) * 1274126177
	return float(absi(h) % 10007) / 10007.0
