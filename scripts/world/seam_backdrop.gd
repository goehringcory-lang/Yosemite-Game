class_name SeamBackdrop
extends Node2D
## The forest past the edges of the maps. Each region is its own rectangle,
## so where two are laid side by side at a seam (see Seam) and one is wider
## than the other, the camera can look past both into the corner between
## them: it sees deep woods there, not the void.
##
## The woods are drawn in two layers. Under the maps (Z): the forest floor in
## deep shade, with trees and understory standing on a jittered grid, few and
## sunlit by the maps, closer, darker and bluer the further they stand from
## one, so the forest falls away into shadow. Between that floor and the
## trees each map's own ground carries on a way past its edge (GroundApron),
## so there is no line where the map stops. Over everything standing on the
## maps (FRINGE_Z): the brush along each map's edge and the trees whose crowns
## reach just over it. And on the maps' ground (SHADE_Z): the woods' shade,
## lying a few ragged pixels onto it. So a map's ground darkens into ferns and
## treetops and doesn't end along a ruled line.

const SeasonalDressing = preload("res://scripts/world/seasonal_dressing.gd")

## Under everything the regions draw (their lowest is -12), and the woods'
## floor under that, with the maps' ground aprons (GroundApron.Z) between.
const Z := -40
const FLOOR_Z := -42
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
## One cell in five has no tree, so the rows behind show through; and by a
## map's edge where its ground carries on, most have none, thickening over
## CLEARINGS_REACH pixels, so the woods close in instead of starting as a wall.
const CLEARINGS := 0.2
const CLEARINGS_NEAR := 0.7
const CLEARINGS_REACH := 200.0
## And about half have a fern or a shrub.
const UNDERSTORY := 0.55
const SPRITE_DIR := "res://assets/sprites/ahwahnee/"
## The Valley's woods. Higher up the woods past a map are its height's
## instead (see woods_for), each tree the woods of the map it stands nearest.
const TREES: Array[String] = [
	"tree_white_fir", "tree_incense_cedar_a", "tree_incense_cedar_b", "tree_incense_cedar_c",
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
	"tree_lodgepole_a", "tree_lodgepole_b", "tree_lodgepole_c", "tree_lodgepole_d", "tree_lodgepole_e",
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
## ...and where the map's ground carries on past its edge, all but one in
## four: a hedge would draw the edge again.
const BRUSH_GAPS_OPEN := 0.76
## How far a treetop below a map, a crown beside one, and the brush along
## one may reach over its edge (pixels). Kept small: what stands there hides
## the last of the map.
const TIP_OVER := 56.0
const CROWN_OVER := 24.0
const BRUSH_OVER := 14.0
## Where a map's ground carries on past its edge the woods stand back from
## that by up to SHY more, wandering in and out every SHY_STEP or so.
const SHY := 150.0
const SHY_STEP := 170.0
## The ground carries on past a part of an edge this long at least.
const OPEN_LEAST := 96.0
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
## The brush along a map's edge stands in the trees' shade, or half in it
## where the map's ground carries on past the edge.
const BRUSH_LIGHT := Color(0.62, 0.73, 0.61)
const BRUSH_LIGHT_OPEN := Color(0.79, 0.86, 0.77)
const DEEP := 280.0
const SHADES := 5.0

## All that [method cover] was asked to lay the woods out for, in its order.
var _asked: Array = []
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
## Overlooks' far views (vista.gdshader drops) laid out here: [map, drop
## (the marker's box), mask texture, its top-left, its drawn size, where along
## each side of the map it reaches the edge (drop_sides)] each,
## in the same frame as the maps. Seen from beside the overlook, past the
## map's edge, the painting would hang there cut off along a ruled line with
## the woods above it; instead the woods come down over the drop as far as
## the camera sees past that edge (see _curtain_reach).
var _drops: Array = []
## The curtains over them: [layer, rect it may cover, open sides (top,
## right, bottom, left as 1.0/0.0), drop index, what stands on it ([foot y,
## texture, top-left, tint] each), the stretch of each side that is open (from
## and to), and the overlook's map] each.
var _curtains: Array = []
## The ragged rims along the tops of cliff paintings that face the woods:
## [x from, map top, depths (one per RIM_COLUMN)] each. A painting's top is
## a straight cut; the forest floor laid a ragged few pixels over it, with
## the odd tree standing on it, makes it read as a wooded rim.
var _rims: Array = []
## How deep each map's cliff painting reaches (painting_depth), in the
## maps' order; 0.0 for none.
var _painted: Array = []
## Where along each side of each map its ground carries on past it ([up,
## right, down, left] each, see apron_sides), in the maps' order.
var _aprons: Array = []
## What stands in the woods, back to front: [texture, top-left, tint] each.
## Under the maps, and over them.
var _under: Array = []
var _fringe: Array = []
## Pictures to a canvas item (see [method _draw_trees]): nearby ones in the
## back-to-front order. The renderer leaves out an item whose pictures are
## all off screen; one item drawing them all was sent whole every frame (some
## 550 pictures in Yosemite Village).
const CHUNK := 16
## The shade on the maps' ground along their edges: [rect, alpha] each.
var _shade_rects: Array = []
var _snowy := false
## Do the trees' branches hold snow, as the trees on the maps do?
var _laden := false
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
## The same by the column of the grid (SPACING wide) they lie in, for
## [method _on_band]: a cliff top's painted sky is hundreds of them.
var _bands_in := {}
## What stands on them, back to front: [texture, top-left, tint] each.
var _on_bands: Array = []
## What draws the woods.
var _drawn: _Drawn = null
## The woods being worked out a slice a frame (see [method _work]), or empty.
var _job := {}
## Time for a slice of them a frame (at least one step of it goes each frame).
var layout_budget_usec := 2500
## Woods that have taken longer than this (seconds of play) get LATE_SHARE times
## as much. (They have a while: an area is laid out 240 px or more out of view,
## and the last woods stand until the new ones do.)
const LAYOUT_LATEST := 0.8
const LATE_SHARE := 3
## And past this long, whatever is left is laid in one go.
const LAYOUT_LAST := 2.0
## How many times new woods have been worked out (tests count them: neither a
## crossing nor walking back and forth must work them out again).
var layouts := 0
## The sets of woods laid out before the one standing now, the latest first:
## ready to stand again, or as far as they had been worked out when the next
## were wanted (see [method _put_by]). Walking about Yosemite Village the areas
## around it come and go as the view nears them and leaves them, so the same few
## sets of maps, each with its own woods, are wanted again and again.
var _kept: Array[Dictionary] = []
## So many of them, the oldest let go first. A walk right round the Village
## makes seven, which take 7 MB between them.
const KEPT := 8
## All that makes one set, by which it is put by and brought back.
const SET: Array[StringName] = [
	&"_asked", &"_rect", &"_maps", &"_skies", &"_places", &"_joints", &"_drops", &"_painted", &"_aprons",
	&"_look", &"_laden", &"_snowy", &"_floor", &"_area", &"_bands", &"_bands_in", &"_rims", &"_curtains",
	&"_shade_rects", &"_under", &"_fringe", &"_on_bands", &"_drawn", &"_job",
]
## The last woods, which stay on screen while the next ones are worked out.
var _last: _Drawn = null
## How far the frame has moved since [method cover] was last called.
var _moved := Vector2.ZERO

## Painting -> how deep its sky runs down from its top, column by column
## ([from x, to x, rows] each), written by tools/seams/wall_skies.py (reading
## the paintings here would fetch them back from the graphics card, which
## stalls a frame).
const SKIES_PATH := "res://data/park/wall_skies.json"
static var _wall_skies = null

static var _floors := {}


func _ready() -> void:
	name = "SeamBackdrop"
	var woods_material := ShaderMaterial.new()
	woods_material.shader = WOODS_SHADER
	material = woods_material
	z_index = Z
	z_as_relative = false
	# the floor is one small picture, tiled (only its layer repeats: a
	# tree's picture must never wrap round at its edges)
	_behind.use_parent_material = true
	_behind.name = "Floor"
	_behind.z_index = FLOOR_Z
	_behind.z_as_relative = false
	_behind.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_behind.draw.connect(_draw_floor)
	add_child(_behind)
	_over.use_parent_material = true
	_over.name = "Fringe"
	_over.z_index = FRINGE_Z
	_over.z_as_relative = false
	add_child(_over)
	_shadow.use_parent_material = true
	_shadow.name = "Shade"
	_shadow.z_index = SHADE_Z
	_shadow.z_as_relative = false
	add_child(_shadow)
	_band.use_parent_material = true
	_band.name = "SkyBand"
	_band.z_index = BAND_Z
	_band.z_as_relative = false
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
## it finds the woods already there. The last few sets of them are kept
## (KEPT), so walking off and back finds them ready too, and new ones are only
## worked out for maps not laid out together lately. [param soon] (walking up
## to a seam, the woods still out of view) works them out a slice a frame
## (layout_budget_usec) instead of all at once, which stalled a frame for up
## to 190 ms in Yosemite Village; until they are done the last ones stand.
func cover(rect: Rect2, maps: Array[Rect2] = [], skies: Array = [], places: Array = [], soon := false, joints: Array[Rect2] = [], drops: Array = [], painted: Array = [], aprons: Array = []) -> void:
	var moved := _moved
	_moved = Vector2.ZERO
	if not rect.has_area():
		_end_last()
		visible = false
		set_process(false)
		return
	var seen := visible
	visible = true
	set_process(true)
	var asked := [rect, maps, skies, places, joints, drops, painted, aprons]
	if asked == _asked and (not _job.is_empty() or _look_key() == _look):
		# wanted now (arriving, the view settling): what is still to come is
		# laid at once, so the woods aren't seen filling in
		if not soon:
			_work(1 << 62)
		else:
			if _last != null:
				_last.move(moved)
			if not (seen or _job.is_empty()):
				_go_on()
		return
	_put_by(seen and soon)
	if _last != null:
		_last.move(moved)
	_asked = asked
	_rect = rect
	_maps = maps
	_skies = skies
	_joints = joints
	_drops = drops
	_painted = painted
	_aprons = aprons
	_places = places
	if not _bring_back():
		layouts += 1
		_begin_layout()
	if not soon:
		_work(1 << 62)


## Moves the frame the woods are laid out in to [param at], for the
## [method cover] that follows. Woods on screen until the next ones are worked
## out keep their place on the ground (_last), though the frame is another
## map's now.
func move_to(at: Vector2) -> void:
	_moved += position - at
	position = at


## Puts the woods laid out now by, for when they are wanted again: whole, or as
## far as they have been worked out. They stay on screen until the next ones
## stand if [param stay] (or those on screen before them, if they aren't whole).
func _put_by(stay: bool) -> void:
	if _drawn != null:
		var woods := {}
		for part in SET:
			woods[part] = get(part)
		_kept.push_front(woods)
		if _kept.size() > KEPT:
			_kept.pop_back()
		if _job.is_empty():
			_last = _drawn
		else:
			_drawn.turn(false, false)
	_job = {}
	_drawn = null
	if not stay:
		_end_last()


## Brings the woods kept from the last time these maps were laid out together
## back to stand, if there are any and they are this season's. If they weren't
## done, the rest of them is worked out now.
func _bring_back() -> bool:
	var look := _look_key()
	for i in _kept.size():
		if _kept[i][&"_asked"] != _asked:
			continue
		var woods: Dictionary = _kept.pop_at(i)
		if woods[&"_look"] / 2 != look / 2 or woods[&"_laden"] != _snow_on_trees():
			return false
		for part in SET:
			set(part, woods[part])
		_behind.queue_redraw()
		if _job.is_empty():
			_stand()
		else:
			_go_on()
		if look != _look:
			_turn_ground(look)
		return true
	return false


## The woods left half worked out are wanted again: the rest of them is worked
## out as if they were begun now.
func _go_on() -> void:
	_job.age = 0.0
	_job.fresh = true
	_drawn.turn(_last == null, false)


## Takes the last woods off the screen, the ones worked out after them standing
## now (they are still kept).
func _end_last() -> void:
	if _last != null:
		_last.turn(false, false)
		_last.move(-_last.off)
		_last = null


## The woods turn with the year: the firs and cedars carry snow while it lies,
## the ferns go gold in fall, and the floor whitens while snow lies (only
## the floor and shade change for that, not the trees). Woods being worked
## out a slice a frame get their next one, from the frame after they were asked
## for (that one has an area to put in the world).
func _process(delta: float) -> void:
	_curtain_reach()
	if not _job.is_empty():
		if _job.fresh:
			_job.fresh = false
		else:
			_job.age += delta
			_work(_layout_until(_job.age))
		return
	var look := _look_key()
	if look == _look:
		return
	if look / 2 == _look / 2:
		_turn_ground(look)
		return
	_put_by(true)
	# (last season's, all of them)
	_kept.clear()
	layouts += 1
	_begin_layout()


## Only the snow on the ground changed: the floor and the shade turn with it.
func _turn_ground(look: int) -> void:
	_look = look
	_snowy = _snow() > SNOW_FLOOR
	_floor = _floor_texture(_snowy)
	_behind.queue_redraw()
	_paint_shade()
	_paint_bands()
	for curtain: Array in _curtains:
		(curtain[0] as Node2D).queue_redraw()


## The clock (usec) this frame's slice of a layout [param age] seconds old may
## run to. One that's taking long gets more of each frame, not all of what's
## left in one: that was a frame of 70 ms and more.
func _layout_until(age: float) -> int:
	if age > LAYOUT_LAST:
		return 1 << 62
	var want := layout_budget_usec * (LATE_SHARE if age > LAYOUT_LATEST else 1)
	# (late, or told to be quick by a tool that takes pictures: as it asks)
	return Time.get_ticks_usec() + want if want > SpareTime.A_FRAME else SpareTime.until(want)


## Do the branches hold snow now, as the trees on the maps do
## (SeasonalDressing)?
func _snow_on_trees() -> bool:
	return SeasonalDressing.snow_on_branches(_snow()) >= SeasonalDressing.TREE_SNOW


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


## data/park/wall_skies.json (tools/seams/wall_skies.py): painting -> its sky's
## depth, in runs of columns.
static func wall_skies() -> Dictionary:
	if _wall_skies == null:
		_wall_skies = {}
		if FileAccess.file_exists(SKIES_PATH):
			var parsed = JSON.parse_string(FileAccess.get_file_as_string(SKIES_PATH))
			if parsed is Dictionary:
				_wall_skies = parsed
	return _wall_skies


## The sky painted along the top of [param region]'s cliff wall painting (a
## Sprite2D named "...Wall" drawn from its top-left corner), with the
## region's map at [param bounds]: Rect2s in the same coordinates as bounds,
## from the map's top edge down as far as the sky goes. Empty if its top
## isn't sky.
static func skies_of(region: Region, bounds: Rect2) -> Array[Rect2]:
	var found: Array[Rect2] = []
	var shift := bounds.position - region.get_bounds().position
	for child in region.get_children():
		var wall := child as Sprite2D
		if wall == null or wall.texture == null or wall.centered or not String(wall.name).ends_with("Wall") or wall.position.y > 0.5:
			continue
		for span: Array in wall_skies().get(art_path(wall.texture), []):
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
		var box: Array = _vista_data().get("drops", {}).get(art_path(art.texture), [])
		# an overlook's drop reaches as far as its far view does
		var height := float(box[3]) if box.size() == 4 and _is_vista(art) else _drawn_height(art.texture)
		deepest = maxf(deepest, art.position.y + height * art.scale.y)
	return deepest


## How deep [param region]'s cliff paintings are by its left edge and by its
## right one (x and y), in its own pixels: an overlook's drop may take up only
## one side of its map, and a wall may run lower at one end than the other.
static func painting_ends(region: Region) -> Vector2:
	var width := region.get_bounds().size.x
	var deepest := Vector2.ZERO
	for child in region.get_children():
		var art := child as Sprite2D
		if art == null or art.texture == null or art.centered or art.z_index != -8 or art.position.y > 0.5:
			continue
		if int(_vista_data().get("tops", {}).get(art_path(art.texture), 0)) > 0:
			continue # a rim's drop, down the map's foot
		var whole := painting_depth(region)
		var ends: Array = _vista_data().get("ends", {}).get(art_path(art.texture), [])
		var left := art.position.y + float(ends[0]) * art.scale.y if ends.size() == 2 and int(ends[0]) > 0 else 0.0
		var right := art.position.y + float(ends[1]) * art.scale.y if ends.size() == 2 and int(ends[1]) > 0 else 0.0
		if ends.is_empty():
			left = whole
			right = whole
		if art.position.x <= JOINT:
			deepest.x = maxf(deepest.x, left)
		if art.position.x + art.texture.get_width() * art.scale.x >= width - JOINT:
			deepest.y = maxf(deepest.y, right)
	return deepest


## Where [param region]'s cliff paintings start, in its own pixels: 0.0
## for a "...Wall" along its top, further down for a picture drawn over the
## whole map but clear above its foot (a rim's drop, such as Eagle Peak's).
static func painting_top(region: Region) -> float:
	var top := INF
	for child in region.get_children():
		var art := child as Sprite2D
		if art == null or art.texture == null or art.centered or art.z_index != -8 or art.position.y > 0.5:
			continue
		var clear := float(_vista_data().get("tops", {}).get(art_path(art.texture), 0))
		top = minf(top, art.position.y + clear * art.scale.y)
	return 0.0 if top == INF else maxf(top, 0.0)


## The picture [param tex] is the season's drawing of: a wall's snowy
## drawing (<dir>/seasons/<name>_snow.png, see SeasonalDressing) has the
## same sky, outline and size, so it is looked up as the summer one.
static func art_path(tex: Texture2D) -> String:
	return bare_path(tex.resource_path)


## The same for the picture at [param path].
static func bare_path(path: String) -> String:
	if path.get_base_dir().ends_with("/seasons"):
		for tail: String in ["_snow.png", "_thaw.png"]:
			if path.ends_with(tail):
				return "%s/%s.png" % [path.get_base_dir().get_base_dir(), path.get_file().trim_suffix(tail)]
	return path


static func _is_vista(art: Sprite2D) -> bool:
	var mat := art.material as ShaderMaterial
	return mat != null and mat.shader != null and mat.shader.resource_path.ends_with("vista.gdshader")


## data/park/vista_drops.json (tools/seams/vista_drops.tscn).
static func _vista_data() -> Dictionary:
	if _drop_data == null:
		_drop_data = {}
		if FileAccess.file_exists(DROPS_PATH):
			var parsed = JSON.parse_string(FileAccess.get_file_as_string(DROPS_PATH))
			if parsed is Dictionary:
				_drop_data = parsed
	return _drop_data


## [param region]'s overlook drop: the sprite showing the far view, or null.
static func vista_sprite(region: Region) -> Sprite2D:
	for child in region.get_children():
		var art := child as Sprite2D
		if art and art.texture and not art.centered and _is_vista(art):
			return art
	return null


## The box [param region]'s far view covers, in its own pixels, or an empty
## Rect2 if it has none (or its drop isn't in vista_drops.json).
static func drop_of(region: Region) -> Rect2:
	var art := vista_sprite(region)
	if art == null:
		return Rect2()
	var box: Array = _vista_data().get("drops", {}).get(art_path(art.texture), [])
	if box.size() < 4:
		return Rect2()
	var lo := art.position + Vector2(float(box[0]), float(box[1])) * art.scale
	var hi := art.position + Vector2(float(box[2]), float(box[3])) * art.scale
	return Rect2(lo, hi - lo)


## Where along each side of its map ([up, right, down, left]) [param region]'s
## far view reaches the edge: from and to along it, in the region's own pixels
## (the same where it doesn't).
static func drop_sides(region: Region) -> Array[Vector2]:
	var out: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	var art := vista_sprite(region)
	if art == null:
		return out
	var known: Array = _vista_data().get("sides", {}).get(art_path(art.texture), [])
	for k in known.size():
		var from: float = art.position[k % 2] + float(known[k][0]) * art.scale[k % 2]
		var to: float = art.position[k % 2] + float(known[k][1]) * art.scale[k % 2]
		out[k] = Vector2(from, to) if to > from else Vector2.ZERO
	return out


## Tells [param region]'s far view where its drop ends (vista.gdshader's
## drop_min/drop_max, in the sprite's pixels), so seen from beside the
## overlook the painting stops at the drop's edge instead of smearing its
## last rows on.
static func fit_vista(region: Region) -> void:
	var art := vista_sprite(region)
	var drop := drop_of(region)
	if art == null or not drop.has_area() or not art.material is ShaderMaterial:
		return
	var mat := art.material as ShaderMaterial
	mat.set_shader_parameter("drop_min", drop.position - art.position)
	mat.set_shader_parameter("drop_max", drop.end - art.position)


## How far down [param tex] has anything drawn: a vista below an overlook is
## a map-sized picture that is clear below the drop (Tunnel View's ends a
## third of the way down), so the woods over a join stop where it does.
static var _drawn_heights := {}
static func _drawn_height(tex: Texture2D) -> float:
	var path := art_path(tex)
	var key: Variant = path if path != "" else tex.get_instance_id()
	if _drawn_heights.has(key):
		return _drawn_heights[key]
	var known: Dictionary = _vista_data().get("drawn", {})
	if known.has(path):
		_drawn_heights[key] = float(known[path])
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
## a JOINT-wide column on each painted side, from that map's top (or where
## its painting starts, [param tops]: painting_top of each, if given) down
## to its painting's foot by the join ([param ends]: painting_ends of each, if
## given).
const JOINT := 112.0
## The rims: columns this wide, each RIM_MIN..RIM_MAX deep (on the 2 px grain).
const RIM_COLUMN := 8.0
const RIM_MIN := 10.0
const RIM_MAX := 30.0
## A joint's sides and foot are ragged by up to this much.
const JOINT_RAG := 12.0
const JOINT_FOOT_RAG := 26.0
## The curtain over an overlook's drop: the woods reach this many pixels in
## from the map's edge for each pixel the camera sees past it, ragged over
## the last CURTAIN_SOFT.
const CURTAIN_K := 4.0
const CURTAIN_SOFT := 48.0
const CURTAIN_SHADER := preload("res://assets/shaders/drop_curtain.gdshader")
## Takes the sun's lift off the woods, as the lit sprites on the maps do.
const WOODS_SHADER := preload("res://assets/shaders/unlit_woods.gdshader")
const DROPS_PATH := "res://data/park/vista_drops.json"
static var _drop_data = null
static func joints_of(maps: Array[Rect2], depths: Array, tops: Array = [], ends: Array = []) -> Array[Rect2]:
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
			var x := (a.end.x + b.position.x) / 2.0
			for k in [i, j]:
				var depth := float(depths[k])
				if k < ends.size():
					depth = (ends[k] as Vector2).y if k == i else (ends[k] as Vector2).x
				var map := maps[k]
				var from := maxf(x - JOINT, map.position.x)
				var to := minf(x + JOINT, map.end.x)
				# a rim's drop (a painting clear above, down a map's foot)
				# looks down a sheer face: woods hung on it would stand on
				# the cliff, so the pictures meet as they are
				var top := float(tops[k]) if k < tops.size() else 0.0
				if depth > 0.0 and top <= 0.0 and to > from:
					out.append(Rect2(from, map.position.y, to - from, depth))
	return out


## Works out what stands where, all of it now: the trees and understory on
## their grid, each under the maps or over them, and the brush along the maps'
## edges.
func _lay_out() -> void:
	_begin_layout()
	_work(1 << 62)


## Starts working the woods out: lays the floor now, so the ground past the
## maps is never bare, and leaves the rest to [method _work]. Nothing of it
## shows before all of it does while the last woods stand; with none, the ground
## (the shade, the bands over painted sky) shows as it comes.
func _begin_layout() -> void:
	_look = _look_key()
	_snowy = _snow() > SNOW_FLOOR
	_floor = _floor_texture(_snowy)
	_laden = _snow_on_trees()
	# What the camera can see (it stops at the edges of rect), on the art's
	# two-pixel grain like everything standing on the maps.
	_area = Rect2((_rect.position / 2.0).floor() * 2.0, (_rect.size / 2.0).ceil() * 2.0 + Vector2(2, 2))
	_behind.queue_redraw()
	# (new lists: the old ones may be kept, see _put_by)
	_under = []
	_fringe = []
	_shade_rects = []
	_bands = []
	_bands_in = {}
	_on_bands = []
	_rims = []
	_curtains = []
	_drawn = _Drawn.new(_shadow, _band, self, _over)
	_drawn.turn(_last == null, false)
	_job = {"age": 0.0, "fresh": true, "under": [], "over": [], "on_bands": [],
			"steps": [_lay_ground, _find_pictures, _line_edges, _dress_joints, _lay_rows, _sort, _draw_trees, _stand]}


## Works on the woods of _job, step by step (each is given the job and the
## clock, and tells when it is done), until they stand or the clock passes
## [param until] (usec, Time.get_ticks_usec). Some of it goes each call.
func _work(until: int) -> void:
	while not _job.is_empty():
		var steps: Array = _job.steps
		if (steps[0] as Callable).call(_job, until):
			steps.pop_front()
		if Time.get_ticks_usec() >= until:
			return


## The ground of the woods over the maps: the bands along their tops, where the
## woods stand on painted sky, the rims and the curtains. And the grid the trees
## stand on.
func _lay_ground(job: Dictionary, _until: int) -> bool:
	# the painted sky along the map tops that face the woods
	for i in mini(_maps.size(), _skies.size()):
		for stretch: Vector2 in _facing_woods(_maps[i], Vector2i.UP):
			# on into where the next map overlaps this one, since their
			# grounds mingle there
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
	# by column, and by the map top they lie along ([how far down they go at
	# most, the bands]), to look them up by
	var tops := {}
	for band in _bands:
		for column in range(floori(band.position.x / SPACING), floori(band.end.x / SPACING) + 1):
			(_bands_in.get_or_add(column, []) as Array).append(band)
		var top: Array = tops.get_or_add(band.position.y, [band.end.y, []])
		top[0] = maxf(top[0], band.end.y)
		(top[1] as Array).append(band)
	_lay_rims()
	_lay_curtains()
	_drawn.hang(_curtains, _last == null)
	_curtain_reach()
	_paint_bands()
	# The grid: a column past the view either side, and down to where the
	# tallest tree standing below the view still reaches into it. Most of it
	# lies under a map: only the cells off them are looked at.
	var first := Vector2i(floori(_area.position.x / SPACING) - 1, floori(_area.position.y / SPACING))
	var last := Vector2i(floori(_area.end.x / SPACING) + 1, floori((_area.end.y + TALLEST) / SPACING))
	job.merge({"tops": tops, "first": first, "last": last, "row": first.y, "runs": [] as Array[Vector2i], "below": _below_view(first.x, last.x + 1)})
	return true


## The pictures of the trees and the brush of the woods nearest each map, by
## its height (the first woods of a kind read them from the disk).
func _find_pictures(job: Dictionary, until: int) -> bool:
	var heights := _heights()
	if not job.has("pictures"):
		var names := {}
		for feet in heights:
			var pair := woods_for(feet)
			for tree_name: String in pair[0]:
				names[tree_name] = true
			for plant: Array in pair[1]:
				names[plant[0]] = true
		job.names = names.keys()
		job.pictures = {}
	var pictures: Dictionary = job.pictures
	while pictures.size() < job.names.size():
		var tex_name: String = job.names[pictures.size()]
		# the branches hold snow as the trees on the maps do
		pictures[tex_name] = _picture(tex_name, clampi(GameClock.season, 0, 3), _laden)
		if Time.get_ticks_usec() >= until:
			return false
	job.merge({"woods": [], "brushes": [], "kinds": []})
	for feet in heights:
		var pair := woods_for(feet)
		var trees: Array[Texture2D] = []
		for tree_name: String in pair[0]:
			trees.append(pictures[tree_name])
		var brush: Array[Texture2D] = []
		for plant: Array in pair[1]:
			brush.append(pictures[plant[0]])
		job.woods.append(trees)
		job.brushes.append(brush)
		job.kinds.append(pair[1])
	return true


## Works the grid out row by row, a stretch of cells (ROW_STEP) at a time.
const ROW_STEP := 24
func _lay_rows(job: Dictionary, until: int) -> bool:
	var woods: Array = job.woods
	var brushes: Array = job.brushes
	var kinds: Array = job.kinds
	var under: Array = job.under
	var over: Array = job.over
	var on_bands: Array = job.on_bands
	var first: Vector2i = job.first
	var last: Vector2i = job.last
	while true:
		# the cells of a row the woods may stand on, then the next row's
		var runs: Array[Vector2i] = job.runs
		if runs.is_empty():
			if job.row > last.y:
				return true
			runs = _open_cells(first.x, job.row, last.x + 1 - first.x, job.tops)
			if job.row * SPACING >= _rect.end.y:
				runs = _both(runs, job.below)
			job.runs = runs
			job.row += 1
			if runs.is_empty():
				continue
		var row: int = job.row - 1
		var run := runs[0]
		var to := mini(run.x + ROW_STEP, run.y)
		if to < run.y:
			runs[0] = Vector2i(to, run.y)
		else:
			runs.pop_front()
		for col in range(run.x, to):
			var cell := Vector2i(col, row)
			var noise := _hash(cell)
			var foot := _snap((Vector2(cell) + Vector2(0.2 + 0.6 * fmod(noise * 7.0, 1.0), 0.2 + 0.6 * fmod(noise * 13.0, 1.0))) * SPACING)
			var curtain := _on_curtain(foot)
			var banded := _on_band(foot)
			# the nearest map, and how far it is (see _near), once it's wanted
			var near := Vector2(-1, 0)
			if banded or curtain >= 0 or _off_maps(foot):
				near = _near(foot)
				# no clearings where the woods lie over a painting: a bare
				# patch there shows the flat floor's edges
				if banded or _hash(cell + Vector2i(91, 7)) >= (CLEARINGS if curtain >= 0 else _clearings(foot, near)):
					var trees: Array[Texture2D] = woods[mini(int(near.x), woods.size() - 1)]
					var tree: Texture2D = trees[int(noise * trees.size()) % trees.size()]
					var size := tree.get_size()
					var at := foot - Vector2(size.x * 0.5, size.y - 8.0)
					if at.y >= _rect.end.y:
						# too short to reach up into the view from there
						continue
					var item := [foot.y, tree, at, _shade(near.y if curtain < 0 else _curtain_gap(foot, curtain))]
					var layer := 3 if banded else _standing(foot, Rect2(at, size))
					if curtain >= 0:
						layer = 4 if _clear_above(foot, at.y, _drops[_curtains[curtain][3]][0]) else 0
					# one standing past the view is never drawn over a map:
					# the camera can't look past that edge, and with no seam
					# open nothing stands there
					if layer == 2 and not _rect.has_point(foot):
						layer = 1
					match layer:
						1: under.append(item)
						2: over.append(item)
						3: on_bands.append(item)
						4: (_curtains[curtain][4] as Array).append(item)
			var pick := _hash(cell + Vector2i(13, 57))
			if pick < (UNDERSTORY + 0.25 if banded else UNDERSTORY):
				if near.x < 0.0:
					near = _near(foot)
				var m := mini(int(near.x), brushes.size() - 1)
				var brush: Array[Texture2D] = brushes[m]
				var kind := int(pick / UNDERSTORY * brush.size()) % brush.size()
				var root := _snap((Vector2(cell) + Vector2(fmod(pick * 31.0, 1.0), fmod(pick * 17.0, 1.0))) * SPACING)
				var plant: Texture2D = brush[kind]
				var plant_at := root - Vector2(plant.get_width() * 0.5, plant.get_height() - float(kinds[m][kind][2]))
				if root.y - plant.get_height() < _rect.end.y:
					var plant_curtain := _on_curtain(root)
					var plant_banded := _on_band(root)
					if plant_curtain >= 0 or plant_banded or _off_maps(root):
						var layer: Array = _curtains[plant_curtain][4] if plant_curtain >= 0 else on_bands if plant_banded else under
						if layer != under or _in_the_clear(Rect2(plant_at, plant.get_size()), root):
							layer.append([root.y, plant, plant_at, _shade(_gap(root))])
		if Time.get_ticks_usec() >= until:
			return false
	return true


## Puts what stands in the woods back to front, a slice at a time too (19,000
## of them were one 20 ms frame): under the maps, over them, on the bands, then
## on each curtain.
func _sort(job: Dictionary, until: int) -> bool:
	if not job.has("sorters"):
		var lists: Array = [job.under, job.over, job.on_bands]
		for curtain: Array in _curtains:
			lists.append(curtain[4])
		job.sorters = lists.map(func(items: Array) -> Dictionary:
			return {"items": items, "keys": [] as Array[float], "keyed": false, "sorted": []})
	for sorter: Dictionary in job.sorters:
		if not _sort_step(sorter, until):
			return false
	_under = job.sorters[0].sorted
	_fringe = job.sorters[1].sorted
	_on_bands = job.sorters[2].sorted
	return true


## Puts the items of [param sorter] ([foot y, texture, top-left, tint] each) in
## order, as [texture, top-left, tint], sorted by foot so nearer ones overlap
## the ones behind them; true when all are. Each sorts as one number: its foot,
## then its place in the list.
func _sort_step(sorter: Dictionary, until: int) -> bool:
	var items: Array = sorter.items
	var keys: Array[float] = sorter.keys
	if not sorter.keyed:
		var i: int = keys.size()
		while i < items.size():
			keys.append((float(items[i][0]) + 1000000.0) * 65536.0 + i)
			i += 1
			if i % 512 == 0 and Time.get_ticks_usec() >= until:
				return false
		keys.sort()
		sorter.keyed = true
		if Time.get_ticks_usec() >= until:
			return false
	var sorted: Array = sorter.sorted
	var j: int = sorted.size()
	while j < items.size():
		var item: Array = items[int(fmod(keys[j], 65536.0))]
		sorted.append([item[1], item[2], item[3]])
		j += 1
		if j % 512 == 0 and Time.get_ticks_usec() >= until:
			return false
	return true


## Hands the pictures, in order, to canvas items of CHUNK each, out of sight
## until the woods stand.
func _draw_trees(job: Dictionary, until: int) -> bool:
	for list in job.sorters.size():
		var items: Array = job.sorters[list].sorted
		var from: int = job.sorters[list].get("drawn", 0)
		while from < items.size():
			var part := _drawn.add(_drawn.trees[list], from)
			for i in range(from, mini(from + CHUNK, items.size())):
				var item: Array = items[i]
				(item[0] as Texture2D).draw(part, item[1], item[2])
			from += CHUNK
			job.sorters[list].drawn = from
			if Time.get_ticks_usec() >= until:
				return false
	return true


## The woods are whole: they stand, and the last ones go.
func _stand(_done := {}, _until := 0) -> bool:
	# (first: these may be the last ones, wanted again before the next were done)
	_end_last()
	_drawn.turn(true, true)
	_job = {}
	return true


## What draws one set of woods: canvas items of the RenderingServer's own, not
## nodes. A node shown again draws itself again, and a set has thousands of
## pictures; these are drawn once, then only turned off and on.
class _Drawn extends RefCounted:
	## The shade on the maps' ground, and the floor over the painted sky.
	var shade: RID
	var bands: RID
	## What stands in the woods: an item for each list of it (under the maps,
	## over them, on the bands, on each curtain), with the pictures in items of
	## their own under it.
	var trees: Array[RID] = []
	## The curtains (see SeamBackdrop._curtains); their layers are nodes.
	var curtains: Array = []
	## How far these stand from where they were laid out, the frame having
	## moved (see SeamBackdrop.move_to).
	var off := Vector2.ZERO
	## Is the ground of the woods on, and what stands in them (see turn)?
	var ground_on := true
	var standing := true
	var _items: Array[RID] = []

	func _init(shadow: CanvasItem, band: CanvasItem, under: CanvasItem, over: CanvasItem) -> void:
		shade = add(shadow.get_canvas_item())
		bands = add(band.get_canvas_item())
		RenderingServer.canvas_item_set_default_texture_repeat(bands, RenderingServer.CANVAS_ITEM_TEXTURE_REPEAT_ENABLED)
		trees = [add(under.get_canvas_item()), add(over.get_canvas_item()), add(band.get_canvas_item(), 1)]

	## A new item under [param parent], the [param order]-th drawn there.
	func add(parent: RID, order := 0) -> RID:
		var item := RenderingServer.canvas_item_create()
		RenderingServer.canvas_item_set_parent(item, parent)
		RenderingServer.canvas_item_set_use_parent_material(item, true)
		RenderingServer.canvas_item_set_draw_index(item, order)
		_items.append(item)
		return item

	## Takes the curtains [param hung] in, shown or not yet.
	func hang(hung: Array, shown: bool) -> void:
		curtains = hung
		for curtain: Array in curtains:
			var layer: Node2D = curtain[0]
			layer.visible = shown
			var item := add(layer.get_canvas_item())
			RenderingServer.canvas_item_set_visible(item, false)
			trees.append(item)

	## Turns the ground of the woods on or off, and what stands in them.
	func turn(ground: bool, stand: bool) -> void:
		ground_on = ground
		standing = stand
		RenderingServer.canvas_item_set_visible(shade, ground)
		RenderingServer.canvas_item_set_visible(bands, ground)
		for curtain: Array in curtains:
			(curtain[0] as Node2D).visible = ground
		for item in trees:
			RenderingServer.canvas_item_set_visible(item, stand)

	func move(by: Vector2) -> void:
		if by == Vector2.ZERO:
			return
		off += by
		for item: RID in [shade, bands, trees[0], trees[1], trees[2]]:
			RenderingServer.canvas_item_set_transform(item, Transform2D(0.0, off))
		for curtain: Array in curtains:
			(curtain[0] as Node2D).position = off

	func _notification(what: int) -> void:
		if what == NOTIFICATION_PREDELETE:
			for item in _items:
				RenderingServer.free_rid(item)
			for curtain: Array in curtains:
				if is_instance_valid(curtain[0]):
					(curtain[0] as Node2D).queue_free()


## The grid cells of row [param row], from column [param from] for
## [param count], that no map wholly covers, as runs of columns [first,
## past the last]. [param tops]: the bands by the map top they lie along (see
## [method _lay_ground]).
func _open_cells(from: int, row: int, count: int, tops: Dictionary) -> Array[Vector2i]:
	var runs: Array[Vector2i] = [Vector2i(from, from + count)]
	var top := row * SPACING
	for map in _maps:
		if top < map.position.y or top + SPACING > map.end.y:
			continue
		# the columns whose whole cell lies on this map, less those over the
		# painted sky along its top, where the woods go on
		var covered: Array[Vector2i] = [Vector2i(ceili(map.position.x / SPACING), floori(map.end.x / SPACING))]
		var sky: Array = tops.get(map.position.y, [])
		if not sky.is_empty() and top < sky[0]:
			# (hundreds of narrow ones, side by side: taken off as one)
			var gone := Vector2i.ZERO
			for band: Rect2 in sky[1]:
				if top >= band.end.y:
					continue
				var under := Vector2i(floori(band.position.x / SPACING), ceili(band.end.x / SPACING))
				if gone.y > gone.x and under.x <= gone.y and under.y >= gone.x:
					gone = Vector2i(mini(gone.x, under.x), maxi(gone.y, under.y))
					continue
				if gone.y > gone.x:
					covered = _without(covered, gone)
				gone = under
			if gone.y > gone.x:
				covered = _without(covered, gone)
		for rim: Array in _rims:
			if float(rim[1]) == map.position.y and top < map.position.y + RIM_MAX:
				var x0: float = rim[0]
				covered = _without(covered, Vector2i(floori(x0 / SPACING), ceili((x0 + (rim[2] as PackedFloat32Array).size() * RIM_COLUMN) / SPACING)))
		for curtain: Array in _curtains:
			var c: Rect2 = curtain[1]
			if top < c.end.y and top + SPACING > c.position.y:
				covered = _without(covered, Vector2i(floori(c.position.x / SPACING), ceili(c.end.x / SPACING)))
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


## Dresses the edges of the maps that face the woods, a side at a time, then
## draws the shade along them all.
const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
func _line_edges(job: Dictionary, until: int) -> bool:
	var next: int = job.get("edge", 0)
	while next < _maps.size() * SIDES.size():
		var i := next / SIDES.size()
		var m := mini(i, job.brushes.size() - 1)
		_line_edge(i, SIDES[next % SIDES.size()], job.brushes[m], job.kinds[m], job.over)
		next += 1
		job.edge = next
		if Time.get_ticks_usec() >= until:
			return false
	_paint_shade()
	return true


## Dresses the [param side] of map [param index] where it faces the woods: the
## woods' shade lying a few ragged pixels onto its ground, and a fern or a
## shrub every so often (BRUSH_STEP), standing just off the map and reaching a
## few pixels over its edge (into [param out], with the trees that reach over
## the maps: [foot y, texture, top-left, tint] each). None where the next map
## is, or along an edge the camera can't look past.
func _line_edge(index: int, side: Vector2i, brush: Array[Texture2D], kinds: Array, out: Array) -> void:
	var map := _maps[index]
	var facing := _facing_woods(map, side)
	if facing.is_empty():
		return
	var side_index: int = {Vector2i.UP: 0, Vector2i.RIGHT: 1, Vector2i.DOWN: 2, Vector2i.LEFT: 3}[side]
	var across := side.y != 0
	var length := map.size.x if across else map.size.y
	var from := map.position.x if across else map.position.y
	var key := side.x * 3 + side.y * 5 + 1000 + roundi((map.position.y if across else map.position.x) / 7.0)
	# The shade, along each stretch that faces the woods: the deep step
	# changes every other column and the pale one every third, so the
	# columns between changes are one strip. (None where the ground goes
	# on past the edge: it shades itself, further out.)
	for stretch: Vector2 in _less(facing, _aprons[index][side_index] if index < _aprons.size() else Vector2.ZERO):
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
		var goes_on := _goes_on(index, side_index, along)
		if along > from + length or fmod(noise * 23.0, 1.0) < (BRUSH_GAPS_OPEN if goes_on else BRUSH_GAPS) or not _along(facing, along):
			continue
		# the woods come on over an overlook's drop: no hedge between
		if _curtained(Vector2(along, map.position.y if side.y < 0 else map.end.y) if across else Vector2(map.position.x if side.x < 0 else map.end.x, along)):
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
		out.append([at.y + size.y - clear_bottom, plant, at, BRUSH_LIGHT_OPEN if goes_on else BRUSH_LIGHT])


## The part of each side of [param map] ([up, right, down, left]) its ground
## carries on past: from and to along it, in the map's frame; the same where
## there is none. Not along the top where a cliff is painted there ([param
## depth] and [param top], see painting_depth and painting_top), since the woods
## come down over the cliff's own rim; nor where an overlook's drop reaches the
## edge ([param drops], see drop_sides, in the same frame), where there is only
## air.
static func apron_sides(map: Rect2, depth: float, top: float, drops: Array[Vector2]) -> Array[Vector2]:
	var open: Array[Vector2] = []
	for k in 4:
		var side := Vector2(map.position[k % 2], map.end[k % 2])
		open.append(_beside(side, drops[k].x, drops[k].y) if drops[k].y > drops[k].x else side)
	if depth > 0.0 and top <= 0.0 and drops[0].y <= drops[0].x:
		open[0] = Vector2.ZERO
	return open


## The longer stretch of [param side] left beside what takes up
## [param from] to [param to] of it, if it is worth having.
static func _beside(side: Vector2, from: float, to: float) -> Vector2:
	var before := Vector2(side.x, minf(from, side.y))
	var after := Vector2(maxf(to, side.x), side.y)
	var best := before if before.y - before.x >= after.y - after.x else after
	return best if best.y - best.x >= OPEN_LEAST else Vector2.ZERO


## True if the ground of map [param i] carries on past its [param side] (0 up,
## 1 right, 2 down, 3 left) at [param along] it.
func _goes_on(i: int, side: int, along: float) -> bool:
	if i < 0 or i >= _aprons.size():
		return false
	var open: Vector2 = _aprons[i][side]
	return along >= open.x and along < open.y


## How many cells in one have no tree about [param foot], the nearest map to
## it being [param near] (see [method _near]).
func _clearings(foot: Vector2, near: Vector2) -> float:
	if _aprons.is_empty():
		return CLEARINGS
	var i := int(near.x)
	var map := _maps[i]
	if not ((foot.y < map.position.y and _goes_on(i, 0, foot.x)) or (foot.x > map.end.x and _goes_on(i, 1, foot.y))
			or (foot.y > map.end.y and _goes_on(i, 2, foot.x)) or (foot.x < map.position.x and _goes_on(i, 3, foot.y))):
		return CLEARINGS
	return lerpf(CLEARINGS_NEAR, CLEARINGS, clampf(near.y / CLEARINGS_REACH, 0.0, 1.0))


## True if the woods stand just past [param map]'s [param side] at
## [param along] it (x along its top and bottom, y along its sides), where
## the camera can see them.
func _faces_woods(map: Rect2, side: Vector2i, along: float) -> bool:
	return _along(_facing_woods(map, side), along)


## Is [param at] along one of [param stretches]?
static func _along(stretches: Array[Vector2], at: float) -> bool:
	for stretch in stretches:
		if at >= stretch.x and at < stretch.y:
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
		stretches = _less(stretches, gone)
	return stretches


## [param stretches] without the part from [param gone].x to its y.
static func _less(stretches: Array[Vector2], gone: Vector2) -> Array[Vector2]:
	var left: Array[Vector2] = []
	for stretch in stretches:
		if gone.y <= gone.x or gone.y <= stretch.x or gone.x >= stretch.y:
			left.append(stretch)
			continue
		if gone.x > stretch.x:
			left.append(Vector2(stretch.x, gone.x))
		if gone.y < stretch.y:
			left.append(Vector2(gone.y, stretch.y))
	return left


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
	return _on_band(foot) or _on_curtain(foot) >= 0 or _off_maps(foot)


## True if no map covers [param foot].
func _off_maps(foot: Vector2) -> bool:
	for map in _maps:
		if map.has_point(foot):
			return false
	return true


## Which map [param foot] is nearest (x: its index in the maps), and how far
## it is from it (y).
func _near(foot: Vector2) -> Vector2:
	var best := 0
	var nearest := INF
	for i in _maps.size():
		var map := _maps[i]
		var off := foot.distance_to(foot.clamp(map.position, map.end))
		if off < nearest:
			nearest = off
			best = i
	return Vector2(best, nearest)


## How far [param foot] is from the nearest map.
func _gap(foot: Vector2) -> float:
	return _near(foot).y


## How far [param foot] is from the nearest map other than [param own]
## (standing on an overlook's drop, the woods there darken away from the
## maps beside it as the woods past them do).
func _gap_beside(foot: Vector2, own: Rect2) -> float:
	var nearest := INF
	for map in _maps:
		if map == own:
			continue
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
## map beside it), or 0 nowhere (the map's edge would slice its crown: it
## stands too close beside a map, or too close below one whose ground carries
## on past its edge, where the woods keep back by [method _shy]).
func _standing(foot: Vector2, rect: Rect2) -> int:
	var hidden := false
	var over := false
	for i in _maps.size():
		var map := _maps[i]
		# how far the crown (or the top) reaches over this map's edge; less
		# than nothing is how far short of it it stops
		if foot.y >= map.end.y:
			if rect.end.x <= map.position.x or rect.position.x >= map.end.x:
				continue
			var top := map.end.y - rect.position.y
			if _goes_on(i, 2, foot.x):
				# one past the view only shows the top it has below the map
				if top > (TIP_OVER if _rect.has_point(foot) else 0.0) - _shy(foot.x, i):
					return 0
				over = over or top > 0.0
			elif top > TIP_OVER:
				hidden = true
			elif top > 0.0:
				over = true
		elif foot.y > map.position.y:
			var right := foot.x >= map.end.x
			var reach := map.end.x - rect.position.x if right else rect.end.x - map.position.x
			if reach > CROWN_OVER - (_shy(foot.y, i + 5) if _goes_on(i, 1 if right else 3, foot.y) else 0.0):
				return 0
			over = over or reach > 0.0
	return 2 if over and not hidden else 1


## True if a tree at [param foot] with its top at [param top], standing on an
## overlook's drop on map [param own], reaches no more than TIP_OVER up onto
## another map.
func _clear_above(foot: Vector2, top: float, own: Rect2) -> bool:
	for map in _maps:
		if map != own and foot.x >= map.position.x and foot.x < map.end.x and foot.y >= map.end.y and map.end.y - top > TIP_OVER:
			return false
	return true


## True if no map's edge slices a plant with its foot at [param root], drawn
## over [param rect]: at most the edge hides its foot, behind a map's top.
func _in_the_clear(rect: Rect2, root: Vector2) -> bool:
	for map in _maps:
		var hidden := rect.intersection(map).size
		if minf(hidden.x, hidden.y) > (12.0 if root.y < map.position.y else 4.0):
			return false
	return true


## How far back the edge of the woods stands from the edge of map [param i] at
## [param along] it, over what TIP_OVER and CROWN_OVER would let it reach: it
## wanders, where the map's ground carries on, so the woods don't draw the
## map's edge again.
func _shy(along: float, i: int) -> float:
	var at := along / SHY_STEP
	var from := floori(at)
	var t := smoothstep(0.0, 1.0, at - from)
	return SHY * lerpf(_hash(Vector2i(from, i * 31 + 607)), _hash(Vector2i(from + 1, i * 31 + 607)), t)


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
	for band: Rect2 in _bands_in.get(floori(foot.x / SPACING), []):
		if band.has_point(foot):
			return true
	for rim: Array in _rims:
		var depths: PackedFloat32Array = rim[2]
		var c := floori((foot.x - float(rim[0])) / RIM_COLUMN)
		if c >= 0 and c < depths.size() and foot.y >= float(rim[1]) and foot.y < float(rim[1]) + depths[c]:
			return true
	return false


## Draws the forest floor over the painted sky and along the rims.
func _paint_bands() -> void:
	RenderingServer.canvas_item_clear(_drawn.bands)
	for band in _bands:
		if _joints.has(band):
			_paint_joint(band)
		else:
			_floor.draw_rect(_drawn.bands, band, true)
	for rim: Array in _rims:
		var depths: PackedFloat32Array = rim[2]
		var c := 0
		while c < depths.size():
			var run := 1
			while c + run < depths.size() and depths[c + run] == depths[c]:
				run += 1
			_floor.draw_rect(_drawn.bands, Rect2(float(rim[0]) + c * RIM_COLUMN, float(rim[1]), run * RIM_COLUMN, depths[c]), true)
			c += run


## A joint's column of woods with ragged sides and foot (on the 2 px
## grain), so it reads as a wooded gully between two cliffs, not a slab.
## The side lying on a map's edge (where the other map's own column, or its
## ground, carries on) stays straight.
func _paint_joint(joint: Rect2) -> void:
	var straight_left := false
	var straight_right := false
	for map in _maps:
		if absf(map.position.x - joint.position.x) < 1.0 or absf(map.end.x - joint.position.x) < 1.0:
			straight_left = true
		if absf(map.end.x - joint.end.x) < 1.0 or absf(map.position.x - joint.end.x) < 1.0:
			straight_right = true
	var key := roundi(joint.position.x / 7.0)
	var body_end := joint.end.y - JOINT_FOOT_RAG
	var y := joint.position.y
	while y < body_end:
		var step := minf(8.0, body_end - y)
		var row := floori(y / 8.0)
		var left := 0.0 if straight_left else 2.0 * floorf(_hash(Vector2i(row, key)) * (JOINT_RAG / 2.0 + 1.0))
		var right := 0.0 if straight_right else 2.0 * floorf(_hash(Vector2i(row, key + 3)) * (JOINT_RAG / 2.0 + 1.0))
		_floor.draw_rect(_drawn.bands, Rect2(joint.position.x + left, y, joint.size.x - left - right, step), true)
		y += step
	# the foot, column by column
	var x := joint.position.x + (0.0 if straight_left else JOINT_RAG)
	var x_end := joint.end.x - (0.0 if straight_right else JOINT_RAG)
	while x < x_end:
		var w := minf(4.0, x_end - x)
		var deep := 2.0 * floorf(_hash(Vector2i(floori(x / 4.0), key + 11)) * (JOINT_FOOT_RAG / 2.0 + 1.0))
		if deep > 0.0:
			_floor.draw_rect(_drawn.bands, Rect2(x, body_end, w, deep), true)
		x += w


## The woods over a joint stand closer than the grid's (a column a few
## trees wide would otherwise show more bare floor than trees): a tree
## every JOINT_TREES pixels or so, jittered, and brush along its ragged
## sides and foot. They stand on the bands: [foot y, texture, top-left, tint]
## each, into the job's on_bands.
const JOINT_TREES := Vector2(30.0, 36.0)
func _dress_joints(job: Dictionary, _until: int) -> bool:
	var woods: Array = job.woods
	var brushes: Array = job.brushes
	var kinds: Array = job.kinds
	var out: Array = job.on_bands
	for joint in _joints:
		var m := mini(int(_near(joint.get_center()).x), woods.size() - 1)
		var trees: Array[Texture2D] = woods[m]
		var brush: Array[Texture2D] = brushes[mini(m, brushes.size() - 1)]
		var kind_of: Array = kinds[mini(m, kinds.size() - 1)]
		var key := roundi(joint.position.x / 5.0) + roundi(joint.position.y / 3.0) * 7
		var y := joint.position.y + JOINT_TREES.y
		var row := 0
		while y < joint.end.y - 8.0:
			var x := joint.position.x + (JOINT_TREES.x * 0.5 if row % 2 == 1 else 0.0) + 10.0
			var col := 0
			while x < joint.end.x - 6.0:
				var n := _hash(Vector2i(col, row) + Vector2i(key, 313))
				var foot := _snap(Vector2(x + (n - 0.5) * 14.0, y + (fmod(n * 7.0, 1.0) - 0.5) * 16.0))
				if n > 0.12 and _in_woods(foot):
					var tree: Texture2D = trees[int(fmod(n * 13.0, 1.0) * trees.size()) % trees.size()]
					var size := tree.get_size()
					out.append([foot.y, tree, foot - Vector2(size.x * 0.5, size.y - 8.0), _shade(_gap(foot) + 24.0)])
				elif brush.size() > 0:
					var k := int(fmod(n * 29.0, 1.0) * brush.size()) % brush.size()
					var plant: Texture2D = brush[k]
					out.append([foot.y, plant, foot - Vector2(plant.get_width() * 0.5, plant.get_height() - float(kind_of[k][2])), BRUSH_LIGHT])
				x += JOINT_TREES.x
				col += 1
			y += JOINT_TREES.y
			row += 1
		# brush along the foot, where the woods end on the painting
		var bx := joint.position.x + 6.0
		while bx < joint.end.x - 4.0 and brush.size() > 0:
			var n := _hash(Vector2i(floori(bx / 18.0), key + 71))
			var k := int(n * brush.size()) % brush.size()
			var plant: Texture2D = brush[k]
			var root := _snap(Vector2(bx, joint.end.y - JOINT_FOOT_RAG * 0.5 + (n - 0.5) * 10.0))
			out.append([root.y, plant, root - Vector2(plant.get_width() * 0.5, plant.get_height() - float(kind_of[k][2])), BRUSH_LIGHT])
			bx += 16.0 + 8.0 * n
	return true


## Lays the ragged rims along the tops of the cliff paintings that face the
## woods (not an overlook's drop: the curtain covers that).
func _lay_rims() -> void:
	for i in mini(_maps.size(), _painted.size()):
		if float(_painted[i]) <= 0.0 or _drop_on(i) >= 0:
			continue
		var map := _maps[i]
		for stretch: Vector2 in _facing_woods(map, Vector2i.UP):
			var from := floorf(stretch.x / RIM_COLUMN) * RIM_COLUMN
			var depths := PackedFloat32Array()
			var x := from
			while x < stretch.y:
				var n := _hash(Vector2i(floori(x / RIM_COLUMN), roundi(map.position.y) + 4111))
				var m := _hash(Vector2i(floori(x / (RIM_COLUMN * 3.0)), roundi(map.position.y) + 977))
				depths.append(RIM_MIN + 2.0 * floorf((0.55 * n + 0.45 * m) * ((RIM_MAX - RIM_MIN) / 2.0 + 1.0)))
				x += RIM_COLUMN
			if not depths.is_empty():
				_rims.append([from, map.position.y, depths])


## Which of the drops lies on map [param i], or -1.
func _drop_on(i: int) -> int:
	for d in _drops.size():
		if (_drops[d][0] as Rect2) == _maps[i]:
			return d
	return -1


## Lays a curtain of woods over each overlook drop that has an open edge (one
## facing the woods, which the camera can see past): as deep in from that
## edge as the woods may ever reach, given how far past it the view goes.
func _lay_curtains() -> void:
	var sides_of: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
	for d in _drops.size():
		var map: Rect2 = _drops[d][0]
		var box: Rect2 = _drops[d][1]
		var open := [0.0, 0.0, 0.0, 0.0]
		var spans: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
		var rect := Rect2()
		for k in 4:
			var side := sides_of[k]
			var touches := false
			var past := 0.0
			match side:
				Vector2i.UP:
					touches = box.position.y <= map.position.y + 8.0
					past = map.position.y - _rect.position.y
				Vector2i.RIGHT:
					touches = box.end.x >= map.end.x - 8.0
					past = _rect.end.x - map.end.x
				Vector2i.DOWN:
					touches = box.end.y >= map.end.y - 8.0
					past = _rect.end.y - map.end.y
				Vector2i.LEFT:
					touches = box.position.x <= map.position.x + 8.0
					past = map.position.x - _rect.position.x
			if not touches:
				continue
			var lo := box.position.x if side.y != 0 else box.position.y
			var hi := box.end.x if side.y != 0 else box.end.y
			if (_drops[d] as Array).size() > 5:
				lo = _drops[d][5][k].x
				hi = _drops[d][5][k].y
			# the longest stretch of the drop's edge that faces the woods
			var span := Vector2.ZERO
			for stretch: Vector2 in _facing_woods(map, side):
				var part := Vector2(maxf(stretch.x, lo), minf(stretch.y, hi))
				if part.y - part.x > span.y - span.x:
					span = part
			if span.y <= span.x or past <= 0.0:
				continue
			open[k] = 1.0
			spans[k] = span
			var depth := CURTAIN_K * past + CURTAIN_SOFT
			var strip: Rect2
			match side:
				Vector2i.UP: strip = Rect2(box.position.x, box.position.y, box.size.x, minf(depth, box.size.y))
				Vector2i.DOWN: strip = Rect2(box.position.x, maxf(box.end.y - depth, box.position.y), box.size.x, minf(depth, box.size.y))
				Vector2i.LEFT: strip = Rect2(box.position.x, box.position.y, minf(depth, box.size.x), box.size.y)
				_: strip = Rect2(maxf(box.end.x - depth, box.position.x), box.position.y, minf(depth, box.size.x), box.size.y)
			var near := Rect2(span.x - depth, strip.position.y, span.y - span.x + depth * 2.0, strip.size.y) if side.y != 0 \
					else Rect2(strip.position.x, span.x - depth, strip.size.x, span.y - span.x + depth * 2.0)
			strip = strip.intersection(near)
			rect = strip if not rect.has_area() else rect.merge(strip)
		if not rect.has_area():
			continue
		var layer := Node2D.new()
		layer.name = "Curtain%d" % d
		layer.z_index = BAND_Z
		layer.z_as_relative = false
		layer.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		var mat := ShaderMaterial.new()
		mat.shader = CURTAIN_SHADER
		var mask: Texture2D = _drops[d][2]
		mat.set_shader_parameter("mask", mask)
		mat.set_shader_parameter("mask_at", _drops[d][3])
		mat.set_shader_parameter("mask_size", _drops[d][4])
		mat.set_shader_parameter("map_rect", Vector4(map.position.x, map.position.y, map.size.x, map.size.y))
		mat.set_shader_parameter("soft", CURTAIN_SOFT)
		mat.set_shader_parameter("open_from_to", PackedVector2Array(spans))
		# where another map lies over this one's edge, the woods thin out
		# across the overlap, as the two grounds do
		var others: Array[Vector4] = []
		for other in _maps:
			if other != map and others.size() < 8:
				others.append(Vector4(other.position.x, other.position.y, other.end.x, other.end.y))
		mat.set_shader_parameter("other_count", others.size())
		while others.size() < 8:
			others.append(Vector4.ZERO)
		mat.set_shader_parameter("other", others)
		layer.material = mat
		var floor_rect := rect
		layer.draw.connect(func() -> void: layer.draw_texture_rect(_floor, floor_rect, true))
		add_child(layer)
		_curtains.append([layer, rect, open, d, [], spans, map])


## True if an overlook's curtain comes down over a map's edge at [param at].
func _curtained(at: Vector2) -> bool:
	for curtain: Array in _curtains:
		if (curtain[1] as Rect2).grow(8.0).has_point(at):
			return true
	return false


## Which curtain [param foot] stands on (its trees go there), or -1. Not too
## near the drop's inner edges, where the rim is: a tree standing there
## would show only its crown, over the far view.
func _on_curtain(foot: Vector2) -> int:
	for c in _curtains.size():
		var rect: Rect2 = _curtains[c][1]
		var map: Rect2 = _drops[_curtains[c][3]][0]
		var keep := rect
		if keep.position.x > map.position.x + 1.0:
			keep = keep.grow_side(SIDE_LEFT, -40.0)
		if keep.end.x < map.end.x - 1.0:
			keep = keep.grow_side(SIDE_RIGHT, -40.0)
		if keep.position.y > map.position.y + 1.0:
			keep = keep.grow_side(SIDE_TOP, -40.0)
		if keep.end.y < map.end.y - 1.0:
			keep = keep.grow_side(SIDE_BOTTOM, -56.0)
		if keep.has_point(foot):
			return c
	return -1


## How deep in the woods a tree on curtain [param c] stands: as far in from
## the curtain's nearest open edge as a tree past that edge stands out from
## it (so the woods are lit alike on both sides of the map's edge, not
## bright outside and dark over the drop along a ruled line), or the gap to
## another map if that is less.
func _curtain_gap(foot: Vector2, c: int) -> float:
	var map: Rect2 = _drops[_curtains[c][3]][0]
	var open: Array = _curtains[c][2]
	var spans: Array[Vector2] = _curtains[c][5]
	var edge := INF
	for k in 4:
		if float(open[k]) <= 0.0:
			continue
		var along := foot.x if k % 2 == 0 else foot.y
		var beside := maxf(maxf(spans[k].x - along, along - spans[k].y), 0.0)
		var off := [foot.y - map.position.y, map.end.x - foot.x, map.end.y - foot.y, foot.x - map.position.x][k] as float
		edge = minf(edge, Vector2(maxf(off, 0.0), beside).length())
	return minf(edge, _gap_beside(foot, map))


## How far in each curtain's woods reach now: CURTAIN_K times how far the
## view sees past each of its open edges (less how far off along the edge the
## stretch that faces the woods lies); and round the ends of that stretch, over
## the drop beside it, the same times how much of the stretch is in sight, so
## they never hang over an overlook that shows no woods to come from.
func _curtain_reach() -> void:
	for drawn: _Drawn in [_drawn, _last]:
		if drawn == null or drawn.curtains.is_empty() or not is_inside_tree():
			continue
		var viewport := get_viewport()
		var view := global_transform.affine_inverse() * (viewport.get_canvas_transform().affine_inverse() * viewport.get_visible_rect())
		view.position -= drawn.off
		for curtain: Array in drawn.curtains:
			var map: Rect2 = curtain[6]
			var open: Array = curtain[2]
			var spans: Array[Vector2] = curtain[5]
			var past := [map.position.y - view.position.y, view.end.x - map.end.x, view.end.y - map.end.y, map.position.x - view.position.x]
			var reach := Vector4.ZERO
			var round_end := Vector4.ZERO
			for k in 4:
				var from := view.position.x if k % 2 == 0 else view.position.y
				var to := view.end.x if k % 2 == 0 else view.end.y
				var beside := maxf(maxf(spans[k].x - to, from - spans[k].y), 0.0)
				reach[k] = float(open[k]) * CURTAIN_K * maxf(0.0, float(past[k]) - beside)
				round_end[k] = minf(reach[k], CURTAIN_K * maxf(0.0, minf(to, spans[k].y) - maxf(from, spans[k].x)))
			var mat := (curtain[0] as Node2D).material as ShaderMaterial
			mat.set_shader_parameter("reach", reach)
			mat.set_shader_parameter("round_end", round_end)


func _draw_floor() -> void:
	if not _rect.has_area():
		return
	_behind.draw_texture_rect(_floor, _area, true)


## Draws the woods' shade on the maps' ground.
func _paint_shade() -> void:
	RenderingServer.canvas_item_clear(_drawn.shade)
	var shade := SHADOW_ON_SNOW if _snowy else SHADOW
	var strength := SHADE_ON_SNOW if _snowy else 1.0
	for item: Array in _shade_rects:
		RenderingServer.canvas_item_add_rect(_drawn.shade, item[0], Color(shade, item[1] * strength))


## A steady pseudo-random number in [0, 1) for a grid cell, so the woods
## look the same every time.
static func _hash(cell: Vector2i) -> float:
	var h := (cell.x * 73856093) ^ (cell.y * 19349663)
	h = (h ^ (h >> 13)) * 1274126177
	return float(absi(h) % 10007) / 10007.0
