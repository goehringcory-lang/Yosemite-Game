class_name GuidedHikes
extends RefCounted
## Ranger Dick Ewart's guided hiking groups on the High Sierra Camp loop: a
## ranger naturalist and four hikers who walk the whole loop in six days,
## one camp a night, the way the guided loop trips go. Out of Tuolumne
## Meadows to Glen Aulin, past McGee Lake to May Lake, down to Tenaya Lake
## and over the Tioga Road to the Sunrise Lakes and Sunrise, down Echo Creek
## to Merced Lake, up Fletcher Creek to Vogelsang, and down Rafferty Creek
## to Tuolumne again, where Dick meets the next group the following morning.
## Dick ends every sentence with "anyway"; it's how you know it's him.
##
## They walk as Travelers (plans()), so where they are comes from the clock
## alone and you meet them on the trail: Dick in front, his hikers strung out
## behind him a minute apart, and gathered round him at each stop. Each
## stop's "via" holds them to the loop's own trails (see
## Travelers.walk_segments). They go only while the camps are open
## (HighSierraCamps: summer and the first days of fall); out of season Dick
## is at the lodge in Tuolumne, and the hikers have gone home.
##
## The hikers are invented, not historical figures. Their characters are
## data/characters/visitors/loop_hiker_*.tres, Dick's LEADER_CHARACTER.

const LEADER := "ranger_dick_ewart"
const LEADER_CHARACTER := "res://data/characters/rangers/ranger_dick_ewart.tres"
## The hikers, in the order they walk behind Dick.
const HIKERS := ["loop_hiker_fran", "loop_hiker_walt", "loop_hiker_doris", "loop_hiker_kenji"]
## Where each hiker stands from Dick at a stop: in a half ring below him,
## looking up at him while he talks.
const RING := [[-40, 36], [-12, 48], [16, 48], [42, 34]]
## How many minutes behind Dick each hiker sets off, so they walk in a line.
const GAP := 1

## The camps' loop in the order the guided trips walk it, by area: where
## each night is spent. tests/guided_hikes_test checks the days below go
## round it, through these areas and no others.
const LOOP_AREAS := ["tuolumne_meadows", "glen_aulin", "mcgee_lake", "may_lake", "tenaya_lake", "clouds_rest",
	"sunrise_lakes", "sunrise_camp", "echo_creek", "merced_lake", "fletcher_creek", "vogelsang", "tuolumne_meadows"]

## The six days of the loop. Each stop: "at" (when Dick sets off for it, or
## for the first, comes out), "region", "spot", "offset" (where Dick stands
## from the spot), "via" (the areas walked through to it, both ends
## included, when it isn't in the same area), "going" and "lines" (Dick's),
## and "hikers_going" and "hikers" (what the hikers say: each says the one
## its place in HIKERS picks, round the list).
const DAYS := [
	# Day 1: Tuolumne Meadows to Glen Aulin, 5.3 miles by Soda Springs and
	# the Glen Aulin Trail (the Pacific Crest Trail).
	[
		{"at": "7:30", "region": "tuolumne_meadows", "spot": "tuolumne_lodge", "offset": [-96, 56],
			"lines": [
				"Good morning, everybody, and welcome to the High Sierra Camp loop, anyway.",
				"Six days, five camps and forty-nine miles, anyway. We walk, the mules carry the groceries, anyway.",
				"Fill your water bottles here, anyway. Glen Aulin is five miles off, anyway.",
			],
			"hikers": [
				"I've wanted to walk the loop since I was a girl. Forty years of wanting.",
				"Fran packed the bag. I just carry it. That's how we've done it for thirty years.",
				"He says 'anyway' after everything. Have you noticed? I'm going to count them.",
				"New boots. Don't tell the ranger.",
			]},
		{"at": "8:30", "region": "tuolumne_meadows", "spot": "soda_springs", "offset": [56, 40],
			"going": [
				"Across the meadow to Soda Springs first, anyway. Stay on the trail, the meadow's tender, anyway.",
				"Keep up, everybody, anyway. Glen Aulin won't come to us, anyway.",
			],
			"lines": [
				"This water bubbles up full of carbon dioxide, anyway. It's fizzy right out of the ground, anyway.",
				"The Sierra Club built Parsons Lodge here in 1915, anyway. Out of the granite you're standing on, anyway.",
			],
			"hikers_going": [
				"Walt, the meadow. Don't step on the meadow.",
				"The ranger walks faster than he talks. And he talks a lot.",
				"Seven 'anyways' so far.",
				"These boots are already talking to me.",
			],
			"hikers": [
				"Fizzy water from a hole in a meadow. I've seen everything now.",
				"Tastes like a rusty nail. I love it.",
				"He said 'anyway' twice in one breath. Nine.",
				"I'll get a picture of the lodge on the way back.",
			]},
		{"at": "10:00", "region": "glen_aulin", "spot": "tuolumne_falls", "offset": [-48, 56],
			"via": ["tuolumne_meadows", "glen_aulin"],
			"going": [
				"North on the Glen Aulin Trail now, anyway. It's the Pacific Crest Trail too, anyway.",
				"Over the granite, follow the ducks, anyway. Those little piles of rock, anyway.",
			],
			"lines": [
				"Lunch at Tuolumne Falls, anyway. Sit where the spray can't reach your sandwich, anyway.",
				"The whole Tuolumne River comes down this granite, anyway. It's in no hurry to stop, anyway.",
			],
			"hikers_going": [
				"A trail you have to read from rocks. Thrilling.",
				"Follow the little piles, Fran. That's all there is to it.",
				"Twenty-two.",
				"Downhill is worse than uphill in new boots. Who knew.",
			],
			"hikers": [
				"I could watch this water all day. I may.",
				"Best lunch spot in California, and I've had lunch all over.",
				"Thirty-one, and it isn't even noon.",
				"Boots off. Feet in the river. Bliss.",
			]},
		{"at": "12:30", "region": "glen_aulin", "spot": "hsc_glen_aulin", "offset": [-72, 64],
			"going": ["Down past White Cascade to camp, anyway. Glen Aulin is Gaelic for a beautiful glen, so the story goes, anyway."],
			"lines": [
				"Here we are at Glen Aulin, anyway. Find your tent, rest your feet, dinner at six, anyway.",
				"Bring a sweater to dinner, anyway. The canyon gets cold the minute the sun goes, anyway.",
			],
			"hikers": [
				"A real bed in a tent by a waterfall. I may cry.",
				"Fran's already asleep. On top of the covers, boots on.",
				"Final count for day one: fifty-four.",
				"I'm going to listen to that cascade all night.",
			]},
	],
	# Day 2: Glen Aulin to May Lake, 8.6 miles: back over the river, up past
	# McGee Lake, and the last steep mile to the lake under Mount Hoffmann.
	[
		{"at": "7:30", "region": "glen_aulin", "spot": "hsc_glen_aulin", "offset": [-72, 64],
			"lines": [
				"Morning, everybody, anyway. Long day, nine miles and mostly up, anyway.",
				"Fill every bottle you've got, anyway. Sack lunches are on the table, anyway.",
			],
			"hikers": [
				"Pancakes at nine thousand feet. Worth every step.",
				"The cook gave me two lunches. I didn't argue.",
				"Day two. He's already at six and the sun isn't over the ridge.",
				"Blister report: one. Small. Brave.",
			]},
		{"at": "8:00", "region": "may_lake", "spot": "camp", "offset": [-64, 72],
			"via": ["glen_aulin", "mcgee_lake", "may_lake"],
			"going": [
				"Up the McGee Lake trail to May Lake, anyway. Pace yourselves, it climbs all day, anyway.",
				"Take a breather when you need one, anyway. I'll wait at the top, anyway.",
			],
			"lines": [
				"Welcome to May Lake, anyway. That's Mount Hoffmann right above us, near the middle of the park, anyway.",
				"Anyone with legs left can climb Hoffmann tomorrow, anyway. Not me, I'll be napping, anyway.",
			],
			"hikers_going": [
				"Walt's singing. That means he's tired.",
				"Up. Then more up. Then a little lake. Then more up.",
				"Eighty, by McGee Lake.",
				"The blister and I have made our peace.",
			],
			"hikers": [
				"Look at that lake. Look at that mountain. I'm not moving again.",
				"Fran, look, the water's like glass.",
				"Day two total: a hundred and twelve. I have a notebook now.",
				"A swim before dinner. Only to my knees. It's cold.",
			]},
	],
	# Day 3: May Lake to Sunrise, about 8 miles: down the May Lake trail and
	# the old road to Tenaya Lake, over the Tioga Road at the Sunrise
	# trailhead, and up the Sunrise Lakes Trail past the Clouds Rest turnoff.
	[
		{"at": "7:30", "region": "may_lake", "spot": "camp", "offset": [-64, 72],
			"lines": [
				"Morning, everybody, anyway. Today we cross the road, anyway.",
				"Down to Tenaya Lake, over the Tioga Road, and up to Sunrise, anyway.",
			],
			"hikers": [
				"Crossing a road feels strange after two days of trail.",
				"I'm half hoping for an ice cream truck on the Tioga Road.",
				"He's in good form this morning. Nine before breakfast was over.",
				"I'll take a picture of the lake before we go. It won't look like this again.",
			]},
		{"at": "8:00", "region": "tenaya_lake", "spot": "sunrise_trailhead", "offset": [56, -16],
			"via": ["may_lake", "tenaya_lake"],
			"going": [
				"Down to the old Tioga Road and on to Tenaya Lake, anyway. The trail picks up on the far side of the highway, anyway.",
				"Single file by the road, anyway. Cars don't expect hikers, anyway.",
			],
			"lines": [
				"Here's the Tioga Road, anyway. Look both ways, cross together, and the Sunrise trail starts right here, anyway.",
				"Top up your water here, anyway. The next tap is at Sunrise, anyway.",
			],
			"hikers_going": [
				"Walt, wait for the group at the road.",
				"Pavement! My feet don't know what to do.",
				"A hundred and thirty.",
				"The lake's even bluer from up here.",
			],
			"hikers": [
				"We crossed a highway on foot and nobody honked. A good day.",
				"Fran wants a picture with the trailhead sign. Again.",
				"He said 'look both ways, anyway.' I wrote it down.",
				"That's Tenaya Lake. I'm told the water's colder than it looks.",
			]},
		{"at": "9:30", "region": "clouds_rest", "spot": "junction", "offset": [40, 40],
			"via": ["tenaya_lake", "clouds_rest"],
			"going": [
				"Up the switchbacks now, anyway. Steepest bit of the day, then it's easy, anyway.",
				"Slow and steady, anyway. Nobody's timing us, anyway.",
			],
			"lines": [
				"Clouds Rest is that way, anyway. Not today, anyway. We go left to the Sunrise Lakes, anyway.",
				"Water and a snack here, anyway. You've earned it, anyway.",
			],
			"hikers_going": [
				"Switchbacks. Of course there are switchbacks.",
				"I'm only stopping to look at the view. Not to breathe.",
				"A hundred and fifty-one.",
				"Steep. Very steep. Beautiful, but steep.",
			],
			"hikers": [
				"Clouds Rest some other summer. Today my legs said no.",
				"Trail mix tastes better up here. It's the altitude.",
				"He even says it to the marmots.",
				"Somebody take my picture with that sign so I can prove I was here.",
			]},
		{"at": "11:30", "region": "sunrise_camp", "spot": "camp", "offset": [-80, 64],
			"via": ["clouds_rest", "sunrise_lakes", "sunrise_camp"],
			"going": [
				"Past the Sunrise Lakes to camp, anyway. Lunch at the second lake, anyway.",
				"Long Meadow is just over the rise, anyway. Camp sits at its south end, anyway.",
			],
			"lines": [
				"Welcome to Sunrise, anyway. Climb the rocks behind camp before dinner and watch the light, anyway.",
				"Tomorrow's the longest day, ten miles down to Merced Lake, anyway. Sleep well, anyway.",
			],
			"hikers": [
				"A granite bathhouse in the mountains. What a world.",
				"I'm going up those rocks to watch the sun set. Bring a jacket, Fran.",
				"Day three: one hundred and ninety-eight.",
				"Sunrise. The name sounds like a promise.",
			]},
	],
	# Day 4: Sunrise to Merced Lake, 10 miles down Echo Creek: the longest
	# day of the loop, to the lowest camp.
	[
		{"at": "7:15", "region": "sunrise_camp", "spot": "camp", "offset": [-80, 64],
			"lines": [
				"Big day, everybody, anyway. Ten miles, but most of it's downhill, anyway.",
				"Downhill's hard on the knees, anyway. Take small steps, anyway.",
			],
			"hikers": [
				"Downhill all day. My knees have filed a complaint.",
				"I watched the sunrise from the rocks. Worth the cold toes.",
				"He told the cook 'thank you, anyway.' Even his thank-yous.",
				"Second pair of socks today. I learn.",
			]},
		{"at": "7:45", "region": "merced_lake", "spot": "camp", "offset": [-96, 48],
			"via": ["sunrise_camp", "echo_creek", "merced_lake"],
			"going": [
				"Down Echo Creek to the Merced, anyway. Lots of shade and lots of water, anyway.",
				"Watch for bears along the creek, anyway. They like the berries, anyway.",
			],
			"lines": [
				"Merced Lake, the lowest camp on the loop, anyway. Warm enough for a swim, if you're brave, anyway.",
				"The river runs all the way down to Yosemite Valley from here, anyway.",
			],
			"hikers_going": [
				"Echo Creek! Hello! ...It didn't echo.",
				"Fran saw a bear. It was a stump. We're keeping it anyway.",
				"Two hundred and forty. I'm running out of notebook.",
				"These boots are finally mine.",
			],
			"hikers": [
				"A swim in Merced Lake. I'm doing it.",
				"Warmer down here. I can feel my fingers again.",
				"Day four: two hundred and sixty-six.",
				"The light on the lake. I have to get a picture before dinner.",
			]},
	],
	# Day 5: Merced Lake to Vogelsang, 7.6 miles up Fletcher Creek past
	# Emeric Lake, to the highest camp.
	[
		{"at": "7:30", "region": "merced_lake", "spot": "camp", "offset": [-96, 48],
			"lines": [
				"Morning, everybody, anyway. Up to the highest camp today, anyway.",
				"Three thousand feet of climbing, so start slow, anyway.",
			],
			"hikers": [
				"Walt's been up since five, stretching. I've never seen him stretch.",
				"From the lowest camp to the highest. Of course.",
				"I have a bet with Walt we pass three hundred today.",
				"My camera battery has one more day in it. So do I.",
			]},
		{"at": "8:00", "region": "vogelsang", "spot": "camp", "offset": [-80, 48],
			"via": ["merced_lake", "fletcher_creek", "vogelsang"],
			"going": [
				"Up Fletcher Creek past Emeric Lake, anyway. Lunch by the water, anyway.",
				"Treeline's coming, anyway. Feel how the air thins out, anyway.",
			],
			"lines": [
				"Vogelsang, the highest of the High Sierra Camps, anyway. That's Fletcher Peak over the lake, anyway.",
				"It'll freeze tonight, even in summer, anyway. Wear your hat to bed, anyway.",
			],
			"hikers_going": [
				"Emeric Lake! Walt, look! Walt?",
				"Up. Up. Up. Lake. Up.",
				"Two hundred and ninety-three.",
				"Thin air, big views, small breaths.",
			],
			"hikers": [
				"Ten thousand feet. I'm on top of the world. Breathless, but on top.",
				"Hat to bed. He means it. I'm wearing two.",
				"Three hundred and four. Walt owes me a cocoa.",
				"Fletcher Peak in the evening light. My last picture.",
			]},
		{"at": "15:30", "region": "vogelsang", "spot": "fletcher_lake", "offset": [-48, 56],
			"going": ["Down to Fletcher Lake for the evening light, anyway. Five minutes, anyway."],
			"lines": [
				"Look at the peak in the lake, anyway. Best view on the whole loop, anyway.",
				"Marmots live in these rocks, anyway. Keep your boots zipped, anyway.",
			],
			"hikers": [
				"The peak upside down in the lake. Perfect.",
				"A marmot looked right at me. I think it wanted my lunch.",
				"Even the marmots are getting 'anyway' now.",
				"I lied. One more picture.",
			]},
		{"at": "17:30", "region": "vogelsang", "spot": "camp", "offset": [-80, 48],
			"going": ["Back to camp for dinner, anyway. Last night on the loop, anyway."],
			"lines": [
				"Last dinner on the loop, everybody, anyway. Tomorrow it's downhill to Tuolumne, anyway.",
			],
			"hikers": [
				"Last night. I'm not ready.",
				"Fran's writing postcards to everyone we know.",
				"Final night tally: three hundred and twenty.",
				"Stars tonight. Wake me up if I fall asleep.",
			]},
	],
	# Day 6: Vogelsang to Tuolumne Meadows, 7.2 miles over Tuolumne Pass and
	# down Rafferty Creek, closing the loop at the lodge.
	[
		{"at": "7:30", "region": "vogelsang", "spot": "camp", "offset": [-80, 48],
			"lines": [
				"Last morning, everybody, anyway. Seven miles, nearly all downhill, anyway.",
				"Frost on the tents, anyway. Told you, anyway.",
			],
			"hikers": [
				"Frost on the tent in July. He told us.",
				"Downhill to a hot shower. I can almost smell it.",
				"Last day. Three hundred and thirty and climbing.",
				"I'll miss this place more than I can say.",
			]},
		{"at": "8:00", "region": "vogelsang", "spot": "tuolumne_pass", "offset": [32, 32],
			"going": ["Up to Tuolumne Pass, the last climb of the loop, anyway."],
			"lines": [
				"Tuolumne Pass, anyway. Everything from here runs downhill to Tuolumne Meadows, anyway.",
			],
			"hikers": [
				"Walt wants to do it all again. Next summer, I said.",
				"The last climb. I'm almost sad it's over.",
				"Three hundred and forty-one.",
				"Last look back at Vogelsang.",
			]},
		{"at": "8:45", "region": "tuolumne_meadows", "spot": "tuolumne_lodge", "offset": [-96, 56],
			"via": ["vogelsang", "tuolumne_meadows"],
			"going": [
				"Down Rafferty Creek to the lodge, anyway. Mind the roots, anyway.",
				"Almost home, everybody, anyway. Well done, all of you, anyway.",
			],
			"lines": [
				"And that's the loop, everybody, anyway. Forty-nine miles on your own two feet, anyway.",
				"Thank you for walking with me, anyway. I start again tomorrow with a new group, anyway.",
			],
			"hikers_going": [
				"Downhill all the way. My knees are cheering.",
				"Fran, slow down. The loop's not going anywhere.",
				"Three hundred and fifty. I'm calling it.",
				"I can hear the river. We're almost there.",
			],
			"hikers": [
				"Forty-nine miles. I'm framing my boots.",
				"Same time next summer, Fran?",
				"Final count: three hundred and sixty-two 'anyways.' I'm giving him the notebook.",
				"Six days. Felt like a month and a minute.",
			]},
	],
]

const REST_LINES := [
	"The camps are closed for the season, anyway. The loop sleeps under snow till next summer, anyway.",
	"No groups now, anyway. I'm writing up the summer's walks, anyway.",
]


## The plans for Travelers (see Travelers.plans): Dick and his four hikers,
## one rotation entry a day round the loop, in step.
static func plans() -> Dictionary:
	var out := {}
	out[LEADER] = {
		"character": LEADER_CHARACTER,
		"camps_open": "all",
		"rest": 0,
		"rest_seasons": [GameClock.Season.SUMMER, GameClock.Season.FALL],
		"rest_lines": REST_LINES,
		"home_at": "21:00",
		"rotation": _days(-1),
	}
	for i in HIKERS.size():
		out[HIKERS[i]] = {
			"camps_open": "all",
			"rest": -1,
			"home_at": "21:0%d" % (i + 1),
			"rotation": _days(i),
		}
	return out


## The loop's days for Dick ([param hiker] -1) or the hiker at [param hiker]
## in HIKERS: Dick's times and spots, the hikers a few minutes behind him and
## gathered round where he stands.
static func _days(hiker: int) -> Array:
	var out := []
	for day: Array in DAYS:
		var stops := []
		for stop: Dictionary in day:
			var mine := {"region": stop.region, "spot": stop.spot, "at": stop.at}
			if stop.has("via"):
				mine.via = stop.via
			if hiker < 0:
				mine.offset = stop.offset
				mine.face = "down"
				if stop.has("going"):
					mine.going = stop.going
				mine.lines = stop.lines
			else:
				var ring: Array = RING[hiker]
				mine.offset = [stop.offset[0] + ring[0], stop.offset[1] + ring[1]]
				mine.face = "up"
				mine.at = _later(stop.at, GAP * (hiker + 1))
				if stop.has("hikers_going"):
					mine.going = [_pick(stop.hikers_going, hiker)]
				mine.lines = [_pick(stop.hikers, hiker)]
			stops.append(mine)
		out.append(stops)
	return out


static func _pick(lines: Array, i: int) -> String:
	return lines[i % lines.size()]


## "8:00" plus [param minutes].
static func _later(at: String, minutes: int) -> String:
	var parts := at.split(":")
	var t := int(parts[0]) * 60 + int(parts[1]) + minutes
	return "%d:%02d" % [t / 60, t % 60]
