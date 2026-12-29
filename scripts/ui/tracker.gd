class_name Tracker
extends Control
## A gold pin sign that leads the way to whatever you track on the park map
## (MapFog.tracked): a stamp, an area, a hub, a trailhead, or the story's
## next step.
##
## In the same area it points straight at the spot, with how far it is, and
## when the spot is on screen the pin bobs over it. In another area it points
## at the way out that starts the quickest way there over the park's trails
## and roads (TravelNet.route), with the whole trip's time ("via Ledge
## Trail · 1 h 20 min"), since the areas are joined by trails and roads, not
## laid edge to edge. Reaching a tracked area or hub stops tracking it.
##
## The HUD adds one. It follows the Signposts setting (Settings.wayfinding)
## and hides under menus and conversations like the rest of the HUD. With
## the Compass on, the compass names the target and points the way, and this
## draws only the pin over the spot once it's in view.

## Seconds between working out where the sign goes.
const REFRESH := 0.15
## Nearer than this (meters), a stamp counts as reached.
const HERE := 20.0
const INSET := Rect2(Vector2(10, 22), UiScale.SCREEN - Vector2(20, 44))
const FONT_SIZE := 8
const CARD := Color(UiInk.PAPER, 0.94)
const GOLD := Color("f0a83c")
const GOLD_SHADE := UiInk.OAK
const INK := UiInk.TEXT
const GLINT := Color("fffaec")
const DIM := UiInk.DIM
const RIM := Color(UiInk.OUTLINE, 0.95)
## A hiker's pace on a trail, minutes to the kilometer (about 2 mph, with
## the climbs).
const WALK_MINUTES_PER_KM := 25.0
## Minutes a trip pays to start driving (see _quickest).
const DRIVE_START := 30.0
## A waypoint dropped on the map is reached (and taken up) this close, in
## meters: a little wider than HERE, since it may sit on ground you can't
## stand on.
const WAYPOINT_REACHED := 30.0
## How long (ms) a worked-out route is kept.
const ROUTE_KEEP_MS := 4000

## from>to -> [ticks, TravelNet.route], see route.
static var _routes: Dictionary = {}
## The area the tracked way leaves for next ("" when the target is here or
## nothing is tracked): signposts gild that way's arm (SignPlate).
static var next_region := ""

## {text, via, dir (screen), at (UI px, the arrow or pin), on_screen}, or {}.
var _sign: Dictionary = {}
var _goal := Vector2.ZERO
var _wait := 0.0
var _alpha := 0.0
var _phase := 0
var _hud: Node
var _world: Node


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	if not is_instance_valid(_hud):
		_hud = get_tree().get_first_node_in_group("hud")
	if not is_instance_valid(_world):
		_world = get_tree().get_first_node_in_group("world")
	var shown: bool = Settings.wayfinding and _world != null and _hud != null and not _hud.is_covered() \
			and not MapFog.tracked.is_empty() and Wayfinding._outdoors(_world)
	var prev := _alpha
	# a sign or find card open at the bottom of the screen: the pointer steps
	# aside while you read, rather than sitting half under the card
	var reading: bool = _hud != null and _hud.info_panel.visible
	# a new area's name across the screen: the pointer card, which sits in
	# the same band, steps aside until it's gone
	if _hud != null and _hud.get("arrival_title") != null and _hud.arrival_title.is_showing():
		reading = true
	_alpha = move_toward(_alpha, 1.0 if shown and not reading and not _sign.is_empty() else 0.0, delta * 4.0)
	_wait -= delta
	if shown and _wait <= 0.0:
		_wait = REFRESH
		_sign = point(_world)
	elif not shown and _alpha <= 0.0:
		_sign = {}
		next_region = ""
	var dirty := prev != _alpha
	if not _sign.is_empty():
		var at: Vector2 = _sign.get("at", _goal)
		var goal: Vector2 = _sign.goal
		if at.distance_squared_to(goal) > 0.01:
			_sign.at = at.lerp(goal, clampf(delta * 8.0, 0.0, 1.0))
			dirty = true
	var phase := int(Time.get_ticks_msec() / 200) % 4
	if phase != _phase:
		_phase = phase
		if not _sign.is_empty() and _alpha > 0.0:
			dirty = true
	if dirty:
		queue_redraw()


## The sign as last worked out: {text, via, world (where it points, global),
## goal, on_screen, ...}, or {}. The Compass reads it for its gold pin.
func current() -> Dictionary:
	return _sign


## Where the sign goes now, for the player in [param world]: a Dictionary
## {text, via, dir, goal, on_screen}, or {} for no sign. Public for tests.
func point(world: Node) -> Dictionary:
	var region: Region = world.region
	var player: Node2D = world.player
	var target := MapFog.tracked
	if region == null or player == null or target.is_empty():
		return {}
	var at := region.to_local(player.global_position)
	var here := Wayfinding.lonlat_of(region, at)
	var goal_lonlat := MapFog._v2(target.lonlat)
	var goal_region := str(target.get("region", ""))
	var kind := str(target.get("kind", ""))
	var label := str(target.get("label", ""))
	# where the target is in this area, if it's in it
	var spot := Vector2.INF
	# a quest step's own thing (someone to see, a thing to pick up, a climb's
	# start) may be right here even when the map files the quest elsewhere
	var step_spot := _step_spot(region, str(target.id)) if kind == "quest" else Vector2.INF
	if step_spot != Vector2.INF:
		spot = step_spot
	elif goal_region == region.region_id:
		if kind in ["area", "hub"]:
			MapFog.untrack()
			if _hud and _hud.has_method("show_message"):
				_hud.show_message("You've reached %s." % label)
			return {}
		if kind == "quest":
			spot = _quest_spot(region, str(target.id))
			if spot == Vector2.INF:
				return {}
		else:
			spot = local_of(region, goal_lonlat)
	elif goal_region == "":
		var local := local_of(region, goal_lonlat)
		if region.get_bounds().has_point(local):
			spot = local
	var old: Dictionary = _sign
	var out: Dictionary
	next_region = ""
	if spot != Vector2.INF:
		var meters := Wayfinding.meters_between(here, goal_lonlat).length() if kind != "quest" else (spot - at).length() * Wayfinding.METERS_PER_PIXEL
		# a waypoint is taken up once you're there, as open-world games do
		if kind == "waypoint" and meters < WAYPOINT_REACHED:
			MapFog.untrack()
			Sound.play("ui_select", -8.0)
			if _hud and _hud.has_method("show_message"):
				_hud.show_message("You've reached your waypoint.")
			return {}
		out = {"text": label, "via": "here" if meters < HERE else distance_text(meters), "world": region.to_global(spot)}
	else:
		var exit := best_exit(region, goal_lonlat, goal_region)
		if exit.is_empty():
			return {}
		var via := "via %s" % exit.label
		if int(exit.get("minutes", 0)) > 0:
			via += " · %s" % time_text(int(exit.minutes))
		out = {"text": label, "via": via, "world": exit.global, "next": exit.get("to", "")}
		next_region = str(exit.get("to", ""))
	return _place(out, player, old)


## Turns a spot in the world into the sign's place on screen: over the spot
## when it's in view, else on the edge toward it.
func _place(out: Dictionary, player: Node2D, old: Dictionary) -> Dictionary:
	var camera := player.get_node_or_null("Camera") as Camera2D
	var world_at: Vector2 = out.world
	var screen := Vector2.ZERO
	var on_screen := false
	var dir := Vector2.RIGHT
	if camera:
		var view_size := get_viewport_rect().size / camera.zoom
		var view := Rect2(camera.get_screen_center_position() - view_size / 2.0, view_size)
		var ui := (world_at - view.position) / view.size * UiScale.SCREEN
		on_screen = INSET.has_point(ui)
		var middle := INSET.get_center()
		dir = (ui - middle).normalized() if ui != middle else Vector2.DOWN
		screen = ui if on_screen else Wayfinding._edge_spot(dir).clamp(INSET.position, INSET.end)
	out.dir = dir
	out.on_screen = on_screen
	out.goal = screen.round()
	out.at = old.get("at", out.goal) if bool(old.get("on_screen", false)) == on_screen else out.goal
	return out


## The way out of [param region] toward [param goal] (in [param
## goal_region], or the area nearest [param goal] when that's ""): the first
## step of the quickest way there over the park's trails and roads
## (TravelNet.route), or, with no route, the way whose far side is nearest in
## a straight line. {label, global, to, minutes (the whole trip, 0 when
## unknown)} or {}.
static func best_exit(region: Region, goal: Vector2, goal_region: String) -> Dictionary:
	var exits: Array = _region_exits(region)
	# until the travel graph is read (on a worker thread, see
	# TravelNet.warm), the straight-line rule below stands in
	var trip := {}
	if TravelNet.is_ready():
		var target := goal_region if goal_region != "" else nearest_region(goal)
		trip = route(region.region_id, target)
	if not trip.is_empty():
		var step: Dictionary = trip.steps[0]
		var node := way_node(region, exits, step)
		if node:
			var name := short_label(str(step.label)) if str(step.label) != "" else ""
			if name == "" or step.mode in ["walk", "door"]:
				var label := str(node.get("label")) if node.get("label") != null else ""
				name = short_label(label) if label != "" else MapFog.region_name(str(step.to))
			return {"label": name, "global": node.global_position, "to": str(step.to), "minutes": int(trip.minutes), "mode": str(step.mode)}
	var best: Dictionary = {}
	var best_far := INF
	for exit: Node in exits:
		if not is_instance_valid(exit):
			continue
		var to := str(exit.get("target_region"))
		var lands := Vector2.INF
		if to != "":
			if bool(MapFog.region_data(to).get("indoors", false)) and to != goal_region:
				continue
			lands = MapFog.region_lonlat(to)
		else:
			var hub_id := str(exit.get("travel_to")) if exit.get("travel_to") else str(exit.get("drive_to")) if exit.get("drive_to") else ""
			var hub := Park.get_hub(hub_id)
			if hub:
				to = hub.id
				lands = Vector2(hub.longitude, hub.latitude)
		if lands == Vector2.INF:
			continue
		var far := 0.0 if to == goal_region else Wayfinding.meters_between(lands, goal).length()
		if far < best_far:
			best_far = far
			var label := str(exit.get("label"))
			best = {"label": short_label(label if label != "" else MapFog.region_name(to)), "global": (exit as Node2D).global_position, "to": to, "minutes": 0}
	return best


## The quickest way from one area to another over TravelNet's ways, timed
## the way a hiker would: a timed trail, road or ride takes its own minutes,
## and a walk over a seam into the next area takes the straight distance
## between the two areas' middles at a hiker's pace (TravelNet prices those
## all alike, which is fine for fast travel's fares but sends a pointer the
## long way round), and starting to drive costs DRIVE_START on top.
## {minutes, steps: [TravelNet ways]} or {}. Remembered a
## few seconds, since the sign asks several times a second.
static func route(from: String, to: String) -> Dictionary:
	if from == "" or to == "" or from == to:
		return {}
	var key := from + ">" + to + (" on skis" if SkiTouring.can_ski() else "")
	var now := Time.get_ticks_msec()
	if _routes.has(key) and now - int(_routes[key][0]) < ROUTE_KEEP_MS:
		return _routes[key][1]
	var trip := _quickest(from, to)
	if _routes.size() > 64:
		_routes.clear()
	_routes[key] = [now, trip]
	return trip


static func _quickest(from: String, to: String) -> Dictionary:
	if not TravelNet.has_region(from) or not TravelNet.has_region(to):
		return {}
	var best := {from: 0.0}
	var came := {}
	var done := {}
	while true:
		var here := ""
		var low := INF
		for id: String in best:
			if not done.has(id) and best[id] < low:
				low = best[id]
				here = id
		if here == "" or here == to:
			break
		done[here] = true
		var driving := came.has(here) and str(came[here].mode) == "drive"
		for way: Dictionary in TravelNet.ways_from(here):
			var cost: float = low + step_minutes(way)
			# getting to the car, out of the lot and parked again at the far
			# end: a drive up to the rim to walk back down shouldn't beat the
			# trail from the Valley floor (Mist Trail to Half Dome)
			if str(way.mode) == "drive" and not driving:
				cost += DRIVE_START
			if not best.has(way.to) or cost < best[way.to]:
				best[way.to] = cost
				came[way.to] = way
	if not best.has(to):
		return {}
	var steps: Array[Dictionary] = []
	var at := to
	while at != from:
		var way: Dictionary = came[at]
		steps.push_front(way)
		at = way.from
	return {"minutes": roundi(best[to]), "steps": steps}


## A hiker's minutes for one TravelNet way (see route).
static func step_minutes(way: Dictionary) -> float:
	match str(way.mode):
		"trail":
			# A trail that comes in partway along a long area (a wilderness
			# section, like Murphy Creek joining the McGee Lake trail
			# halfway) still leaves its walk on to an edge: half of it, on
			# average. Without it, a route in by a side trail and out over
			# the next seam looked quicker than the trail straight there.
			return float(way.minutes) + TravelNet.walk_minutes_of(str(way.to)) * 0.5
		"road", "drive", "shuttle":
			return float(way.minutes)
		"door":
			return float(way.minutes)
	var a := MapFog.region_lonlat(str(way.from))
	var b := MapFog.region_lonlat(str(way.to))
	if a == Vector2.INF or b == Vector2.INF:
		return float(way.minutes)
	var km := Wayfinding.meters_between(a, b).length() / 1000.0
	return maxf(float(way.minutes), km * WALK_MINUTES_PER_KM)


## The node in [param region] a TravelNet step leaves by: the exit or door
## into its area, the road exit or kiosk a drive starts from, or the
## shuttle stop. null if none is in the region.
static func way_node(region: Region, exits: Array, step: Dictionary) -> Node2D:
	var to := str(step.get("to", ""))
	var mode := str(step.get("mode", ""))
	if mode != "drive":
		for exit: Node in exits:
			if is_instance_valid(exit) and exit is Node2D and str(exit.get("target_region")) == to:
				return exit
		# the shut road, on skis (SkiTouring): it starts where the drive does
		for exit: Node in exits:
			if is_instance_valid(exit) and exit is RegionExit and (exit as RegionExit).stop_region == to:
				return exit
	else:
		for exit: Node in exits:
			if is_instance_valid(exit) and exit is RegionExit and (exit as RegionExit).stop_region == to:
				return exit
		for exit: Node in exits:
			if is_instance_valid(exit) and exit is RegionExit and ((exit as RegionExit).drive_to != "" or (exit as RegionExit).travel_to != ""):
				var hub := Park.get_hub((exit as RegionExit).drive_to if (exit as RegionExit).drive_to != "" else (exit as RegionExit).travel_to)
				if hub and (hub.id == TravelNet.region_hub(to) or hub.arrival_region == to):
					return exit
		# a road out that opens the map to drive anywhere
		for exit: Node in exits:
			if is_instance_valid(exit) and exit is RegionExit and (exit as RegionExit).travel_to != "":
				return exit
		for kiosk: Node in _things(region, "TravelPoint"):
			if is_instance_valid(kiosk):
				return kiosk
		# the road the drive goes by, or a road exit straight into the place
		var roads := str(step.get("label", "")).split(" and ")
		for exit: Node in exits:
			if not is_instance_valid(exit) or not exit is Node2D:
				continue
			var label := str(exit.get("label"))
			for road: String in roads:
				if road != "" and label.begins_with(road.strip_edges()):
					return exit
		for exit: Node in exits:
			if is_instance_valid(exit) and exit is Node2D and str(exit.get("target_region")) == to:
				return exit
	if mode == "shuttle":
		for stop: Node in _things(region, "ShuttleStop"):
			if is_instance_valid(stop):
				return stop
	return null


## The outdoor area whose middle is nearest [param lonlat] (for a stamp,
## which belongs to no area).
static func nearest_region(lonlat: Vector2) -> String:
	var best := ""
	var best_d := INF
	var regions: Dictionary = MapFog.regions() if MapFog.has_method("regions") else {}
	for id: String in regions:
		if bool(regions[id].get("indoors", false)) or not TravelNet.has_region(id):
			continue
		var at := MapFog.region_lonlat(id)
		if at == Vector2.INF:
			continue
		var d := Wayfinding.meters_between(at, lonlat).length()
		if d < best_d:
			best_d = d
			best = id
	return best


## "25 min", "1 h 20 min", "3 h".
static func time_text(minutes: int) -> String:
	if minutes < 60:
		return "%d min" % maxi(minutes, 1)
	var rounded := roundi(minutes / 10.0) * 10 if minutes < 180 else roundi(minutes / 30.0) * 30
	var hours := rounded / 60
	var rest := rounded % 60
	return "%d h" % hours if rest == 0 else "%d h %d min" % [hours, rest]


static func _region_exits(region: Region) -> Array:
	if region.has_meta("region_ways"):
		return region.get_meta("region_ways")
	if region.has_meta("tracker_exits"):
		return region.get_meta("tracker_exits")
	var exits: Array = region.find_children("*", "RegionExit", true, false)
	exits.append_array(region.find_children("*", "RegionDoor", true, false))
	region.set_meta("tracker_exits", exits)
	return exits


## "Ledge Trail, down to Curry Village" -> "Ledge Trail".
static func short_label(label: String) -> String:
	var cut := label.find(",")
	return label.substr(0, cut) if cut > 0 else label


## "120 m", "0.4 km", "3 km".
static func distance_text(meters: float) -> String:
	if meters < 1000.0:
		return "%d m" % (roundi(meters / 10.0) * 10)
	if meters < 10000.0:
		return "%.1f km" % (meters / 1000.0)
	return "%d km" % roundi(meters / 1000.0)


## The pixel in [param region] for a longitude/latitude: the inverse of
## Wayfinding.lonlat_of.
static func local_of(region: Region, lonlat: Vector2) -> Vector2:
	if GeoPins.has_pins(region.region_id):
		return GeoPins.local_of(region.region_id, lonlat)
	if region.map:
		return region.map.lonlat_to_position(lonlat)
	var anchor := region.geo_anchor
	var per_lon := Wayfinding.METERS_PER_DEGREE_LAT * cos(deg_to_rad(anchor.y))
	var meters := Vector2((lonlat.x - anchor.x) * per_lon, -(lonlat.y - anchor.y) * Wayfinding.METERS_PER_DEGREE_LAT)
	return region.get_bounds().get_center() + meters / Wayfinding.METERS_PER_PIXEL


## Where the person a tracked quest sends you to stands in this area, or
## Vector2.INF.
## Where [param quest_id]'s current step points in [param region], if its
## thing is here: an item still to find (a StoryPickup), the start of a
## route still to climb, or someone to talk to. INF when none of those is.
static func _step_spot(region: Region, quest_id: String) -> Vector2:
	var quest := QuestLog.get_quest(quest_id)
	if quest == null:
		return Vector2.INF
	var step := QuestLog.current_step(quest)
	if step.is_empty() or QuestLog.is_step_done(step):
		return _quest_spot(region, quest_id)
	# a round of things to go and see (QuestSights): the next one, if it's here
	var sight := QuestSights.next_in_round(str(step.get("ability", "")))
	if not sight.is_empty():
		var seen_from := _named(region, str(sight.node)) if sight.has("node") and region.region_id == str(sight.region) else null
		if seen_from:
			return region.to_local(seen_from.global_position)
		return Vector2.INF
	# a step that names its spot (a node in its "place")
	if str(step.get("spot", "")) != "" and region.region_id == str(step.get("place", "")):
		var node := _named(region, str(step.spot))
		if node:
			return region.to_local(node.global_position)
	match str(step.get("type", "")):
		"restored":
			# the photo point at the site, where you see how it's coming back
			var site := Restoration.get_site(str(step.get("site", "")))
			if not site.is_empty() and site.region == region.region_id:
				return site.layout.photo_point
		"work":
			# the next job of the run not yet done
			var work := Stewardship.next_work_step(quest)
			var at := Vector2.INF
			if str(work.get("task", "")) in Bikes.ERRANDS:
				# a bike to fetch, or the rack to ride it to
				var place := Bikes.errand_place(str(work.task), region.region_id)
				if place.get("region", "") == region.region_id:
					return place.at
			elif not work.is_empty():
				for spot: Dictionary in Stewardship.spots_for(str(work.task), region.region_id):
					if not Stewardship.is_done(spot.id) and at == Vector2.INF:
						at = spot.pos
			if at != Vector2.INF:
				return at
		"have":
			var items := QuestLog.have_items(step)
			for pickup: Node in _things(region, "StoryPickup"):
				if is_instance_valid(pickup) and str(pickup.get("item_id")) in items and (pickup as CanvasItem).is_visible_in_tree():
					return region.to_local((pickup as Node2D).global_position)
		"unlocked":
			# the stacked-shut cave behind the Ahwahnee
			if str(step.get("ability", "")) in GuardianGap.ABILITIES:
				for gap: Node in _things(region, "GuardianGap"):
					if is_instance_valid(gap):
						return region.to_local((gap as Node2D).global_position)
		"climbed":
			var route := str(step.get("route", ""))
			for start: Node in _things(region, "ClimbStart"):
				if not is_instance_valid(start):
					continue
				var data: RouteData = start.get("route")
				if data and data.id == route:
					return region.to_local((start as Node2D).global_position)
	return _quest_spot(region, quest_id)


## The node called [param node_name] anywhere in [param region], looked up
## once and kept (story overlays land a moment after the area).
static func _named(region: Region, node_name: String) -> Node2D:
	var cache: Dictionary = region.get_meta("tracker_named") if region.has_meta("tracker_named") else {}
	var node: Node = cache.get(node_name)
	if not is_instance_valid(node):
		node = region.find_child(node_name, true, false)
		if node == null:
			return null
		cache[node_name] = node
		region.set_meta("tracker_named", cache)
	return node as Node2D


## The region's nodes of [param type], looked up every couple of seconds
## rather than every time the sign asks.
static func _things(region: Region, type: String) -> Array:
	var cache: Dictionary = region.get_meta("tracker_things") if region.has_meta("tracker_things") else {}
	var now := Time.get_ticks_msec()
	# looked again now and then, for story things added to the area later
	if not cache.has(type) or now - int(cache[type][0]) > 2000:
		cache[type] = [now, region.find_children("*", type, true, false)]
		region.set_meta("tracker_things", cache)
	return cache[type][1]


static func _quest_spot(region: Region, quest_id: String) -> Vector2:
	var quest := QuestLog.get_quest(quest_id)
	if quest == null:
		return Vector2.INF
	var who: String = quest.giver
	var step := QuestLog.current_step(quest)
	if not step.is_empty() and str(step.get("type", "")) == "talk":
		who = str(step.target)
	var tree := region.get_tree()
	if Memorials.is_gone(who):
		var stone := _named(region, "Gravestone_" + who)
		return region.to_local(stone.global_position) if stone else Vector2.INF
	var npcs: Array = tree.get_nodes_in_group("talkers") if tree else region.find_children("*", "NPC", true, false)
	for npc: Node in npcs:
		if not (npc is NPC) or not region.is_ancestor_of(npc):
			continue
		var character: CharacterData = (npc as NPC).character
		if character and character.id == who and (npc as CanvasItem).is_visible_in_tree():
			return region.to_local((npc as Node2D).global_position)
	return Vector2.INF


func _draw() -> void:
	if _sign.is_empty() or _alpha <= 0.0:
		return
	var font := get_theme_default_font()
	var at: Vector2 = (_sign.at as Vector2).round()
	var on_screen: bool = _sign.on_screen
	if Compass.active():
		# the compass at the top names it and points the way; here only the
		# pin bobbing over the spot when it's in view
		if on_screen:
			_draw_world_pin(at + Vector2(0, [0.0, -1.0, -2.0, -1.0][_phase]), _alpha)
		return
	var dir: Vector2 = _sign.dir
	var text: String = _sign.text
	var via: String = _sign.via
	var text_w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	var via_w := font.get_string_size(via, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE - 1).x
	var box_size := Vector2(ceilf(maxf(text_w, via_w)) + 16.0, UiText.px(20.0))
	var box: Rect2
	var bob: float = [0.0, -1.0, -2.0, -1.0][_phase]
	if on_screen:
		box = Rect2(at + Vector2(-box_size.x / 2.0, -box_size.y - 14.0 + bob), box_size)
	else:
		box = Rect2(at - box_size / 2.0 - dir * Vector2(box_size.x / 2.0 + 5.0, box_size.y / 2.0 + 5.0), box_size)
	box.position = box.position.clamp(Vector2(2, 2), UiScale.SCREEN - box_size - Vector2(2, 2))
	# stay off the HUD's own panels (the place name, the clock, the goal card)
	for other in _keep_clear():
		if other.intersects(box):
			box.position.y = other.end.y + 2.0 if box.get_center().y < UiScale.SCREEN.y / 2.0 else other.position.y - box.size.y - 2.0
	box.position = box.position.clamp(Vector2(2, 2), UiScale.SCREEN - box_size - Vector2(2, 2)).round()
	var a := _alpha
	draw_rect(Rect2(box.position + Vector2(1, 1), box.size), Color(0.05, 0.03, 0.02, 0.35 * a))
	draw_rect(box.grow(1.0), Color(RIM, RIM.a * a))
	draw_rect(box, Color(CARD, CARD.a * a))
	draw_rect(Rect2(box.position, Vector2(box.size.x, 1)), Color(GOLD, a))
	draw_rect(Rect2(box.position + Vector2(0, box.size.y - 1), Vector2(box.size.x, 1)), Color(GOLD_SHADE, a))
	_draw_pin_icon(box.position + Vector2(5, 7), a)
	draw_string(font, box.position + Vector2(12, UiText.px(9.0)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color(INK, a))
	draw_string(font, box.position + Vector2(12, UiText.px(17.0)), via, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE - 1, Color(DIM, DIM.a * a))
	if on_screen:
		# a pin bobbing over the spot itself
		_draw_world_pin(at + Vector2(0, bob), a)
	else:
		var side := Vector2(-dir.y, dir.x)
		var tip := at + dir * 4.0
		draw_colored_polygon(PackedVector2Array([tip + dir, at - dir * 3.0 + side * 4.0, at - dir * 3.0 - side * 4.0]), Color(RIM, a))
		draw_colored_polygon(PackedVector2Array([tip, at - dir * 2.0 + side * 3.0, at - dir * 2.0 - side * 3.0]), Color(GOLD, a))


var _hud_panels: Array[Control] = []
var _hud_panels_for: Node = null
var _hud_panel_count := -1


## The HUD's panels showing now, in UI pixels.
func _keep_clear() -> Array[Rect2]:
	var clear: Array[Rect2] = []
	if SignPlate.rect.has_area():
		clear.append(SignPlate.rect)
	if not is_instance_valid(_hud):
		return clear
	var child_count := _hud.get_child_count()
	if _hud_panels_for != _hud or _hud_panel_count != child_count:
		_hud_panels_for = _hud
		_hud_panel_count = child_count
		_hud_panels.clear()
		for panel in _hud.find_children("*", "PanelContainer", true, false):
			if panel is Control:
				_hud_panels.append(panel as Control)
	for control in _hud_panels:
		if is_instance_valid(control) and control.is_visible_in_tree() and control.modulate.a > 0.05 and control.get_global_rect().size.x < UiScale.SCREEN.x * 0.6:
			clear.append(control.get_global_rect().grow(2.0))
	return clear


## The gold pin over a spot in view, its tip at [param tip].
func _draw_world_pin(tip: Vector2, a: float) -> void:
	draw_colored_polygon(PackedVector2Array([tip + Vector2(0, 1), tip + Vector2(-4, -6), tip + Vector2(4, -6)]), Color(RIM, a))
	draw_circle(tip + Vector2(0, -7), 4.0, Color(RIM, a))
	draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-3, -6), tip + Vector2(3, -6)]), Color(GOLD, a))
	draw_circle(tip + Vector2(0, -7), 3.0, Color(GOLD, a))
	draw_rect(Rect2(tip + Vector2(-1, -9), Vector2(1, 1)), Color(GLINT, a))


func _draw_pin_icon(at: Vector2, alpha: float) -> void:
	draw_circle(at, 3.0, Color(RIM, alpha))
	draw_circle(at, 2.0, Color(GOLD, alpha))
	draw_rect(Rect2(at + Vector2(-0.5, 2), Vector2(1, 3)), Color(GOLD, alpha))
