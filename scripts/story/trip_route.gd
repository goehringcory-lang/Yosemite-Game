class_name TripRoute
extends RefCounted
## The way a trip that takes clock time (a drive, a long trail, a shuttle
## ride) runs across the park, as real longitude/latitude points. MapFog
## clears it on the map once you've made the trip. Nothing is shown while
## you travel: the screen fades and the clock moves on (World.go_to_region).

## A route whose ends are both this close (meters) to the trip's ends is the
## road being driven; further, the trip runs straight instead.
const ROAD_SNAP := 1500.0
## A road is only followed if it's at most this many times as long as the
## straight way (Glacier Point Road ends right above Curry Village, but
## the drive there is no way to cross the Valley floor).
const MOST_DETOUR := 2.5

## Trails that bend well away from a straight line, by "from>to" region ids:
## the real longitude/latitude they pass through on the way.
const TRAIL_BENDS := {
	"happy_isles>glacier_point": [Vector2(-119.5440, 37.7277), Vector2(-119.5330, 37.7250), Vector2(-119.5520, 37.7190), Vector2(-119.5640, 37.7230)],
	"glacier_point>happy_isles": [Vector2(-119.5640, 37.7230), Vector2(-119.5520, 37.7190), Vector2(-119.5330, 37.7250), Vector2(-119.5440, 37.7277)],
	"little_yosemite_valley>happy_isles": [Vector2(-119.5330, 37.7250), Vector2(-119.5440, 37.7277)],
	"little_yosemite_valley>half_dome": [Vector2(-119.5190, 37.7420)],
	"half_dome>little_yosemite_valley": [Vector2(-119.5190, 37.7420)],
}


## The trip as longitude/latitude points: the stretch of a park road both
## ends lie on (driving), a trail's known bends (on foot), or else straight.
static func route_lonlats(info: Dictionary) -> PackedVector2Array:
	var from: Vector2 = info.from
	var to: Vector2 = info.to
	var out := PackedVector2Array([from])
	var bends: Array = TRAIL_BENDS.get("%s>%s" % [info.get("from_region", ""), info.get("to_region", "")], [])
	if not bends.is_empty():
		out.append_array(PackedVector2Array(bends))
	elif not bool(info.get("on_foot", false)):
		var road := road_between(from, to, info.get("path", []))
		out.append_array(road)
	out.append(to)
	return out


## The stretch of road from near [param from] to near [param to]: of
## [param preferred] if it reaches both, else of any of the park's routes
## (Park.routes) that does. Empty when no road does.
static func road_between(from: Vector2, to: Vector2, preferred: Array = []) -> PackedVector2Array:
	var candidates: Array = []
	if not preferred.is_empty():
		candidates.append(preferred)
	for route: Dictionary in Park.routes:
		var path: Array = []
		for point: Array in route.path:
			path.append(Vector2(point[0], point[1]))
		candidates.append(path)
	var best := PackedVector2Array()
	var best_score := INF
	for path: Array in candidates:
		var i := _nearest(path, from)
		var j := _nearest(path, to)
		if i < 0 or i == j:
			continue
		var gap_a := Wayfinding.meters_between(from, path[i]).length()
		var gap_b := Wayfinding.meters_between(to, path[j]).length()
		if gap_a > ROAD_SNAP or gap_b > ROAD_SNAP or gap_a + gap_b >= best_score:
			continue
		var straight := Wayfinding.meters_between(from, to).length()
		var along := 0.0
		for k in range(mini(i, j), maxi(i, j)):
			along += Wayfinding.meters_between(path[k], path[k + 1]).length()
		if along > straight * MOST_DETOUR + 500.0:
			continue
		best_score = gap_a + gap_b
		best = PackedVector2Array()
		var step := 1 if j > i else -1
		var k := i
		while true:
			best.append(path[k])
			if k == j:
				break
			k += step
	return best


static func _nearest(path: Array, to: Vector2) -> int:
	var best := -1
	var best_d := INF
	for k in path.size():
		var d := Wayfinding.meters_between(to, path[k]).length_squared()
		if d < best_d:
			best_d = d
			best = k
	return best

