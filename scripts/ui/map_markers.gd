class_name MapMarkers
extends RefCounted
## The park map's places, as an open-world map marks them: one round badge per
## kind of place you know (a colour and a cream glyph, drawn as one set by
## tools/map/marker_icons.py into assets/map/markers.png), a gold check on the
## ones you've done, a legend that names every kind, and filters to show or
## hide each kind (MapLegend, the [L] panel). Badges never pile up into a
## blot: the closer views show more kinds, a badge whose spot is taken moves
## a little aside with a line back to it, and where there's no room badges
## gather under the most important one with a count, which [E] zooms into.
##
## Only what you know is marked: places in areas you've walked (or whose door
## you've walked past), trailheads you've found, a vista once you've stood in
## its area, every climb once you have the guidebook, an old blaze once you've
## looked at it (Blazes). Hidden finds never are,
## and Crow's Camp isn't on any list here. Where the places stand comes from
## data/park/map_markers.json (tools/map/place_map_markers.tscn), vistas.json,
## trailheads.json and the High Sierra Camps' files.

const DATA := "res://data/park/map_markers.json"
const ICONS: Texture2D = preload("res://assets/map/markers.png")
const FILTERS := "user://map_filters.cfg"
## A badge and its cell in ICONS.
const BADGE := 11
const CELL := 12
## Badges whose middles are closer than this (screen px) would touch.
const GATHER := 12.0

## Every kind of place, most important first (a gathered badge shows the
## first). "icon" is its column in ICONS, or -1 for kinds drawn otherwise;
## "zoom" is how close in the map must be before it shows, so the whole park
## shows where to go and the closer views what's there, as open-world maps
## do. "on": false starts hidden until ticked in the legend (the Valley's
## shuttle stops are on its own Area map anyway).
const KINDS := [
	{"kind": "giver", "name": "New quests", "icon": 0, "zoom": 1},
	{"kind": "home", "name": "Your cabin", "icon": 1, "zoom": 1},
	{"kind": "camp", "name": "Camps", "icon": 2, "zoom": 1},
	{"kind": "vista", "name": "Vistas", "icon": 7, "zoom": 1},
	{"kind": "trailhead", "name": "Trailheads", "icon": 3, "zoom": 1},
	{"kind": "parking", "name": "Parking", "icon": 4, "zoom": 2},
	{"kind": "climb", "name": "Climbs", "icon": 6, "zoom": 3},
	{"kind": "shop", "name": "Shops", "icon": 8, "zoom": 3},
	{"kind": "bikes", "name": "Bike Share racks", "icon": 10, "zoom": 3},
	{"kind": "blaze", "name": "Old blazes", "icon": 9, "zoom": 2},
	{"kind": "shuttle", "name": "Shuttle stops", "icon": 5, "zoom": 4, "on": false},
	{"kind": "stamp", "name": "Your stamps", "icon": -1, "zoom": 1},
	{"kind": "area", "name": "Areas walked", "icon": -1, "zoom": 1},
]
## Rows of the legend that can't be hidden: the story's flags and you.
const ALWAYS := [
	{"kind": "quest", "name": "The story's next step"},
	{"kind": "you", "name": "You are here"},
]

const INK := Color("2a1b14")
const GOLD := Color("f1cf6a")
const CREAM := Color("f5eee0")

## kind -> false when hidden. Kept between games, like a setting.
static var shown: Dictionary = {}
static var _loaded := false
static var _places: Array = []
static var _read := false


## Whether the map shows [param kind].
static func is_shown(kind: String) -> bool:
	_load_filters()
	return bool(shown.get(kind, _default_on(kind)))


static func _default_on(kind: String) -> bool:
	for entry: Dictionary in KINDS:
		if entry.kind == kind:
			return bool(entry.get("on", true))
	return true


## Shows or hides [param kind], and remembers it.
static func set_shown(kind: String, on: bool) -> void:
	_load_filters()
	shown[kind] = on
	var file := ConfigFile.new()
	for key: String in shown:
		file.set_value("shown", key, shown[key])
	file.save(FILTERS)


## Shows every kind again.
static func show_all() -> void:
	for entry: Dictionary in KINDS:
		set_shown(entry.kind, true)


static func _load_filters() -> void:
	if _loaded:
		return
	_loaded = true
	var file := ConfigFile.new()
	if file.load(FILTERS) == OK and file.has_section("shown"):
		for key in file.get_section_keys("shown"):
			shown[key] = bool(file.get_value("shown", key, true))


static func kind_name(kind: String) -> String:
	for entry: Dictionary in KINDS + ALWAYS:
		if entry.kind == kind:
			return entry.name
	return kind


## How close in the map must be for [param kind] to show.
static func zoom_of(kind: String) -> int:
	for entry: Dictionary in KINDS:
		if entry.kind == kind:
			return int(entry.zoom)
	return 1


static func icon_of(kind: String) -> int:
	for entry: Dictionary in KINDS:
		if entry.kind == kind:
			return int(entry.icon)
	return -1


static func rank_of(kind: String) -> int:
	for i in KINDS.size():
		if KINDS[i].kind == kind:
			return i
	return KINDS.size()


# ------------------------------------------------------------------ what's known

## The places the player knows, as map markers: {"kind", "id", "label",
## "lonlat", "region", "done", "note"}. Filters aren't applied here (the
## legend counts what's hidden too).
static func collect() -> Array[Dictionary]:
	_read_places()
	var out: Array[Dictionary] = []
	var guidebook := QuestLog.has_guidebook()
	var climbs_done := {}
	for place: Dictionary in _places:
		match str(place.kind):
			"climb":
				if climbs_done.has(place.id) or not (guidebook or _walked(place)):
					continue
				climbs_done[place.id] = true
				out.append(_marker("climb", place, QuestLog.has_climbed(str(place.id))))
			"shop", "shuttle", "bikes":
				if _walked(place) and int(place.get("season", GameClock.season)) == GameClock.season:
					out.append(_marker(str(place.kind), place, false))
	out.append_array(_givers())
	out.append_array(_trailheads())
	out.append_array(_high_camps(out))
	out.append_array(_vistas())
	out.append_array(_blazes())
	return out


static func _marker(kind: String, place: Dictionary, done: bool) -> Dictionary:
	var out := {"kind": kind, "id": str(place.id), "label": str(place.name), "lonlat": _v2(place.lonlat),
			"region": str(place.region), "done": done}
	for words: String in ["sub", "about"]: # its own words under its name, if it has any
		if place.has(words):
			out[words] = str(place[words])
	return out


## Whether you've walked the place's area, or the outdoor area its door is in.
static func _walked(place: Dictionary) -> bool:
	return MapFog.visited.has(str(place.region)) or MapFog.visited.has(str(place.get("parent", "")))


## Everyone with a new quest for you, where they stand, once you've walked
## there. (A quest you're on has the story's flag instead.)
static func _givers() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var done := {}
	for place: Dictionary in _places:
		if place.kind != "person" or done.has(place.id):
			continue
		var id := str(place.id)
		var here := QuestTarget.region_of(id)
		# (a gravestone can stand just outside the room its person kept to)
		if here != "" and here != str(place.region) and not (Memorials.is_gone(id) and here == str(place.get("parent", ""))):
			continue
		done[id] = true
		if not _walked(place):
			continue
		var quest := QuestLog.available_from(id)
		if quest == null:
			continue
		out.append({"kind": "giver", "id": id, "label": str(place.name), "lonlat": _v2(place.lonlat),
				"region": str(place.region), "done": false, "quest": quest.title})
	return out


## Trailheads, car parks, campgrounds and your cabin from Trailheads, once
## found (the ones you can set out to from any other).
static func _trailheads() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for point: Dictionary in Trailheads.all():
		if not point.has("lonlat"):
			continue
		var kind := str(point.get("kind", "trailhead"))
		if kind == "campground":
			kind = "camp"
		if kind == "home":
			out.append({"kind": "home", "id": Camp.REGION, "label": "Your cabin", "lonlat": _v2(point.lonlat),
					"region": str(point.region), "done": false, "travel": str(point.id)})
			continue
		if not bool(point.get("known", false)):
			continue
		out.append({"kind": kind, "id": str(point.id), "label": str(point.get("name", "Trailhead")),
				"lonlat": _v2(point.lonlat), "region": str(point.get("region", "")), "done": false, "travel": str(point.id)})
	return out


## The High Sierra Camps without a campground sign of their own (Sunrise),
## once you've walked there.
static func _high_camps(so_far: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var has := {}
	for marker: Dictionary in so_far:
		if marker.kind == "camp":
			has[marker.region] = true
	for id: String in HighSierraCamps.all():
		var region := HighSierraCamps.region_of(id)
		if has.has(region) or not MapFog.visited.has(region):
			continue
		var info := HighSierraCamps.info(id)
		if not info.has("lonlat"):
			continue
		out.append({"kind": "camp", "id": id, "label": str(info.get("name", id)), "lonlat": _v2(info.lonlat),
				"region": region, "done": HighSierraCamps.has_stayed(id)})
	return out


## Vistas once you've stood in their area; done once surveyed.
static func _vistas() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for vista: Dictionary in Vistas.all():
		var id := str(vista.id)
		if not (Vistas.is_surveyed(id) or MapFog.visited.has(str(vista.region))):
			continue
		out.append({"kind": "vista", "id": id, "label": str(vista.title), "lonlat": _v2(vista.lonlat),
				"region": str(vista.region), "done": Vistas.is_surveyed(id)})
	return out


## The old blazes and carvings you've looked at (Blazes), where you stood.
static func _blazes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for blaze: Dictionary in Blazes.all():
		var at := Blazes.lonlat_of(str(blaze.id))
		if at == Vector2.INF:
			continue
		out.append({"kind": "blaze", "id": str(blaze.id), "label": str(blaze.title), "lonlat": at,
				"region": str(blaze.region), "done": false})
	return out


static func _read_places() -> void:
	if _read:
		return
	_read = true
	if not FileAccess.file_exists(DATA):
		push_warning("No map markers yet. Run tools/map/place_map_markers.tscn to build %s." % DATA)
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	if data is Dictionary:
		_places = data.get("markers", [])


## Every place in map_markers.json (for tests and tools).
static func places() -> Array:
	_read_places()
	return _places


static func _v2(value) -> Vector2:
	if value is Vector2:
		return value
	if value is Array and value.size() == 2:
		return Vector2(float(value[0]), float(value[1]))
	return Vector2.INF


# ------------------------------------------------------------------ gathering

## Places a badge for each of [param markers], most important first, so no
## two touch. [param to_screen] maps a marker to its spot on the canvas. A
## badge whose spot is taken looks for room close by (within [param spread]
## screen px, with a short line back to its spot: "fan" is the offset), and
## if there's none it gathers under the badge in its way. Returns groups
## {"at" (where the badge is drawn), "spot" (the first member's own spot),
## "members" (most important first)}. Badges keep off [param keep_clear]
## (screen spots of things drawn otherwise: the hubs, your pin) where they
## can.
static func gather(markers: Array[Dictionary], to_screen: Callable, spread := 0.0, keep_clear: Array[Vector2] = []) -> Array[Dictionary]:
	var order := markers.duplicate()
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ra := rank_of(a.kind)
		var rb := rank_of(b.kind)
		if ra != rb:
			return ra < rb
		return str(a.id) < str(b.id))
	var offsets: Array[Vector2] = [Vector2.ZERO]
	var ring := GATHER + 1.0
	while ring <= spread:
		var steps := 8 if ring < GATHER * 1.5 else 12
		for i in steps:
			var angle := TAU * i / steps
			offsets.append((Vector2(cos(angle), sin(angle)) * ring).round())
		ring += 5.0
	var groups: Array[Dictionary] = []
	for marker: Dictionary in order:
		var p: Vector2 = to_screen.call(marker)
		var placed := false
		for offset: Vector2 in offsets:
			if _blocker(groups, p + offset).is_empty() and not keep_clear.any(func(q: Vector2) -> bool: return (q - p - offset).abs().x < GATHER - 2.0 and (q - p - offset).abs().y < GATHER - 2.0):
				groups.append({"at": p + offset, "spot": p, "members": [marker]})
				if offset != Vector2.ZERO:
					marker["fan"] = offset
				placed = true
				break
		if not placed:
			var home := _blocker(groups, p)
			if home.is_empty():
				# only something drawn otherwise is in the way: sit on it
				groups.append({"at": p, "spot": p, "members": [marker]})
			else:
				home.members.append(marker)
	return groups


## The group whose badge would touch a badge at [param at], or {}.
static func _blocker(groups: Array[Dictionary], at: Vector2) -> Dictionary:
	for group: Dictionary in groups:
		var d: Vector2 = (group.at - at).abs()
		if d.x < GATHER and d.y < GATHER:
			return group
	return {}


# ------------------------------------------------------------------ drawing

## A badge for [param kind] centered on [param at]: done shows a gold check,
## hovered lifts it a pixel in a gold ring.
static func draw_badge(canvas: CanvasItem, at: Vector2, kind: String, done := false, hovered := false, alpha := 1.0) -> void:
	var icon := icon_of(kind)
	if icon < 0:
		return
	var o := (at - Vector2(BADGE / 2, BADGE / 2)).floor()
	if hovered:
		o.y -= 1.0
	# a soft shadow under it, a gold ring round it when hovered
	canvas.draw_rect(Rect2(o + Vector2(2, 3), Vector2(BADGE - 2, BADGE - 3)), Color(INK, 0.35 * alpha))
	if hovered:
		canvas.draw_arc(o + Vector2(5.5, 5.5), 7.0, 0.0, TAU, 24, Color(INK, alpha), 3.0)
		canvas.draw_arc(o + Vector2(5.5, 5.5), 7.0, 0.0, TAU, 24, Color(GOLD, alpha), 1.0)
	canvas.draw_texture_rect_region(ICONS, Rect2(o, Vector2(CELL, CELL)), Rect2(icon * CELL, CELL if done else 0, CELL, CELL), Color(1, 1, 1, alpha))


## A gathered badge: the first one's badge with a small count tab.
static func draw_group(canvas: CanvasItem, font: Font, at: Vector2, members: Array, hovered: bool) -> void:
	var first: Dictionary = members[0]
	# the rest peek out behind it, a pixel or two up and right
	draw_badge(canvas, at + Vector2(2, -2), str(members[1].kind), false, false, 1.0)
	draw_badge(canvas, at, str(first.kind), bool(first.get("done", false)), hovered)
	var text := str(members.size())
	var width := ceilf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x)
	var tab := Rect2((at + Vector2(3, 1) - Vector2(0, -1 if hovered else 0)).floor(), Vector2(width + 4, 9))
	canvas.draw_rect(tab, INK)
	canvas.draw_rect(tab.grow(-1), Color("47301f"))
	canvas.draw_string(font, tab.position + Vector2(2, 7), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, CREAM)


## The legend's swatch for [param kind]: its badge, or for the kinds drawn
## otherwise a small likeness.
static func draw_swatch(canvas: CanvasItem, at: Vector2, kind: String) -> void:
	var c := at.floor()
	match kind:
		"stamp":
			canvas.draw_rect(Rect2(c - Vector2(4, 4), Vector2(9, 9)), INK)
			canvas.draw_rect(Rect2(c - Vector2(3, 3), Vector2(7, 7)), CREAM)
			canvas.draw_rect(Rect2(c + Vector2(0, -2), Vector2(1, 5)), GOLD)
			canvas.draw_rect(Rect2(c + Vector2(-2, 0), Vector2(5, 1)), GOLD)
			canvas.draw_rect(Rect2(c + Vector2(-1, -1), Vector2(3, 3)), GOLD)
		"area":
			canvas.draw_rect(Rect2(c - Vector2(1, 1), Vector2(3, 3)), INK)
			canvas.draw_rect(Rect2(c, Vector2(1, 1)), Color("e4ddcc"))
		"quest":
			canvas.draw_rect(Rect2(c + Vector2(-3, -5), Vector2(2, 11)), INK)
			canvas.draw_rect(Rect2(c + Vector2(-2, -5), Vector2(1, 10)), Color("e4ddcc"))
			canvas.draw_rect(Rect2(c + Vector2(-1, -6), Vector2(7, 7)), INK)
			canvas.draw_rect(Rect2(c + Vector2(-1, -5), Vector2(6, 5)), GOLD)
			canvas.draw_rect(Rect2(c + Vector2(2, -4), Vector2(1, 2)), Color("47301f"))
			canvas.draw_rect(Rect2(c + Vector2(2, -1), Vector2(1, 1)), Color("47301f"))
		"you":
			canvas.draw_circle(c + Vector2(0.5, -1), 3.5, INK)
			canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(0.5, 5), c + Vector2(-3, 0), c + Vector2(4, 0)]), INK)
			canvas.draw_circle(c + Vector2(0.5, -1), 2.5, Color("b3362b"))
			canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(0.5, 4), c + Vector2(-2, 0), c + Vector2(3, 0)]), Color("b3362b"))
		_:
			draw_badge(canvas, c, kind)
