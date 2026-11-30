class_name TrailTaleField
extends Node
## Stands the people of TrailTales in the area you're in (World adds one):
## today's passerby, by one of the area's landmarks, and any trail tale's
## person whose chapter is here, with their lost thing nearby once they've
## told you about it. Everything is placed on open ground (WalkGrid) and
## taken away when its hours end or you leave the area; over a seam, who
## you left behind stays until they're out of sight.

const CHECK_EVERY := 0.5
const FADE_IN := 0.4
## Markers a passerby never stands by: doors and the inside of a camp's
## kitchen, where nobody would stop on a walk.
const SKIP_MARKERS := ["kitchen", "kitchen_door", "hitch", "store", "camp_store", "dining", "arrival_area"]

var figures: Dictionary = {}
var things: Dictionary = {}
var _region: Region
var _check := 0.0
var _behind: Array[Node2D] = []
var _crossed := false


func _ready() -> void:
	TrailTales.changed.connect(refresh)
	var world := get_parent()
	if world and world.has_signal("seam_crossed"):
		world.seam_crossed.connect(func(_shift: Vector2) -> void: _crossed = true)


func _process(delta: float) -> void:
	var world := get_parent()
	var region: Region = world.region if world and "region" in world else null
	if region != _region:
		_region = region
		if _crossed:
			_leave_behind()
		else:
			_clear()
		_crossed = false
		refresh()
		return
	_crossed = false
	_retire_behind()
	_check -= delta
	if _check <= 0.0:
		_check = CHECK_EVERY
		refresh()


func refresh() -> void:
	if _region == null or not is_instance_valid(_region) or not _region.is_inside_tree() or _region.indoors:
		_clear()
		return
	var want := {}
	for entry: Dictionary in TrailTales.here_now(_region.region_id):
		want[entry.key] = entry
	for key: String in figures.keys():
		if not is_instance_valid(figures[key]):
			figures.erase(key)
		elif not want.has(key) and not figures[key]._busy:
			# never someone you're talking to: their hours can end mid-talk
			# (staying to watch passes the time), and the talk with them.
			# Someone whose story you've just heard stays till you've gone.
			if figures[key].is_done():
				_behind.append(figures[key])
				figures.erase(key)
			else:
				_drop(figures, key)
	var lost := {}
	for found: Dictionary in TrailTales.things_here(_region.region_id):
		lost[found.tale] = found
	for id: String in things.keys():
		if not lost.has(id) or not is_instance_valid(things[id]):
			_drop(things, id)
	for key: String in want:
		if not figures.has(key):
			_place_figure(want[key])
	for id: String in lost:
		if not things.has(id):
			_place_thing(id, lost[id])


## The markers a passerby might stand by in [param region], by name.
static func trail_markers(region: Region) -> Array[Marker2D]:
	var out: Array[Marker2D] = []
	for parent_path in ["Markers", "Map/Spawns", "Spawns"]:
		var parent := region.get_node_or_null(parent_path)
		if parent == null:
			continue
		for node in parent.get_children():
			if not node is Marker2D or node is Place:
				continue
			var skip := false
			for word: String in SKIP_MARKERS:
				if str(node.name).ends_with(word):
					skip = true
			if not skip:
				out.append(node)
	out.sort_custom(func(a: Marker2D, b: Marker2D) -> bool: return str(a.name) < str(b.name))
	return out


## Where [param entry] stands in [param region]: by its own marker, or (a
## passerby) by one picked from the date, never the arrival when there's
## anywhere else. INF if there's nowhere.
static func spot_for(region: Region, entry: Dictionary) -> Vector2:
	var marker: Marker2D = null
	if str(entry.get("near", "")) != "":
		marker = region.get_spawn(entry.near)
	else:
		var markers := trail_markers(region)
		var away := markers.filter(func(m: Marker2D) -> bool: return m.name != &"arrival")
		if not away.is_empty():
			markers.assign(away)
		if not markers.is_empty():
			marker = markers[absi(hash("%s:%d" % [entry.key, Friendship.today()])) % markers.size()]
	if marker == null:
		return Vector2.INF
	return WalkGrid.of(region).nearest_open(marker.global_position + entry.get("offset", Vector2.ZERO))


func _place_figure(entry: Dictionary) -> void:
	var at := spot_for(_region, entry)
	if at == Vector2.INF:
		push_warning("TrailTales %s: nowhere to stand in %s" % [entry.key, _region.region_id])
		return
	var figure := TrailFigure.new()
	var path := "res://data/characters/visitors/%s.tres" % entry.look
	figure.setup(entry, load(path) if ResourceLoader.exists(path) else null)
	_region.entities.add_child(figure)
	figure.global_position = at
	figures[entry.key] = figure
	_fade_in(figure)


func _place_thing(id: String, found: Dictionary) -> void:
	var marker := _region.get_spawn(str(found.thing.near))
	if marker == null:
		push_warning("TrailTales %s: no marker %s in %s" % [id, found.thing.near, _region.region_id])
		return
	var node := TrailThing.new()
	node.setup_for_tale(id, found)
	_region.entities.add_child(node)
	node.global_position = WalkGrid.of(_region).nearest_open(marker.global_position + found.thing.offset)
	things[id] = node
	_fade_in(node)


func _fade_in(node: CanvasItem) -> void:
	node.modulate.a = 0.0
	node.create_tween().tween_property(node, "modulate:a", 1.0, FADE_IN)


func _drop(from: Dictionary, key: String) -> void:
	var node = from.get(key)
	from.erase(key)
	if is_instance_valid(node):
		node.queue_free()


func _clear() -> void:
	for key: String in figures.keys():
		_drop(figures, key)
	for key: String in things.keys():
		_drop(things, key)
	for node in _behind:
		if is_instance_valid(node):
			node.queue_free()
	_behind.clear()


func _leave_behind() -> void:
	for from: Dictionary in [figures, things]:
		for key: String in from.keys():
			if is_instance_valid(from[key]):
				_behind.append(from[key])
		from.clear()


func _retire_behind() -> void:
	if _behind.is_empty():
		return
	var view := get_viewport().get_visible_rect()
	var camera := get_viewport().get_camera_2d()
	if camera:
		var size := view.size / camera.zoom
		view = Rect2(camera.get_screen_center_position() - size / 2.0, size).grow(64.0)
	for i in range(_behind.size() - 1, -1, -1):
		var node := _behind[i]
		if not is_instance_valid(node):
			_behind.remove_at(i)
		elif not node.is_inside_tree() or not view.has_point(node.global_position):
			node.queue_free()
			_behind.remove_at(i)
