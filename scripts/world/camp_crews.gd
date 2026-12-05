class_name CampCrews
extends RefCounted
## The crews of the High Sierra Camps (HighSierraCamps): at each camp a
## manager, a cook and a housekeeper (the job the concession calls camp
## helper), who live at the camp for the season and keep it running. They
## walk a day of their own as Travelers (plans()): the cook in the kitchen
## before dawn, everyone serving breakfast and dinner in the dining tent,
## the housekeeper making up the tent cabins in the morning and helping
## unload the mule string at the corral before lunch, the manager seeing to
## the string, the guests and the orders. They're there only while their camp
## is open (from its opening day in summer to the first days of fall; the
## setup crew, CampSetupCrew, puts it up first).
##
## Their characters are data/characters/staff/hsc_<camp>_<role>.tres:
## invented people, not historical figures.

const ROLES := ["manager", "cook", "housekeeper"]

## Each role's day: where they are when (stops at the camp's markers by
## role, see HighSierraCamps.marker), and what they say there.
const DAYS := {
	"manager": {
		"home_at": "21:30",
		"stops": [
			{"at": "6:30", "role": "dining_tent", "offset": [40, 28],
				"lines": ["Good morning! Breakfast at seven, sack lunches on the table by the door. Take one.",
					"Anyone sleeping in tent four, your hot water's on the stove."]},
			{"at": "10:30", "role": "corral", "offset": [-48, 24],
				"going": ["Off to meet the string. If the eggs come in whole, it's a good day."],
				"lines": ["The packers bring everything: food, propane, linens. And they take the trash and the laundry back out.",
					"I order on Monday for Thursday. Forget the coffee and you'll hear about it for a week."]},
			{"at": "13:30", "role": "camp", "offset": [24, 36],
				"going": ["Back to the office. It's a desk in a tent, but it's mine."],
				"lines": ["New guests come in all afternoon. Everyone walks in, nobody drives.",
					"The camps are a day's walk apart. Most folks do the loop in six or seven days."]},
			{"at": "17:30", "role": "dining_tent", "offset": [40, 28],
				"going": ["Dinner's soon. I ring the bell, everyone comes running."],
				"lines": ["Family style. You sit with strangers and leave with friends.",
					"After dinner there's a talk by the fire, if anyone's still awake."]},
		],
	},
	"cook": {
		"home_at": "20:30",
		"stops": [
			{"at": "5:00", "role": "kitchen", "offset": [24, 24],
				"lines": ["Coffee's on. Pancakes in ten. Don't touch the griddle.",
					"Everything I cook with came in on a mule, so nothing goes to waste."]},
			{"at": "10:00", "role": "corral", "offset": [-24, 40],
				"going": ["The string's due. I check the eggs myself."],
				"lines": ["Flour, oats, butter, eggs, a crate of oranges. Christmas twice a week.",
					"Propane goes straight to the stove shed. Nobody smokes near the propane."]},
			{"at": "12:30", "role": "kitchen", "offset": [24, 24],
				"going": ["Back to the stove. Dinner doesn't cook itself."],
				"lines": ["Up here water boils cooler, so the beans take all afternoon.",
					"Tonight is soup, roast, and the cake everyone writes home about."]},
		],
	},
	"housekeeper": {
		"home_at": "21:00",
		"stops": [
			{"at": "6:45", "role": "dining_tent", "offset": [-40, 28],
				"lines": ["Grab a plate. Seconds are free, thirds are frowned on.",
					"Watch the bench, it wobbles. It's wobbled since 1950."]},
			{"at": "8:30", "role": "camp", "offset": [-56, 24],
				"going": ["Off to make up the cabins. Twenty cots, two of me. Well, one of me."],
				"lines": ["Fresh sheets, wool blankets, sweep the floor, fill the candle lanterns.",
					"If you leave food in your cabin, the marmots find it. Then I find the marmots."]},
			{"at": "11:00", "role": "corral", "offset": [24, 40],
				"going": ["The mules are coming! Everybody helps unload."],
				"lines": ["Lift with your legs. These boxes weigh fifty pounds each.",
					"Dirty laundry goes out on the same mules the clean came in on."]},
			{"at": "14:00", "role": "camp", "offset": [-56, 24],
				"going": ["Back to the cabins. Showers next, then the washroom."],
				"lines": ["Best job in the park. My office has a lake in it.",
					"Days off, I hike to the next camp and say hi to the crew there."]},
			{"at": "17:30", "role": "dining_tent", "offset": [-40, 28],
				"going": ["Dinner! I'm serving tonight."],
				"lines": ["Pass the potatoes down. Everybody eats together here.",
					"The stars come out over the dining tent like someone flipped a switch."]},
		],
	},
}

## Stops only some camps' crews make, by camp and role, slotted into the
## day by time. A stop whose marker the camp doesn't have is left out.
const CAMP_STOPS := {
	"merced_lake": {
		# the pickup game on the court after supper (VolleyballCourt)
		"manager": [
			{"at": "18:45", "role": "volleyball_court", "offset": [60, -14],
				"going": ["Dishes are done. Who's playing? Volleyball, after supper, every night."],
				"lines": ["We're two short. Grab a side! You can be with Ruth from tent nine.",
					"Kitchen crew against the guests. We lose on purpose. Mostly."]},
		],
		"housekeeper": [
			{"at": "18:45", "role": "volleyball_court", "offset": [84, 20],
				"going": ["Volleyball! Last one to the court rakes it in the morning."],
				"lines": ["Mind the rope, it's the line. If it's on the rope it's in.",
					"The ball's soft. Nobody packed a pump. Hit it harder."]},
		],
	},
}

## Words for each camp, said by any of its crew alongside their own.
const CAMP_LINES := {
	"glen_aulin": ["Listen to White Cascade. That's the camp's music, all night long.",
		"The river comes right past camp. Down at the pool you'll see brook trout holding in the current."],
	"may_lake": ["Mount Hoffmann's right across the lake. On a clear day the top looks out over the middle of the park.",
		"We're the closest camp to a road, and folks still say it feels a long way from anywhere."],
	"sunrise": ["Long Meadow down there. Get up early and you'll see why they named it Sunrise.",
		"We're the youngest camp. Mary Curry Tresidder opened it in 1961."],
	"merced_lake": ["We're the lowest camp and the biggest. The lake's right there, and the river runs out of it.",
		"There was a cavalry outpost here before there was a camp. Soldiers patrolled the park."],
	"vogelsang": ["Highest camp on the loop, over ten thousand feet. Drink water and walk slow.",
		"Fletcher Peak right over us, Vogelsang Peak to the south. Snow can come any month up here."],
}


## Words for one crew member, said alongside their role's and camp's. May
## Lake is run by Brian Shoor (manager) and Jenn Shoor (cook), a couple: a nod
## to the real Brian and Jenn Shoor, asked for by Cory. Keep their lines warm
## and about camp life; don't invent personal facts about them.
const CREW_LINES := {
	"hsc_may_lake_manager": ["Jenn runs the kitchen, I run the rest. Between you and me, Jenn runs me too.",
		"If you need anything, ask me. If you need anything good, ask Jenn.",
		"Running a camp with your partner? Jenn and I recommend it. Most days."],
	"hsc_may_lake_cook": ["Brian rings the bell, I make the dinner. Guess which one of us gets the thank-yous.",
		"Brian's out front with the guests, I'm back here with the griddle. It works.",
		"Tell Brian the soup was good. Brian will take the credit."],
}

## The first time you come into a camp, whichever of its crew you talk to
## first offers you a ladle shot (Cory's camp lore): what's in the ladle
## stays a mystery. Once a camp has asked, "hsc_ladle_<camp>" is set and its
## crew go back to their usual talk; "hsc_ladle_shot_<camp>" if you took it.
const LADLE_OFFER := {
	"manager": "First time in camp? Then I have to ask. Would you like a ladle shot?",
	"cook": "New face! Hold still. Want a ladle shot before the soup gets it?",
	"housekeeper": "You made it up the trail. That earns you a ladle shot, if you want one.",
}
const LADLE_ANSWERS := ["Sure, hit me.", "I'll pass, thanks."]
const LADLE_YES := ["Down the hatch! That's a real camp welcome.",
	"Tastes like lemonade and mystery. Mostly mystery.",
	"You didn't even flinch. You'll fit right in up here."]
const LADLE_NO := ["Smart. Nobody remembers what's in it anyway.",
	"Fair enough. The ladle will be here when you're ready.",
	"More for the crew. Welcome to camp anyway."]


## The camp and role of crew member [param id] ("hsc_<camp>_<role>"), or
## {} for anyone else.
static func crew_of(id: String) -> Dictionary:
	if not id.begins_with("hsc_"):
		return {}
	for role: String in ROLES:
		if id.ends_with("_" + role):
			var camp := id.substr(4, id.length() - 5 - role.length())
			if camp != "":
				return {"camp": camp, "role": role}
	return {}


## True if crew member [param id]'s camp hasn't offered you a ladle shot yet.
static func offers_ladle(id: String) -> bool:
	var crew := crew_of(id)
	return not crew.is_empty() and not QuestLog.is_unlocked("hsc_ladle_" + crew.camp)


## Crew member [param id] offers a ladle shot in [param box] and reacts to
## the answer. Returns the answer's index (0 yes, 1 no, -1 walked off).
static func offer_ladle(box: DialogueBox, id: String, speaker: String) -> int:
	var crew := crew_of(id)
	QuestLog.mark_event("hsc_ladle_" + crew.camp)
	var i := await box.choose(LADLE_OFFER[crew.role], LADLE_ANSWERS, speaker)
	if i == 0:
		QuestLog.mark_event("hsc_ladle_shot_" + crew.camp)
	var lines: Array = LADLE_YES if i == 0 else LADLE_NO
	await box.say([{"speaker": speaker, "text": lines[randi() % lines.size()]}])
	return i


## Role [param role]'s stops at [param camp], in time order: the day every
## crew keeps, plus the camp's own (CAMP_STOPS) where it has their markers.
static func day_stops(camp: String, role: String, camps: Node) -> Array:
	var stops: Array = DAYS[role].stops.duplicate()
	var extra: Array = CAMP_STOPS.get(camp, {}).get(role, [])
	if extra.is_empty():
		return stops
	for stop: Dictionary in extra:
		if camps.marker(camp, stop.role) != "":
			stops.append(stop)
	stops.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _minutes(a.at) < _minutes(b.at))
	return stops


static func _minutes(at: String) -> int:
	return int(at.get_slice(":", 0)) * 60 + int(at.get_slice(":", 1))


## The crews' plans for Travelers: one person per role at every camp whose
## area is in the game.
static func plans() -> Dictionary:
	var out := {}
	var tree := Engine.get_main_loop() as SceneTree
	var camps: Node = tree.root.get_node_or_null("HighSierraCamps") if tree else null
	if camps == null:
		return out
	for camp: String in camps.all():
		if not camps.is_built(camp):
			continue
		for role: String in ROLES:
			var id := "hsc_%s_%s" % [camp, role]
			var path := "res://data/characters/staff/%s.tres" % id
			if not ResourceLoader.exists(path):
				continue
			var day: Dictionary = DAYS[role]
			var stops := []
			var missing := false
			for stop: Dictionary in day_stops(camp, role, camps):
				var spot: String = camps.marker(camp, stop.role)
				if spot == "":
					missing = true
					break
				var s := stop.duplicate()
				s.erase("role")
				s.region = camps.region_of(camp)
				s.spot = spot
				s.lines = Array(stop.lines) + CAMP_LINES.get(camp, []) + CREW_LINES.get(id, [])
				stops.append(s)
			if missing:
				continue
			# not until their walks are measured (tools/travelers/measure_walks)
			if not PackTrains.measuring and Travelers.spot_point(camps.region_of(camp), Travelers.point_of(id, stops[0])) == Vector2.INF:
				continue
			out[id] = {
				"character": path,
				"camps_open": camp,
				"rest": -1,
				"home_at": day.home_at,
				"stops": stops,
			}
	return out
