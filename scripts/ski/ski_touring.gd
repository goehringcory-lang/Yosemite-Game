class_name SkiTouring
extends RefCounted
## Cross-country skis, and where they take you.
##
## From Fall 24 to the end of spring the snow shuts the Tioga Road and every
## trail into the high country (Park.SEASONAL "tioga_road"). On foot, that's
## the end of it until the plows come through. Nic Fiore's cross-country skis,
## the reward at the end of his lessons at Badger Pass (quest [constant QUEST]),
## open all of it: the trails up go as they do in summer, and the shut road is
## a long ski from one stop to the next instead of a drive.
##
## Everything that keeps people out for the snow asks [method way_open]:
## RegionDoor, World's roads, TravelNet (and so the trip planner and the
## tracker), the fingerposts and SnowBank. The way down and out never shuts
## (HighCountry.snow_lets_out).
##
## Marit Solberg's telemark skis (SkiArea.SKIS) are for the lifts and don't
## count: they're a heavy pair, with no skins to climb on.

const SKIS := "nordic_skis"
const QUEST := "fiore_ski_test"
## The closure they get you past (a Park.SEASONAL key).
const CLOSURE := "tioga_road"
## Snow on the ground at Tuolumne Meadows (Seasons.snow_cover) to set out on.
const MIN_SNOW := 0.3
const SNOW_AT := "tuolumne_meadows"
## You wear them outdoors from this height up, on this much snow: the high
## country and the Glacier Point Road, not the Valley's plowed paths.
const FROM_FT := 6000
const WEAR_SNOW := 0.35
## How fast a loaded skier goes along an unplowed road.
const MILES_AN_HOUR := 3.2
## What QuestLog marks when you ski into Tuolumne Meadows with the road shut
## (quest "fiore_high_snow"), and the first time you step into the bindings.
const REACHED := "skied_tuolumne"
const FIRST_TIME := "nordic_first_glide"


## True with the cross-country skis with you (a pair left on the rack at camp
## doesn't count).
static func has_skis() -> bool:
	return Gear.carried(SKIS) > 0


## True when you can set out into the high country on skis today.
static func can_ski() -> bool:
	return has_skis() and enough_snow()


static func enough_snow() -> bool:
	return Seasons.snow_cover(-1, -1, -1, SNOW_AT, SNOW_AT) >= MIN_SNOW


## Whether a way with this seasonal [param closure] goes today: it's in
## season, or it's the high country's snow and you're on skis.
static func way_open(closure: String) -> bool:
	return closure == "" or Park.is_open(closure) or (closure == CLOSURE and can_ski())


## Whether the road from [param from_region] on to [param to] (areas) is one
## you'd ski now: it's part of the Tioga Road, the snow has shut it, and you
## have your skis.
static func skis_road(from_region: String, to: String) -> bool:
	return not Park.is_open(CLOSURE) and (HighCountry.is_high(from_region) or HighCountry.is_high(to)) and can_ski()


## Minutes to ski a road of [param miles] (or one that takes [param drive]
## minutes in a car, where its miles aren't known), to the nearest five.
static func road_minutes(miles: float, drive := 0) -> int:
	var minutes := miles / MILES_AN_HOUR * 60.0 if miles > 0.0 else drive * 10.0
	return maxi(5, roundi(minutes / 5.0) * 5)


## What a way shut by [param closure] says: why, and what would get you past.
static func shut_text(closure: String) -> String:
	var text := Calendar.closure_text(closure)
	return text + hint() if closure == CLOSURE else text


## True for a place the snow keeps you out of just now: one up in the high
## country, or a room there.
static func snowed_in(region_id: String) -> bool:
	if way_open(CLOSURE):
		return false
	if HighCountry.is_high(region_id):
		return true
	var g := TravelNet.graph()
	return g.has(region_id) and bool(g[region_id].indoors) \
			and TravelNet.ways_from(region_id).any(func(way: Dictionary) -> bool: return HighCountry.is_high(way.to))


## The line about skis that goes after a closure's reason.
static func hint() -> String:
	if has_skis():
		return " There isn't enough snow up there to ski on yet." if not enough_snow() else ""
	if Gear.count(SKIS) > 0:
		return " Your cross-country skis would get you there, but they're on the rack back at camp."
	return " People do go up on cross-country skis. Nic Fiore at Badger Pass is the one to ask."


## True where you'd have the skis on your feet: outdoors in [param region],
## high enough, with the snow lying.
static func worn_in(region: Region) -> bool:
	if region == null or region.indoors or not has_skis():
		return false
	return Climate.elevation(region.region_id, region.hub_id) >= FROM_FT \
			and Seasons.snow_cover(-1, -1, -1, region.region_id, region.hub_id) >= WEAR_SNOW


## You've come into [param region]: skiing into Tuolumne Meadows while the
## road is shut is what Nic asks for last.
static func arrived(region: Region) -> void:
	if not worn_in(region):
		return
	QuestLog.mark_event(FIRST_TIME, "You step into your cross-country skis. Let go and you'll glide a little way.")
	if region.region_id == SNOW_AT and not Park.is_open(CLOSURE):
		QuestLog.mark_event(REACHED)
