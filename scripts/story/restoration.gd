extends Node
## Places brought back from old damage (autoload "Restoration"): a meadow the
## sheep stripped and gullied in the 1860s to 1900s, and later, perhaps, a
## lake where the frogs come back. A site is damaged when the player first
## finds it, the player does the work (Stewardship "work" steps, spots in
## Stewardship.SPOTS), and then it recovers by itself, a stage at a time,
## over the seasons that follow. The player has to come back to see it.
##
## How a site works:
##   - SITES lists each site: its region, the area it covers, the work tasks
##     that make it "worked", and its TIMELINE: when each later stage arrives,
##     counted from the day the last of the work was done.
##   - The one thing saved is that day (finished), plus the highest stage the
##     player has been told about (told). Every stage is worked out from the
##     calendar, so nothing has to tick while the player is away, the Tioga
##     closure needs no special case, and an old save simply has no sites
##     finished.
##   - dress(region) puts a RestorationPatch in each site's region (StoryContent
##     calls it on the first visit). The patch draws the site as it is today:
##     bare ground and a gully at first, then water, sedge, flowers and life.
##   - Other systems ask: stage(), is_complete() (the rare plant grows only
##     then; see Herbarium "restored"), wildlife_odds() (more deer and owls at a
##     thriving meadow), extra_forage() (more to gather there).
##   - A quest step {"type": "restored", "site": id, "stage": name} is done once
##     the site has reached that stage (QuestLog.is_step_done).
## See docs/RESTORATION.md for adding a site.

signal changed
## The player has just seen a site at a new stage for the first time.
signal stage_seen(site_id: String, stage: int)

## The stages every site goes through, in order. A site with fewer visible
## differences can share looks between stages, but the order is fixed.
enum Stage { DAMAGED, WORKED, WETTING, SEDGES, FLOWERS, THRIVING }
const STAGE_IDS := ["damaged", "worked", "wetting", "sedges", "wildflowers", "thriving"]
const STAGE_NAMES := ["Damaged", "Worked", "Holding water", "Sedges coming in", "In flower", "Thriving"]

## Each site:
##   "name":      what it's called in a sentence; "title": on the photo point
##   "region":    the region it's in
##   "rect":      the area it covers, in the region's pixels (what the patch
##                draws over, where extra forage goes)
##   "look":      how RestorationPatch draws it ("meadow")
##   "tasks":     Stewardship tasks; once every spot of every one is done, the
##                site is worked, and that day starts the clock
##   "timeline":  for each stage after WORKED, when it arrives: {"days": n}
##                days after the work, or {"years": n, "season": s, "day": d}
##                (that day of that season, n years after the year the work
##                was done)
##   "news":      what the HUD says the first time the player is in the
##                region at each new stage (by stage id)
##   "photo":     the photo point's caption at each stage
##   "wildlife":  how much likelier deer and owls are here when thriving
##   "forage":    how many more things to gather in it when thriving
const SITES := {
	"cathedral_meadow": {
		"name": "the meadow below Cathedral Lakes",
		"title": "Cathedral Lakes Meadow",
		"region": "cathedral_lakes",
		"rect": Rect2(1310, 1040, 590, 240),
		"look": "meadow",
		"tasks": ["meadow_gully", "meadow_rut", "meadow_lodgepole", "meadow_sedge", "meadow_well", "meadow_seed", "meadow_trails"],
		"timeline": {
			"wetting": {"days": 7},
			# the snow lies on this meadow into late summer most years
			# (Climate.mountain_snow at 9,450 ft): sedge as it melts out,
			# flowers a week behind, and the full meadow from early fall
			"sedges": {"years": 1, "season": GameClock.Season.SUMMER, "day": 18},
			"wildflowers": {"years": 1, "season": GameClock.Season.SUMMER, "day": 24},
			"thriving": {"years": 1, "season": GameClock.Season.FALL, "day": 4},
		},
		"news": {
			"worked": "The plugs are in, the seed is down and the shortcuts are roped. Now it's the meadow's turn.",
			"wetting": "The gully below Cathedral Lakes is holding water behind your rock plugs. The ground on either side is dark and soft again.",
			"sedges": "After the snowmelt, sedge has knit across the old bare ground below Cathedral Lakes. The gully is a green swale now.",
			"wildflowers": "The meadow below Cathedral Lakes is in flower: shooting stars, elephant's heads and asters where the dust was.",
			"thriving": "The meadow below Cathedral Lakes is humming: bees in the clover, a deer at the edge, and the ground squelches under your boots.",
		},
		"photo": {
			"damaged": "A gully cuts the meadow, and the ground on either side is dust and pebbles. Lodgepoles are walking in from the edge.",
			"worked": "Rock and sod plugs across the gully, sedge plugs in rows, seed on the bare ground, and rope across the shortcuts.",
			"wetting": "The water's backed up behind the plugs. The gully holds a chain of pools, and the dust beside it is dark with wet.",
			"sedges": "Sedge has closed over most of the bare ground. The gully is a shallow swale with water standing in it.",
			"wildflowers": "Flowers all through the sedge: shooting stars, elephant's heads, asters, paintbrush.",
			"thriving": "Thick, wet, green to the edges. Bees and butterflies, a ground squirrel standing up to look at you, deer tracks in the mud.",
		},
		"wildlife": 2.5,
		"forage": 4,
		# what RestorationPatch draws: the gully (downstream last, where it
		# meets the creek), the old stock rut, and where the photo point stands
		"layout": {
			"gully": [Vector2(1750, 1196), Vector2(1748, 1150), Vector2(1746, 1108), Vector2(1744, 1070), Vector2(1742, 1048)],
			"rut": [Vector2(1590, 1250), Vector2(1540, 1200), Vector2(1490, 1150), Vector2(1446, 1090)],
			"photo_point": Vector2(1612, 1108),
		},
	},
}

## Site id -> the day index (see day_index()) its work was finished.
var finished: Dictionary = {}
## Site id -> the highest stage the player has been told about.
var told: Dictionary = {}
## The day index and region of the last morning the player woke up out in
## the backcountry (see woke_out_today()).
var woke_day := -1
var woke_region := ""


func _ready() -> void:
	add_to_group("persist")
	Stewardship.changed.connect(_check_worked)


func start_new_game() -> void:
	finished = {}
	told = {}
	woke_day = -1
	woke_region = ""
	changed.emit()


## Days since the start of the game, for any day (day 1 of spring, year 1 is 0).
static func day_index(day: int, season: int, year: int) -> int:
	return ((year - 1) * 4 + season) * GameClock.DAYS_PER_SEASON + day - 1


static func today() -> int:
	return day_index(GameClock.day, GameClock.season, GameClock.year)


static func get_site(site_id: String) -> Dictionary:
	return SITES.get(site_id, {})


## The sites in [param region_id].
static func sites_in(region_id: String) -> Array[String]:
	var out: Array[String] = []
	for id: String in SITES:
		if SITES[id].region == region_id:
			out.append(id)
	return out


## The site a Stewardship task belongs to, or "".
static func site_of_task(task: String) -> String:
	for id: String in SITES:
		if task in SITES[id].tasks:
			return id
	return ""


static func stage_index(stage_id: String) -> int:
	return STAGE_IDS.find(stage_id)


## True once every spot of every task of the site is done.
func all_work_done(site_id: String) -> bool:
	for task: String in get_site(site_id).get("tasks", []):
		if Stewardship.count(task) < Stewardship.spots_for(task).size():
			return false
	return true


## How many of the site's work spots are done, and how many there are.
func work_progress(site_id: String) -> Vector2i:
	var done := 0
	var total := 0
	for task: String in get_site(site_id).get("tasks", []):
		done += Stewardship.count(task)
		total += Stewardship.spots_for(task).size()
	return Vector2i(done, total)


## The day [param stage] arrives at [param site_id], or -1 if the work isn't
## finished yet.
func stage_day(site_id: String, stage: int) -> int:
	if not finished.has(site_id):
		return -1
	var start: int = finished[site_id]
	if stage <= Stage.WORKED:
		return start
	var when: Dictionary = get_site(site_id).timeline.get(STAGE_IDS[stage], {})
	var at := start
	if when.has("days"):
		at = start + int(when.days)
	else:
		# floored, so a finish day set before the game began (age_to) still
		# falls in a year
		var year := floori(float(start) / (4 * GameClock.DAYS_PER_SEASON)) + 1
		at = day_index(int(when.get("day", 1)), int(when.get("season", 0)), year + int(when.get("years", 0)))
	# never earlier than the stage before it
	return maxi(at, stage_day(site_id, stage - 1))


## The site's stage today (a Stage).
func stage(site_id: String) -> int:
	if not finished.has(site_id):
		return Stage.DAMAGED
	var now := today()
	var reached: int = Stage.WORKED
	for s in range(Stage.WETTING, Stage.THRIVING + 1):
		if stage_day(site_id, s) <= now:
			reached = s
	return reached


func stage_id(site_id: String) -> String:
	return STAGE_IDS[stage(site_id)]


func stage_name(site_id: String) -> String:
	return STAGE_NAMES[stage(site_id)]


func is_complete(site_id: String) -> bool:
	return stage(site_id) >= Stage.THRIVING


## True when a site has reached [param stage_id] (a STAGE_IDS name).
func has_reached(site_id: String, stage_id_name: String) -> bool:
	return stage(site_id) >= stage_index(stage_id_name)


## When the next stage comes, as words ("Summer 1 of year 3"), or "" if the
## site is complete or not yet worked.
func next_stage_text(site_id: String) -> String:
	var now := stage(site_id)
	if now < Stage.WORKED or now >= Stage.THRIVING:
		return ""
	var at := stage_day(site_id, now + 1)
	@warning_ignore("integer_division")
	var year := at / (4 * GameClock.DAYS_PER_SEASON) + 1
	@warning_ignore("integer_division")
	var season := (at / GameClock.DAYS_PER_SEASON) % 4
	var day := at % GameClock.DAYS_PER_SEASON + 1
	return "%s %d, year %d" % [GameClock.SEASON_NAMES[season], day, year]


## Starts a site's clock if its work has just been finished.
func _check_worked() -> void:
	for id: String in SITES:
		if not finished.has(id) and all_work_done(id):
			finished[id] = today()
			changed.emit()


## For tests and the playthrough bot: sets a site's finish day back so that
## it's at [param stage_id_name] today, or as near past it as today allows
## (a stage tied to a season can't be had on every day).
func age_to(site_id: String, stage_id_name: String) -> void:
	var want := stage_index(stage_id_name)
	if want <= Stage.DAMAGED:
		finished.erase(site_id)
		changed.emit()
		return
	var now := today()
	var past := now
	var found_past := false
	for back in 2000:
		finished[site_id] = now - back
		var at := stage(site_id)
		if at == want:
			changed.emit()
			return
		if at > want and not found_past:
			past = now - back
			found_past = true
	finished[site_id] = past
	changed.emit()


## What the HUD says the first time the player is at a site at a new stage,
## or "" (and remembers that it was said).
func news_for(site_id: String) -> String:
	var now := stage(site_id)
	if now <= Stage.DAMAGED or int(told.get(site_id, 0)) >= now:
		return ""
	told[site_id] = now
	stage_seen.emit(site_id, now)
	return get_site(site_id).get("news", {}).get(STAGE_IDS[now], "")


## The photo point's words for the site today.
func photo_text(site_id: String) -> String:
	return get_site(site_id).get("photo", {}).get(stage_id(site_id), "")


## How much likelier wildlife is in [param region_id] today: 1.0 except at a
## thriving site.
func wildlife_odds(region_id: String) -> float:
	var odds := 1.0
	for id in sites_in(region_id):
		if is_complete(id):
			odds = maxf(odds, float(get_site(id).get("wildlife", 1.0)))
	return odds


## How many more things to gather grow in [param region_id] today, and
## where: [{"rect", "count"}].
func extra_forage(region_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id in sites_in(region_id):
		var site := get_site(id)
		var n := 0
		if is_complete(id):
			n = int(site.get("forage", 0))
		elif stage(id) >= Stage.FLOWERS:
			@warning_ignore("integer_division")
			n = int(site.get("forage", 0)) / 2
		if n > 0:
			out.append({"rect": site.rect, "count": n})
	return out


## Puts a RestorationPatch for each site in [param region]. StoryContent
## calls it once, on the first visit.
func dress(region: Region) -> void:
	for id in sites_in(region.region_id):
		var node_name := RestorationPatch.node_name(id)
		if region.has_node(node_name):
			continue
		var patch := RestorationPatch.make(id)
		region.add_child(patch)
		# on the ground: over the map's ground, under its plants and people
		var ground := region.get_node_or_null("Ground")
		if ground:
			region.move_child(patch, ground.get_index() + 1)
		var sign_post := RestorationPatch.make_photo_point(id)
		region.entities.add_child(sign_post)


## The night-out hook: World calls it the morning after a night out in the
## backcountry (a tent pitched or a camp slept at), with where it was.
func woke_out(region_id: String) -> void:
	woke_day = today()
	woke_region = region_id
	changed.emit()


## True on a morning after a night out in [param region_id], until 10 AM.
func woke_out_today(region_id: String) -> bool:
	return woke_day == today() and woke_region == region_id and GameClock.hour < DAWN_UNTIL


## Work that has to be done at first light, after a night out where it is
## (Stewardship.TASKS "dawn"): the hour it stops.
const DAWN_UNTIL := 10


func save_data() -> Dictionary:
	return {"finished": finished, "told": told, "woke_day": woke_day, "woke_region": woke_region}


func load_data(data: Dictionary) -> void:
	finished = {}
	told = {}
	var saved: Dictionary = data.get("finished", {})
	for id in saved:
		finished[str(id)] = int(saved[id])
	var said: Dictionary = data.get("told", {})
	for id in said:
		told[str(id)] = int(said[id])
	woke_day = int(data.get("woke_day", -1))
	woke_region = str(data.get("woke_region", ""))
	changed.emit()
