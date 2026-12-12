class_name Extra
extends NPC
## One of the everyday visitors who make a busy place look busy (Extras,
## data/park/extras.json): a painter at the Tunnel View wall, a family by a
## big tree, someone with a book at a lake's edge. They keep the hours and
## seasons their entry gives, go in when it rains, and do one thing while
## they're out (an activity, as in Routines.ACTIVITIES, which says what they
## have with them; see ActivityProps). Talk to them as to any visitor.

## What they're doing while out ("" strolls about with their own things).
var doing := ""
## Out from, and until, these minutes past midnight.
var out_from := 9 * 60
var out_until := 18 * 60
## The seasons they're about in (GameClock.Season).
var seasons: Array = [GameClock.Season.SPRING, GameClock.Season.SUMMER, GameClock.Season.FALL]
## Out only once it's dark (the sun this far below the horizon, in degrees),
## so their evening starts later in summer than in fall.
var after_dark := false
const DARK_SUN := -4.0
## Out only while this High Sierra Camp is open ("" for anywhere).
var camp := ""


func activity() -> String:
	return doing


func is_out() -> bool:
	if not keeps_hours():
		return false
	var region := _region_of
	var weather := Weather.at(region.region_id) if region else Weather.today()
	return maxf(float(weather.get("rain", 0.0)), float(weather.get("snow", 0.0))) <= Routines.WET


## True in their season, hours (after dark, if they wait for it) and, for
## a camp's own, while the camp's open: out unless it's wet.
func keeps_hours() -> bool:
	if not GameClock.season in seasons:
		return false
	if GameClock.minutes < out_from or GameClock.minutes >= out_until:
		return false
	if after_dark and Sun.height(GameClock.minutes / 60.0) > DARK_SUN:
		return false
	if camp != "" and not HighSierraCamps.is_open(camp):
		return false
	return true
