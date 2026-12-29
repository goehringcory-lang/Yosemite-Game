class_name WinterRangers
extends RefCounted
## The Tuolumne Meadows winter rangers, Laura and Rob Pilewski, who live in
## the high country all winter in a small cabin by the campground.
##
## They always travel together. From late morning to midafternoon they are
## out on their rounds, a different snow course each day (ROUNDS); the rest
## of the day they are in the cabin. A node for each of them stands in every
## one of these places (NPC.rota), and only the one where they are now shows.
##
## They are real people, doing this job today. What they say in the game is
## about the work, and comes from the park's own published accounts of it
## (docs/CAST.md): no hearts, no private lives.

const LAURA := "laura_pilewski"
const ROB := "rob_pilewski"
const CABIN := "tuolumne_ranger_cabin"
const CABIN_NEAR := "tuolumne_meadows"
## Where each day's skiing takes them, in turn.
const ROUNDS: Array[String] = ["tuolumne_meadows", "tioga_pass", "tenaya_lake", "may_lake"]
## In the field from OUT_FROM up to HOME_BY, in hours.
const OUT_FROM := 9
const HOME_BY := 16


static func here_this_season() -> bool:
	return GameClock.season == GameClock.Season.WINTER


## The region they ski to today.
static func round_today() -> String:
	return ROUNDS[(GameClock.day - 1) % ROUNDS.size()]


## The region they're in now, or "" out of season.
static func region_now() -> String:
	if not here_this_season():
		return ""
	return round_today() if GameClock.hour >= OUT_FROM and GameClock.hour < HOME_BY else CABIN


static func is_ranger(character_id: String) -> bool:
	return character_id == LAURA or character_id == ROB
