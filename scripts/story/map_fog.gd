extends Node
## What the park map knows: the fog of war over the Park map, the areas
## you've walked into, the stamps you've put down, and the one thing you're
## following (the tracked target, see Tracker).
##
## The Park map (ParkMap) starts as a plain parchment brochure: the shape of
## the land is there, faintly, and the rest fills in as you go, in two steps
## the way an explorer's map does. Country you've only seen (an area you've
## walked into, the road past a car window, the view from a lookout) is
## SKETCHED: drawn in brown ink. Ground you've walked (WALK_RADIUS around
## you) is WALKED: inked in full color. Each new area sketches its whole
## outline (regions.json "corners"), a drive or a long trail sketches a thin
## ribbon along the road, and a high lookout or a vista (survey) sketches the
## country all around it and colors the ground near, the way a tower does
## in an open-world game. The first time you reach an outdoor area its name
## comes up across the screen (HUD.show_arrival), with how many of that
## part of the park's areas you've walked (tally).
##
## Reading a trail sign (SignPlate) puts the places it points to on the map
## by name (hear_of), before you've been. Wayfinding.SECRET places never
## are, and never count in a tally.
##
## The map shows what's new since you last opened it inking in (MapFogLayer):
## shown_state() is the map as it was then, mark_shown() catches it up.
##
## Cells are one byte per pixel of res://assets/map/park_map.png (about
## 330 m), saved packed. A save from before the fog has its map cleared
## around the areas it had already discovered (seed_from_discoveries); a save
## from before the December 2026 geography rebuilds (no "fog_v") has its
## areas moved to where they are now (_migrate).
##
## Area positions and exits come from res://data/park/regions.json, written
## by tools/map/list_regions.tscn. An area missing from it is still recorded
## when you visit it.

signal changed
## The first time an outdoor area is walked into: {id, name, hub, subtitle}.
signal first_visit(info: Dictionary)
signal tracked_changed
## A high lookout or a vista filled in the country around it: {title, cells}.
signal surveyed(info: Dictionary)
## Places first put on the map by name from a trail sign: [region ids].
signal heard(ids: Array)

const REGIONS_DATA := "res://data/park/regions.json"
## The Park map picture the fog covers, pixel for pixel.
const SIZE := Vector2i(200, 256)
const WALK_RADIUS := 600.0
const ARRIVE_RADIUS := 800.0
const LOOKOUT_RADIUS := 6500.0
const ROAD_RADIUS := 300.0
## Areas further apart than this (meters) were reached by a trip, not a
## step across a seam: the road between them is cleared too.
const TRIP_GAP := 1600.0
## Seconds between looks at where the player is.
const POLL := 0.25
const MAX_STAMPS := 24
## The stamps you can put on the map, in the picker's order.
const STAMPS := ["star", "tent", "fish", "flower", "climb"]
const STAMP_NAMES := {"star": "Star", "tent": "Campsite", "fish": "Fishing spot", "flower": "Wildflowers", "climb": "Climb"}
## What a map pixel is: never seen, walked (full color), or only sketched.
const UNSEEN := 0
const WALKED := 1
const SKETCHED := 2
## A lookout colors the ground this much of the way out (the rest it sketches).
const SURVEY_WALKED := 0.3
## How far past its own outline (map pixels) an area's sketch spreads.
const AREA_MARGIN := 0.75
## Saves are moved onto the current geography up to this version.
const FOG_VERSION := 2

## One byte per map pixel: UNSEEN, WALKED or SKETCHED.
var _seen := PackedByteArray()
## The map as it was last shown (MapFogLayer inks in what changed since).
var _shown := PackedByteArray()
## Areas known by name from trail signs, not yet walked: id -> true.
var heard_of: Dictionary = {}
var _shown_version := 0
## Outdoor areas walked into: id -> {name, hub, lonlat: [lon, lat]}.
var visited: Dictionary = {}
## Stamps on the map: {kind, lonlat: [lon, lat]}.
var stamps: Array[Dictionary] = []
## What the Tracker points at, or {}: {kind ("stamp", "area", "hub",
## "quest", "trailhead"), id, label, lonlat: [lon, lat], region (may be "")}.
var tracked: Dictionary = {}
## Goes up each time more of the map is seen, so the map knows to redraw.
var version := 0
## False while a test or a tool wants the fog left alone.
var watching := true

## id -> {id, name, hub, indoors, lonlat, exits, exit_points}, from REGIONS_DATA.
var _regions: Dictionary = {}
var _wait := 0.0
var _last_region := ""
var _last_lonlat := Vector2.INF
var _seed_pending := false


func _ready() -> void:
	add_to_group("persist")
	_seen.resize(SIZE.x * SIZE.y)
	_shown.resize(SIZE.x * SIZE.y)
	_load_regions()
	# a followed quest moves on with its steps, and is let go once it's done
	QuestLog.changed.connect(refresh_tracked)


func start_new_game() -> void:
	_seen.fill(0)
	_shown.fill(0)
	visited.clear()
	heard_of.clear()
	stamps.clear()
	tracked = {}
	_last_region = ""
	_last_lonlat = Vector2.INF
	_seed_pending = false
	version += 1
	changed.emit()
	tracked_changed.emit()


# ---------------------------------------------------------------- the fog

## Is the map pixel [param cell] seen (sketched or walked)?
func is_seen(cell: Vector2i) -> bool:
	return cell_state(cell) != UNSEEN


## UNSEEN, WALKED or SKETCHED for the map pixel [param cell].
func cell_state(cell: Vector2i) -> int:
	if cell.x < 0 or cell.y < 0 or cell.x >= SIZE.x or cell.y >= SIZE.y:
		return UNSEEN
	return _seen[cell.y * SIZE.x + cell.x]


## Is this longitude/latitude on the seen part of the map?
func is_seen_at(lonlat: Vector2) -> bool:
	return is_seen(Vector2i(to_cell(lonlat).floor()))


## Is this longitude/latitude on ground you've walked (full color)?
func is_walked_at(lonlat: Vector2) -> bool:
	return cell_state(Vector2i(to_cell(lonlat).floor())) == WALKED


## How much of the park map is seen (sketched or walked), 0..1.
func seen_fraction() -> float:
	return float(_seen.size() - _seen.count(UNSEEN)) / float(_seen.size())


## How much of the park map is walked, 0..1.
func walked_fraction() -> float:
	return float(_seen.count(WALKED)) / float(_seen.size())


## The map now, one byte per pixel: UNSEEN, WALKED or SKETCHED.
func map_state() -> PackedByteArray:
	return _seen


## The map as it was last shown, one byte per pixel like the fog itself.
func shown_state() -> PackedByteArray:
	return _shown


## Is there anything new on the map since it was last shown?
func has_fresh() -> bool:
	return _shown_version != version and fresh_count() > 0


## Map pixels that changed since the map was last shown.
func fresh_count() -> int:
	var n := 0
	for i in _seen.size():
		if _seen[i] != _shown[i]:
			n += 1
	return n


## The map has shown everything there is to see now.
func mark_shown() -> void:
	_shown = _seen.duplicate()
	_shown_version = version


## The map pixel (fractional) for a longitude/latitude.
static func to_cell(lonlat: Vector2) -> Vector2:
	return ParkAtlas.geo_to_map(lonlat, Vector2(SIZE))


## Meters one map pixel covers, east-west and north-south (about 330 m).
static func meters_per_cell() -> Vector2:
	var mpd := ParkAtlas.meters_per_degree((ParkAtlas.MAP_NORTH + ParkAtlas.MAP_SOUTH) / 2.0)
	return Vector2((ParkAtlas.MAP_EAST - ParkAtlas.MAP_WEST) * mpd.x / SIZE.x,
		(ParkAtlas.MAP_NORTH - ParkAtlas.MAP_SOUTH) * mpd.y / SIZE.y)


## Clears the map within [param radius_m] meters of [param lonlat]
## (longitude, latitude), WALKED (full color) or only SKETCHED. Returns how
## many map pixels it filled in.
func reveal(lonlat: Vector2, radius_m: float, state := WALKED) -> int:
	var fresh := _clear_circle(lonlat, radius_m, state)
	if fresh > 0:
		version += 1
		changed.emit()
	return fresh


## Sketches the country within [param radius_m] of [param lonlat].
func sketch(lonlat: Vector2, radius_m: float) -> int:
	return reveal(lonlat, radius_m, SKETCHED)


## A lookout or a vista at [param lonlat] called [param title]: sketches
## the country [param radius_m] around and colors the nearer part, and
## says so (surveyed). Returns the map pixels filled in.
func survey(lonlat: Vector2, radius_m: float, title := "") -> int:
	var fresh := _clear_circle(lonlat, radius_m, SKETCHED)
	fresh += _clear_circle(lonlat, radius_m * SURVEY_WALKED, WALKED)
	if fresh > 0:
		version += 1
		changed.emit()
		surveyed.emit({"title": title, "cells": fresh})
	return fresh


## Sketches area [param id]'s whole outline (regions.json "corners").
## Returns the map pixels filled in.
func sketch_area(id: String) -> int:
	var fresh := _fill_area(id, SKETCHED)
	if fresh > 0:
		version += 1
		changed.emit()
	return fresh


## An area's outline on the map (map pixels, fractional): its corners'
## quad with the corners rounded off, or empty when regions.json has none.
func area_outline(id: String) -> PackedVector2Array:
	var corners: Array = _regions.get(id, {}).get("corners", [])
	if corners.size() != 4:
		return PackedVector2Array()
	var q: Array[Vector2] = []
	for c in corners:
		q.append(to_cell(_v2(c)))
	var out := PackedVector2Array()
	# a superellipse through the quad: square-ish, with the corners cut, so
	# a long thin area reads as a place and not a box
	for i in 24:
		var t := TAU * i / 24.0
		var cx := cos(t)
		var sy := sin(t)
		var u := 0.5 + 0.5 * signf(cx) * pow(absf(cx), 0.6)
		var v := 0.5 + 0.5 * signf(sy) * pow(absf(sy), 0.6)
		var top := q[0].lerp(q[1], u)
		var bottom := q[3].lerp(q[2], u)
		out.append(top.lerp(bottom, v))
	return out


func _fill_area(id: String, state: int) -> int:
	var outline := area_outline(id)
	if outline.is_empty():
		var at := region_lonlat(id)
		return 0 if at == Vector2.INF else _clear_circle(at, ARRIVE_RADIUS, state)
	# grown a little, so even a small area shows as more than a dot
	var middle := Vector2.ZERO
	for p in outline:
		middle += p
	middle /= outline.size()
	var grown := PackedVector2Array()
	for p in outline:
		grown.append(p + (p - middle).normalized() * AREA_MARGIN)
	var box := Rect2(grown[0], Vector2.ZERO)
	for p in grown:
		box = box.expand(p)
	var fresh := 0
	for y in range(maxi(0, floori(box.position.y)), mini(SIZE.y, ceili(box.end.y) + 1)):
		for x in range(maxi(0, floori(box.position.x)), mini(SIZE.x, ceili(box.end.x) + 1)):
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), grown):
				fresh += _set_cell(y * SIZE.x + x, state)
	var c := Vector2i(middle.floor())
	if c.x >= 0 and c.y >= 0 and c.x < SIZE.x and c.y < SIZE.y:
		fresh += _set_cell(c.y * SIZE.x + c.x, state)
	return fresh


## Marks one map pixel; walked never goes back to sketched. Returns 1 if it
## changed.
func _set_cell(i: int, state: int) -> int:
	var now := _seen[i]
	if now == state or now == WALKED or (state == UNSEEN):
		return 0
	_seen[i] = state
	return 1


## Clears a ribbon [param radius_m] meters either side of a line of
## longitude/latitude points.
func reveal_path(lonlats: PackedVector2Array, radius_m: float, state := WALKED) -> int:
	var fresh := 0
	var step := meters_per_cell().x * 0.5
	for i in range(1, lonlats.size()):
		var a := lonlats[i - 1]
		var b := lonlats[i]
		var steps := maxi(1, ceili(Wayfinding.meters_between(a, b).length() / step))
		for s in steps + 1:
			fresh += _clear_circle(a.lerp(b, float(s) / steps), radius_m, state)
	if fresh > 0:
		version += 1
		changed.emit()
	return fresh


func _clear_circle(lonlat: Vector2, radius_m: float, state := WALKED) -> int:
	var c := to_cell(lonlat)
	var per := meters_per_cell()
	var r := Vector2(radius_m / per.x, radius_m / per.y)
	var fresh := 0
	for y in range(floori(c.y - r.y), ceili(c.y + r.y) + 1):
		if y < 0 or y >= SIZE.y:
			continue
		for x in range(floori(c.x - r.x), ceili(c.x + r.x) + 1):
			if x < 0 or x >= SIZE.x:
				continue
			var d := (Vector2(x + 0.5, y + 0.5) - c) / r
			# always the pixel underfoot, however small the circle
			if d.length_squared() <= 1.0 or (x == floori(c.x) and y == floori(c.y)):
				fresh += _set_cell(y * SIZE.x + x, state)
	return fresh


## The fog as a picture over [param base] (the park map's own image), for
## the map state [param state] (default: now; see shown_state):
## - never seen: plain parchment with a faint print of the land and light
##   hatching, its edge toasted dark like a burnt hole in the paper;
## - sketched: the land drawn in brown ink, shaded by how dark it is;
## - walked: clear, the map's full color, dithered into the sketch at its
##   edge.
func fog_image(base: Image, state := PackedByteArray()) -> Image:
	var w := SIZE.x
	var h := SIZE.y
	var seen := state if state.size() == w * h else _seen
	var out := PackedByteArray()
	out.resize(w * h * 4)
	var paper := Color("d9c49a")
	var hatch := Color("c4ab7c")
	var ink := Color("8a6f4a")
	var rim := Color("5e3f22")
	var toast := Color("b8996a")
	var sketch_dark := Color(0.627, 0.502, 0.353)
	var sketch_light := Color(0.925, 0.863, 0.710)
	var pen := Color(0.290, 0.184, 0.102)
	var has_base := base != null and base.get_width() == w and base.get_height() == h
	var lum := PackedFloat32Array()
	lum.resize(w * h)
	if has_base:
		var conv := base.duplicate() as Image
		if conv.get_format() != Image.FORMAT_RGBA8:
			conv.convert(Image.FORMAT_RGBA8)
		var bytes := conv.get_data()
		for i in w * h:
			lum[i] = (0.2126 * bytes[i * 4] + 0.7152 * bytes[i * 4 + 1] + 0.0722 * bytes[i * 4 + 2]) / 255.0
	else:
		lum.fill(0.7)
	# how far (map pixels, up to 2) each unseen pixel is from seen country,
	# and each sketched one from walked ground
	var to_seen := _near(seen, w, h, false)
	var to_walked := _near(seen, w, h, true)
	for y in h:
		for x in w:
			var idx := y * w + x
			var v := seen[idx]
			var oi := idx * 4
			var col: Color
			var alpha := 1.0
			if v == WALKED:
				out[oi + 3] = 0
				continue
			elif v == SKETCHED:
				# pen and wash: a sepia wash by how dark the land is, inked
				# lines where it changes, hatching in the shade
				var t := clampf((lum[idx] - 0.2) / 0.6, 0.0, 1.0)
				t = t * t * (3.0 - 2.0 * t)
				col = sketch_dark.lerp(sketch_light, t).lerp(base.get_pixel(x, y) if has_base else sketch_light, 0.18)
				var edge := 0.0
				for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var n := clampi(y + o.y, 0, h - 1) * w + clampi(x + o.x, 0, w - 1)
					edge = maxf(edge, lum[idx] - lum[n])
				if edge > 0.09:
					col = col.lerp(pen, 0.7)
				elif t < 0.35 and (x + y) % 3 == 0:
					col = col.lerp(pen, 0.35)
				if to_walked[idx] == 1:
					# where the walked color begins: half and half, dithered
					if ((x + y) & 1) == 0:
						out[oi + 3] = 0
						continue
					alpha = 0.75
			else:
				var t := clampf(0.55 - lum[idx], 0.0, 0.55) * 0.55
				col = paper.lerp(ink, t)
				if (x + 2 * y) % 6 == 0:
					col = col.lerp(hatch, 0.6)
				var d := to_seen[idx]
				if d == 1:
					col = col.lerp(rim, 0.62)
				elif d == 2:
					col = col.lerp(toast, 0.5)
			out[oi] = clampi(roundi(col.r * 255.0), 0, 255)
			out[oi + 1] = clampi(roundi(col.g * 255.0), 0, 255)
			out[oi + 2] = clampi(roundi(col.b * 255.0), 0, 255)
			out[oi + 3] = roundi(alpha * 255.0)
	return Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, out)


## For each map pixel: 0 where it's seen (only walked, with
## [param walked]), else 1 or 2 if that is one or two pixels away (8 ways
## round), else 3. MapFogLayer's shader works the same out on the GPU.
static func _near(seen: PackedByteArray, w: int, h: int, walked: bool) -> PackedByteArray:
	var d := PackedByteArray()
	d.resize(w * h)
	d.fill(3)
	var front := PackedInt32Array()
	for i in w * h:
		if (seen[i] == WALKED) if walked else (seen[i] != UNSEEN):
			d[i] = 0
			front.append(i)
	for step in [1, 2]:
		var next := PackedInt32Array()
		for i in front:
			var x := i % w
			var y := i / w
			for oy in [-1, 0, 1]:
				var yy: int = y + oy
				if yy < 0 or yy >= h:
					continue
				for ox in [-1, 0, 1]:
					var xx: int = x + ox
					if xx < 0 or xx >= w:
						continue
					var j := yy * w + xx
					if d[j] == 3:
						d[j] = step
						next.append(j)
		front = next
	return d


func _seen_near(x: int, y: int) -> bool:
	var idx := y * SIZE.x + x
	return (x > 0 and _seen[idx - 1] != 0) or (x < SIZE.x - 1 and _seen[idx + 1] != 0) \
		or (y > 0 and _seen[idx - SIZE.x] != 0) or (y < SIZE.y - 1 and _seen[idx + SIZE.x] != 0)


# ---------------------------------------------------------------- walking about

func _process(delta: float) -> void:
	if _seed_pending:
		_seed_pending = false
		seed_from_discoveries()
	if not watching:
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = POLL
	var world := get_tree().get_first_node_in_group("world")
	if world == null or not bool(world.get("_started")):
		return
	var region: Region = world.get("region")
	var player: Node2D = world.get("player")
	if region == null or player == null or region.indoors or not region.is_inside_tree():
		return
	walk(region, region.to_local(player.global_position))


## The player is at [param at] (pixels) in [param region]: clears the map
## around them, and handles arriving somewhere new. Called by _process; tests
## call it directly.
func walk(region: Region, at: Vector2) -> void:
	var here := Wayfinding.lonlat_of(region, at)
	if region.region_id != _last_region:
		_arrive(region, here)
	_last_lonlat = here
	reveal(here, WALK_RADIUS)


func _arrive(region: Region, here: Vector2) -> void:
	var id := region.region_id
	var middle := Wayfinding.lonlat_of(region, region.get_bounds().get_center())
	# where regions.json puts it (an area named for a real spot is pinned there)
	if _regions.has(id):
		middle = _v2(_regions[id].lonlat)
	# a drive or a long trail: the road there is sketched in
	if _last_lonlat != Vector2.INF and Wayfinding.meters_between(_last_lonlat, here).length() > TRIP_GAP:
		reveal_path(TripRoute.route_lonlats({"from": _last_lonlat, "to": here, "from_region": _last_region, "to_region": id}), ROAD_RADIUS, SKETCHED)
	_last_region = id
	sketch_area(id)
	if id in Discoveries.VIEWPOINTS:
		if survey(middle, LOOKOUT_RADIUS, region.display_name) > 0:
			_say("Map updated: the country around %s." % region.display_name)
	if visited.has(id):
		return
	visited[id] = {"name": region.display_name, "hub": region.hub_id, "lonlat": [middle.x, middle.y]}
	heard_of.erase(id)
	var info := {"id": id, "name": region.display_name, "hub": region.hub_id, "subtitle": subtitle_for(region.region_id, region.hub_id), "tally": tally_line(id)}
	first_visit.emit(info)
	var hud := get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("show_arrival"):
		# Keep routine progress on the map. Finishing a whole area merits a note.
		var progress := tally(region.hub_id)
		var completed := progress.y > 0 and progress.x == progress.y
		hud.show_arrival(info.name, info.subtitle, info.tally if completed else "")
	changed.emit()


func _say(text: String) -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("show_message"):
		hud.show_message(text)


## The line under an area's name on arrival: its part of the park, or for
## the hub's own area, the hub's tagline.
static func subtitle_for(region_id: String, hub_id: String) -> String:
	var hub := Park.get_hub(hub_id)
	if hub == null:
		return ""
	if hub.id == region_id:
		return "%s. %s" % [hub.get_elevation_text(), hub.tagline.trim_suffix(".")]
	return hub.display_name


## A save from before the fog: clears the map around every area it had
## already discovered, so returning players don't open a blank map.
func seed_from_discoveries() -> void:
	for entry: Dictionary in Discoveries.places():
		if not Discoveries.is_found(entry.key) or entry.name != region_name(entry.region):
			continue
		var data: Dictionary = _regions.get(entry.region, {})
		if data.is_empty() or visited.has(entry.region):
			continue
		var at := _v2(data.lonlat)
		visited[entry.region] = {"name": data.name, "hub": data.hub, "lonlat": data.lonlat}
		_fill_area(entry.region, SKETCHED)
		_clear_circle(at, ARRIVE_RADIUS)
		if entry.region in Discoveries.VIEWPOINTS:
			_clear_circle(at, LOOKOUT_RADIUS, SKETCHED)
			_clear_circle(at, LOOKOUT_RADIUS * SURVEY_WALKED)
	version += 1
	mark_shown()
	changed.emit()


## A save from before the December 2026 geography rebuilds: areas were moved
## (Tenaya Lake turned north-up, Tioga Road and the high camps redrawn), so
## the areas it had walked are put where they are now, their outlines
## sketched and their middles colored; areas that are gone are let go.
func _migrate() -> void:
	if _regions.is_empty():
		return
	for id: String in visited.keys():
		var data: Dictionary = _regions.get(id, {})
		if data.is_empty():
			visited.erase(id)
			continue
		visited[id].lonlat = data.lonlat
		visited[id].name = data.name
		_fill_area(id, SKETCHED)
		_clear_circle(_v2(data.lonlat), ARRIVE_RADIUS)
		if id in Discoveries.VIEWPOINTS:
			_clear_circle(_v2(data.lonlat), LOOKOUT_RADIUS * SURVEY_WALKED)
	if tracked.get("kind", "") in ["area", "hub"] and _regions.has(str(tracked.get("id", ""))):
		tracked.lonlat = _regions[str(tracked.id)].lonlat


# ---------------------------------------------------------------- areas

## The area's data from regions.json, or {}.
func region_data(id: String) -> Dictionary:
	return _regions.get(id, {})


## Every area in regions.json: id -> its data.
func regions() -> Dictionary:
	return _regions


func region_name(id: String) -> String:
	return str(_regions.get(id, {}).get("name", visited.get(id, {}).get("name", "")))


## An area's middle (longitude/latitude): from regions.json (where it is
## now), else where you saw it, else Vector2.INF.
func region_lonlat(id: String) -> Vector2:
	if _regions.has(id):
		return _v2(_regions[id].lonlat)
	if visited.has(id):
		return _v2(visited[id].lonlat)
	return Vector2.INF


# ---------------------------------------------------------------- names and tallies

## Can area [param id] be put on the map by name before you've been? Not
## indoors, not a secret (Wayfinding.SECRET), and only areas regions.json knows.
func can_hear_of(id: String) -> bool:
	var data: Dictionary = _regions.get(id, {})
	return not data.is_empty() and not bool(data.get("indoors", false)) and not id in Wayfinding.SECRET


## A trail sign names [param ids]: each you haven't walked goes on the map
## by name. Returns the ones that are new to the map (heard says so too).
func hear_of(ids: Array) -> Array:
	var fresh: Array = []
	for value in ids:
		var id := str(value)
		if id in fresh or visited.has(id) or heard_of.has(id) or not can_hear_of(id):
			continue
		heard_of[id] = true
		fresh.append(id)
	if not fresh.is_empty():
		heard.emit(fresh)
		changed.emit()
	return fresh


## The areas that count toward [param hub_id]'s tally (every hub with ""):
## outdoors, not secret.
func tally_areas(hub_id := "") -> PackedStringArray:
	var out := PackedStringArray()
	for id: String in _regions:
		var data: Dictionary = _regions[id]
		if bool(data.get("indoors", false)) or id in Wayfinding.SECRET:
			continue
		if hub_id == "" or str(data.get("hub", "")) == hub_id:
			out.append(id)
	return out


## [walked, of] areas of [param hub_id] (the whole park with "").
func tally(hub_id := "") -> Vector2i:
	var areas := tally_areas(hub_id)
	var walked := 0
	for id in areas:
		if visited.has(id):
			walked += 1
	return Vector2i(walked, areas.size())


## The line under a new area's name: "Area 3 of 9 in Tuolumne Meadows",
## or that it's the last, or "" for an area that doesn't count.
func tally_line(id: String) -> String:
	var hub_id := str(_regions.get(id, {}).get("hub", ""))
	if hub_id == "" or not id in tally_areas(hub_id):
		return ""
	var count := tally(hub_id)
	var hub := Park.get_hub(hub_id)
	var where := hub.display_name if hub else "this part of the park"
	if count.x >= count.y:
		return "Every area of %s explored" % where
	return "Area %d of %d in %s" % [count.x, count.y, where]


func _load_regions() -> void:
	if not FileAccess.file_exists(REGIONS_DATA):
		push_warning("No region list yet. Run tools/map/list_regions.tscn to build %s." % REGIONS_DATA)
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(REGIONS_DATA))
	if typeof(data) != TYPE_DICTIONARY:
		push_error("Could not read %s" % REGIONS_DATA)
		return
	for entry: Dictionary in data.get("regions", []):
		_regions[str(entry.id)] = entry


static func _v2(pair) -> Vector2:
	if pair is Vector2:
		return pair
	return Vector2(float(pair[0]), float(pair[1]))


# ---------------------------------------------------------------- stamps and tracking

## Puts a stamp of [param kind] at [param lonlat]. Returns false when the
## map is full (MAX_STAMPS) or the kind is unknown.
func add_stamp(kind: String, lonlat: Vector2) -> bool:
	if not kind in STAMPS or stamps.size() >= MAX_STAMPS:
		return false
	stamps.append({"kind": kind, "lonlat": [lonlat.x, lonlat.y]})
	changed.emit()
	return true


func remove_stamp(index: int) -> void:
	if index < 0 or index >= stamps.size():
		return
	var stamp := stamps[index]
	stamps.remove_at(index)
	if tracked.get("kind", "") == "stamp" and _v2(tracked.lonlat) == _v2(stamp.lonlat):
		untrack()
	changed.emit()


## Follows [param target] ({kind, id, label, lonlat, region}); following the
## same thing again stops following it. Returns true if it's tracked now.
func track(target: Dictionary) -> bool:
	if is_tracked(target):
		untrack()
		return false
	tracked = target.duplicate()
	if tracked.lonlat is Vector2:
		tracked.lonlat = [tracked.lonlat.x, tracked.lonlat.y]
	tracked_changed.emit()
	return true


func untrack() -> void:
	if tracked.is_empty():
		return
	tracked = {}
	tracked_changed.emit()


func is_tracked(target: Dictionary) -> bool:
	if tracked.is_empty() or target.get("kind", "") != tracked.get("kind", ""):
		return false
	if target.get("kind", "") == "stamp":
		return _v2(target.lonlat).is_equal_approx(_v2(tracked.lonlat))
	return str(target.get("id", "")) == str(tracked.get("id", ""))


## A followed quest moves on: its next step may be somewhere else. Once it's
## done, a main story quest hands over to the story's next step, so you can
## follow the story all the way; any other finished quest stops being
## followed.
func refresh_tracked() -> void:
	if tracked.get("kind", "") != "quest":
		return
	var quest := QuestLog.get_quest(str(tracked.id))
	if quest and QuestLog.active.has(quest.id):
		var target := QuestTarget.for_quest(quest)
		var at := region_lonlat(str(target.get("region", "")))
		if at != Vector2.INF:
			tracked.region = target.region
			tracked.lonlat = [at.x, at.y]
		return
	if quest and quest.main_line:
		var next := QuestTarget.current()
		var at := region_lonlat(str(next.get("region", "")))
		if not next.is_empty() and str(next.get("what", "")) == "main" and next.quest != quest and at != Vector2.INF:
			tracked = {"kind": "quest", "id": next.quest.id, "label": next.quest.title, "lonlat": [at.x, at.y], "region": str(next.region)}
			tracked_changed.emit()
			return
	untrack()


# ---------------------------------------------------------------- saving

func save_data() -> Dictionary:
	return {
		"seen": Marshalls.raw_to_base64(_seen.compress(FileAccess.COMPRESSION_DEFLATE)),
		"visited": visited.duplicate(true),
		"heard_of": heard_of.keys(),
		"fog_v": FOG_VERSION,
		"stamps": stamps.duplicate(true),
		"tracked": tracked.duplicate(true),
	}


func load_data(data: Dictionary) -> void:
	_seen.fill(0)
	var packed := str(data.get("seen", ""))
	if packed != "":
		var raw := Marshalls.base64_to_raw(packed).decompress(SIZE.x * SIZE.y, FileAccess.COMPRESSION_DEFLATE)
		if raw.size() == _seen.size():
			_seen = raw
	visited = (data.get("visited", {}) as Dictionary).duplicate(true)
	heard_of.clear()
	for id in data.get("heard_of", []):
		if can_hear_of(str(id)) and not visited.has(str(id)):
			heard_of[str(id)] = true
	stamps.clear()
	for stamp in data.get("stamps", []):
		if stamp is Dictionary and str(stamp.get("kind", "")) in STAMPS:
			stamps.append(stamp.duplicate(true))
	tracked = (data.get("tracked", {}) as Dictionary).duplicate(true)
	_last_region = ""
	_last_lonlat = Vector2.INF
	if packed != "" and int(data.get("fog_v", 1)) < FOG_VERSION:
		_migrate()
	# a save from before the fog: clear around what it had found, once
	# Discoveries has loaded too
	_seed_pending = packed == ""
	version += 1
	# nothing to ink in on opening the map: this is the map as it was saved
	mark_shown()
	changed.emit()
	tracked_changed.emit()
