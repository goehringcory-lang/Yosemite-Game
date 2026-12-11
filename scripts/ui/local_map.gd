class_name LocalMap
extends Control
## The map's "Here" tab: the area you're standing in, seen from above. The
## picture is the game itself, baked on a clear summer noon by
## tools/map/bake_local_maps (assets/map/local/<area>.png), so it shows the
## real layout: paths, buildings, water and woods where they are.
##
## On top go the things you'd want from a local map in an open-world game:
## you (the same red pin as the park map), every way out at the edge with the
## area it leads to, the trailheads, kiosks and shuttle stop, the named
## places, the story's flags and whatever you're following, plus a compass
## and a scale bar. The way out toward what you're following is gold.
## Arrow keys step between the markers; [E] follows the one picked, so the
## Tracker leads you to it, the same as following something on the park map.
##
## It wears the park map's frame (ParkMap draws the planks, frame, plaques
## and markers for it), so the Park, Valley and Here maps read as one set.

signal changed

const BOX := Vector2(468, 222)
const AT := Vector2(6, 18)
const DIR := "res://assets/map/local"
const INDEX := DIR + "/local.json"
const FONT_SIZE := 8
## Markers this close to the picture's edge are drawn as ways out.
const EDGE := 0.06
## How far ahead (in screen pixels) an arrow key looks for the next marker.
const STEP_REACH := 260.0

static var _index: Dictionary = {}

var host: ParkMap
var region: Region
## Where the player stands, in the area's own pixels.
var here := Vector2.ZERO
## {kind, at (picture px), name, note, follow ({} if it can't be followed),
## exit_side (Vector2, ways out only), gold (bool)}
var markers: Array[Dictionary] = []
var cursor := -1

var _shown := Rect2()
var _picture: TextureRect
var _canvas: Control
var _pins: Control
var _footer: Label
var _hint: Label
var _labels: Array[Rect2] = []
## [marker index, label top left] for each name drawn.
var _names: Array = []


## The outdoor areas that can have a local map (every one in the travel graph
## with a scene).
static func outdoor_areas() -> Array:
	var out: Array = []
	var graph := TravelNet.graph()
	for id: String in graph:
		if not bool(graph[id].get("indoors", false)) and ResourceLoader.exists(TravelNet.REGION_DIR + "%s.tscn" % id):
			out.append(id)
	out.sort()
	return out


## Does [param region_id] have a baked local map?
static func has_map(region_id: String) -> bool:
	return _rect_of(region_id).size != Vector2.ZERO and ResourceLoader.exists(_path(region_id))


static func _path(region_id: String) -> String:
	return "%s/%s.png" % [DIR, region_id]


## The part of the area (its own pixels) the baked picture shows.
static func _rect_of(region_id: String) -> Rect2:
	if _index.is_empty():
		if FileAccess.file_exists(INDEX):
			var data = JSON.parse_string(FileAccess.get_file_as_string(INDEX))
			if typeof(data) == TYPE_DICTIONARY:
				_index = data
		if _index.is_empty():
			_index = {"": []}
	var r: Array = _index.get(region_id, [])
	if r.size() != 4:
		return Rect2()
	return Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))


func _init(map: ParkMap) -> void:
	host = map
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	draw.connect(_draw_frame)
	_picture = TextureRect.new()
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_SCALE
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_picture)
	_canvas = Control.new()
	_canvas.clip_contents = true
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_markers)
	add_child(_canvas)
	# the pin and the flags move, so they redraw on their own
	_pins = Control.new()
	_pins.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pins.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pins.draw.connect(_draw_pins)
	_canvas.add_child(_pins)
	_footer = ButtonHints.new()
	_footer.position = Vector2(10, 245)
	_footer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_footer.custom_minimum_size.x = 454
	_footer.size.x = 454
	_footer.add_theme_font_size_override("font_size", 8)
	add_child(_footer)
	_hint = ButtonHints.new()
	_hint.position = Vector2(284, 3)
	_hint.size = Vector2(184, 12)
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.add_theme_font_size_override("font_size", 8)
	_hint.add_theme_color_override("font_color", MenuInput.DIM)
	add_child(_hint)


## Shows [param at_region] with the player at [param player_local] (the
## area's own pixels). False if the area has no local map.
func setup(at_region: Region, player_local: Vector2) -> bool:
	region = at_region
	here = player_local
	if region == null or region.indoors or not has_map(region.region_id):
		return false
	var texture: Texture2D = load(_path(region.region_id))
	_shown = _rect_of(region.region_id)
	var size := texture.get_size()
	var fit := minf(BOX.x / size.x, BOX.y / size.y)
	var shown := (size * fit).floor()
	_picture.texture = texture
	_picture.position = (AT + (BOX - shown) / 2.0).floor()
	_picture.size = shown
	_canvas.position = _picture.position
	_canvas.size = shown
	_build_markers()
	_start_cursor()
	refresh()
	return true


## A spot in the area (its own pixels) on the picture.
func to_picture(local: Vector2) -> Vector2:
	return ((local - _shown.position) / _shown.size * _canvas.size).floor()


func refresh() -> void:
	_refresh_text()
	_layout()
	queue_redraw()
	_canvas.queue_redraw()
	_pins.queue_redraw()


## Redraws the moving pin and flags (ParkMap's animation steps).
func animate() -> void:
	_pins.queue_redraw()


# ---------------------------------------------------------------- markers

func _build_markers() -> void:
	markers.clear()
	var tracked_exit := _tracked_exit()
	# ways out: exits, gates and trails off the area, roads on
	var seen_to := {}
	for node: Node in region.find_children("*", "RegionExit", true, false) + region.find_children("*", "RegionDoor", true, false):
		var way := _way_of(node)
		if way.is_empty():
			continue
		var key := "%s|%s" % [way.name, way.to]
		if seen_to.has(key):
			# one marker for a way out drawn as several triggers along an edge
			continue
		seen_to[key] = true
		way.gold = tracked_exit != null and tracked_exit == node
		markers.append(way)
	# trailheads, kiosks and parking areas (Trailheads), shuttle stops
	for point: Dictionary in Trailheads.points_in(region.region_id):
		var pos: Vector2 = point.get("pos", Vector2.INF) if point.get("pos") is Vector2 else _v2(point.get("pos", []))
		if pos == Vector2.INF:
			continue
		var known := Trailheads.is_known(str(point.id))
		markers.append({"kind": "trailhead", "at": to_picture(pos), "name": str(point.name),
				"note": "Trips start here." if known else "Walk up to its sign to plan trips from here.",
				"follow": _follow("trailhead", str(point.id), str(point.name), pos)})
	for stop: Node in region.find_children("*", "ShuttleStop", true, false):
		var stop_pos := region.to_local((stop as Node2D).global_position)
		var stop_name := str(stop.get("stop_name"))
		if _near_marker(to_picture(stop_pos), 6.0):
			continue
		markers.append({"kind": "stop", "at": to_picture(stop_pos), "name": "%s shuttle stop" % stop_name,
				"note": "The free Valley shuttle stops here.", "follow": _follow("place", "stop:" + stop_name, stop_name + " shuttle stop", stop_pos)})
	var named := {}
	for marker: Dictionary in markers:
		named[str(marker.name)] = true
	for place in region.get_places():
		if not place.show_on_map or place.display_name == "" or named.has(place.display_name):
			continue
		named[place.display_name] = true
		var at := to_picture(place.position)
		if _near_marker(at, 8.0) or not Rect2(Vector2.ZERO, _canvas.size).has_point(at):
			continue
		markers.append({"kind": "place", "at": at, "name": place.display_name, "note": "",
				"follow": _follow("place", "place:" + place.display_name, place.display_name, place.position)})
	# the story's next steps that are in this area
	for target: Dictionary in QuestTarget.all():
		if str(target.get("region", "")) != region.region_id:
			continue
		var spot := Tracker._step_spot(region, target.quest.id)
		if spot == Vector2.INF:
			continue
		markers.append({"kind": "quest", "at": to_picture(spot), "name": target.quest.title, "what": target.what,
				"note": "Story" if target.what == "main" else "Press book",
				"follow": {"kind": "quest", "id": target.quest.id, "label": target.quest.title,
						"lonlat": MapFog.region_lonlat(region.region_id), "region": region.region_id}})


## A way out of the area as a marker, or {} if [param node] doesn't lead out.
func _way_of(node: Node) -> Dictionary:
	if not node is Node2D:
		return {}
	var to := str(node.get("target_region"))
	var label := str(node.get("label"))
	var minutes := int(node.get("minutes")) if node.get("minutes") != null else 0
	if node is RegionDoor and not (node as RegionDoor).is_unlocked():
		return {}
	var target_name := ""
	if to != "":
		if not TravelNet.has_region(to) or bool(TravelNet.graph().get(to, {}).get("indoors", false)):
			# a door into a building is a place, not a way out
			return {}
		target_name = MapFog.region_name(to)
	elif node is RegionExit and ((node as RegionExit).drive_to != "" or (node as RegionExit).travel_to != ""):
		to = (node as RegionExit).stop_region
		target_name = Tracker.short_label(label) if label != "" else "Road out"
	else:
		return {}
	if target_name == "":
		target_name = Tracker.short_label(label)
	var pos := region.to_local((node as Node2D).global_position)
	var at := to_picture(pos)
	var note := label if label != "" else "To %s." % target_name
	if not note.ends_with("."):
		note += "."
	if minutes > 0:
		note += " About %s." % Tracker.time_text(minutes)
	var follow := {}
	if to != "":
		follow = {"kind": "area", "id": to, "label": MapFog.region_name(to), "lonlat": MapFog.region_lonlat(to), "region": to}
		if follow.lonlat == Vector2.INF:
			follow = {}
	return {"kind": "exit", "at": at, "name": target_name, "note": note, "to": to,
			"follow": follow, "side": _edge_side(at), "node": node}


## The edge a way out is on (a unit step outward), or ZERO for one inside
## the area (a gate, a trailhead door).
func _edge_side(at: Vector2) -> Vector2:
	var size := _canvas.size
	var rel := Vector2(at.x / size.x, at.y / size.y)
	var d := {Vector2.LEFT: rel.x, Vector2.RIGHT: 1.0 - rel.x, Vector2.UP: rel.y, Vector2.DOWN: 1.0 - rel.y}
	var best := Vector2.ZERO
	var best_d := EDGE
	for side: Vector2 in d:
		if float(d[side]) < best_d:
			best_d = float(d[side])
			best = side
	return best


## The way out the Tracker would take toward what you're following, if
## that's somewhere else.
func _tracked_exit() -> Node:
	var target := MapFog.tracked
	if target.is_empty() or str(target.get("region", "")) == region.region_id:
		return null
	var way := Tracker.best_exit(region, MapFog._v2(target.lonlat), str(target.get("region", "")))
	if way.is_empty():
		return null
	var nearest: Node = null
	var best := 48.0
	for node: Node in region.find_children("*", "RegionExit", true, false) + region.find_children("*", "RegionDoor", true, false):
		if node is Node2D:
			var d := (node as Node2D).global_position.distance_to(way.global)
			if d < best:
				best = d
				nearest = node
	return nearest


func _follow(kind: String, id: String, label: String, local: Vector2) -> Dictionary:
	var lonlat := Wayfinding.lonlat_of(region, local)
	return {"kind": kind, "id": id, "label": label, "lonlat": lonlat, "region": region.region_id}


func _near_marker(at: Vector2, reach: float) -> bool:
	return markers.any(func(m: Dictionary) -> bool: return (m.at as Vector2).distance_to(at) < reach)


func _v2(pair) -> Vector2:
	if pair is Vector2:
		return pair
	if pair is Array and pair.size() >= 2:
		return Vector2(float(pair[0]), float(pair[1]))
	return Vector2.INF


# ---------------------------------------------------------------- input

## Handles a key or click on the Here tab. True if it was used.
func handle(event: InputEvent) -> bool:
	var dir := Vector2.ZERO
	if MenuInput.pressed(event, "move_left"):
		dir = Vector2.LEFT
	elif MenuInput.pressed(event, "move_right"):
		dir = Vector2.RIGHT
	elif MenuInput.pressed(event, "move_up"):
		dir = Vector2.UP
	elif MenuInput.pressed(event, "move_down"):
		dir = Vector2.DOWN
	if dir != Vector2.ZERO:
		var was := cursor
		step(dir)
		if cursor != was:
			Sound.play("ui_move", -6.0)
		return true
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var clicked := _marker_near(_canvas.get_local_mouse_position())
		if clicked >= 0 and clicked == cursor:
			follow_selected()
		elif clicked >= 0:
			cursor = clicked
			Sound.play("ui_move", -6.0)
			refresh()
		return true
	if event.is_action_pressed("interact") or event.is_action_pressed("use_tool") or event.is_action_pressed("ui_accept"):
		follow_selected()
		return true
	return false


## Moves the cursor to the nearest marker in [param dir].
func step(dir: Vector2) -> void:
	if markers.is_empty():
		return
	var from: Vector2 = markers[cursor].at if cursor >= 0 else to_picture(here)
	var best := -1
	var best_score := INF
	for i in markers.size():
		if i == cursor:
			continue
		var delta: Vector2 = (markers[i].at as Vector2) - from
		var along := delta.dot(dir)
		if along <= 1.0 or along > STEP_REACH:
			continue
		var off := absf(delta.dot(Vector2(-dir.y, dir.x)))
		var score := along + off * 2.0
		if score < best_score:
			best_score = score
			best = i
	if best >= 0:
		cursor = best
		refresh()


## Follows (or stops following) the picked marker.
func follow_selected() -> void:
	if cursor < 0:
		return
	var follow: Dictionary = markers[cursor].get("follow", {})
	if follow.is_empty():
		Sound.play("ui_back", -6.0)
		return
	var now := MapFog.track(follow)
	Sound.play("ui_select" if now else "ui_back", -4.0)
	# a new way out turns gold
	_build_markers()
	_keep_cursor(follow)
	refresh()
	changed.emit()


func _keep_cursor(follow: Dictionary) -> void:
	for i in markers.size():
		var other: Dictionary = markers[i].get("follow", {})
		if str(other.get("kind", "")) == str(follow.kind) and str(other.get("id", "")) == str(follow.id):
			cursor = i
			return


func _marker_near(at: Vector2) -> int:
	var best := -1
	var best_d := 10.0
	for i in markers.size():
		var d := (markers[i].at as Vector2).distance_to(at)
		if d < best_d:
			best_d = d
			best = i
	return best


## Starts on whatever is followed, else nothing (the footer says where you are).
func _start_cursor() -> void:
	cursor = -1
	for i in markers.size():
		var follow: Dictionary = markers[i].get("follow", {})
		if not follow.is_empty() and MapFog.is_tracked(follow):
			cursor = i
			return
	for i in markers.size():
		if markers[i].get("gold", false):
			cursor = i
			return


func _is_followed(marker: Dictionary) -> bool:
	var follow: Dictionary = marker.get("follow", {})
	return not follow.is_empty() and MapFog.is_tracked(follow)


# ---------------------------------------------------------------- text

func _refresh_text() -> void:
	var text := ""
	if cursor < 0:
		var place := region.place_at(here) if region else null
		text = "You are at %s." % (place.display_name if place else region.display_name)
		if not MapFog.tracked.is_empty():
			text += " Following %s." % str(MapFog.tracked.get("label", ""))
	else:
		var marker: Dictionary = markers[cursor]
		text = str(marker.name)
		if marker.kind == "exit":
			text = "To %s. %s" % [marker.name, marker.note] if not str(marker.note).begins_with("To ") else str(marker.note)
		elif str(marker.get("note", "")) != "":
			text += ". " + str(marker.note)
		var follow: Dictionary = marker.get("follow", {})
		if not follow.is_empty():
			text += "  [%s] %s" % [host._button("E"), "Stop following" if _is_followed(marker) else "Follow"]
	_footer.text = text
	if _footer.get_line_count() > 1 and cursor >= 0:
		# one line only: drop the note's later sentences
		var marker: Dictionary = markers[cursor]
		var note := str(marker.get("note", ""))
		var cut := note.find(". ")
		if cut > 0:
			_footer.text = text.replace(note, note.substr(0, cut + 1))
	_hint.text = "[%s] Look   [%s] %s   [%s] Close" % [host._button("Arrows"), host._button("Tab"), host.next_tab_name(), host._button("M")]


# ---------------------------------------------------------------- drawing

## Planks, frame, the row of tabs and the area's name plaque, the footer.
func _draw_frame() -> void:
	host._draw_planks(self)
	if _picture.texture:
		host._draw_frame(self, _picture.get_rect())
	var font := get_theme_default_font()
	host.draw_tab_row(self, font)
	if region:
		host.draw_title_plaque(self, font, region.display_name)
	draw_style_box(host._strip_box, Rect2(6, 246, 468, 22))


## Places the names (once per change, not per frame): the pin, the compass,
## the scale bar and every icon keep their room, then the names go on in
## order of rank, each where it fits.
func _layout() -> void:
	var font := _canvas.get_theme_default_font()
	_labels.clear()
	# you and the selected marker's label are drawn on top, so their room
	# is kept first
	var pin := to_picture(here)
	_labels.append(Rect2(pin - Vector2(5, 14), Vector2(10, 16)))
	# the compass and the scale bar keep their corners
	_labels.append(Rect2(Vector2(_canvas.size.x - 26, 0), Vector2(26, 30)))
	_labels.append(Rect2(Vector2(0, _canvas.size.y - 20), Vector2(120, 20)))
	for marker: Dictionary in markers:
		_labels.append(Rect2(marker.at - Vector2(4, 4), Vector2(9, 9)))
	var order: Array = range(markers.size())
	# ways out and gold first, places last: names that don't fit are left off
	order.sort_custom(func(a: int, b: int) -> bool: return _rank(markers[a]) < _rank(markers[b]))
	if cursor >= 0:
		order.erase(cursor)
		order.push_front(cursor)
	_names.clear()
	for i: int in order:
		var marker: Dictionary = markers[i]
		var spot := _label_spot(font, marker, i == cursor)
		if spot != Vector2.INF:
			_names.append([i, spot])


func _draw_markers() -> void:
	var font := _canvas.get_theme_default_font()
	for i in markers.size():
		_draw_icon(markers[i], i == cursor)
	for entry: Array in _names:
		var i: int = entry[0]
		_draw_name(font, markers[i], entry[1], i == cursor)
	_draw_compass(font)
	_draw_scale(font)


func _rank(marker: Dictionary) -> int:
	if marker.get("gold", false) or _is_followed(marker):
		return 0
	match str(marker.kind):
		"quest":
			return 1
		"exit":
			return 2
		"trailhead", "stop":
			return 3
	return 4


func _label_text(marker: Dictionary) -> String:
	return str(marker.name)


## Where a marker's name plaque goes (its top left), clear of the others,
## or INF when there's no room (the footer still names it when picked).
func _label_spot(font: Font, marker: Dictionary, selected: bool) -> Vector2:
	var text := _label_text(marker)
	var w := ceilf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x) + 6.0
	var size := Vector2(w + (8.0 if marker.kind == "exit" else 0.0), 11)
	var at: Vector2 = marker.at
	var side: Vector2 = marker.get("side", Vector2.ZERO)
	var tries: Array[Vector2] = []
	# a way out's name sits inside the picture, beside its arrow
	if side == Vector2.LEFT:
		tries = [Vector2(4, -5), Vector2(4, -16), Vector2(4, 6)]
	elif side == Vector2.RIGHT:
		tries = [Vector2(-4 - size.x, -5), Vector2(-4 - size.x, -16), Vector2(-4 - size.x, 6)]
	elif side == Vector2.UP:
		tries = [Vector2(-size.x / 2, 5), Vector2(6, 5), Vector2(-size.x - 6, 5)]
	elif side == Vector2.DOWN:
		tries = [Vector2(-size.x / 2, -16), Vector2(6, -16), Vector2(-size.x - 6, -16)]
	else:
		tries = [Vector2(6, -5), Vector2(-6 - size.x, -5), Vector2(-size.x / 2, -17), Vector2(-size.x / 2, 6)]
	var bounds := Rect2(Vector2(1, 1), _canvas.size - Vector2(2, 2))
	for offset: Vector2 in tries:
		var rect := Rect2((at + offset).floor(), size)
		if not bounds.encloses(rect):
			rect.position = rect.position.clamp(bounds.position, bounds.end - size)
			if rect.has_point(at):
				continue
		var mine := Rect2(at - Vector2(4, 4), Vector2(9, 9))
		var clear := true
		for other: Rect2 in _labels:
			if other.is_equal_approx(mine):
				continue
			if other.intersects(rect.grow(1)):
				clear = false
				break
		if clear or selected:
			_labels.append(rect)
			return rect.position
	return Vector2.INF


func _draw_icon(marker: Dictionary, selected: bool) -> void:
	var at: Vector2 = marker.at
	var c := _canvas
	match str(marker.kind):
		"exit":
			_draw_arrow(at, marker.get("side", Vector2.ZERO), marker.get("gold", false) or _is_followed(marker), selected)
		"trailhead":
			_draw_post(at, selected)
		"stop":
			host._draw_stop(c, at, 1.0)
		"place":
			host._draw_marker_dot(c, at, 1.0, selected)
		"quest":
			pass # drawn waving with the pin
	if selected:
		c.draw_rect(Rect2(at - Vector2(7, 7), Vector2(15, 15)), ParkMap.INK, false, 1.0)
		c.draw_rect(Rect2(at - Vector2(6, 6), Vector2(13, 13)), ParkMap.GOLD, false, 1.0)
	if _is_followed(marker) and marker.kind != "exit":
		c.draw_arc(at + Vector2(0.5, 0.5), 8.0, 0.0, TAU, 20, ParkMap.INK, 2.0)
		c.draw_arc(at + Vector2(0.5, 0.5), 8.0, 0.0, TAU, 20, ParkMap.TRACK_RING, 1.0)


## A way out: a chevron pointing off the picture (or a door mark inside it),
## cream, or gold when it's your way toward what you follow.
func _draw_arrow(at: Vector2, side: Vector2, gold: bool, _selected: bool) -> void:
	var c := _canvas
	var fill := ParkMap.SIGN_GOLD if gold else ParkMap.CREAM
	if side == Vector2.ZERO:
		var o := (at - Vector2(3, 4)).floor()
		c.draw_rect(Rect2(o + Vector2(1, 1), Vector2(7, 9)), Color(ParkMap.INK, 0.5))
		c.draw_rect(Rect2(o, Vector2(7, 9)), ParkMap.INK)
		c.draw_rect(Rect2(o + Vector2(1, 1), Vector2(5, 7)), fill)
		c.draw_rect(Rect2(o + Vector2(2, 2), Vector2(3, 6)), ParkMap.WOOD_MID)
		return
	var tip := at + side * 5.0
	var across := Vector2(-side.y, side.x)
	var back := at - side * 2.0
	var outline := PackedVector2Array([tip + side * 1.5, back + across * 6.0 - side, back - across * 6.0 - side])
	var shape := PackedVector2Array([tip, back + across * 4.5, back - across * 4.5])
	c.draw_colored_polygon(outline, ParkMap.INK)
	c.draw_colored_polygon(shape, fill)
	# its tail, so it reads as a way, not a mark
	var tail := Rect2(at - side * 7.0 - across.abs() * 1.0 - side.abs() * 0.0, across.abs() * 3.0 + side.abs() * 6.0)
	tail = tail.abs()
	c.draw_rect(tail.grow(1), ParkMap.INK)
	c.draw_rect(tail, fill)


## A trailhead: a little wooden signpost.
func _draw_post(at: Vector2, _selected: bool) -> void:
	var c := _canvas
	var o := (at - Vector2(4, 7)).floor()
	c.draw_rect(Rect2(o + Vector2(1, 1), Vector2(9, 5)), Color(ParkMap.INK, 0.5))
	c.draw_rect(Rect2(o, Vector2(9, 5)), ParkMap.INK)
	c.draw_rect(Rect2(o + Vector2(1, 1), Vector2(7, 3)), ParkMap.WOOD_LIGHT)
	c.draw_rect(Rect2(o + Vector2(2, 2), Vector2(5, 1)), ParkMap.BROWN)
	c.draw_rect(Rect2(o + Vector2(3, 5), Vector2(3, 4)), ParkMap.INK)
	c.draw_rect(Rect2(o + Vector2(4, 5), Vector2(1, 3)), ParkMap.WOOD_MID)


func _draw_name(font: Font, marker: Dictionary, spot: Vector2, selected: bool) -> void:
	var text := _label_text(marker)
	var w := ceilf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x) + 6.0
	var gold: bool = selected or marker.get("gold", false) or _is_followed(marker)
	var is_exit: bool = marker.kind == "exit"
	var size := Vector2(w + (8.0 if is_exit else 0.0), 11)
	var fill := ParkMap.GOLD if gold else (ParkMap.SLATE if is_exit else ParkMap.PARCHMENT)
	var shade := ParkMap.SIGN_GOLD_SHADE if gold else (ParkMap.SLATE_SHADE if is_exit else ParkMap.PARCHMENT_SHADE)
	var light := ParkMap.SIGN_GOLD_LIGHT if gold else (ParkMap.SLATE_LIGHT if is_exit else ParkMap.PARCHMENT_LIGHT)
	host._plaque(_canvas, spot, size, fill, shade, light, 1.0)
	var ink := ParkMap.BROWN if gold or not is_exit else ParkMap.CREAM
	var x := spot.x + 3.0
	if is_exit:
		# a little arrow on the plaque, pointing the way
		var side: Vector2 = marker.get("side", Vector2.ZERO)
		var mid := Vector2(x + 2.5, spot.y + 5.0)
		var dir := side if side != Vector2.ZERO else Vector2.RIGHT
		var across := Vector2(-dir.y, dir.x)
		_canvas.draw_colored_polygon(PackedVector2Array([mid + dir * 2.5, mid - dir * 1.5 + across * 2.5, mid - dir * 1.5 - across * 2.5]), ink)
		x += 8.0
	_canvas.draw_string(font, Vector2(x, spot.y + 8.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, ink)


## A small compass in the picture's top right: which way is north here.
## Most areas are drawn north-up; a few were drawn looking south (GeoPins).
func _draw_compass(font: Font) -> void:
	var c := _canvas
	var center := Vector2(_canvas.size.x - 13, 14)
	var down := GeoPins.has_pins(region.region_id) and GeoPins.north_is_down(region.region_id)
	var north := Vector2.DOWN if down else Vector2.UP
	c.draw_circle(center + Vector2(1, 1), 9.0, Color(ParkMap.INK, 0.5))
	c.draw_circle(center, 9.0, ParkMap.INK)
	c.draw_circle(center, 8.0, ParkMap.PARCHMENT)
	c.draw_arc(center, 6.5, 0.0, TAU, 16, ParkMap.PARCHMENT_SHADE.darkened(0.15), 1.0)
	var across := Vector2(-north.y, north.x)
	c.draw_colored_polygon(PackedVector2Array([center + north * 6.0, center + across * 2.5, center - across * 2.5]), ParkMap.HERE_RED)
	c.draw_colored_polygon(PackedVector2Array([center - north * 6.0, center + across * 2.5, center - across * 2.5]), ParkMap.BROWN)
	var n_at := center + north * 15.0 + Vector2(-2.5, 3.5)
	c.draw_string_outline(font, n_at, "N", HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, 2, ParkMap.INK)
	c.draw_string(font, n_at, "N", HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, ParkMap.CREAM)


## A scale bar in the bottom left: a round distance and its length.
func _draw_scale(font: Font) -> void:
	var meters_per_px := _shown.size.x * Wayfinding.METERS_PER_PIXEL / maxf(_canvas.size.x, 1.0)
	var meters := 100.0
	for m: float in [50.0, 100.0, 200.0, 250.0, 500.0, 1000.0]:
		if m / meters_per_px <= 70.0:
			meters = m
	var length := roundf(meters / meters_per_px)
	var at := Vector2(6, _canvas.size.y - 7)
	var text := "%d m" % int(meters) if meters < 1000.0 else "1 km"
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	host._plaque(_canvas, at - Vector2(3, 10), Vector2(length + w + 12, 14), ParkMap.PARCHMENT, ParkMap.PARCHMENT_SHADE, ParkMap.PARCHMENT_LIGHT, 0.9)
	_canvas.draw_rect(Rect2(at + Vector2(0, -3), Vector2(length, 3)), ParkMap.INK)
	_canvas.draw_rect(Rect2(at + Vector2(1, -2), Vector2(length / 2.0 - 1, 1)), ParkMap.CREAM)
	_canvas.draw_rect(Rect2(at + Vector2(0, -5), Vector2(1, 5)), ParkMap.INK)
	_canvas.draw_rect(Rect2(at + Vector2(length - 1, -5), Vector2(1, 5)), ParkMap.INK)
	_canvas.draw_string(font, at + Vector2(length + 4, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, ParkMap.BROWN)


## The moving things: the story's flags and you.
func _draw_pins() -> void:
	for marker: Dictionary in markers:
		if marker.kind == "quest":
			host._draw_quest_flag(_pins, marker.at, str(marker.get("what", "main")))
	host._draw_pin(_pins, to_picture(here))
