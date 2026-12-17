class_name AstronomyProgram
extends RefCounted
## The Yosemite Conservancy's night sky program, walked by Travelers: Dara
## Whitlow, a Conservancy naturalist, and five stargazers. On a program
## night (Stargazing.runs_on) the stargazers come out from round the Village
## about 8:30 and gather in front of the Welcome Center, where Dara is
## waiting; at 9 she leads them east along the road into Ahwahnee Meadow,
## to the Valley School's ballfield across the road from the school
## (SchoolField), where the telescopes are set up; at 11 they all walk
## back, and go in for the night on the way. Red flashlights only.
##
## Dara keeps the Welcome Center by day too, so you can find her: from 1 PM
## out front (her "rest" stop), until 5 PM out of season, or until just after
## 9 on a night the program's cancelled, to tell whoever turns up.
##
## The stargazers are invented, present-day visitors, not historical
## figures (data/characters/visitors/stargazer_*.tres).

const LEADER := "dara_whitlow"
const LEADER_CHARACTER := "res://data/characters/staff/dara_whitlow.tres"
## The stargazers, and where each comes out from before the program and
## goes back to after it (a Village spot).
const STARGAZERS := ["stargazer_mom", "stargazer_kid", "stargazer_amateur", "stargazer_honeymooner", "stargazer_retiree"]
const HOMES := ["shuttle_village", "shuttle_village", "arrival", "village_store", "degnans_bakery"]
## Where each stands from the Welcome Center marker while the group gathers
## (Dara at GATHER_AT), in a half ring in front of (below) her, facing her.
const GATHER_AT := [0, 44]
const GATHER_RING := [[-44, 84], [-20, 92], [8, 96], [34, 90], [58, 78]]
## On the field, from Ahwahnee Meadow's "school" marker: Dara north of the
## middle of the outfield facing the group, the stargazers at the scopes
## and on the grass south of her, facing up (the way they look up).
const FIELD_AT := [-176, 70]
const FIELD_RING := [[-262, 134], [-246, 150], [-112, 124], [-188, 162], [-146, 158]]
## Minutes apart the stargazers set off behind Dara.
const GAP := 1
## How much faster than an ordinary traveler the group walks (they have a
## program to get to): the walk to the field takes about half an hour.
const PACE := 1.6

const DAY_LINES := [
	"Welcome to Yosemite. Ask me anything. If I don't know, the ranger inside does.",
	"Night sky program's at nine, out front here. If the weather holds, come find me.",
	"Everybody looks up at the walls all day. I like to look up after dark.",
]
## What the stargazers say, by place in STARGAZERS: [gathering, walking, field, going home].
const GAZER_LINES := [
	["We drove four hours for this. Somebody promised me Saturn.", "Stay with me, kiddo. Red light, not white.", "I haven't seen this many stars since I was her age.", "Best thing we did all trip. Don't tell the waterfall."],
	["Is it dark yet? It's dark. Is it starting?", "My flashlight's red! Everything's red!", "I saw a shooting star! Nobody else saw it but I SAW it.", "Can we come back tomorrow?"],
	["I bring my own scope, but hers is bigger. Don't tell anyone I said that.", "Give your eyes the walk. They'll thank you at the field.", "Look at that seeing. Steady as a table tonight.", "Good night for it. I'll be back when the moon's gone."],
	["We're on our honeymoon. She wanted waterfalls; I wanted this. We compromised.", "Walking to look at stars. I didn't know you could plan a date around the dark.", "That's the Milky Way? The actual one? It looks like a cloud.", "I'm going to remember this longer than the waterfalls."],
	["Forty years I've meant to learn the constellations. Tonight's the night.", "Slow down, young folks. The stars wait.", "There's the Dipper. Even I can find the Dipper.", "My neck aches from looking up. A good ache."],
]
## Spot names for the stops (Region markers).
const VILLAGE := "yosemite_village"
const FIELD_REGION := "ahwahnee_meadow"


## True for anyone walking the program (Travelers id or character id).
static func is_member(id: String) -> bool:
	return id == LEADER or id in STARGAZERS


## The plans for Travelers (see Travelers.plans): Dara and the stargazers.
## "night_sky" has Travelers ask Stargazing whether tonight's on.
static func plans() -> Dictionary:
	var out := {}
	out[LEADER] = {
		"character": LEADER_CHARACTER,
		"night_sky": true,
		"rest": 0,
		"rest_lines": DAY_LINES,
		"home_at": "23:45",
		"pace": PACE,
		"stops": [
			{"at": "13:00", "region": VILLAGE, "spot": "welcome_center", "offset": GATHER_AT, "face": "down", "lines": DAY_LINES},
			{"at": "20:30", "region": VILLAGE, "spot": "welcome_center", "offset": GATHER_AT, "face": "down", "lines": Stargazing.GATHER_LINES},
			{"at": "21:00", "region": FIELD_REGION, "spot": "school", "offset": FIELD_AT, "face": "down",
				"going": Stargazing.WALK_LINES, "lines": Stargazing.FIELD_LINES},
			{"at": "23:00", "region": VILLAGE, "spot": "welcome_center", "offset": GATHER_AT, "face": "down",
				"going": Stargazing.HOME_LINES, "lines": Stargazing.HOME_LINES},
		],
	}
	for i in STARGAZERS.size():
		var lines: Array = GAZER_LINES[i]
		var plan := {
			"night_sky": true,
			"rest": -1,
			"home_at": "23:%d" % (50 + i * 2),
			"pace": PACE,
			"stops": [
				{"at": "20:%d" % (20 + i * 2), "region": VILLAGE, "spot": HOMES[i], "offset": [24 + i * 6, 40], "lines": [lines[0]]},
				{"at": "20:%d" % (24 + i * 2), "region": VILLAGE, "spot": "welcome_center",
					"offset": GATHER_RING[i], "face": "up",
					"going": [lines[0]], "lines": [lines[0]]},
				{"at": "21:%02d" % (GAP * (i + 1)), "region": FIELD_REGION, "spot": "school",
					"offset": FIELD_RING[i], "face": "up", "going": [lines[1]], "lines": [lines[2]]},
				{"at": "23:%02d" % (GAP * (i + 1)), "region": VILLAGE, "spot": HOMES[i], "offset": [24 + i * 6, 40],
					"going": [lines[3]], "lines": [lines[3]]},
			],
		}
		if STARGAZERS[i] == "stargazer_kid":
			plan.scale = 0.8
		out[STARGAZERS[i]] = plan
	return out


## How long Dara keeps her daytime stop on a day with no program: past 9 on
## a cancelled night in season, to tell whoever comes; till 5 otherwise.
static func rest_until(season: int, day: int) -> String:
	return "21:20" if Stargazing.in_season(season, day) else "17:00"


## What Dara says at her stop, beyond the quest talk: tonight's news.
static func tonight_line() -> String:
	var why := Stargazing.cancelled_for(GameClock.year, GameClock.season, GameClock.day)
	if why != "":
		return Stargazing.OFF_LINES[why]
	return ""


## True while the group is out on the field, Dara at her post (for the
## telescopes, the laser and attending).
static func on_field(tree: SceneTree) -> bool:
	if not Stargazing.on_now():
		return false
	var dara := leader_node(tree)
	return dara != null and dara.at_post() and dara.region_id() == FIELD_REGION


## Dara's Traveler node, while she's about in a shown area.
static func leader_node(tree: SceneTree) -> Traveler:
	if tree == null:
		return null
	for node in tree.get_nodes_in_group("travelers"):
		if node is Traveler and (node as Traveler).plan_id == LEADER and is_instance_valid(node):
			return node
	return null


## After the ordinary talk with Dara: at the gathering on a program night,
## she asks if you're coming along.
static func after_talk(npc: Traveler, player: Player) -> void:
	var off := tonight_line()
	if off != "" and GameClock.hour >= 18 and Stargazing.in_season(GameClock.season, GameClock.day):
		await DialogueBox.say_to(player, [{"speaker": "Dara Whitlow", "text": off}])
		return
	if not Stargazing.runs_tonight() or npc.segment.is_empty() or npc.segment.get("kind") != "stop" or int(npc.segment.stop) != 1:
		return
	var today := [GameClock.year, GameClock.season, GameClock.day]
	if Stargazing.joined == today:
		return
	player.can_act = false
	var box := DialogueBox.open(player)
	var pick := await box.choose("We head over to the school field at nine. Coming along?", ["I'll come", "Not tonight"], "Dara Whitlow")
	if pick == 0:
		Stargazing.joined = today
		await box.say([{"speaker": "Dara Whitlow", "text": "Good. Stick with the group, and switch your headlamp off at the field. Red light only."}])
		player.get_tree().call_group("hud", "show_message", "Walk with the group to the Valley School field in Ahwahnee Meadow. Look through a telescope there.")
	else:
		await box.say([{"speaker": "Dara Whitlow", "text": "Another night, then. We're out here every clear one till the middle of fall."}])
	box.close()
	player.can_act = true
