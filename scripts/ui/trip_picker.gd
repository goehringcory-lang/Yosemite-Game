class_name TripPicker
extends RefCounted
## Planning a trip from a trailhead, a campground or a parking kiosk, on the
## park map: every place you've found (Trailheads) is a signpost on it, the
## arrow keys hop between them, the way there is drawn in gold, and the
## note beside the map gives how long it takes and when you'd get in. [E]
## sets off. This is the open-world "fast travel from the map" in place of a
## long list of names.
##
## ParkMap draws the picture, the fog, the frame and the note; this keeps the
## choices and draws their posts and the way.

const POST_REACH := 140.0

var host: ParkMap
## The point the trip leaves from.
var from_id := ""
## [{point, trip}], home first, then quickest first.
var choices: Array[Dictionary] = []
var pick := -1
## Offer the drive between hubs ("Park map") and the sign's words.
var with_map := false
var can_read := false


func _init(map: ParkMap, from: String, offer_map: bool, offer_read: bool) -> void:
	host = map
	from_id = from
	with_map = offer_map
	can_read = offer_read
	for point: Dictionary in Trailheads.all():
		if point.id == from_id or not Trailheads.is_known(point.id):
			continue
		var trip := Trailheads.trip_to(point.id)
		if trip.is_empty():
			continue
		choices.append({"point": point, "trip": trip})
	choices.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if (a.point.id == "home") != (b.point.id == "home"):
			return a.point.id == "home"
		return a.trip.minutes < b.trip.minutes)
	# the quickest that isn't home starts picked: home is one key away
	pick = 0 if not choices.is_empty() else -1
	for i in choices.size():
		if choices[i].point.id != "home":
			pick = i
			break


func picked() -> Dictionary:
	return choices[pick] if pick >= 0 and pick < choices.size() else {}


func lonlat_of(choice: Dictionary) -> Vector2:
	var at := MapFog._v2(choice.point.get("lonlat", Vector2.ZERO))
	return at if at != Vector2.ZERO else MapFog.region_lonlat(str(choice.point.region))


## Moves to the nearest post in [param dir] on screen (over the edge of the
## window too; the view follows). True if it moved.
func step(dir: Vector2) -> bool:
	if choices.is_empty():
		return false
	var from := host._map_point(lonlat_of(choices[pick])) if pick >= 0 else host._map_point(host._here)
	var best := -1
	var best_score := INF
	for i in choices.size():
		if i == pick:
			continue
		var delta := host._map_point(lonlat_of(choices[i])) - from
		var along := delta.dot(dir)
		if along < 0.5 or along > POST_REACH:
			continue
		var off := absf(delta.dot(Vector2(-dir.y, dir.x)))
		var score := along + off * 2.5
		if score < best_score:
			best_score = score
			best = i
	if best < 0:
		return false
	pick = best
	return true


## Steps through the list in order of time (shoulder buttons, [ and ]).
func cycle(by: int) -> void:
	if not choices.is_empty():
		pick = wrapi(pick + by, 0, choices.size())


## The post nearest [param at] (canvas pixels), or -1.
func post_near(at: Vector2) -> int:
	var best := -1
	var best_d := 8.0
	for i in choices.size():
		var d := host._map_point(lonlat_of(choices[i])).distance_to(at)
		if d < best_d:
			best_d = d
			best = i
	return best


# ---------------------------------------------------------------- text

func title() -> String:
	var choice := picked()
	return str(choice.point.name) if not choice.is_empty() else "Nowhere yet"


func subtitle() -> String:
	var choice := picked()
	if choice.is_empty():
		return "Find trailheads, campgrounds and parking areas, and you can plan trips between them from here."
	var trip: Dictionary = choice.trip
	var length := Park.format_minutes(int(trip.minutes))
	if float(trip.miles) > 0.0:
		length += ", %s mi" % str(trip.miles)
	var how := ""
	if str(trip.get("via", "")) != "":
		how = " by " + str(trip.via)
	elif bool(trip.get("on_foot", false)):
		how = " on foot"
	return "%s%s." % [length, how]


func details() -> String:
	var choice := picked()
	if choice.is_empty():
		return ""
	var trip: Dictionary = choice.trip
	var text := "Arrive about %s." % str(trip.arrive)
	var area := MapFog.region_name(str(choice.point.region))
	if area != "" and area != str(choice.point.name):
		text = "In %s. %s" % [area, text]
	return text


func count_text() -> String:
	var here := Trailheads.get_point(from_id)
	return "From %s. %d of %d places found." % [str(here.get("name", "here")), Trailheads.count_known(), Trailheads.total()]


# ---------------------------------------------------------------- drawing

## Every post, the picked one gold with its name, and the way to it.
func draw(canvas: Control) -> void:
	var choice := picked()
	if not choice.is_empty():
		_draw_way(canvas, choice)
	for i in choices.size():
		if i != pick:
			_draw_post(canvas, host._map_point(lonlat_of(choices[i])), false)
	var here := Trailheads.get_point(from_id)
	if not here.is_empty():
		_draw_post(canvas, host._map_point(lonlat_of({"point": here})), false, true)
	if not choice.is_empty():
		var at := host._map_point(lonlat_of(choice))
		_draw_post(canvas, at, true)
		_draw_name(canvas, at, title())


func _draw_way(canvas: Control, choice: Dictionary) -> void:
	var trip: Dictionary = choice.trip
	var at := host._here
	var points := PackedVector2Array([at])
	for step: Dictionary in trip.get("steps", []):
		var next := MapFog.region_lonlat(str(step.to))
		if next == Vector2.INF:
			continue
		var bends := TripRoute.route_lonlats({"from": at, "to": next, "from_region": step.from, "to_region": step.to, "on_foot": not step.mode in ["drive", "road"]})
		for i in range(1, bends.size()):
			points.append(bends[i])
		at = next
	points.append(lonlat_of(choice))
	var screen := PackedVector2Array()
	for lonlat: Vector2 in points:
		screen.append(host._map_point(lonlat) + Vector2(0.5, 0.5))
	for i in range(1, screen.size()):
		host._dotted(canvas, screen[i - 1], screen[i], ParkMap.INK, 3.0, 4.0, 2.0)
	for i in range(1, screen.size()):
		host._dotted(canvas, screen[i - 1], screen[i], ParkMap.GOLD, 1.0, 4.0, 2.0)


## A little signpost: gold and bigger when picked, green for where you are.
func _draw_post(canvas: Control, at: Vector2, selected: bool, start := false) -> void:
	var o := at.floor()
	var board := ParkMap.SIGN_GOLD if selected else (ParkMap.KIOSK_GREEN if start else ParkMap.WOOD_LIGHT)
	var w := 9 if selected else 7
	var top := o + Vector2(-(w / 2), -9 if selected else -7)
	canvas.draw_rect(Rect2(o + Vector2(-1, -3), Vector2(3, 4)), ParkMap.INK)
	canvas.draw_rect(Rect2(top + Vector2(1, 1), Vector2(w, 5)), Color(ParkMap.INK, 0.5))
	canvas.draw_rect(Rect2(top, Vector2(w, 5)), ParkMap.INK)
	canvas.draw_rect(Rect2(top + Vector2(1, 1), Vector2(w - 2, 3)), board)
	canvas.draw_rect(Rect2(top + Vector2(2, 2), Vector2(w - 4, 1)), ParkMap.BROWN)
	canvas.draw_rect(Rect2(o + Vector2(0, -3), Vector2(1, 3)), ParkMap.WOOD_MID)
	if selected:
		canvas.draw_rect(Rect2(o + Vector2(-8, -13), Vector2(17, 16)), ParkMap.INK, false, 1.0)
		canvas.draw_rect(Rect2(o + Vector2(-7, -12), Vector2(15, 14)), ParkMap.GOLD, false, 1.0)


func _draw_name(canvas: Control, at: Vector2, text: String) -> void:
	var font := canvas.get_theme_default_font()
	var w := ceilf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, ParkMap.FONT_SIZE).x) + 6.0
	var spot := (at + Vector2(10, -12)).floor()
	if spot.x + w > ParkMap.WINDOW.x - 2:
		spot.x = at.x - 10 - w
	spot.y = clampf(spot.y, 2, ParkMap.WINDOW.y - 13)
	host._plaque(canvas, spot, Vector2(w, 11), ParkMap.GOLD, ParkMap.SIGN_GOLD_SHADE, ParkMap.SIGN_GOLD_LIGHT, 1.0)
	canvas.draw_string(font, spot + Vector2(3, 8), text, HORIZONTAL_ALIGNMENT_LEFT, -1, ParkMap.FONT_SIZE, ParkMap.BROWN)
