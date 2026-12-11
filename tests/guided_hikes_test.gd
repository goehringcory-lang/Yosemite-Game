extends Node
## The High Sierra Camp loop and Ranger Dick Ewart's guided hikes on it
## (GuidedHikes):
## - the loop can be hiked on trail all the way round: Tuolumne Meadows,
##   Glen Aulin, May Lake, over the Tioga Road at Tenaya Lake, Sunrise,
##   Merced Lake, Vogelsang and back, each area's stretch on its trail (a
##   step or two off it round a tent is fine) from where you come in to the
##   camp and on to the trail out, and the Tenaya Lake stretch crosses the
##   road;
## - Dick and his four hikers have characters, art, faces and lines, and
##   every sentence Dick says ends with "anyway";
## - their six days go round the loop in order, one camp a night, by the
##   loop's own trails (no drives), the hikers a minute or so behind him,
##   every stop and walk measured, only while the camps are open.
## Run: godot --headless --path . res://tests/guided_hikes_test.tscn
## Exit code is the number of failed checks.

const Terrain := preload("res://scripts/world/terrain.gd")
const FindWalk := preload("res://scripts/story/find_walk.gd")

## Each area's stretch of the loop: [area, from, to], a spot or "exit:<name>"
## (the trail out). Camps are walked to on the way through.
const LEGS := [
	["tuolumne_meadows", "tuolumne_lodge", "soda_springs"],
	["tuolumne_meadows", "soda_springs", "exit:GlenAulinTrail"],
	["glen_aulin", "south", "hsc_glen_aulin"],
	["glen_aulin", "hsc_glen_aulin", "exit:MayLakeTrail"],
	["mcgee_lake", "north", "exit:ToMayLake"],
	["may_lake", "glen_aulin_trail", "camp"],
	["may_lake", "camp", "exit:MayLakeRoad"],
	["tenaya_lake", "may_lake_road", "exit:SunriseLakesTrail"],
	["clouds_rest", "north", "exit:SunriseLakesTrail"],
	["sunrise_lakes", "west", "exit:ToSunriseCamp"],
	["sunrise_camp", "sunrise_lakes_trail", "camp"],
	["sunrise_camp", "camp", "exit:MercedLakeTrail"],
	["echo_creek", "west", "exit:ToMercedLake"],
	["merced_lake", "west", "camp"],
	["merced_lake", "camp", "exit:FletcherCreekTrail"],
	["fletcher_creek", "south", "exit:ToVogelsang"],
	["vogelsang", "merced_lake_trail", "camp"],
	["vogelsang", "camp", "exit:ToTuolumne"],
	["tuolumne_meadows", "rafferty_creek_trail", "tuolumne_lodge"],
]
## How far from the trail's ground a hiker may step (round a tent cabin or a
## tree beside the trail) and still be on it.
const TRAIL_REACH := 48.0
## How near the far end the trail must come (a trail post stands just off it).
const END_REACH := 40.0

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	test_people()
	test_days()
	await test_trail()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func test_people() -> void:
	var plans := GuidedHikes.plans()
	var ids: Array = [GuidedHikes.LEADER] + GuidedHikes.HIKERS
	var missing := []
	for id: String in ids:
		var path: String = plans[id].get("character", Travelers.CHARACTER_DIR % id)
		var character: CharacterData = load(path) if ResourceLoader.exists(path) else null
		if character == null or character.id != id or character.sprite_sheet == null or character.idle_lines.size() < 2 \
				or not ResourceLoader.exists("res://assets/sprites/portraits/%s.png" % id):
			missing.append(id)
		elif id != GuidedHikes.LEADER and not (character.visitor and "Not a historical figure" in character.bio):
			missing.append(id)
	check(missing.is_empty(), "Dick and his hikers have characters, art, faces and lines %s" % [missing])
	var dick: CharacterData = load(GuidedHikes.LEADER_CHARACTER)
	check(dick != null and dick.display_name == "Ranger Dick Ewart", "the leader is Ranger Dick Ewart")
	# Everything Dick says, every sentence of it, ends with "anyway".
	var said: Array = GuidedHikes.REST_LINES.duplicate()
	if dick:
		said.append_array(dick.idle_lines)
	for day: Array in GuidedHikes.DAYS:
		for stop: Dictionary in day:
			said.append_array(stop.get("going", []) + stop.lines)
	var not_anyway := []
	var long_lines := []
	for text: String in said:
		for sentence in _sentences(text):
			if not sentence.trim_suffix(".").trim_suffix("?").trim_suffix("!").ends_with(", anyway") \
					and not sentence.trim_suffix(".").trim_suffix("?").trim_suffix("!").ends_with(" anyway"):
				not_anyway.append(sentence)
	for id: String in plans:
		for stops: Array in plans[id].rotation:
			for stop: Dictionary in stops:
				for text: String in stop.get("going", []) + stop.get("lines", []):
					if DialogueBox.pages(text).size() > 1:
						long_lines.append(text)
	check(said.size() > 20 and not_anyway.is_empty(), "every sentence Dick says ends with \"anyway\" %s" % [not_anyway])
	check(long_lines.is_empty(), "every line fits on one page %s" % [long_lines])


## [param text]'s sentences, each with its stop.
func _sentences(text: String) -> Array:
	var out := []
	var start := 0
	for i in text.length():
		if text[i] in [".", "?", "!"] and (i == text.length() - 1 or text[i + 1] == " "):
			out.append(text.substr(start, i - start + 1).strip_edges())
			start = i + 1
	if start < text.length() and text.substr(start).strip_edges() != "":
		out.append(text.substr(start).strip_edges())
	return out


func test_days() -> void:
	Travelers.forget()
	var plans := Travelers.plans()
	var lead: Dictionary = plans[GuidedHikes.LEADER]
	var days: Array = lead.rotation
	check(days.size() == 6, "the loop takes six days (%d)" % days.size())
	# one camp a night, round the loop in order, each day starting where the
	# last one ended, and back to Tuolumne at the end
	var nights := []
	var follows := true
	for i in days.size():
		nights.append(days[i][-1].region)
		if days[i][0].region != days[i - 1][-1].region or days[i][0].spot != days[i - 1][-1].spot:
			follows = false
	check(nights == ["glen_aulin", "may_lake", "sunrise_camp", "merced_lake", "vogelsang", "tuolumne_meadows"],
			"a night at each camp in the loop's order, then home to Tuolumne %s" % [nights])
	check(follows, "each day starts where the day before ended")
	# the areas walked through, by the loop's own trails
	var walked := PackedStringArray()
	var trails := true
	var timed: Dictionary = Travelers.walks().get("timed", {})
	var links: Dictionary = Travelers.walks().get("links", {})
	for stops: Array in days:
		for i in range(1, stops.size()):
			var path := PackedStringArray(stops[i].get("via", [stops[i].region]))
			if path[0] != stops[i - 1].region or path[-1] != stops[i].region:
				trails = false
			for j in range(1, path.size()):
				var on_foot: bool = links.get(path[j - 1], {}).has(path[j]) or timed.get(path[j - 1], {}).has(path[j])
				if not on_foot:
					trails = false
			for area in path:
				if walked.is_empty() or walked[-1] != area:
					walked.append(area)
	check(walked == PackedStringArray(GuidedHikes.LOOP_AREAS), "round the loop through %s" % [walked])
	check(trails, "every stretch is a trail or seam that's measured, walked area to area")
	# the timed stretches are trails, not drives
	var drives := []
	for here: String in GuidedHikes.LOOP_AREAS:
		for there: String in timed.get(here, {}):
			if there in GuidedHikes.LOOP_AREAS and " Road" in str(timed[here][there][0]):
				drives.append("%s -> %s" % [here, there])
	check(drives.is_empty(), "no stretch of the loop is a drive %s" % [drives])
	# every stop and walk measured, every day of the six
	var missing := []
	for id: String in [GuidedHikes.LEADER] + GuidedHikes.HIKERS:
		for stops: Array in plans[id].rotation:
			for i in stops.size():
				if Travelers.spot_point(stops[i].region, Travelers.point_of(id, stops[i])) == Vector2.INF:
					missing.append("%s stop %s" % [id, Travelers.point_of(id, stops[i])])
				if i == 0:
					continue
				for walk: Dictionary in Travelers.walk_segments(id, stops[i - 1], stops[i]):
					if walk.has("region") and Travelers.route(walk.region, walk.a, walk.b).size() < 2:
						missing.append("%s %s -> %s" % [walk.region, walk.a, walk.b])
	check(missing.is_empty(), "every stop and walk is measured (run tools/travelers/measure_walks.tscn) %s" % [missing])
	# each day: no gaps, every stop reached before they go in
	var late := []
	for n in days.size():
		var day := Travelers.day_of(GuidedHikes.LEADER, GameClock.Season.SUMMER, false, 14, n)
		var stops := day.filter(func(s: Dictionary) -> bool: return s.kind == "stop")
		var gaps := false
		for i in range(1, day.size()):
			if absf(day[i].from - day[i - 1].to) > 0.01 or day[i].to < day[i].from:
				gaps = true
		if gaps or stops.size() != days[n].size() or stops[-1].from > 18 * 60:
			late.append(n + 1)
	check(late.is_empty(), "each day runs on with no gaps, into camp before evening (late: %s)" % [late])
	# the hikers walk a minute or more behind Dick
	var lead_day := Travelers.day_of(GuidedHikes.LEADER, GameClock.Season.SUMMER, false, 14, 1)
	var behind := true
	for k in GuidedHikes.HIKERS.size():
		var day := Travelers.day_of(GuidedHikes.HIKERS[k], GameClock.Season.SUMMER, false, 14, 1)
		var first_walk: Array = day.filter(func(s: Dictionary) -> bool: return s.kind == "walk")
		var lead_walk: Array = lead_day.filter(func(s: Dictionary) -> bool: return s.kind == "walk")
		if first_walk.is_empty() or first_walk[0].from < lead_walk[0].from + GuidedHikes.GAP * (k + 1) - 0.01:
			behind = false
	check(behind, "the hikers set off behind Dick, one after another")
	# only while the camps are open
	check(not Travelers.day_of(GuidedHikes.HIKERS[0], GameClock.Season.SUMMER, true, 15).is_empty(),
			"the group walks in the rain too")
	var fall := Travelers.day_of(GuidedHikes.LEADER, GameClock.Season.FALL, false, HighSierraCamps.FALL_DAYS_OPEN + 1)
	check(fall.size() == 1 and fall[0].get("rest", false) and fall[0].region == "tuolumne_meadows",
			"with the camps closed, Dick stays at Tuolumne")
	check(Travelers.day_of(GuidedHikes.HIKERS[0], GameClock.Season.FALL, false, HighSierraCamps.FALL_DAYS_OPEN + 1).is_empty()
			and Travelers.day_of(GuidedHikes.LEADER, GameClock.Season.WINTER, false).is_empty(),
			"and the hikers have gone home; in winter nobody's out")


## Each area's stretch of the loop is on trail, and the Tenaya Lake stretch
## crosses the Tioga Road.
func test_trail() -> void:
	var off_trail := []
	var no_way := []
	var crossed := false
	for leg: Array in LEGS:
		var region: Region = (load("res://scenes/regions/%s.tscn" % leg[0]) as PackedScene).instantiate()
		add_child(region)
		StoryContent.attach(region)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var grid := WalkGrid.finer(region, 8, Vector2(20, 12))
		var a := _point(region, grid, leg[1])
		var b := _point(region, grid, leg[2])
		var way := grid.route(a, b) if a != Vector2.INF and b != Vector2.INF else PackedVector2Array()
		if way.is_empty():
			no_way.append("%s %s -> %s" % leg)
		else:
			var gap := _trail_gap(region, grid, a, b)
			if gap > END_REACH:
				off_trail.append("%s %s -> %s (trail stops %d px short)" % [leg[0], leg[1], leg[2], gap])
			if leg[0] == "tenaya_lake":
				crossed = _crosses(region, a, way, Terrain.ROAD)
		remove_child(region)
		region.free()
	check(no_way.is_empty(), "every stretch of the loop can be walked %s" % [no_way])
	check(off_trail.is_empty(), "and walked on its trail %s" % [off_trail])
	check(crossed, "from the May Lake Road to the Sunrise Trail at Tenaya Lake, you cross the Tioga Road")


func _point(region: Region, grid: WalkGrid, point: String) -> Vector2:
	var node: Node2D = null
	if point.begins_with("exit:"):
		node = region.find_child(point.trim_prefix("exit:"), true, false) as Node2D
	else:
		node = region.get_spawn(point)
	return grid.nearest_open(region.to_local(node.global_position)) if node else Vector2.INF


## How far short of [param b] you have to leave the trail, walking from
## [param a] (within TRAIL_REACH of the trail's ground all the way): 0 if it
## goes all the way.
func _trail_gap(region: Region, grid: WalkGrid, a: Vector2, b: Vector2) -> float:
	const STEP := 8.0
	var ground := region.get_ground()
	var start := Vector2i((a / STEP).round())
	var seen := {}
	var queue: Array[Vector2i] = []
	for dy in range(-8, 9):
		for dx in range(-8, 9):
			var c := start + Vector2i(dx, dy)
			if grid.is_open(Vector2(c) * STEP):
				seen[c] = true
				queue.append(c)
	var best := INF
	var i := 0
	while i < queue.size():
		var c: Vector2i = queue[i]
		i += 1
		best = minf(best, (Vector2(c) * STEP).distance_to(b))
		for n: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = c + n
			if seen.has(q):
				continue
			var p := Vector2(q) * STEP
			if not grid.is_open(p) or not Backpacking.near_type(ground, region.to_global(p), FindWalk.PATHS, TRAIL_REACH):
				continue
			seen[q] = true
			queue.append(q)
	return best


func _crosses(region: Region, a: Vector2, way: PackedVector2Array, type: int) -> bool:
	var ground := region.get_ground()
	var points := way.duplicate()
	points.insert(0, a)
	for i in range(1, points.size()):
		var steps := maxi(1, int(points[i - 1].distance_to(points[i]) / 8.0))
		for k in steps:
			if Backpacking.type_at(ground, region.to_global(points[i - 1].lerp(points[i], (k + 0.5) / steps))) == type:
				return true
	return false
