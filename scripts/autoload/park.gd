extends Node
## Yosemite's hubs, the roads and trails between them, and the seasonal
## closures that decide which ones are open.
##
## Routes come from res://data/park/routes.json, which tools/mapgen builds by
## pathfinding along the real OpenStreetMap road network.

## Your camp: where new games start and where you wake up each morning.
const HOME_REGION := "lamon_homestead"
const HOME_SPAWN := "home"

## Roads and trails that close for part of the year. "open" and "close" are
## [season, day], inclusive (seasons: 0 Spring, 1 Summer, 2 Fall, 3 Winter).
## The dates are typical ones; in the real park they depend on the snow.
const SEASONAL := {
	"tioga_road": {
		"name": "Tioga Road",
		"open": [1, 1],
		"close": [2, 23],
		"reopens": "late May or June",
		"why": "Tioga Road is closed for winter. It usually reopens in late May or June, once plows clear the snow.",
		# shut in the open world too: the high country opens with the plows
		"open_world": true,
	},
	"glacier_point_road": {
		"name": "Glacier Point Road",
		"open": [0, 22],
		"close": [2, 23],
		"reopens": "spring",
		"why": "Glacier Point Road is closed beyond Badger Pass for winter. From there it's skis, snowshoes or boots.",
		# in the open world it's shut for winter itself and no longer, so a new
		# game's first spring can still drive up
		"open_world": true,
		"open_world_open": [0, 1],
		"open_world_close": [2, 28],
	},
	"four_mile_trail": {
		"name": "Four Mile Trail",
		"open": [0, 19],
		"close": [2, 28],
		"reopens": "spring",
		"why": "The upper Four Mile Trail is closed for snow and ice. It usually reopens in spring.",
	},
	"mist_trail": {
		"name": "Mist Trail",
		"open": [0, 19],
		"close": [2, 28],
		"reopens": "spring",
		"why": "The Mist Trail above Vernal Fall and the Panorama Trail are closed for snow and ice. They usually reopen in spring.",
	},
	"half_dome_cables": {
		"name": "Half Dome cables",
		"open": [0, 24],
		"close": [2, 12],
		"reopens": "late May",
		"why": "The cables are down for the winter: the posts are pulled and the cables lie flat on the rock. Rangers put them up again in late May.",
	},
}

signal hub_unlocked(id: String)

## Open world: every area is open from the first day. Glacier Point and
## Tuolumne Meadows can be reached before their climbs, the roads and trails
## that close for snow stay open all year (except the Tioga Road, which the
## plows open each Summer 1 and the snow shuts on Fall 23, as in the real
## park: SEASONAL "open_world"), and the Half Dome cables need no
## permit. Story locks still hold: the gap in the talus stays stacked shut
## until Clark sends you in at the very end (RegionDoor.needs_quest). Climbs still
## mark hubs unlocked (unlock_hub), so their story beats play as before.
## Shop hours, the 1 AM curfew, rain on the cables and climbing gear still
## apply: they aren't locks on an area. Set false for the original, gated
## progression (the tests that check it do).
var open_world := true

var routes: Array[Dictionary] = []
## The roads stretch by stretch (data/park/roads.json): {a, b, miles,
## minutes, via, closure, spawn_a, spawn_b}. For drives from places that
## aren't a hub's arrival, like Badger Pass or Hetch Hetchy (legs_from_region).
var roads: Array[Dictionary] = []
## Road node id -> {lonlat: Vector2}.
var road_nodes: Dictionary = {}
## Ids of hubs opened during play (see HubData.starts_locked).
var unlocked_hubs: Dictionary = {}
## Peaks and falls picked out through Glacier Point's viewers (BinocularView
## ids), so the viewer's tally carries over.
var spotted_peaks: Dictionary = {}

var _hubs_by_id: Dictionary = {}
## A hub's arrival region id -> the hub's id.
var _arrival_hubs: Dictionary = {}


func _ready() -> void:
	add_to_group("persist")
	for hub in ParkAtlas.HUBS:
		_hubs_by_id[hub.id] = hub
		_arrival_hubs[hub.arrival_region if hub.arrival_region != "" else hub.id] = hub.id
	_load_routes()
	_load_roads()


func start_new_game() -> void:
	unlocked_hubs.clear()
	spotted_peaks.clear()


func get_hub(id: String) -> HubData:
	return _hubs_by_id.get(id)


func is_hub_unlocked(id: String) -> bool:
	var hub := get_hub(id)
	return hub != null and (open_world or not hub.starts_locked or unlocked_hubs.has(id))


## Opens a locked hub for travel, for example after the climb that leads there.
func unlock_hub(id: String) -> void:
	if unlocked_hubs.has(id):
		return
	unlocked_hubs[id] = true
	hub_unlocked.emit(id)


## Is this seasonal road or trail open on the current game date?
func is_open(closure: String) -> bool:
	return is_open_on(closure, GameClock.season, GameClock.day)


func is_open_on(closure: String, season: int, day: int) -> bool:
	var rule: Dictionary = SEASONAL.get(closure, {})
	if open_world and not rule.get("open_world", false):
		return true
	if rule.is_empty():
		return true
	var on := _date_index(season, day)
	var from := opens(closure)
	var to := closes(closure)
	return on >= _date_index(from[0], from[1]) and on <= _date_index(to[0], to[1])


## The first and the last day [param closure] is open, as [season, day] (the
## open world has its own for some: SEASONAL "open_world_open").
func opens(closure: String) -> Array:
	var rule: Dictionary = SEASONAL[closure]
	return rule.get("open_world_open", rule.open) if open_world else rule.open


func closes(closure: String) -> Array:
	var rule: Dictionary = SEASONAL[closure]
	return rule.get("open_world_close", rule.close) if open_world else rule.close


## Every way to leave [param hub_id], seen from that hub. Each entry has:
## to, mode ("drive" or "hike"), via, miles, minutes, open, locked,
## closed_reason, path (Array of Vector2 lon/lat, starting here), and spawn
## (the arrival point's name).
func legs_from(hub_id: String) -> Array[Dictionary]:
	var legs: Array[Dictionary] = []
	for route in routes:
		var forward: bool = route.a == hub_id
		if not forward and route.b != hub_id:
			continue
		var destination: String = route.b if forward else route.a
		var locked := not is_hub_unlocked(destination)
		var reason := get_hub(destination).locked_hint if locked else ""
		# the snow that shuts a road keeps people out, never in: from
		# Tuolumne the drive down stays open (HighCountry.snow_lets_out)
		var leaving := HighCountry.snow_lets_out(_arrival_of(hub_id), _arrival_of(destination))
		for closure: String in route.closures:
			if reason == "" and not is_open(closure) and not leaving:
				reason = SEASONAL[closure].why
		var path: Array[Vector2] = []
		for point: Array in route.path:
			path.append(Vector2(point[0], point[1]))
		if not forward:
			path.reverse()
		var base_minutes := int(route.minutes_ab if forward else route.minutes_ba)
		var travel_minutes := maxi(5, roundi(base_minutes * (1.0 - Perks.bonus("high_country_timing") - Perks.bonus("trail_sense"))))
		legs.append({
			"id": route.id,
			"to": destination,
			"mode": route.mode,
			"via": route.via,
			"miles": route.miles,
			"minutes": travel_minutes,
			"open": reason == "",
			"locked": locked,
			"closed_reason": reason,
			"path": path,
			"spawn": route.spawn_b if forward else route.spawn_a,
		})
	return legs


## The drives out of [param region_id], in the same shape as legs_from: from
## a hub's arrival (Yosemite Village, Glacier Point...) or an area that isn't
## on the road table, its hub's legs; from a stop along a road (Badger Pass,
## Crane Flat, White Wolf, Hetch Hetchy), the quickest way by road to each
## hub's arrival, its own hub's included, priced stretch by stretch, so
## Badger Pass is 20 miles from the Valley, not Glacier Point's 30. A hub that
## can't be reached keeps its leg's closed or locked reason.
func legs_from_region(region_id: String, hub_id: String) -> Array[Dictionary]:
	var own := legs_from(hub_id)
	if not road_nodes.has(region_id) or _is_arrival(region_id):
		return own
	var best := {region_id: 0.0}
	var came := {}
	var done := {}
	while true:
		var here := ""
		var low := INF
		for id: String in best:
			if not done.has(id) and best[id] < low:
				low = best[id]
				here = id
		if here == "":
			break
		done[here] = true
		for step in _road_steps(here):
			var cost: float = low + step.minutes
			if not best.has(step.to) or cost < best[step.to]:
				best[step.to] = cost
				came[step.to] = step
	var legs: Array[Dictionary] = []
	for hub in ParkAtlas.HUBS:
		var arrival := hub.arrival_region if hub.arrival_region != "" else hub.id
		if best.has(arrival) and arrival != region_id:
			var steps: Array[Dictionary] = []
			var at := arrival
			while at != region_id:
				steps.push_front(came[at])
				at = came[at].from
			var miles := 0.0
			var vias: PackedStringArray = []
			var path: Array[Vector2] = [road_nodes[region_id].lonlat]
			for step in steps:
				miles += float(step.miles)
				path.append_array(step.path)
				for part in str(step.via).replace(" and ", ", ").split(","):
					if part.strip_edges() != "" and not vias.has(part.strip_edges()):
						vias.append(part.strip_edges())
			legs.append({
				"id": "%s-%s" % [region_id, hub.id],
				"to": hub.id,
				"mode": "drive",
				"via": ", ".join(vias),
				"miles": snappedf(miles, 0.1),
				"minutes": maxi(5, roundi(best[arrival] * (1.0 - Perks.bonus("high_country_timing") - Perks.bonus("trail_sense")))),
				"open": true,
				"locked": false,
				"closed_reason": "",
				"path": path,
				"spawn": steps[-1].spawn,
			})
			continue
		for leg in own:
			if leg.to == hub.id and not leg.open:
				legs.append(leg)
				break
	return legs


## The open stretches of road out of [param node] (a road_nodes id): each
## {from, to, minutes, miles, via, spawn, path}. Between hubs' arrivals the
## open hub legs count too, so a drive can go the long way round.
func road_ways(node: String) -> Array[Dictionary]:
	return _road_steps(node)


func _road_steps(node: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for road in roads:
		var forward: bool = road.a == node
		if not forward and road.b != node:
			continue
		var to: String = road.b if forward else road.a
		if str(road.get("closure", "")) != "" and not is_open(road.closure) and not HighCountry.snow_lets_out(node, to):
			continue
		var hub := _hub_of(to)
		if hub != "" and not is_hub_unlocked(hub):
			continue
		out.append({"from": node, "to": to, "minutes": int(road.minutes), "miles": float(road.miles), "via": str(road.via),
				"spawn": str(road.spawn_b if forward else road.spawn_a), "path": [road_nodes[to].lonlat]})
	if _is_arrival(node):
		for leg in legs_from(_hub_of(node)):
			if not leg.open:
				continue
			var hub := get_hub(leg.to)
			var arrival := hub.arrival_region if hub.arrival_region != "" else hub.id
			# the leg's own minutes, before perks (legs_from_region takes them off once)
			var route := _route_by_id(str(leg.id))
			var minutes := int(route.minutes_ab if route.a == _hub_of(node) else route.minutes_ba) if not route.is_empty() else int(leg.minutes)
			out.append({"from": node, "to": arrival, "minutes": minutes, "miles": float(leg.miles), "via": str(leg.via),
					"spawn": str(leg.spawn), "path": leg.path})
	return out


func _route_by_id(id: String) -> Dictionary:
	for route in routes:
		if route.id == id:
			return route
	return {}


## Where [param hub_id]'s drives arrive (its arrival region, or itself).
func _arrival_of(hub_id: String) -> String:
	var hub := get_hub(hub_id)
	return hub.arrival_region if hub != null and hub.arrival_region != "" else hub_id


## Is [param region_id] where some hub's drives arrive?
func _is_arrival(region_id: String) -> bool:
	return _hub_of(region_id) != "" and _arrival_hubs.has(region_id)


## The hub whose arrival [param region_id] is, or a road stop's hub
## (from the regions' scenes, through TravelNet), or "".
func _hub_of(region_id: String) -> String:
	if _arrival_hubs.has(region_id):
		return _arrival_hubs[region_id]
	return TravelNet.region_hub(region_id) if region_id != "chinquapin" else ""


## The quickest open-or-closed leg from one hub to another, or {} if none.
func best_leg(from_hub: String, to_hub: String, mode := "") -> Dictionary:
	var best := {}
	for leg in legs_from(from_hub):
		if leg.to != to_hub or (mode != "" and leg.mode != mode):
			continue
		if best.is_empty() or (leg.open and not best.open) or (leg.open == best.open and leg.minutes < best.minutes):
			best = leg
	return best


static func format_minutes(minutes: int) -> String:
	var hours := floori(minutes / 60.0)
	if hours == 0:
		return "%d min" % minutes
	if minutes % 60 == 0:
		return "%d hr" % hours
	return "%d hr %d min" % [hours, minutes % 60]


func save_data() -> Dictionary:
	return {"unlocked_hubs": unlocked_hubs.keys(), "spotted_peaks": spotted_peaks.keys()}


func load_data(data: Dictionary) -> void:
	unlocked_hubs.clear()
	for id in data.get("unlocked_hubs", []):
		unlocked_hubs[str(id)] = true
	spotted_peaks.clear()
	for id in data.get("spotted_peaks", []):
		spotted_peaks[str(id)] = true


## Nights from today until [param closure] next opens (0 if it's open now).
func nights_until_open(closure: String) -> int:
	var rule: Dictionary = SEASONAL.get(closure, {})
	if rule.is_empty() or is_open(closure):
		return 0
	var year_days := 4 * GameClock.DAYS_PER_SEASON
	var from := opens(closure)
	return posmod(_date_index(from[0], from[1]) - _date_index(GameClock.season, GameClock.day), year_days)


func _date_index(season: int, day: int) -> int:
	return season * GameClock.DAYS_PER_SEASON + day - 1


func _load_routes() -> void:
	var path := "res://data/park/routes.json"
	if not FileAccess.file_exists(path):
		push_warning("No routes yet. Run tools/mapgen to build %s." % path)
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(data) != TYPE_DICTIONARY:
		push_error("Could not read %s" % path)
		return
	for route: Dictionary in data.get("routes", []):
		routes.append(route)


func _load_roads() -> void:
	var path := "res://data/park/roads.json"
	if not FileAccess.file_exists(path):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(data) != TYPE_DICTIONARY:
		push_error("Could not read %s" % path)
		return
	for id: String in data.get("nodes", {}):
		var at: Array = data.nodes[id].lonlat
		road_nodes[id] = {"lonlat": Vector2(at[0], at[1])}
	for road: Dictionary in data.get("roads", []):
		roads.append(road)
