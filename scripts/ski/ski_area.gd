class_name SkiArea
extends RefCounted
## The Badger Pass ski area: when the Eagle chair runs, and what you need to
## ride it (see SkiLift and SkiMinigame).
##
## Badger Pass opens for the season from mid-December when there's snow
## enough, and closes at the end of March; some winters (2024-25) it never
## opened at all. Here that's winter, with enough snow on the ground at Badger
## Pass (Seasons.snow_cover there), and the lifts run from nine to four. You
## need skis: Marit Solberg at the Nordic Center hands over a pair at the end
## of her quest, "Kick and Glide".

const REGION := "badger_pass"
const HUB := "glacier_point"
const SKIS := "skis"
const QUEST := "solberg_kick_and_glide"
## Lift hours, 9 AM to 4 PM.
const OPENS := 9
const CLOSES := 16
## Snow on the ground (Seasons.snow_cover, 0 to 1) the runs need to open.
const MIN_SNOW := 0.35


## True in ski season: winter, with snow enough at Badger Pass.
static func in_season(year := -1, season := -1, day := -1) -> bool:
	if season < 0:
		year = GameClock.year
		season = GameClock.season
		day = GameClock.day
	if season != GameClock.Season.WINTER:
		return false
	return Seasons.snow_cover(year, season, day, REGION, HUB) >= MIN_SNOW


## Why you can't ride the Eagle chair right now, or "" if you can.
static func closed_reason() -> String:
	if GameClock.season != GameClock.Season.WINTER:
		return "The Eagle chair hangs still over the meadow, its chairs racked for the summer. Badger Pass opens in winter, from mid-December when there's snow enough, and closes at the end of March."
	if not in_season():
		return "Closed: not enough snow yet. A sign on the lift shack says \"Opening day depends on Mother Nature.\" Some winters she never says yes."
	if not GameClock.hour_in_range(OPENS, CLOSES):
		return "The lifts run from nine to four. The chairs swing empty on the cable, and the lifty is hosing down the ramp."
	return ""


## True if you have skis with you (a pair left on the rack at camp doesn't
## count).
static func has_skis() -> bool:
	return Gear.carried(SKIS) > 0
