class_name TrailPassers
extends Node2D
## Other people out on the trails: walk a trail and every so often a hiker,
## a pair of backpackers, a family or a trail runner comes along it toward
## you (now and then one comes up from behind while you stand about), keeps
## to their right as you pass, says hello, and walks on out of sight. Now and
## then a party sits resting beside the trail ahead. So the park's trails
## feel walked by people having their own days, not empty but for you.
##
## How often depends on the trail (KINDS: the Mist Trail and Half Dome are
## busy, the high country less so, the far canyons quiet), the hour (few at
## dawn and dusk, none at night), the season (summer is the peak; snow keeps
## all but snowshoers off) and the weather (rain sends most home). Counted
## by the time you spend on or by a trail, standing still a little less.
##
## Everyone is invented and everyday (ARCHETYPES): they say hello and a line
## or two if you talk to them, but give no quests and keep no hearts. Their
## sheets and portraits are painted ahead of time from LOOKS by
## tools/people/paint_passers.tscn (rerun it after changing a look).
##
## Where they walk is the map's own trail: from the trail ground nearest you
## (TRAIL and BRIDGE tiles, and the Valley's bike paths), out each way to
## beyond the edge of the view, so they come in and go out of sight and never
## pop up in front of you. World adds one.

const Terrain := preload("res://scripts/world/terrain.gd")
const SHEET_DIR := "res://assets/sprites/people/trail/"
const PORTRAIT_DIR := "trail/"
const PASSER_SCENE := "res://scenes/world/trail_passer.tscn"
## The trail's tiles: the terrain source on a map's Ground layer and the rows
## (Terrain types) that are trail underfoot.
const SOURCE_TERRAIN := 1
const TRAIL_TYPES := [Terrain.TRAIL, Terrain.BRIDGE]
## How near a trail (in tiles) you count as on it.
const NEAR_TILES := 3
## How far beyond the edge of the view they come in and go out.
const EDGE := 128.0
## A way shorter than this isn't worth sending anyone along.
const MIN_WAY := 640.0
## How far they keep to the right of the trail's middle, and how far more
## they step aside while passing you.
const KEEP_RIGHT := 5.0
const STEP_ASIDE := 7.0
## Seconds after arriving in an area, or crossing a seam, before anyone new
## comes along (while the area is still being set up).
const SETTLE_WAIT := 3.0
## The trail's tiles they look through at most, out from you.
const MAX_CELLS := 9000

## Parties a five minutes' walk (real time) at midday in summer, by kind of
## trail, and how many parties at once.
const RATE := {"busy": 8.0, "high": 3.5, "valley": 2.5, "remote": 1.0, "camp": 0.0}
const AT_ONCE := {"busy": 2, "high": 1, "valley": 1, "remote": 1, "camp": 0}
## Kinds of trail, by area. An area not listed is "valley" in the Valley's
## hub and "high" anywhere else.
const KINDS := {
	"happy_isles": "busy", "little_yosemite_valley": "busy", "half_dome": "busy", "yosemite_falls_trail": "busy",
	"mirror_lake": "busy", "bridalveil_fall": "busy", "mariposa_grove": "busy", "tuolumne_grove": "busy",
	"taft_point": "busy", "glacier_point": "busy", "cathedral_lakes": "busy", "tunnel_view": "busy",
	"pate_valley": "remote", "grand_canyon_tuolumne": "remote", "ten_lakes": "remote", "tenaya_canyon": "remote",
	"snow_creek": "remote", "ostrander_lake": "remote", "bridalveil_creek": "remote", "white_wolf": "remote",
	"yosemite_creek": "remote", "mono_pass": "remote", "merced_grove": "remote",
	"eagle_peak": "high", "north_dome": "high", "yosemite_point": "high",
	# the High Sierra Camps' own areas have their own people coming and
	# going (CampLife: guests, backpackers, through-hikers)
	"glen_aulin": "camp", "may_lake": "camp", "sunrise_camp": "camp", "merced_lake": "camp", "vogelsang": "camp",
}
## Where nobody walks in winter: the rim, with its road shut (WinterRim).
const EMPTY_IN_WINTER := ["glacier_point", "bridalveil_creek"]
const VALLEY_HUB := "yosemite_valley"
## Of the parties that come along, how many come up from behind (only while
## you stand about or dawdle: you walk faster than anyone), and how many sit
## resting by the trail ahead.
const BEHIND_CHANCE := 0.3
const REST_CHANCE := 0.2
## Slower than this and they may come up behind you.
const DAWDLE := 40.0

## Who's out on the trails. Each: "name" (as they're called in talk),
## "kinds" (KINDS they walk), "seasons" (GameClock.Season), "party" [least,
## most], "speed" (pixels a second), "looks" (how many sheets: <id>_<n>.png),
## "kids" (a family: the rest of the party after two are children,
## family_kid_<n>), "snow" (out on snow, and only then), "hello" (said
## passing) and "talk" (said when you stop them), "hours" [from, to] if not
## the usual.
const ARCHETYPES := {
	"day_hikers": {"name": "Day hiker", "kinds": ["busy", "high", "valley"], "party": [1, 2], "speed": 50.0, "looks": 4,
		"seasons": [0, 1, 2],
		"hello": ["Morning!", "Hi there!", "Worth every step up there.", "Gorgeous day for it.", "Enjoy the view!",
			"Hello! Long way down yet?"],
		"talk": ["We've been looking at the map all week. It doesn't do it justice.",
			"Whoever built these switchbacks, I'd like a word. A kind one, mostly.",
			"Take a breath at the top before you look. Trust me.",
			"We passed a deer ten minutes back. She didn't mind us a bit."]},
	"family": {"name": "Hiking family", "kinds": ["busy", "valley"], "party": [3, 4], "speed": 40.0, "looks": 2, "kids": true,
		"seasons": [0, 1, 2], "hours": [8.5, 18.0],
		"hello": ["Say hi, kids!", "Hello!", "Are we close to the waterfall?", "Snack break soon, promise!"],
		"talk": ["We told them there'd be a waterfall. There'd better be a waterfall.",
			"She's counted forty-one lizards. Forty-two. Forty-two lizards.",
			"First real hike for the little one. He's doing better than me.",
			"If you see a red mitten back there, it's ours."]},
	"backpackers": {"name": "Backpacker", "kinds": ["busy", "high", "remote"], "party": [1, 2], "speed": 44.0, "looks": 4,
		"seasons": [1, 2],
		"hello": ["Uphill has the right of way. Come on through.", "Howdy!", "Three days out. Dreaming of pizza.",
			"Afternoon!", "Long way from the car!"],
		"talk": ["Bear can's lighter every day. That's the one good thing about eating.",
			"We camped by a lake last night with nobody else on it. Stars right down to the water.",
			"Permit said four nights. Knees say three. We'll see who wins.",
			"If you're camping out, hang onto your food at dusk. The marmots work nights."]},
	"thru_hiker": {"name": "Long-distance hiker", "kinds": ["high", "remote"], "party": [1, 1], "speed": 62.0, "looks": 3,
		"seasons": [1, 2],
		"hello": ["Happy trails!", "Hey hey!", "Any water at the next creek?", "Beautiful out here."],
		"talk": ["Started at Happy Isles. Going all the way to Whitney, two hundred miles and change.",
			"I eat like a bear and still lose weight. Best diet there is.",
			"Trail names out here. They call me Switchback. Long story, mostly about switchbacks.",
			"Resupply at Tuolumne was the best grilled cheese of my life."]},
	"trail_runner": {"name": "Trail runner", "kinds": ["busy", "high", "valley"], "party": [1, 1], "speed": 118.0, "looks": 3,
		"seasons": [0, 1, 2], "hours": [6.0, 11.0],
		"hello": ["On your left, thanks!", "Morning!", "Beautiful morning for it!", "Coming through, thanks!"],
		"talk": ["Can't stop long, legs will set like concrete.",
			"Up and back before the heat. That's the whole trick.",
			"I don't run the uphills. Nobody runs the uphills. We just say we do."]},
	"photographer": {"name": "Photographer", "kinds": ["busy", "high", "valley", "remote"], "party": [1, 1], "speed": 42.0, "looks": 2,
		"seasons": [0, 1, 2, 3],
		"hello": ["Light's perfect right now.", "Hello!", "Seen any pikas?", "Morning. Great light."],
		"talk": ["Two hours for one picture. And I'm not sure I got it.",
			"The light goes gold about an hour before sunset. Be somewhere good when it does.",
			"Ansel carried glass plates up here. I complain about a tripod."]},
	"birder": {"name": "Birder", "kinds": ["high", "valley", "remote"], "party": [1, 2], "speed": 38.0, "looks": 2,
		"seasons": [0, 1, 2],
		"hello": ["Shh, Clark's nutcracker up ahead.", "Hello!", "Hear that? Hermit thrush.", "Wildflowers are out!"],
		"talk": ["Mountain chickadee. 'Cheese-bur-ger.' Once you hear it you can't stop.",
			"A pileated woodpecker went over back there. Big as a crow, red crest. Made my week.",
			"The meadow's full of lupine past the next bend. Blue right to the trees."]},
	"climbers": {"name": "Climber", "kinds": ["busy", "high", "valley"], "party": [2, 2], "speed": 54.0, "looks": 3,
		"seasons": [0, 1, 2],
		"hello": ["Heading to the dome. Have a good one!", "Hey!", "Watch the slabs, they're slick.", "Morning!"],
		"talk": ["Approach is the crux, honestly. The climbing's the fun part.",
			"Rack's heavy, but we'll be glad of every piece up there.",
			"We're back at the car by dark or we owe each other dinner."]},
	"angler": {"name": "Angler", "kinds": ["high", "remote"], "party": [1, 1], "speed": 44.0, "looks": 2,
		"seasons": [1, 2],
		"hello": ["Brookies are biting upstream.", "Afternoon!", "Mosquitoes are fierce by the lake."],
		"talk": ["Caught three, let three go. That's a good day.",
			"Small flies, soft casts. The fish up here have seen it all.",
			"Lake's still as glass at dawn. The fish know you're there anyway."]},
	"trail_crew": {"name": "Trail crew", "kinds": ["high", "remote"], "party": [2, 3], "speed": 46.0, "looks": 3,
		"seasons": [1, 2], "hours": [7.0, 17.0],
		"hello": ["Trail's clear through the pass!", "Howdy!", "Mind the fresh step, it's soft."],
		"talk": ["We set forty rock steps this week. You'll walk on 'em for a hundred years.",
			"A water bar a day keeps the gully away. That's crew wisdom.",
			"Best job in the park. Worst blisters in the park."]},
	"snowshoers": {"name": "Snowshoer", "kinds": ["busy", "high", "valley", "remote"], "party": [1, 2], "speed": 34.0, "looks": 3,
		"seasons": [0, 2, 3], "snow": true, "hours": [8.0, 16.5],
		"hello": ["Snow's perfect today!", "Hello!", "Quiet out here, isn't it?", "Stay warm!"],
		"talk": ["Followed coyote tracks most of the way. He knows the trail better than we do.",
			"Snow muffles everything. You can hear your own heart.",
			"Hot cocoa in the thermos. Best part of the day, coming up."]},
}

## Lines that fit an area, said now and then in place of an archetype's.
const AREA_HELLO := {
	"happy_isles": ["You'll get soaked by the falls. Worth it!", "Six hundred steps to go. Or so."],
	"half_dome": ["Got your permit? The cables are something else.", "Started at four. So worth it."],
	"little_yosemite_valley": ["Half Dome's still up there. We checked."],
	"yosemite_falls_trail": ["Switchback sixty, or thereabouts.", "Top of the falls is just a bit farther. Honest."],
	"cathedral_lakes": ["Upper lake's the one. Go see it.", "Cathedral Peak's showing off today."],
	"lyell_canyon": ["Flattest eight miles in the Sierra.", "Long canyon. Lovely canyon."],
	"donohue_pass": ["Thin air up top. Take it slow.", "Leaving the park at the pass. Hate to."],
	"clouds_rest": ["Higher than Half Dome, and quieter."],
	"glen_aulin": ["White Cascade's roaring today.", "Supper bell at camp's at six."],
	"may_lake": ["Hoffmann's worth the scramble.", "Lake's warm. Well. Less cold."],
	"vogelsang": ["Highest camp on the loop. You feel it."],
	"sunrise_camp": ["Camp's just over the rise."],
	"merced_lake": ["Long day in. Good day in."],
	"tuolumne_meadows": ["Lembert's a good scramble. Go up it.", "Cold river, warm sun. Perfect."],
	"mirror_lake": ["More meadow than mirror this time of year."],
	"glacier_point": ["Bring a sweater for sunset!"],
	"taft_point": ["Don't lean on the railing too hard!"],
	"mariposa_grove": ["Wait till you see the Grizzly Giant."],
}
const AREA_CHANCE := 0.35

## How each archetype's people look, sheet by sheet (keys as in
## tools/npcgen/looks.gd), and the children of a family.
const LOOKS := {
	"day_hikers": [
		{"skin": "f0c8a0", "hair": "d8b060", "hair_style": "long", "hat": "cap", "hat_color": "235679", "top": "d9772a", "top_style": "shirt", "bottom": "b0925f", "bottom_style": "pants", "pack": "pack", "pack_color": "235679"},
		{"skin": "a8703f", "hair": "1a1410", "hair_style": "short", "hat": "wide", "hat_color": "c8a860", "top": "6b7d4a", "top_style": "shirt", "bottom": "3b4660", "pack": "pack", "pack_color": "8a5a30", "glasses": true},
		{"skin": "e0ac7e", "hair": "8a4a2a", "hair_style": "bun", "top": "d47a9b", "top_style": "stripes", "top2": "e4ddcc", "bottom": "47464d", "pack": "pack", "pack_color": "6a6a70", "shades": "2b2a30"},
		{"skin": "c8905e", "hair": "3a2a1a", "hair_style": "short", "beard": "short", "hat": "cap", "hat_color": "2c5c37", "top": "84b04a", "top_style": "shirt", "bottom": "5e4a38", "pack": "pack", "pack_color": "b3362b"},
		{"skin": "7e4c2a", "hair": "1a1410", "hair_style": "bun", "hat": "bucket", "hat_color": "e4ddcc", "hat_band": "6b7d4a", "top": "3a86a8", "top_style": "shirt", "bottom": "47464d", "pack": "pack", "pack_color": "d9772a", "binoculars": "2b2a30"},
		{"skin": "f0c8a0", "hair": "93918f", "hair_style": "short", "hat": "cap", "hat_color": "b3362b", "top": "e4ddcc", "top_style": "stripes", "top2": "235679", "bottom": "b0925f", "carry": ["stick"], "glasses": true},
		{"skin": "e0ac7e", "hair": "1a1410", "hair_style": "long", "top": "6f5aa6", "top_style": "puffy", "top2": "4a3a7a", "bottom": "3b4660", "pack": "pack", "pack_color": "2c5c37", "bandana": "d8a63b"},
	],
	"family": [
		{"skin": "e0ac7e", "hair": "5a3a22", "hair_style": "short", "beard": "mustache", "hat": "wide", "hat_color": "c8a860", "top": "3a86a8", "top_style": "plaid", "top2": "235679", "bottom": "b0925f", "pack": "frame_pack", "pack_color": "b3362b"},
		{"skin": "7e4c2a", "hair": "1a1410", "hair_style": "braid", "hat": "cap", "hat_color": "d8a63b", "top": "d8a63b", "top_style": "shirt", "bottom": "3b4660", "pack": "pack", "pack_color": "2c5c37"},
		{"skin": "a8703f", "hair": "3a2a1a", "hair_style": "short", "beard": "short", "hat": "bucket", "hat_color": "6b7d4a", "hat_band": "3a2a20", "top": "d9772a", "top_style": "shirt", "bottom": "47464d", "pack": "frame_pack", "pack_color": "235679"},
		{"skin": "f0c8a0", "hair": "d8b060", "hair_style": "braid", "hat": "wide", "hat_color": "c8a860", "top": "d47a9b", "top_style": "shirt", "bottom": "b0925f", "pack": "pack", "pack_color": "b3362b"},
	],
	"family_kid": [
		{"skin": "e0ac7e", "hair": "b85a24", "hair_style": "short", "hat": "cap", "hat_color": "b3362b", "top": "84b04a", "top_style": "stripes", "top2": "e4ddcc", "bottom": "3b4660"},
		{"skin": "7e4c2a", "hair": "1a1410", "hair_style": "bun", "top": "d47a9b", "top_style": "shirt", "bottom": "b0925f"},
		{"skin": "a8703f", "hair": "1a1410", "hair_style": "short", "hat": "beanie", "hat_color": "3a86a8", "top": "d9772a", "top_style": "shirt", "bottom": "5e4a38"},
		{"skin": "f0c8a0", "hair": "d8b060", "hair_style": "braid", "hat": "bucket", "hat_color": "d47a9b", "hat_band": "e4ddcc", "top": "6f5aa6", "top_style": "stripes", "top2": "e4ddcc", "bottom": "47464d"},
	],
	"backpackers": [
		{"skin": "e0ac7e", "hair": "5a3a22", "hair_style": "short", "beard": "long", "hat": "wide", "hat_color": "6a6a70", "top": "6b7d4a", "top_style": "shirt", "bottom": "5e4a38", "pack": "backpacking", "pack_color": "2c5c37", "carry": ["stick"]},
		{"skin": "c8905e", "hair": "3a2a1a", "hair_style": "braid", "hat": "beanie", "hat_color": "b3362b", "top": "6f5aa6", "top_style": "jacket", "bottom": "47464d", "pack": "backpacking", "pack_color": "235679", "carry": ["stick"]},
		{"skin": "f0c8a0", "hair": "93918f", "hair_style": "short", "hat": "wide", "hat_color": "c8a860", "top": "e4ddcc", "top_style": "shirt", "bottom": "b0925f", "pack": "backpacking", "pack_color": "d9772a", "carry": ["stick"], "glasses": true},
		{"skin": "a8703f", "hair": "1a1410", "hair_style": "long", "hat": "headband", "hat_color": "3a86a8", "top": "d9772a", "top_style": "vest", "top2": "6a6a70", "bottom": "3b4660", "pack": "backpacking", "pack_color": "6a6a70", "carry": ["stick"]},
		{"skin": "7e4c2a", "hair": "1a1410", "hair_style": "bun", "hat": "bucket", "hat_color": "b0925f", "hat_band": "5e4a38", "top": "3a86a8", "top_style": "plaid", "top2": "235679", "bottom": "47464d", "pack": "backpacking", "pack_color": "b3362b", "carry": ["stick"]},
	],
	"thru_hiker": [
		{"skin": "c8905e", "hair": "d8b060", "hair_style": "wild", "beard": "long", "hat": "cap", "hat_color": "e4ddcc", "top": "3a86a8", "top_style": "shirt", "bottom": "47464d", "pack": "pack", "pack_color": "6a6a70", "carry": ["stick"], "shades": "2b2a30"},
		{"skin": "e0ac7e", "hair": "b85a24", "hair_style": "braid", "hat": "wide", "hat_color": "84b04a", "top": "e4ddcc", "top_style": "shirt", "bottom": "5e4a38", "pack": "pack", "pack_color": "84b04a", "carry": ["stick"]},
		{"skin": "7e4c2a", "hair": "1a1410", "hair_style": "short", "beard": "goatee", "hat": "headband", "hat_color": "b3362b", "top": "d8a63b", "top_style": "shirt", "bottom": "3b4660", "pack": "pack", "pack_color": "b3362b", "carry": ["stick"]},
	],
	"trail_runner": [
		{"skin": "a8703f", "hair": "1a1410", "hair_style": "short", "hat": "cap", "hat_color": "e4ddcc", "top": "b3362b", "top_style": "shirt", "bottom": "2b2a30", "shades": "2b2a30"},
		{"skin": "f0c8a0", "hair": "d8b060", "hair_style": "bun", "hat": "headband", "hat_color": "84b04a", "top": "3a86a8", "top_style": "shirt", "bottom": "47464d"},
		{"skin": "e0ac7e", "hair": "5a3a22", "hair_style": "bald", "top": "d8a63b", "top_style": "vest", "top2": "2b2a30", "bottom": "3b4660", "shades": "2b2a30"},
		{"skin": "7e4c2a", "hair": "1a1410", "hair_style": "braid", "hat": "cap", "hat_color": "6f5aa6", "top": "d9772a", "top_style": "shirt", "bottom": "2b2a30"},
	],
	"photographer": [
		{"skin": "e0ac7e", "hair": "93918f", "hair_style": "short", "beard": "short", "hat": "fedora", "hat_color": "7a5232", "top": "5e4a38", "top_style": "vest", "top2": "e4ddcc", "bottom": "b0925f", "pack": "pack", "pack_color": "47464d", "carry": ["camera"]},
		{"skin": "c8905e", "hair": "1a1410", "hair_style": "long", "hat": "beanie", "hat_color": "6a6a70", "top": "2c5c37", "top_style": "jacket", "bottom": "47464d", "pack": "pack", "pack_color": "2b2a30", "carry": ["camera"]},
		{"skin": "f0c8a0", "hair": "b85a24", "hair_style": "bun", "hat": "cap", "hat_color": "2b2a30", "top": "b0925f", "top_style": "vest", "top2": "47464d", "bottom": "3b4660", "pack": "pack", "pack_color": "5e4a38", "carry": ["camera"], "glasses": true},
	],
	"birder": [
		{"skin": "f0c8a0", "hair": "e8e4dc", "hair_style": "bun", "hat": "wide", "hat_color": "c8a860", "top": "84b04a", "top_style": "shirt", "bottom": "b0925f", "binoculars": "2b2a30", "carry": ["notebook"], "glasses": true},
		{"skin": "a8703f", "hair": "93918f", "hair_style": "short", "beard": "short", "hat": "wide", "hat_color": "2c5c37", "top": "b0925f", "top_style": "vest", "top2": "6b7d4a", "bottom": "5e4a38", "binoculars": "2b2a30"},
		{"skin": "e0ac7e", "hair": "3a2a1a", "hair_style": "long", "hat": "bucket", "hat_color": "6b7d4a", "hat_band": "3a2a20", "top": "3a86a8", "top_style": "shirt", "bottom": "b0925f", "binoculars": "2b2a30", "carry": ["notebook"]},
	],
	"climbers": [
		{"skin": "e0ac7e", "hair": "8a4a2a", "hair_style": "wild", "hat": "helmet", "hat_color": "d9772a", "top": "b3362b", "top_style": "shirt", "bottom": "3b4660", "pack": "pack", "pack_color": "6a6a70", "carry": ["rope"], "harness": "2b2a30"},
		{"skin": "7e4c2a", "hair": "1a1410", "hair_style": "short", "hat": "helmet", "hat_color": "3a86a8", "top": "d8a63b", "top_style": "shirt", "bottom": "47464d", "pack": "haul_bag", "pack_color": "b3362b", "harness": "2b2a30"},
		{"skin": "f0c8a0", "hair": "d8b060", "hair_style": "braid", "hat": "beanie", "hat_color": "6f5aa6", "top": "6b7d4a", "top_style": "shirt", "bottom": "5e4a38", "pack": "pack", "pack_color": "235679", "carry": ["rope"]},
	],
	"angler": [
		{"skin": "c8905e", "hair": "5a3a22", "hair_style": "short", "beard": "short", "hat": "wide", "hat_color": "7a5232", "top": "6b7d4a", "top_style": "vest", "top2": "b0925f", "bottom": "5e4a38", "pack": "pack", "pack_color": "6a6a70", "carry": ["rod"]},
		{"skin": "e0ac7e", "hair": "3a2a1a", "hair_style": "long", "hat": "cap", "hat_color": "235679", "top": "e4ddcc", "top_style": "plaid", "top2": "b3362b", "bottom": "3b4660", "pack": "pack", "pack_color": "2c5c37", "carry": ["rod"]},
	],
	"trail_crew": [
		{"skin": "a8703f", "hair": "3a2a1a", "hair_style": "short", "hat": "helmet", "hat_color": "d8a63b", "top": "6b7d4a", "top_style": "shirt", "bottom": "5e4a38", "pack": "pack", "pack_color": "8a5a30", "carry": ["shovel"]},
		{"skin": "f0c8a0", "hair": "b85a24", "hair_style": "braid", "hat": "helmet", "hat_color": "d8a63b", "top": "3a86a8", "top_style": "shirt", "bottom": "b0925f", "pack": "pack", "pack_color": "2c5c37", "carry": ["shovel"]},
		{"skin": "7e4c2a", "hair": "1a1410", "hair_style": "short", "beard": "short", "hat": "helmet", "hat_color": "d9772a", "top": "b0925f", "top_style": "shirt", "bottom": "47464d", "pack": "pack", "pack_color": "6a6a70", "carry": ["shovel"]},
	],
	"snowshoers": [
		{"skin": "f0c8a0", "hair": "d8b060", "hair_style": "long", "hat": "beanie", "hat_color": "b3362b", "top": "235679", "top_style": "jacket", "bottom": "2b2a30", "pack": "pack", "pack_color": "b3362b", "carry": ["stick"]},
		{"skin": "a8703f", "hair": "1a1410", "hair_style": "short", "hat": "beanie", "hat_color": "84b04a", "top": "d9772a", "top_style": "jacket", "bottom": "47464d", "pack": "pack", "pack_color": "6a6a70", "carry": ["stick"]},
		{"skin": "e0ac7e", "hair": "93918f", "hair_style": "short", "beard": "short", "hat": "beanie", "hat_color": "6f5aa6", "top": "b3362b", "top_style": "sweater", "top2": "e4ddcc", "bottom": "3b4660", "pack": "pack", "pack_color": "2c5c37", "carry": ["stick"]},
	],
}
## A family's children are drawn this much smaller.
const KID_SCALE := 0.72
## Seconds a resting party stays sat before they get up and go on.
const REST_FOR := 40.0

var _parties: Array = []
var _rng := RandomNumberGenerator.new()
var _wait := 0.0
var _last_region: Region
var _last_kinds := ""
var _scene: PackedScene
## The archetypes and looks sent out lately, so the same face doesn't come
## twice running.
var _recent: Array[String] = []
var _last_archetype := ""
## Set false to keep anyone from coming (for "before" pictures and tests).
static var enabled := true


func _ready() -> void:
	_rng.randomize()
	var world := _world()
	if world and world.has_signal("seam_crossed"):
		world.seam_crossed.connect(_on_seam_crossed)


# --- what's what --------------------------------------------------------

## True if [param cell] of [param ground] is trail underfoot, or one of the
## Valley's bike paths (BikePaths), which people walk as much as they ride.
static func is_trail_cell(ground: TileMapLayer, cell: Vector2i) -> bool:
	if ground.get_cell_source_id(cell) != SOURCE_TERRAIN:
		return false
	var kind := ground.get_cell_atlas_coords(cell).y
	if kind in TRAIL_TYPES:
		return true
	if kind != Terrain.PAVED:
		return false
	var region := ground.get_parent()
	while region and not region is Region:
		region = region.get_parent()
	return region != null and BikePaths.owns((region as Region).region_id, cell)


## The kind of trail [param region_id]'s are (a key of RATE).
static func kind_of(region_id: String) -> String:
	if region_id in EMPTY_IN_WINTER and GameClock.season == GameClock.Season.WINTER:
		return "camp"
	if KINDS.has(region_id):
		return KINDS[region_id]
	return "valley" if _hub_of(region_id) == VALLEY_HUB else "high"


static var _hubs := {}


static func _hub_of(region_id: String) -> String:
	if _hubs.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/park/regions.json"))
		if parsed is Dictionary:
			for entry: Dictionary in parsed.get("regions", []):
				_hubs[entry.id] = str(entry.get("hub", ""))
	return str(_hubs.get(region_id, ""))


## How much of a summer midday's coming and going there is at [param hour]
## (0 to 1): none at night, a few at dawn and dusk.
static func hour_share(hour: float) -> float:
	if hour < 5.5 or hour >= 20.5:
		return 0.0
	if hour < 7.5 or hour >= 17.5:
		return 0.4
	return 1.0


## Of summer's coming and going, how much there is in [param season].
static func season_share(season: int) -> float:
	return [0.55, 1.0, 0.65, 0.3][season]


## Parties a minute (real time) walking the trails of [param region_id] at
## [param hour] in [param season], [param wet] (raining or snowing) or not.
static func parties_per_minute(region_id: String, hour: float, season: int, wet: bool) -> float:
	var rate: float = RATE[kind_of(region_id)] / 5.0
	rate *= hour_share(hour) * season_share(season)
	if wet:
		rate *= 0.3
	return rate


## The archetypes who might be out in [param region_id] now: of its kind of
## trail, in [param season], at [param hour], and on snow only those who go
## on snow.
static func who_might(region_id: String, season: int, hour: float, snowy: bool) -> Array[String]:
	var kind := kind_of(region_id)
	var out: Array[String] = []
	for id: String in ARCHETYPES:
		var a: Dictionary = ARCHETYPES[id]
		if not kind in a.kinds or not season in a.seasons or bool(a.get("snow", false)) != snowy:
			continue
		var hours: Array = a.get("hours", [0.0, 24.0])
		if hour < float(hours[0]) or hour >= float(hours[1]):
			continue
		out.append(id)
	return out


## The sheet of [param archetype]'s [param n]th look.
static func sheet_path(archetype: String, n: int) -> String:
	return SHEET_DIR + "%s_%d.png" % [archetype, n]


# --- the world ----------------------------------------------------------

func _world() -> Node:
	return get_parent()


func _region() -> Region:
	var world := _world()
	return world.region if world and "region" in world else null


func _player() -> Node2D:
	var world := _world()
	return world.player if world and "player" in world else null


## The parties out now, each an Array of TrailPasser, leader first (for tests).
func parties() -> Array:
	return _parties


func _view() -> Rect2:
	var camera := get_viewport().get_camera_2d()
	var size := get_viewport_rect().size
	if camera == null:
		return Rect2(Vector2.ZERO, size)
	var extent := size / camera.zoom
	return Rect2(camera.get_screen_center_position() - extent / 2.0, extent)


## Over a seam everyone stays where they are: they're in the area behind,
## which moved with the world, and walk on out of sight.
func _on_seam_crossed(_shift: Vector2) -> void:
	_last_region = _region()
	# the next area is being set up just now: nobody new for a moment
	_wait = maxf(_wait, SETTLE_WAIT)


func _process(delta: float) -> void:
	var region := _region()
	if region != _last_region:
		# a door, a drive, a trip: everyone was in the area left behind
		_last_region = region
		_clear()
		if region:
			_wait = maxf(_first_wait(region.region_id), SETTLE_WAIT)
	_retire()
	if not enabled or region == null or region.indoors:
		return
	var player := _player()
	if player == null or ("can_act" in player and not player.can_act):
		return
	var ground := region.get_ground()
	if ground == null:
		return
	var hour := GameClock.minutes / 60.0
	var weather := Weather.at(region.region_id)
	var wet: bool = float(weather.get("rain", 0.0)) > 0.0 or float(weather.get("snow", 0.0)) > 0.0
	var rate := parties_per_minute(region.region_id, hour, GameClock.season, wet)
	if rate <= 0.0 or _parties.size() >= int(AT_ONCE[kind_of(region.region_id)]):
		return
	var moving: bool = "velocity" in player and player.velocity.length() > DAWDLE
	_wait -= delta * (1.0 if moving else 0.6)
	if _wait > 0.0:
		return
	# the next one comes about this far off: the mean wait, give or take
	_wait = 60.0 / rate * _rng.randf_range(0.6, 1.4)
	if _near_trail(ground, player.global_position):
		send_one(region, player)


func _first_wait(region_id: String) -> float:
	# a busy trail has someone along soon after you set foot on it
	if kind_of(region_id) == "busy":
		return _rng.randf_range(12.0, 40.0)
	var rate := parties_per_minute(region_id, 12.0, GameClock.Season.SUMMER, false)
	return _rng.randf_range(0.2, 0.8) * 60.0 / maxf(rate, 0.01)


func _near_trail(ground: TileMapLayer, at: Vector2) -> bool:
	return _start_cell(ground, at) != Vector2i(-99999, -99999)


## The trail cell nearest [param at], within NEAR_TILES.
func _start_cell(ground: TileMapLayer, at: Vector2) -> Vector2i:
	var center := ground.local_to_map(ground.to_local(at))
	var best := Vector2i(-99999, -99999)
	var best_d := INF
	for y in range(-NEAR_TILES, NEAR_TILES + 1):
		for x in range(-NEAR_TILES, NEAR_TILES + 1):
			var cell := center + Vector2i(x, y)
			if is_trail_cell(ground, cell):
				var d := float(x * x + y * y)
				if d < best_d:
					best_d = d
					best = cell
	return best


# --- sending someone along ----------------------------------------------

## Sends a party along the trail near [param player] in [param region]: the
## way they'll walk, who they are, coming toward you, up from behind, or
## sat resting ahead. Returns the party (empty if there's no trail here that
## leads out of sight both ways, or nobody's out).
func send_one(region: Region, player: Node2D, force_archetype := "", how := "") -> Array:
	var ground := region.get_ground()
	var hour := GameClock.minutes / 60.0
	# (summer's last snowfields up high don't keep anyone off: the roads
	# and camps are open and the trails busy)
	var snowy := GameClock.season != GameClock.Season.SUMMER and Seasons.snow_cover(-1, -1, -1, region.region_id) > 0.5
	var who := who_might(region.region_id, GameClock.season, hour, snowy)
	if force_archetype != "":
		who = [force_archetype]
	if who.is_empty():
		return []
	if who.size() > 1:
		who.erase(_last_archetype)
	var archetype: String = who[_rng.randi_range(0, who.size() - 1)]
	var heading := Vector2.ZERO
	if "velocity" in player and player.velocity.length() > 1.0:
		heading = player.velocity.normalized()
	elif "facing" in player and player.facing is Vector2i:
		heading = Vector2(player.facing)
	var moving: bool = "velocity" in player and player.velocity.length() > DAWDLE
	if how == "":
		var roll := _rng.randf()
		how = "rest" if roll < REST_CHANCE else ("behind" if roll < REST_CHANCE + BEHIND_CHANCE and not moving else "toward")
	var way := way_past(region, ground, player.global_position, heading, how == "behind")
	if way.is_empty():
		return []
	_last_archetype = archetype
	var party := _make_party(region, archetype, way, how)
	if not party.is_empty():
		_parties.append(party)
	return party


## A way along the trail past [param at] (in [param region]'s pixels), from
## out of sight on one side to out of sight on the other, as {"points",
## "past" (how far along it you are), "back" (an out-and-back to a dead end:
## where they turn)}. [param heading] is the way you're going: the way
## starts ahead of you, or behind with [param from_behind]. {} if the trail
## doesn't lead out of sight.
func way_past(region: Region, ground: TileMapLayer, at: Vector2, heading: Vector2, from_behind := false) -> Dictionary:
	var start := _start_cell(ground, at)
	if start.x == -99999:
		return {}
	var view := _view().grow(EDGE)
	var parent := {start: start}
	var queue: Array[Vector2i] = [start]
	var head := 0
	var ends: Array[Vector2i] = []
	var deepest := start
	var depth := {start: 0}
	while head < queue.size() and queue.size() < MAX_CELLS:
		var cell := queue[head]
		head += 1
		var here := ground.to_global(ground.map_to_local(cell))
		if not view.has_point(here):
			ends.append(cell)
			continue
		if int(depth[cell]) > int(depth[deepest]):
			deepest = cell
		for dy in [-1, 0, 1]:
			for dx in [-1, 0, 1]:
				var next := cell + Vector2i(dx, dy)
				if parent.has(next) or not is_trail_cell(ground, next):
					continue
				parent[next] = cell
				depth[next] = int(depth[cell]) + 1
				queue.append(next)
	if ends.is_empty():
		return {}
	var start_at := ground.to_global(ground.map_to_local(start))
	if heading == Vector2.ZERO:
		heading = (ground.to_global(ground.map_to_local(ends[0])) - start_at).normalized()
	if from_behind:
		heading = -heading
	# where they come from: the way out of sight most nearly ahead of you
	var best_a := ends[0]
	var best_dot := -INF
	for cell in ends:
		var dir := (ground.to_global(ground.map_to_local(cell)) - start_at).normalized()
		var d := dir.dot(heading) + _rng.randf_range(0.0, 0.15)
		if d > best_dot:
			best_dot = d
			best_a = cell
	var dir_a := (ground.to_global(ground.map_to_local(best_a)) - start_at).normalized()
	# where they go: out of sight the other way
	var best_b := Vector2i(-99999, -99999)
	var worst := 0.0
	for cell in ends:
		var dir := (ground.to_global(ground.map_to_local(cell)) - start_at).normalized()
		var d := dir.dot(dir_a)
		if d < worst:
			worst = d
			best_b = cell
	var chain_a := _chain(parent, best_a)
	var cells: Array[Vector2i] = []
	var back := -1.0
	if best_b.x != -99999:
		var chain_b := _chain(parent, best_b)
		# the two ways out share their cells nearest you: meet where they part
		while chain_a.size() > 1 and chain_b.size() > 1 and chain_a[-2] == chain_b[-2]:
			chain_a.pop_back()
			chain_b.pop_back()
		cells = chain_a.duplicate()
		chain_b.pop_back()
		chain_b.reverse()
		cells.append_array(chain_b)
	else:
		# only one way out of sight: they come in as far as the trail goes,
		# look about, and go back the way they came
		var chain_d := _chain(parent, deepest)
		while chain_a.size() > 1 and chain_d.size() > 1 and chain_a[-2] == chain_d[-2]:
			chain_a.pop_back()
			chain_d.pop_back()
		cells = chain_a.duplicate()
		chain_d.pop_back()
		chain_d.reverse()
		cells.append_array(chain_d)
		back = 1.0
	var points := PackedVector2Array()
	for cell in cells:
		points.append(region.to_local(ground.to_global(ground.map_to_local(cell))))
	points = _smooth(points)
	var length := Travelers.length_of(points)
	if back > 0.0:
		back = length
		var there := points.duplicate()
		there.reverse()
		points.append_array(there.slice(1))
		length = Travelers.length_of(points)
	if length < MIN_WAY:
		return {}
	# how far along it you are
	var local_at := region.to_local(at)
	var past := 0.0
	var nearest := INF
	var run := 0.0
	for i in points.size():
		if i > 0:
			run += points[i - 1].distance_to(points[i])
		var d := points[i].distance_to(local_at)
		if d < nearest and (back < 0.0 or run <= back):
			nearest = d
			past = run
	return {"points": points, "past": past, "back": back}


func _chain(parent: Dictionary, from: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = [from]
	var at := from
	while parent[at] != at:
		at = parent[at]
		out.append(at)
	return out


## Rounds the stair-steps of tile centres into a walked line.
static func _smooth(points: PackedVector2Array) -> PackedVector2Array:
	var out := points
	for pass_n in 3:
		if out.size() < 3:
			return out
		var next := PackedVector2Array([out[0]])
		for i in range(1, out.size() - 1):
			next.append((out[i - 1] + out[i] * 2.0 + out[i + 1]) / 4.0)
		next.append(out[-1])
		out = next
	return out


func _make_party(region: Region, archetype: String, way: Dictionary, how: String) -> Array:
	var a: Dictionary = ARCHETYPES[archetype]
	var count := _rng.randi_range(int(a.party[0]), int(a.party[1]))
	if _scene == null:
		_scene = load(PASSER_SCENE)
	var looks := _pick_looks(archetype, count, bool(a.get("kids", false)))
	var points: PackedVector2Array = way.points
	var speed: float = float(a.speed) * _rng.randf_range(0.9, 1.1)
	var party: Array = []
	var leader: TrailPasser
	for i in count:
		var passer: TrailPasser = _scene.instantiate()
		var look: Array = looks[i]
		passer.name = "TrailPasser_%s_%d" % [archetype, _rng.randi()]
		passer.character = _character(archetype, look[0], look[1])
		passer.archetype = archetype
		passer.kid = look[0] == "family_kid"
		passer.points = points
		passer.length = Travelers.length_of(points)
		passer.speed = speed
		passer.place = i
		passer.leader = leader
		passer.back_at = float(way.back)
		passer.side = [0.0, -4.0, 4.0, -2.0][i % 4]
		if i == 0:
			leader = passer
		party.append(passer)
	# where along the way they start: out of sight, or sat ahead of you
	var lead_at := float(party.size() - 1) * TrailPasser.GAP
	if how == "rest":
		# beyond the edge of the view ahead, so you walk up to them
		var view_reach := _view().size.length() * 0.5 + EDGE * 0.5
		lead_at = clampf(float(way.past) - view_reach, lead_at, leader.length)
	for passer: TrailPasser in party:
		region.entities.add_child(passer)
		passer.start(lead_at - TrailPasser.GAP * passer.place, how == "rest")
	return party


## [param count] looks for a party of [param archetype], not the ones seen
## lately where there are others: [kind, n] each ("family_kid" for children).
func _pick_looks(archetype: String, count: int, kids: bool) -> Array:
	var out := []
	var used := []
	for i in count:
		var kind := "family_kid" if kids and i >= 2 else archetype
		var total: int = LOOKS[kind].size()
		var options := []
		for n in total:
			var key := "%s_%d" % [kind, n]
			if not key in used and not key in _recent:
				options.append(n)
		if options.is_empty():
			for n in total:
				if not "%s_%d" % [kind, n] in used:
					options.append(n)
		if options.is_empty():
			options = range(total)
		var n: int = options[_rng.randi_range(0, options.size() - 1)]
		var key := "%s_%d" % [kind, n]
		used.append(key)
		_recent.append(key)
		out.append([kind, n])
	while _recent.size() > 6:
		_recent.pop_front()
	return out


static var _characters := {}


## A passer's CharacterData: everyday, invented, met on the trail.
static func _character(archetype: String, kind: String, n: int) -> CharacterData:
	var key := "%s_%d" % [kind, n]
	if _characters.has(key):
		return _characters[key]
	var data := CharacterData.new()
	data.id = "passer_" + key
	data.display_name = String(ARCHETYPES[archetype].name) if kind != "family_kid" else "Kid"
	data.visitor = true
	data.bio = "Out on the trail for the day. Not a historical figure."
	data.idle_lines = PackedStringArray(ARCHETYPES[archetype].talk)
	var path := sheet_path(kind, n)
	if ResourceLoader.exists(path):
		data.sprite_sheet = load(path)
	_characters[key] = data
	return data


# --- going ---------------------------------------------------------------

## Parties gone out of sight (or left in an area taken away) go for good.
func _retire() -> void:
	if _parties.is_empty():
		return
	var view := _view().grow(EDGE * 1.5)
	var player := _player()
	var kept := []
	for party: Array in _parties:
		var alive := party.filter(func(p) -> bool: return is_instance_valid(p) and p.is_inside_tree())
		if alive.size() < party.size():
			for p in party:
				if is_instance_valid(p):
					p.queue_free()
			continue
		var lead: TrailPasser = party[0]
		var done := true
		for p: TrailPasser in party:
			if p.busy():
				done = false
				break
			var seen := view.has_point(p.global_position)
			# done with the walk, or gone by and out of sight
			if not (p.at_end() or (not seen and p.went_by(player))):
				done = false
				break
		if lead.age > 240.0 and not view.has_point(lead.global_position) and not lead.busy():
			done = true
		if done:
			for p in party:
				p.queue_free()
		else:
			kept.append(party)
	_parties = kept


func _clear() -> void:
	for party: Array in _parties:
		for p in party:
			if is_instance_valid(p):
				p.queue_free()
	_parties.clear()
