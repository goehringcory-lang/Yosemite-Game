extends Node
## The High Sierra Camp crews' own traditions round their summer parties
## (autoload "CrewTraditions"), told to the game by Cory, who knows the
## camps first hand, and planned with Fable so a former crew member nods
## rather than winces. One hangs off each of the camps' festivals
## (Festivals.CAMP_FESTIVALS), so no morning makes you choose:
## - The after-party: when the guests turn in for quiet hours the crew keeps
##   going, quietly, round a lantern away from the tent cabins, with friends
##   who walked over from other camps on their days off. Stay up with them
##   and you never really go to bed: you wake (barely) at the camp, early,
##   for whatever the morning brings ([method stay_up], [method take_morning]).
## - Sunrise Prom: the next morning Pip, from the Merced Lake crew, goes home
##   "the back way", off trail through Echo Creek's country, and draws you
##   the route on a napkin (a walk: [constant WALKS] "cross_country").
## - The Merced Lake Beach Party: that afternoon the Fletcher Creek Classic,
##   Merced Lake against Vogelsang at ultimate on the sand flat (UltimateScreen),
##   for the Golden Ladle; the next morning, partied out and still in grass
##   skirts, the crew makes the guests' sack lunches before the breakfast
##   bell (SandwichScreen).
## - Space Camp at Vogelsang: somebody's always on breakfast. Lupe, the Merced
##   Lake crew's breakfast cook, leaves before three to run home
##   down Fletcher Creek by headlamp and have her apron on before the bell
##   (a walk: "breakfast_run", against the clock).
## - Megatron at Glen Aulin: the morning after, the camp closes, and the mule
##   string comes in to pack it all out while a wrecked crew helps the packer
##   load it, every mule riding even (PackScreen).
##
## Wilderness and crew manners, from Fable: no drinking shown (an enamel mug
## of something), nobody impaired serving guests, the breakfast person is the
## one who turned in early; night walking on trail only, by headlamp;
## cross-country by daylight, on granite and gravel, round the wet meadow,
## no cairns; the route goes in the camp log before anyone leaves. The people
## here are invented, and so is the Classic and its Golden Ladle.

signal changed

## The after-party: from when the camp's own crew are off shift until you'd
## pass out, on the festival's night, at its camp (minutes from midnight).
const AFTER_FROM := 21 * 60 + 30
## Each festival's after-party: when its morning starts if you stay up (GameClock
## minutes), the marker you wake by (HighSierraCamps role), who's there
## from other camps (PEOPLE), how it goes, and what the morning says.
const AFTER_PARTIES := {
	"sunrise_prom": {"start": 6 * 60, "wake": "dining_tent", "visitors": ["pip"],
		"lines": [
			"The prom band packs up the washtub bass. The crew doesn't. Behind the crew tents somebody's lantern is turned down low, and the corsages are still on.",
			"Pip, from Merced Lake, has walked up for it on two days off. \"Tomorrow I'm going home the back way,\" she whispers. \"Not the trail. Want the napkin?\"",
			"You talk about everything and nothing until the Cathedral Range is a black cutout against the stars, and you don't remember lying down on the bench.",
		],
		"morning": "You never really went to bed. Your prom wear is still on, and somebody tucked a wool blanket over you on the dining tent bench. Pip's waiting by the dining tent with a napkin."},
	"beach_party": {"start": 4 * 60 + 30, "wake": "kitchen", "visitors": ["mags", "tobi"],
		"lines": [
			"Once the guests are tucked in, the crew moves the party down to the sand, lanterns turned low and voices lower. The Vogelsang crew is still here, sunburned from the Classic.",
			"Mags from Vogelsang tells the story of the year a mule ate the volleyball net. Then Tobi tells it again, worse. Cass keeps the enamel mugs going round.",
			"At some point the lake goes from black to gray. \"Oh no,\" says Cass. \"Lunches.\"",
		],
		"morning": "You never really went to bed. It's half past four, the lake is gray, and you are still wearing a grass skirt. Cass is in the kitchen, waving you in: the sack lunches have to be on the table before the breakfast bell."},
	"space_camp": {"start": 2 * 60 + 15, "wake": "dining_tent", "visitors": ["lupe"],
		"lines": [
			"Space Camp graduates; the guests turn in under the darkest sky in the park. The crew lies on their backs on the warm granite behind the kitchen, naming stars wrong on purpose.",
			"Lupe, the Merced Lake crew's breakfast cook, is the one who isn't drinking anything but cocoa. \"Somebody's always on breakfast,\" she says. \"Tonight it's me. I leave by three.\"",
			"You mean to sleep. You close your eyes for one shooting star and open them to a headlamp in your face.",
		],
		"morning": "You never really went to bed. It's a quarter past two, and Lupe's at the dining tent in running shoes, a headlamp on, writing her route in the camp log. Breakfast is at half past seven at Merced Lake, nine miles down Fletcher Creek."},
	"megatron": {"start": 5 * 60 + 30, "wake": "corral", "visitors": ["hollis"],
		"lines": [
			"Megatron's down to embers. The guests drift off to the tent cabins, and the crew pulls the benches around the coals for one last night of the season.",
			"Hollis walked over from May Lake for it. Everybody says what they'll miss. Nobody says it's the last night, because tomorrow they close the camp.",
			"The White Cascade goes on all night like it always does. Somebody's head is on your shoulder. Somebody's head is on theirs.",
		],
		"morning": "You never really went to bed. It's half past five, the embers are cold, and the mule string will be at the corral soon to pack the whole camp out. The packer's going to want help."},
}

## The crew from other camps (and one ringer), painted at run time
## (FigurePainter) like the setup crew: a name, where they work, what they do
## there, their look, and a word or two. Invented people.
const PEOPLE := {
	"pip": {"name": "Pip", "camp": "merced_lake", "job": "housekeeping",
		"look": {"skin": "e8b48a", "hair": "a0522d", "hair_style": "long", "hat": "headband", "hat_color": "3aa0a0",
			"top": "e07a5a", "top_style": "shirt", "bottom": "5a6a4a", "shoes": "6a4a3a",
			"pack": "pack", "pack_color": "4a7a9a"},
		"lines": ["Days off, I walk. Camp to camp, the back way when I can.",
			"Two days off, two camps, one prom. That's a good week."]},
	"lupe": {"name": "Lupe", "camp": "merced_lake", "job": "breakfast cook",
		"look": {"skin": "b07a4a", "hair": "1a1410", "hair_style": "long", "hat": "beanie", "hat_color": "c83c3c",
			"top": "3a5a8a", "top_style": "puffy", "bottom": "2e2e3a", "shoes": "d8d0c0", "apron": "e8e2d0"},
		"lines": ["Pancakes for fifty-nine at half past seven. They don't flip themselves.",
			"Somebody's always on breakfast. It's a good job. You get the sunrise to yourself."]},
	"cass": {"name": "Cass", "camp": "merced_lake", "job": "pantry",
		"look": {"skin": "f0c8a0", "hair": "e0c070", "hair_style": "short", "hat": "bucket", "hat_color": "f2c84a",
			"top": "6ac05a", "top_style": "stripes", "bottom": "4a8a3a", "bottom_style": "skirt", "shoes": "6a4a3a"},
		"lines": ["Pantry, sack lunches, and captain of the Lowlanders. Two of those are hard.",
			"Home sand. You can't beat a team on home sand."]},
	"mags": {"name": "Mags", "camp": "vogelsang", "job": "camp helper",
		"look": {"skin": "7e4c2a", "hair": "1a1410", "hair_style": "short", "hat": "cap", "hat_color": "4a6a9a",
			"top": "8aa0c0", "top_style": "shirt", "bottom": "3b4660", "shoes": "5a3a2a"},
		"lines": ["Highlanders. Ten thousand feet. We train by breathing.",
			"Merced Lake has the sand, we have the lungs. Fair's fair."]},
	"tobi": {"name": "Tobi", "camp": "vogelsang", "job": "dishwasher",
		"look": {"skin": "e0ac7e", "hair": "6a3a1a", "hair_style": "short", "hat": "toque", "hat_color": "e07a2a",
			"top": "4a6a9a", "top_style": "sweater", "bottom": "5a4a3a", "shoes": "3a2a20"},
		"lines": ["I wash every dish at Vogelsang. My hands have never been this clean or this cold.",
			"Seven miles down for a party. Seven miles back up. Worth it."]},
	"wes": {"name": "Wes", "camp": "vogelsang", "job": "cook's helper",
		"look": {"skin": "c8905e", "hair": "2a1b14", "hair_style": "short", "beard": "short", "beard_color": "2a1b14",
			"hat": "cap", "hat_color": "8aa0c0", "top": "4a6a9a", "top_style": "shirt", "bottom": "3b4660", "shoes": "3a2a20"},
		"lines": ["I mark the Lowlanders' best player. Usually that's the cook.",
			"Bread dough's rising up at Vogelsang. It better still be there when we get back."]},
	"hollis": {"name": "Hollis", "camp": "may_lake", "job": "housekeeping",
		"look": {"skin": "f0c8a0", "hair": "8a8a88", "hair_style": "short", "beard": "mustache", "beard_color": "8a8a88",
			"hat": "trapper", "hat_color": "8a5a2a", "top": "a8402e", "top_style": "plaid", "bottom": "3b4660", "shoes": "3a2a20"},
		"lines": ["May Lake closes the same day. I'll be walking back to help with ours by noon.",
			"Last party of the season. Every year I say I'll go to bed early."]},
	"rocco": {"name": "Rocco", "camp": "", "job": "trail crew",
		"look": {"skin": "a8703f", "hair": "1a1410", "hair_style": "short", "hat": "helmet", "hat_color": "e8b040",
			"top": "a0a080", "top_style": "shirt", "bottom": "4a4a3a", "shoes": "3a2a20", "carry": ["hammer"]},
		"lines": ["Trail crew. They let me play for whichever side's short. Both sides say that's cheating.",
			"I've moved rock all week. A frisbee's nothing."]},
}

## The walks home, from a camp to the guide's own: "cross_country" by
## daylight, off trail, one napkin's worth of landmarks in Echo Creek's
## country; "breakfast_run" on the trail by headlamp, with the bell to beat.
## "points" are [region, marker, what the napkin says there] in order (the
## markers are the wilderness section's wild_ spots); you arrive at the
## dining tent of "to". "by" is the bell, in minutes from midnight (-1: none).
const WALKS := {
	"cross_country": {"festival": "sunrise_prom", "guide": "pip", "from": "sunrise", "to": "merced_lake",
		"hours": [6 * 60, 10 * 60], "by": -1,
		"napkin": "Pip's napkin, in pen: a ridge, a meadow, two creeks meeting, slabs, the lake. \"Off the trail where it tops the ridge. Rock all the way down, around the meadow, not through it. Follow the fork to where it meets Echo Creek. Then the slabs above the river to the lake. No ducks! Leave it how you found it.\"",
		"points": [
			["echo_creek", "wild_ridge_view", "The ridge lookout: the napkin's first X. \"Leave the trail here. Stay on the rock.\""],
			["echo_creek", "wild_fork_meadow", "The Cathedral Fork's meadow. \"Around the edge, not through it. Wet feet, wet meadow, nobody wins.\""],
			["echo_creek", "wild_confluence_pools", "Where the Cathedral Fork meets Echo Creek. \"Good place for lunch. Not yet, though.\""],
			["echo_creek", "wild_merced_slides", "The Merced's slides, polished granite with the river sheeting over. \"Nearly home. Lake's just up the canyon.\""],
		],
		"done": [
			"Told you! Faster than the trail, and nobody to step aside for.",
			"I signed us both in on the log. Rule one of the back way: somebody always knows where you went.",
		],
		"missed": ["Did you come by the trail? Ha! That's allowed. The napkin will keep. Try the back way next summer."],
		"reward": {"trail_mix": 2, "chocolate_bar": 1}, "ability": "hsc_back_way"},
	"breakfast_run": {"festival": "space_camp", "guide": "lupe", "from": "vogelsang", "to": "merced_lake",
		"hours": [2 * 60 + 15, 3 * 60], "by": 7 * 60 + 30,
		"napkin": "",
		"points": [],
		"done": [
			"You made it! Apron's on, griddle's hot, and the bell's not rung. That's the job.",
			"Here, flip these. Everybody who runs down with me gets the first pancake.",
		],
		"missed": ["Pancakes are out, the bell's rung, and nobody even noticed I was gone. That's the job too. You'll be faster next year."],
		"reward": {"bread_pudding": 1, "trail_mix": 1}, "ability": "hsc_breakfast_run"},
}
## How near (pixels) a napkin landmark or the guide's dining tent has to be.
const NEAR := 112.0
const ARRIVE := 170.0

## The Fletcher Creek Classic: Merced Lake's Lowlanders against Vogelsang's
## Highlanders on the sand flat, the afternoon of the Beach Party. The
## Golden Ladle hangs in the winner's kitchen all year.
const CLASSIC := {"camp": "merced_lake", "season": 1, "day": 21, "hours": [12 * 60 + 30, 15 * 60 + 30],
	"teams": {"merced_lake": ["cass", "pip", "lupe"], "vogelsang": ["mags", "tobi", "wes"]},
	"names": {"merced_lake": "the Lowlanders", "vogelsang": "the Highlanders"},
	"ringer": "rocco"}
const LADLE := "the Golden Ladle"

## The sack lunches, the morning after the Beach Party, at Merced Lake's
## kitchen; and the pack-out, the morning after Megatron, at Glen Aulin's
## corral (minutes from midnight).
const SANDWICHES := {"camp": "merced_lake", "festival": "beach_party", "hours": [4 * 60 + 30, 7 * 60 + 30], "host": "cass"}
const PACK_OUT := {"camp": "glen_aulin", "festival": "megatron", "hours": [5 * 60 + 30, 12 * 60]}
## The packers (PackTrains): the one not out on a trip that day brings the
## closing string.
const PACKERS := ["tuolumne_packer_lead", "tuolumne_packer"]

## Things saved: the year of each tradition you were in on ("after:<festival>",
## "cross_country", "breakfast_run", "sandwiches", "pack_out", "classic"); the
## Classic's winner each year; your best morning on the sandwich line; and
## the walk under way, if any.
var done: Dictionary = {}
var classic_winners: Dictionary = {}
var best_lunches := 0
var walk: Dictionary = {}
## The morning you'll wake to after an after-party (take_morning), not saved:
## it only lives between stay_up and the next morning.
var _morning: Dictionary = {}
## Tests set this to stand in for World (stay_up then doesn't sleep).
var world_override: Node = null


func _ready() -> void:
	add_to_group("persist")
	GameClock.day_started.connect(_on_day_started.unbind(3))


func start_new_game() -> void:
	done = {}
	classic_winners = {}
	best_lunches = 0
	walk = {}
	_morning = {}
	changed.emit()


# --------------------------------------------------------------- the dates

static func _festival(id: String) -> Dictionary:
	for festival: Dictionary in Festivals.CAMP_FESTIVALS:
		if festival.id == id:
			return festival
	return {}


## True on the morning after festival [param id] (the day after its date).
static func is_morning_after(id: String, season := -1, day := -1) -> bool:
	var festival := _festival(id)
	if festival.is_empty():
		return false
	var s := GameClock.season if season < 0 else season
	var d := GameClock.day if day < 0 else day
	return s == festival.season and d == festival.day + 1


## True if [param id] is today's festival (at its camp, whose camp is open).
static func is_festival_day(id: String) -> bool:
	var festival := _festival(id)
	return not festival.is_empty() and GameClock.season == festival.season and GameClock.day == festival.day \
		and HighSierraCamps.is_open(festival.camp)


static func _now() -> int:
	return GameClock.minutes


func did_this_year(key: String) -> bool:
	return int(done.get(key, 0)) == GameClock.year


func _mark(key: String) -> void:
	done[key] = GameClock.year
	changed.emit()


## How many of the five traditions you've been in on, ever (the Logbook).
func count_done() -> int:
	var n := 0
	for key: String in ["cross_country", "breakfast_run", "classic", "sandwiches", "pack_out"]:
		if done.has(key):
			n += 1
	return n


# ----------------------------------------------------------- the after-party

## The festival whose after-party is on at [param camp] now, or "".
func after_party_at(camp: String) -> String:
	if camp == "":
		return ""
	for id: String in AFTER_PARTIES:
		var festival := _festival(id)
		if festival.get("camp", "") == camp and is_festival_day(id) and _now() >= AFTER_FROM \
				and _now() < GameClock.PASS_OUT_HOUR * 60:
			return id
	return ""


## Who's round the lantern at [param festival_id]'s after-party: the camp's
## own crew (character ids) then the visitors (PEOPLE keys).
static func after_party_people(festival_id: String) -> Array:
	var festival := _festival(festival_id)
	var out := []
	for role: String in CampCrews.ROLES:
		out.append("hsc_%s_%s" % [festival.camp, role])
	out.append_array(AFTER_PARTIES[festival_id].visitors)
	return out


## The after-party's talk: [param who] says their piece (the camp's
## choice to stay up. Returns true if you chose to (close the box, then
## [method stay_up]).
func after_party_talk(box: DialogueBox, festival_id: String, who: String, speaker: String) -> bool:
	var party: Dictionary = AFTER_PARTIES[festival_id]
	var lines: Array[Dictionary] = []
	if PEOPLE.has(who):
		var person: Dictionary = PEOPLE[who]
		lines.append({"speaker": speaker, "text": person.lines[GameClock.day % person.lines.size()], "mood": "happy"})
	else:
		lines.append({"speaker": speaker, "text": "Guests are in bed, so we keep it down. Lantern low, voices lower. Pull up a stump.", "mood": "happy"})
	await box.say(lines)
	var pick := await box.choose("Stay up with the crew?", ["Stay up", "Head to bed"], speaker)
	if pick != 0:
		await box.say([{"speaker": speaker, "text": "Smart. One of us has to be."}])
		return false
	var told: Array[Dictionary] = []
	for text: String in party.lines:
		told.append({"speaker": "", "text": text})
	await box.say(told)
	return true


## Stays up at [param festival_id]'s after-party: marks it, and sleeps the
## (short) night at its camp, to wake at its morning's hour.
func stay_up(festival_id: String) -> void:
	var festival := _festival(festival_id)
	var party: Dictionary = AFTER_PARTIES[festival_id]
	_mark("after:" + festival_id)
	_morning = {"festival": festival_id, "start": int(party.start), "text": str(party.morning)}
	if world_override:
		return
	HighSierraCamps.stay(festival.camp, HighSierraCamps.marker(festival.camp, party.wake))


## World.sleep asks after GameClock.start_new_day: the minutes the morning
## starts at, if you stayed up at an after-party (and its words for the
## morning in "text"), else {}. Only once.
func take_morning() -> Dictionary:
	var morning := _morning
	_morning = {}
	return morning


# ---------------------------------------------------------------- the walks

## The walk whose guide is waiting at [param camp] now to set off, or "".
func walk_starting_at(camp: String) -> String:
	for id: String in WALKS:
		var w: Dictionary = WALKS[id]
		if w.from == camp and is_morning_after(w.festival) and HighSierraCamps.is_open(camp) \
				and _now() >= w.hours[0] and _now() < w.hours[1] and not did_this_year(id) \
				and not (walk_on() and walk.id == id):
			return id
	return ""


## True while a walk you set off on today is under way.
func walk_on() -> bool:
	return not walk.is_empty() and walk.get("date", "") == _date_key() and walk.get("result", "") == ""


## The walk to show the guide for at [param camp] today (under way, or just
## finished there), or "".
func walk_ending_at(camp: String) -> String:
	if walk.is_empty() or walk.get("date", "") != _date_key():
		return ""
	return walk.id if WALKS[walk.id].to == camp else ""


## The guide's talk at the start: what the walk is, and off you go (or not).
func walk_talk(box: DialogueBox, id: String, speaker: String) -> void:
	var w: Dictionary = WALKS[id]
	var to := _camp_name(w.to)
	if id == "cross_country":
		await box.say([
			{"speaker": speaker, "text": "Morning! Well. Morning-ish. I'm walking home to %s the back way. Off the trail, over the ridge and down Echo Creek's country." % to, "mood": "happy"},
			{"speaker": speaker, "text": "I've put us in the camp log, route and all, and told the manager. Rule one."},
		])
		var pick := await box.choose("Pip holds out a napkin with a map on it in pen.", ["Take the napkin", "Not today"], speaker)
		if pick != 0:
			await box.say([{"speaker": speaker, "text": "Next year, then. The ridge isn't going anywhere."}])
			return
		await box.say([{"speaker": "", "text": w.napkin}])
		_start_walk(id)
		await box.say([{"speaker": speaker, "text": "I'll see you at the dining tent at %s. Daylight's ours. Take your time and watch your feet." % to, "mood": "happy"}])
		return
	var bell := _clock_text(int(w.by))
	await box.say([
		{"speaker": speaker, "text": "There you are. Breakfast at %s is at %s, and I'm the one making it. I'm going down Fletcher Creek, on the trail, by headlamp." % [to, bell], "mood": "happy"},
		{"speaker": speaker, "text": "Route's in the log. Running shoes, one bottle, a puffy for the top. Coming?"},
	])
	var pick := await box.choose("Lupe clicks her headlamp on.", ["Run down with her", "Go back to sleep"], speaker)
	if pick != 0:
		await box.say([{"speaker": speaker, "text": "Sleep well. Save me a story from Space Camp."}])
		return
	_start_walk(id)
	await box.say([{"speaker": speaker, "text": "Bell's at %s. Stay on the trail and keep your light on. I'll have the griddle hot." % bell, "mood": "happy"}])


func _start_walk(id: String) -> void:
	walk = {"id": id, "date": _date_key(), "next": 0, "result": ""}
	changed.emit()


## The napkin's next landmark: [region, marker, note], or [] when all are
## found (or there are none).
func next_point() -> Array:
	if not walk_on():
		return []
	var points: Array = WALKS[walk.id].points
	var i := int(walk.next)
	return points[i] if i < points.size() else []


## You've reached the next landmark: returns what the napkin says there.
func reach_point() -> String:
	var point := next_point()
	if point.is_empty():
		return ""
	walk.next = int(walk.next) + 1
	changed.emit()
	var left := (WALKS[walk.id].points as Array).size() - int(walk.next)
	return "%s%s" % [point[2], "" if left > 0 else " (That's the last mark on the napkin.)"]


## You've come to the guide's dining tent: "made" (in time, and every
## landmark on the napkin found), "late" or "trail" (the napkin skipped).
func arrive() -> String:
	if not walk_on():
		return ""
	var w: Dictionary = WALKS[walk.id]
	var result := "made"
	if int(w.by) >= 0 and _now() > int(w.by):
		result = "late"
	elif int(walk.next) < (w.points as Array).size():
		result = "trail"
	walk.result = result
	if result == "made":
		_mark(walk.id)
		QuestLog.mark_event(w.ability)
	changed.emit()
	return result


## What the guide says at the end, with the reward when you made it.
func arrival_lines(speaker: String) -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	if walk.is_empty():
		return lines
	var w: Dictionary = WALKS[walk.id]
	var made: bool = walk.result == "made"
	for text: String in (w.done if made else w.missed):
		lines.append({"speaker": speaker, "text": text, "mood": "happy"})
	if made:
		lines.append({"speaker": "", "text": "Received %s." % _give(w.reward)})
	return lines


## The guide at the other end, after you've arrived: a word.
func after_walk_line() -> String:
	if walk.is_empty():
		return ""
	if walk.result == "":
		return "You're early! Or I'm late. Either way, go find the dining tent."
	return "Same time next year?" if walk.result == "made" else "There's always next summer."


# --------------------------------------------------------- the sandwich line

## True while the sack-lunch line is on at [param camp].
func sandwiches_at(camp: String) -> bool:
	return camp == SANDWICHES.camp and is_morning_after(SANDWICHES.festival) and HighSierraCamps.is_open(camp) \
		and _now() >= SANDWICHES.hours[0] and _now() < SANDWICHES.hours[1]


## How the morning on the line went: [param made] bagged right, out of the
## [param wanted] the tickets asked for. Gives sack lunches and remembers it.
func finish_sandwiches(made: int, wanted: int) -> String:
	best_lunches = maxi(best_lunches, made)
	if made <= 0:
		changed.emit()
		return "Not a lunch bagged. Cass laughs and hands you a coffee."
	var first := not did_this_year("sandwiches")
	_mark("sandwiches")
	QuestLog.mark_event("hsc_sandwich_line")
	var got := ""
	if first:
		got = " Cass slides you a bag with your name on it: received %s." % _give({"sack_lunch": 1 + (1 if made >= wanted else 0)})
	if made >= wanted:
		return "Every lunch bagged and on the table before the bell: %d of %d.%s" % [made, wanted, got]
	return "%d of %d lunches bagged before the bell. Cass finishes the rest one-handed.%s" % [made, wanted, got]


# ------------------------------------------------------------- the pack-out

## True while the closing string is at [param camp]'s corral to be loaded.
func pack_out_at(camp: String) -> bool:
	return camp == PACK_OUT.camp and is_morning_after(PACK_OUT.festival) and HighSierraCamps.is_open(camp) \
		and _now() >= PACK_OUT.hours[0] and _now() < PACK_OUT.hours[1]


## Which packer brings the closing string: the one whose own day today
## doesn't already take them to [param camp] (or "" if both are there).
static func pack_out_packer(camp: String) -> String:
	var region: String = HighSierraCamps.region_of(camp)
	for id: String in PACKERS:
		if not Travelers.plans().has(id):
			return id
		var there := false
		for segment: Dictionary in Travelers.today(id):
			if segment.get("region", "") == region:
				there = true
		if not there:
			return id
	return ""


func finish_pack_out() -> String:
	var first := not did_this_year("pack_out")
	_mark("pack_out")
	QuestLog.mark_event("hsc_pack_out")
	return "Every mule riding even, the diamond hitches thrown, and the string heads up the trail with the camp on its back.%s" % \
		(" The packer tosses you a bag: received %s." % _give({"beef_jerky": 2, "dry_crusts": 1}) if first else "")


# ------------------------------------------------------------ the Classic

## True while the Fletcher Creek Classic is on (at Merced Lake, the
## afternoon of the Beach Party), and not yet played this year.
func classic_on(camp: String) -> bool:
	return camp == CLASSIC.camp and GameClock.season == CLASSIC.season and GameClock.day == CLASSIC.day \
		and HighSierraCamps.is_open(camp) and _now() >= CLASSIC.hours[0] and _now() < CLASSIC.hours[1] \
		and not classic_winners.has(str(GameClock.year))


## Who won the Classic this year ("" if it isn't played yet): the game you
## played, or (if you weren't there) the year's toss of the disc.
func classic_winner() -> String:
	var year := str(GameClock.year)
	if classic_winners.has(year):
		return classic_winners[year]
	if GameClock.season > CLASSIC.season or (GameClock.season == CLASSIC.season and \
			(GameClock.day > CLASSIC.day or (GameClock.day == CLASSIC.day and _now() >= CLASSIC.hours[1]))):
		return "merced_lake" if GameClock.year % 2 == 1 else "vogelsang"
	return ""


## Records the Classic: [param side] the camp you played for, [param won]
## whether it won. Returns what happens next.
func finish_classic(side: String, won: bool) -> String:
	var other := "vogelsang" if side == "merced_lake" else "merced_lake"
	var winner := side if won else other
	classic_winners[str(GameClock.year)] = winner
	_mark("classic")
	QuestLog.mark_event("hsc_classic_played")
	var text := "%s take the Fletcher Creek Classic, and %s goes home to the %s kitchen for a year." % [
		(CLASSIC.names[winner] as String).capitalize(), LADLE, _camp_name(winner)]
	if won:
		QuestLog.mark_event("hsc_classic_won")
		text += " Received %s." % _give({"chocolate_bar": 2})
	return text


# ------------------------------------------------------------------ helpers

func _give(items: Dictionary) -> String:
	var got := PackedStringArray()
	for id: String in items:
		Inventory.add(id, int(items[id]))
		var item := ItemDB.get_item(id)
		got.append(ItemDB.count_name(int(items[id]), item.display_name if item else id))
	return ", ".join(got)


static func _camp_name(camp: String) -> String:
	var info: Dictionary = HighSierraCamps.info(camp)
	return str(info.get("short", info.get("name", camp.capitalize())))


static func _clock_text(minutes: int) -> String:
	var h := (minutes / 60) % 24
	var h12 := 12 if h % 12 == 0 else h % 12
	return "%d:%02d %s" % [h12, minutes % 60, "AM" if h < 12 else "PM"]


static func _date_key() -> String:
	return "%d-%d-%d" % [GameClock.year, GameClock.season, GameClock.day]


## A person's CharacterData: the camp crew's own, or one of PEOPLE painted
## at run time.
static func character_of(who: String) -> CharacterData:
	if not PEOPLE.has(who):
		return Festivals.character_of(who)
	var person: Dictionary = PEOPLE[who]
	var data := CharacterData.new()
	data.id = "hsc_tradition_" + who
	var where := _camp_name(person.camp) if person.camp != "" else ""
	data.display_name = "%s (%s)" % [person.name, where if where != "" else person.job]
	data.visitor = true
	data.staff = true
	data.affiliation = "High Sierra Camps crew" if where != "" else "Trail crew"
	data.bio = "%s at %s. An invented person." % [str(person.job).capitalize(), where if where != "" else "the trail crew"]
	data.sprite_sheet = sheet_of(who)
	data.idle_lines = PackedStringArray(person.lines)
	return data


static var _sheets := {}


static func sheet_of(who: String) -> Texture2D:
	if not _sheets.has(who):
		_sheets[who] = ImageTexture.create_from_image(CharacterSheet.with_breath(FigurePainter.paint(PEOPLE[who].look)))
	return _sheets[who]


## A new day: a walk not finished yesterday is over.
func _on_day_started() -> void:
	if not walk.is_empty() and walk.get("date", "") != _date_key():
		walk = {}
		changed.emit()


func save_data() -> Dictionary:
	return {"done": done, "classic_winners": classic_winners, "best_lunches": best_lunches, "walk": walk}


func load_data(data: Dictionary) -> void:
	done = {}
	var saved: Dictionary = data.get("done", {})
	for key in saved:
		done[str(key)] = int(saved[key])
	classic_winners = {}
	var winners: Dictionary = data.get("classic_winners", {})
	for key in winners:
		classic_winners[str(key)] = str(winners[key])
	best_lunches = int(data.get("best_lunches", 0))
	walk = data.get("walk", {}).duplicate()
	if walk.has("next"):
		walk.next = int(walk.next)
	_morning = {}
	changed.emit()
