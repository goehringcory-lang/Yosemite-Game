extends Node
## The Guardian's camp (autoload "Camp"): your home at the Lamon Homestead,
## Lamon's old cabin beside the missing Guardian's empty camp, where you sleep
## from the first night, and everything that turns it into a homestead as the
## story goes on.
##
## - Camp things (PIECES). Some quests give something for your camp instead
##   of food: Lamon's apple-box chest, Jennie Curry's canvas tent (kept for the Guardian), Hodges's
##   lantern, Salathé's pot crane. Each stands at the homestead from the day
##   you finish its quest, drawn by CampPiece, and says who gave it.
## - Keepsakes (KEEPSAKES). Every main-line quest leaves one small thing on
##   the plank shelf by the cabin hearth: Wren's tick card, Salathé's piton, a
##   pebble off the Lyell ice.
## - Things that follow what you did: the gear rack shows your rack, the
##   summit cairn gets a stone for every summit (Achievements.summits), the
##   fish board holds your biggest catch, and the framed sheets count your
##   press book.
## - The camp chest: put things from your pack away and take them out again.
##   It has room for CHEST_SPACES kinds of thing, more with the bear box.
##   Food keeps spoiling in there at the same rate as in your pack.
## - After the cave, a sign: the Guardian's camp.
## - The cabin (CABIN). James Lamon's old log cabin stands on the spot, empty
##   and leaky when you arrive. Keepers fix it up and furnish it as you
##   finish their quests: a patched roof and a rope bed, a porch, a stone
##   hearth and chimney, glass windows, a lean-to kitchen, a loft. Cabin
##   draws it outside, CabinRoom inside (the guardian_cabin region).
##
## What you have is worked out from the quests you've finished (and the
## summits and fish you've logged), so an old save gets its camp the moment
## it loads. Only the chest's contents are saved here.

signal changed

const REGION := "lamon_homestead"

## Every camp thing: id, name, the quest that brings it ("" = see [member
## has]), who gives it (a character id), where it stands at the homestead
## (feet, "pos") or, for things that belong indoors (pictures, shelves of
## keepsakes, the fish board), where it stands in your cabin instead ("room",
## guardian_cabin's feet; "wall" for things hung on the back wall), what the
## reward line calls it ("got"), and what you read when you look at it
## ("text").
const PIECES: Array[Dictionary] = [
	{"id": "chest", "name": "Apple-box chest", "quest": "lamon_orchard", "from": "james_lamon", "pos": Vector2(374, 266),
		"got": "an apple-box chest for your camp, to keep things in",
		"text": "A pine apple box with a lid and a hasp, from James Lamon's barn. Things you put away here stay at camp, so they're out of your pack. Food keeps spoiling at the usual rate."},
	{"id": "camp_chair", "name": "Camp stool", "quest": "partner_apron", "from": "wren_alvarez", "pos": Vector2(384, 424),
		"got": "Wren's old camp stool, for your fire",
		"text": "A canvas camp stool with one leg splinted with tape. Wren says it's been to the top of more routes than she has."},
	{"id": "gear_rack", "name": "Gear rack", "quest": "leonard_belay", "from": "dick_leonard", "pos": Vector2(226, 266),
		"got": "a peg rack for your rope and gear, from the Rock Climbing Section",
		"text": "Two pegs and a crossbar, lashed the Sierra Club way. Your gear bag only holds so much: hang up what today's climb doesn't need, and pack what it does."},
	{"id": "lantern", "name": "Ranger's lantern", "quest": "hodges_patrol", "from": "clare_hodges", "pos": Vector2(352, 334),
		"got": "a ranger's lantern on a post, for your camp",
		"text": "A kerosene lantern from the ranger station, on an oak post. Hodges says a camp with a light in it looks lived in, and bears agree."},
	{"id": "wall_tent", "name": "Canvas tent", "quest": "curry_starter", "from": "jennie_curry", "pos": Vector2(304, 256),
		"got": "the canvas tent Camp Curry kept for the Guardian, pitched in their old spot by your cabin",
		"text": "Camp Curry's kind of tent: white canvas walls on a plank floor, a cot, and room to stand up. Jennie Curry has kept it for the Guardian every summer since 1899. Till they're back, it's for your guests."},
	{"id": "print", "name": "Half Dome print", "quest": "ansel_monolith", "from": "ansel_adams", "room": Vector2(150, 172),
		"got": "a print of Half Dome from Ansel Adams, for your cabin",
		"text": "Monolith, the Face of Half Dome, from 1927, on a little easel by your keepsake shelf, in the cabin. In the margin, in pencil: \"For the camp under the oaks.\""},
	{"id": "hill_study", "name": "Thomas Hill oil study", "quest": "hill_last_canvas", "from": "thomas_hill", "room": Vector2(382, 170),
		"got": "a framed oil study of Bridalveil and El Capitan from Thomas Hill (+25% friendship from gifts)",
		"text": "A warm miniature oil study painted by Thomas Hill at Wawona: clearing storm clouds and gold light down Bridalveil's spray. Gifts you share across the park earn 25% more friendship."},
	{"id": "hammock", "name": "Webbing hammock", "quest": "wren_apron", "from": "wren_alvarez", "pos": Vector2(560, 334),
		"got": "a hammock woven out of old climbing webbing",
		"text": "Retired tubular webbing, woven into a hammock on an A-frame of lodgepole. Too worn to trust on a wall; perfect for an afternoon."},
	{"id": "chalk_peg", "name": "Two chalk bags", "quest": "wren_long_way", "from": "wren_alvarez", "pos": Vector2(606, 404),
		"got": "a peg by your fire with Wren's old chalk bag on it, and a hook for yours",
		"text": "A peg on an oak post with two hooks. One holds Wren's old teal chalk bag, worn white at the rim. The other is for yours. She says it lives here now, since she's over most Sundays anyway."},
	{"id": "bird_bath", "name": "Bird bath", "quest": "enid_dawn_chorus", "from": "enid_michael", "pos": Vector2(190, 214),
		"got": "a granite bird bath for your camp",
		"text": "A hollow in a slab of granite, kept full. Enid Michael says a bird bath is a field guide that comes to you."},
	{"id": "woodpile", "name": "Woodpile", "quest": "lamon_winter", "from": "james_lamon", "pos": Vector2(328, 456),
		"got": "a winter's woodpile, split and stacked",
		"text": "Oak and cedar rounds, split and stacked bark up the way Lamon likes them. Enough for a winter, if you're careful."},
	{"id": "pot_crane", "name": "Pot crane", "quest": "salathe_steel", "from": "john_salathe", "pos": Vector2(420, 403),
		"got": "a pot crane for your campfire, forged by John Salathé",
		"text": "A three-legged iron crane over your fire, with a hook that swings out. Salathé forged it from the same steel as his pitons. It will outlast you."},
	{"id": "dutch_oven", "name": "Dutch oven", "quest": "ahwahnee_chef_larder", "from": "ahwahnee_chef", "pos": Vector2(450, 414),
		"got": "a cast-iron Dutch oven from the Ahwahnee kitchen",
		"text": "Black cast iron with a rim on the lid for coals. The Ahwahnee's chef swears it bakes better over a campfire than anything in the hotel."},
	{"id": "bear_box", "name": "Bear box", "quest": "hodges_bear_season", "from": "clare_hodges", "pos": Vector2(250, 330),
		"got": "a steel bear box for your camp (your chest holds %d more kinds of thing)",
		"text": "A steel food locker with a two-handed latch. Your food stays at camp in here, and the bears walk on by."},
	{"id": "fish_board", "name": "Fish board", "quest": "greg_first_rod", "from": "greg", "room": Vector2(165, 100), "wall": true,
		"got": "a board on your cabin wall to trace your best fish on",
		"text": "A plank on the cabin wall with a chalk outline on it. Greg says you trace your best fish, then let it go."},
	{"id": "press_frames", "name": "Framed sheets", "quest": "enid_full_press", "from": "enid_michael", "room": Vector2(422, 100), "wall": true,
		"got": "frames for your best press-book sheets, hung on your cabin wall",
		"text": "Your best sheets from the press, framed under glass and hung in two rows on the cabin wall by the loft ladder."},
	{"id": "keepsake_shelf", "name": "Keepsake shelf", "quest": "partner_apron", "from": "james_lamon", "room": Vector2(192, 172),
		"got": "",
		"text": "A plank on two rounds of oak, by the hearth in your cabin. It holds the things people give you along the way."},
	{"id": "curio_shelf", "name": "Curio shelf", "quest": "", "from": "", "room": Vector2(72, 172),
		"got": "",
		"text": "An apple crate stood on end in the corner of your cabin, its slats for shelves. It holds what you've found off the trails: the things nobody gave you."},
	{"id": "summit_cairn", "name": "Summit cairn", "quest": "", "from": "", "pos": Vector2(680, 432),
		"got": "",
		"text": "A little cairn of stones by your camp, one for every summit you've stood on."},
	{"id": "guardian_sign", "name": "The Guardian's camp", "quest": "lost_guardian", "from": "galen_clark", "pos": Vector2(204, 300),
		"got": "a sign at your camp",
		"text": "A board carved by many hands, and not very well: THE GUARDIAN'S CAMP. Somebody has added a smaller line underneath: \"Knock. They're usually out.\""},
	{"id": "field_table", "name": "Pressed-flower field table", "quest": "enid_spring_moonbow", "from": "enid_michael", "pos": Vector2(540, 266),
		"got": "a pressed-flower field table for your camp (food in your chest ages half as fast)",
		"text": "A shaded cedar sorting table with a spare plant press and spring specimens laid out to dry. Keeping your camp stores cool and sorted cuts spoilage in your camp chest in half."},
	{"id": "string_lights", "name": "Camp Curry string lights", "quest": "curry_summer_firefall", "from": "jennie_curry", "pos": Vector2(440, 344),
		"got": "a strand of Camp Curry string lights for your camp (+3 stamina at every climbing rest)",
		"text": "Warm glass bulbs strung between two lodgepole posts, just like the dining lawn at Camp Curry. A bright, restful camp leaves you fresher on the rock: every belay ledge and rest stance restores 3 extra stamina."},
	{"id": "workbench", "name": "Trail-crew workbench", "quest": "lamon_fall_meadow", "from": "james_lamon", "pos": Vector2(180, 366),
		"got": "a trail-crew workbench for your camp (+15% barter value with climbers and outfitters)",
		"text": "Seasoned Lamon oak planks bolted into a heavy camp bench, with a vise and neatly coiled cord from Wren. Climbers and outfitters pay 15% more for whatever you bring to trade."},
	{"id": "hearth_kettle", "name": "Ahwahnee hearth kettle", "quest": "ansel_winter_horsetail", "from": "ansel_adams", "pos": Vector2(474, 404),
		"got": "a copper hearth kettle for your campfire (pour a free mug of spiced wassail each morning)",
		"text": "A hammered copper kettle from the Ahwahnee kitchen, kept simmering on the coals of your fire. Step up once a day to pour a hot mug of Bracebridge Spiced Wassail for the trail."},
	# The homestead's yard, past the camp: things that make it a place you
	# live, not a place you're camped. Some of them feed you ("yield": an
	# item, how many, every so many days, in which seasons (GameClock.Season:
	# 0 spring, 1 summer, 2 fall, 3 winter); nothing builds up while you're
	# away).
	{"id": "apple_tree", "name": "Apple tree", "quest": "lamon_winter", "from": "james_lamon", "pos": Vector2(600, 470),
		"yield": {"item": "lamon_apple", "count": 2, "every": 3, "seasons": [1, 2]},
		"got": "a young apple tree of your own, grafted from his orchard (apples every few days in summer and fall)",
		"text": "A Lamon apple on its own roots, grafted from the 1859 orchard and staked against the wind. Lamon says a man who plants an apple tree means to stay and see it bear."},
	{"id": "kitchen_garden", "name": "Kitchen garden", "quest": "enid_cooks_meadow", "from": "enid_michael", "pos": Vector2(880, 420),
		"yield": {"item": "sierra_onion", "count": 1, "every": 2, "seasons": [0, 1]},
		"got": "a kitchen garden by your cabin, fenced against the deer (an onion every other day in spring and summer)",
		"text": "Two raised beds behind a little picket fence: Sierra onions, a row of yerba buena, and a corner Enid Michael has left wild on purpose. She says a garden should be half kept and half let be."},
	{"id": "rock_garden", "name": "Alpine rock garden", "quest": "enid_above_trees", "from": "enid_michael", "pos": Vector2(704, 452),
		"got": "an alpine rock garden: high-country plants grown from seed in a granite bed",
		"text": "A bed of crushed granite between boulders, with cushion plants grown from seed: a dwarf phlox, a tuft of sky pilot that may or may not flower. Enid Michael says they'll sulk down here, but they'll live."},
	{"id": "redbud", "name": "Redbud sapling", "quest": "bellamy_first_bloom", "from": "arthur_bellamy", "pos": Vector2(1204, 444),
		"got": "a western redbud sapling, dug from the Merced canyon and sent up on the railway",
		"text": "A western redbud from the canyon below El Portal, magenta in early spring before its leaves come. Arthur Bellamy sent it up as freight: \"one tree, live, handle gently.\""},
	{"id": "food_pole", "name": "Bear pole", "quest": "hodges_bear_boxes", "from": "clare_hodges", "pos": Vector2(1060, 404),
		"got": "a bear pole for your homestead, with a pulley and a stuff sack",
		"text": "A peeled lodgepole crossbar fifteen feet up, with a pulley and a line. Hodges says it's for when the bear box is full, and that a bear looking at it is half the fun."},
	{"id": "root_cellar", "name": "Root cellar", "quest": "degnan_snowbound", "from": "bridget_degnan", "pos": Vector2(1120, 476),
		"yield": {"item": "dried_apples", "count": 1, "every": 2},
		"got": "a root cellar dug into the slope, stocked for winter (a bag of dried apples every other day)",
		"text": "A plank door in the hillside and three steps down into the cool: crocks, a barrel of apples drying on strings, sacks hung off the floor. Bridget Degnan says nobody who keeps a cellar is ever snowbound for long."},
	{"id": "lily_bed", "name": "Leopard lilies", "quest": "muir_hoofed_locusts", "from": "john_muir", "pos": Vector2(1132, 418),
		"got": "a clump of leopard lilies by your yard, the kind he kept the sheep off in 1869",
		"text": "Leopard lilies, orange and freckled, nodding on stalks as high as your shoulder. John Muir says he once stood guard over a garden of them against a whole flock of hungry sheep, and that this clump has nobody to fear."},
	{"id": "sedge_trough", "name": "Sedge nursery", "quest": "muir_sod_and_sedge", "from": "enid_michael", "pos": Vector2(990, 352),
		"got": "a nursery trough of sedge plugs to grow on, for the next meadow that needs mending",
		"text": "A long wooden trough of wet black soil, packed with sedge plugs in rows, and a seed envelope tacked to its end: Carex, Cathedral Lakes. Enid Michael says every meadow you mend makes the next one easier."},
	# The Bike Share (Bikes keeps the bike itself, and stands it in the rack).
	{"id": "bike_rack", "name": "Your own bike", "quest": "tina_strays", "from": "tina", "pos": Vector2(874, 346),
		"got": "a bike of your own, with a rack by your cabin and paint to do it up in",
		"text": "A steel cruiser from the Bike Share's first fleet, with new tires, a new chain and a basket. Tina kept the best one back when the new bikes came. The paint cans are for you: pick a color, and change your mind whenever you like."},
	# Year two: what the winter and spring work leaves behind.
	{"id": "snow_stake", "name": "Snow stake", "quest": "hodges_snow_course", "from": "clare_hodges", "pos": Vector2(372, 560),
		"got": "a snow stake by your camp, marked in feet",
		"text": "A peeled pole banded red and white at every foot, sunk beside the path. Ranger Hodges says to read it mornings, and to believe it over your knees."},
	{"id": "cider_press", "name": "Cider press", "quest": "lamon_apple_harvest", "from": "james_lamon", "pos": Vector2(472, 560),
		"got": "James Lamon's cider press for your camp",
		"text": "A screw press on a slatted tub, black with a hundred falls of juice. It squeaks on the third turn. Lamon says that's how you know it's working."},
	{"id": "grafted_row", "name": "Grafted whips", "quest": "lamon_grafting", "from": "james_lamon", "pos": Vector2(580, 560),
		"got": "a row of grafted apple whips by your camp",
		"text": "Three thin whips bound in twine and wax, each with a slip of the 1859 orchard on it. They won't bear for years. Somebody will be glad of them."},
	{"id": "long_table", "name": "Long bench", "quest": "degnan_midwinter", "from": "bridget_degnan", "pos": Vector2(690, 560),
		"got": "the long bench from the midwinter supper",
		"text": "A plank bench on three rounds, long enough for everyone who said they might not come."},
	{"id": "old_skis", "name": "Wooden skis", "quest": "solberg_ostrander_tour", "from": "marit_solberg", "pos": Vector2(800, 560),
		"got": "Marit Solberg's old wooden skis, stood by your camp",
		"text": "Two long hickory skis stuck tail down, crossed at the tips. Around here that means a skier is home."},
	{"id": "second_chair", "name": "A second chair", "quest": "clark_teach_someone", "from": "galen_clark", "pos": Vector2(750, 560),
		"got": "a second camp chair, for whoever you're teaching",
		"text": "A plain cedar chair, lower than the porch one. Galen Clark says a pupil should be comfortable, but not so comfortable they stop asking."},
	{"id": "trail_post", "name": "Volunteers' post", "quest": "clark_first_walk", "from": "galen_clark", "pos": Vector2(980, 560),
		"got": "a trail post by your camp, for whoever comes to learn",
		"text": "A squared cedar post with three lines cut in it: Say good morning. Nothing stays fixed. Learn ten plants."},
]

## Your gear tent's fittings: the gear tent itself (Wren helps you pitch it
## after your first climb), then what the climbing world gives you for it.
## "at" is where each stands from the middle of the tent's front
## (GearTent.POS); the floor and the tent itself have no "at", since
## GearTent draws them.
const GEAR_TENT: Array[Dictionary] = [
	{"id": "gear_tent", "name": "Gear tent", "quest": "partner_apron", "from": "wren_alvarez",
		"got": "Wren helps you pitch a gear tent by the cabin, to lay out your rack and pick what to take",
		"text": "A canvas wall tent east of the cabin, its flaps tied back, for everything you climb with. Wren says a climber with a gear tent is a climber who's staying."},
	{"id": "tent_floor", "name": "Plank floor", "quest": "anderson_cables", "from": "george_anderson",
		"got": "a plank floor and a front step for your gear tent, so the rack stays out of the mud",
		"text": "Sugar-pine planks on sleepers, laid the way George Anderson laid steps on the Dome: level, pinned, and meant to outlast him."},
	{"id": "rope_hooks", "name": "Iron rope hooks", "quest": "anderson_summit", "from": "george_anderson", "at": Vector2(-54, -2),
		"got": "forged iron hooks for your ropes, on a post by the gear tent",
		"text": "Three hooks off Anderson's forge on an oak post, one for each rope you'll ever trust. He says a rope on the ground is a rope stepped on."},
	{"id": "iron_board", "name": "Old iron board", "quest": "robbins_eyebolt", "from": "royal_robbins", "at": Vector2(88, 0),
		"got": "a board of retired pitons for your gear tent",
		"text": "A plank on two posts, with every piton and eyebolt that ever came out of a crack in your hands nailed up in a row. Royal Robbins says you should have to look at the old iron every time you pack the new."},
	{"id": "topo_board", "name": "Topo board", "quest": "bestor_arches", "from": "bestor_robinson", "at": Vector2(160, 0),
		"got": "a board of route sketches for your gear tent, in the Sierra Club's hand",
		"text": "Pencil topos of the Valley's old lines, pinned to a board under oilcloth: belays, pitons, where Jules ate the chocolate. Bestor Robinson says the record matters as much as the climb."},
	{"id": "haul_bag", "name": "Old haul bag", "quest": "johnson_solo", "from": "beverly_johnson", "at": Vector2(32, 6),
		"got": "Beverly Johnson's old haul bag, patched, by your gear tent door",
		"text": "A canvas haul bag gone soft as a shirt, ten days of El Capitan ground into it. Beverly Johnson says it's carried more than she has, and it's done carrying."},
	{"id": "guide_slate", "name": "Guide's slate", "quest": "wren_first_client", "from": "wren_alvarez", "at": Vector2(-26, 24),
		"got": "a slate by your gear tent with \"Guide: you\" chalked on it",
		"text": "A school slate on a stake. Wren chalked GUIDE: and your name on it, and then, smaller, PARTNER RULE STILL COUNTS."},
	{"id": "chalk_bucket", "name": "Chalk bucket", "quest": "wren_lightning", "from": "wren_alvarez", "at": Vector2(20, 18),
		"got": "a chalk bucket and a boar-bristle brush for your gear tent",
		"text": "A tin bucket of chalk with a brush in it, the kind you leave at the foot of a boulder. Wren says it's from the Midnight Lightning bucket, and not to ask."},
	{"id": "tent_trunk", "name": "Footlocker", "quest": "wren_reference", "from": "wren_alvarez", "at": Vector2(58, 8),
		"got": "a footlocker for your gear tent, stenciled with your name",
		"text": "An army-surplus footlocker with your name stenciled on the lid, crooked. Inside, a reference letter in Wren's hand, in case you ever need one."},
	{"id": "rescue_litter", "name": "Rescue litter", "quest": "jo_first_call", "from": "jo_tolliver", "at": Vector2(196, -2),
		"got": "a retired rescue litter, leaned by your gear tent",
		"text": "A wire-basket litter with its paint worn through at the handles, too dented for the team. Jo Tolliver says every rescuer keeps one where they'll see it."},
	{"id": "sar_peg", "name": "Rescue peg", "quest": "hodges_rescue_team", "from": "jo_tolliver", "at": Vector2(-44, 22),
		"got": "a peg by your gear tent for a rescue helmet and radio",
		"text": "An oak peg on a post with your rescue helmet hung on it and a radio in a canvas case. When it squawks, you go."},
	{"id": "ice_pegs", "name": "Ice tool pegs", "quest": "matthes_highest_camp", "from": "francois_matthes", "at": Vector2(124, 2),
		"got": "a rack for an ice axe and crampons at your gear tent",
		"text": "Two survey stakes driven in and a crossbar between, with notches cut for an axe and hooks for crampons. Matthes marked the crossbar in feet, out of habit."},
	{"id": "drying_line", "name": "Drying line", "quest": "ansel_high_trip", "from": "ansel_adams", "at": Vector2(150, 62),
		"got": "a drying line by your gear tent, for wet ropes and wet socks",
		"text": "A line between two lodgepoles, the way the High Trip strung them at every camp, with clothespins Ansel Adams says he carved on a rest day. Wet rope, wet socks, wet film bag: everything dries on it."},
	{"id": "anvil", "name": "Salathé's anvil", "quest": "salathe_lost_arrow", "from": "john_salathe", "at": Vector2(-88, 8),
		"got": "John Salathé's small anvil on an oak stump, by your gear tent",
		"text": "A bench anvil no longer than your forearm, spiked into an oak round. A diamond with a P in it is stamped in its side: Peninsula Wrought Iron Works. Salathé says a bent piton is straightened, not thrown away."},
	{"id": "wall_hammer", "name": "Wall hammer", "quest": "salathe_five_days", "from": "john_salathe", "at": Vector2(100, 46),
		"got": "John Salathé's wall hammer, hung on a post by your gear tent",
		"text": "A short hammer on a loop of cord, its face mushroomed from five days in the Lost Arrow Chimney. The hickory handle is new. Salathé says the head has been higher than most men."},
	{"id": "range_pole", "name": "Range pole", "quest": "matthes_inch_a_day", "from": "francois_matthes", "at": Vector2(-66, 44),
		"got": "a surveyor's range pole from François Matthes, stood by your gear tent",
		"text": "An eight-foot pole banded red and white, with a steel shoe, marked in feet. Matthes says to sight along it at something every morning: the Maclure moves an inch a day, and you'd never know without a line."},
	{"id": "candle_lantern", "name": "Miner's candle lantern", "quest": "kochakji_wagon_road", "from": "michael_kochakji", "at": Vector2(-104, 40),
		"got": "a tin candle lantern on a post by your gear tent, the kind the Tioga miners carried",
		"text": "A punched-tin candle lantern on a post, new tin made to the old pattern. Michael Kochakji says the real ones stay on Tioga Hill where they lie, and that a candle is enough light to read one letter by."},
	{"id": "canyon_staff", "name": "Alder staff", "quest": "muir_tuolumne_canyon", "from": "john_muir", "at": Vector2(64, 76),
		"got": "John Muir's alder staff from Pate Valley, leaning by your gear tent",
		"text": "A peeled alder staff, worn dark where a hand goes, leaning in a forked stake. Muir cut it at Pate Valley. It has been down the Grand Canyon of the Tuolumne twice: once with him, once with you."},
	{"id": "smoke_rack", "name": "Smoke rack", "quest": "greg_high_lakes", "from": "greg", "at": Vector2(184, 84),
		"got": "a smoke rack for trout by your gear tent, knocked together by Greg",
		"text": "Four green poles and a lattice of willow over a ring of stones, with a few split trout going gold on it. Greg says alder smoke and patience, partner, and mostly patience."},
	{"id": "dip_net", "name": "Dip net and jar", "quest": "grinnell_silent_shore", "from": "joseph_grinnell", "at": Vector2(18, 72),
		"got": "Joseph Grinnell's dip net and a specimen jar, on a peg by your gear tent",
		"text": "A long-handled dip net and a glass jar with a label gummed on: date, place, height, number seen. The jar is empty. Grinnell says to count before you catch, and to put back what you count."},
	{"id": "glacier_chart", "name": "Glacier chart", "quest": "matthes_little_ice_age", "from": "francois_matthes", "at": Vector2(212, 46),
		"got": "Matthes's chart of the Sierra's glaciers, pinned to a board by your gear tent",
		"text": "Every glacier from Sawtooth Ridge to the Palisades, inked small in blue, each with the year Matthes last saw it. Across the top, in his hand: The Little Ice Age. The margin beside Lyell and Maclure is ruled for more years."},
	{"id": "scope_log", "name": "Watch sheet", "quest": "harding_scope_check", "from": "warren_harding", "at": Vector2(-128, 12),
		"got": "Dot Pemberton's penciled Nose tally sheet, tacked by your gear tent",
		"text": "A cedar shingle with Dot Pemberton's pencil notes pinned flat under tin tacks: Sickle Ledge, the Great Roof, when the sun leaves the prow at four. Warren Harding says it reads cleaner than any guidebook."},
	{"id": "rim_compass", "name": "Sighting compass", "quest": "leonard_north_rim", "from": "dick_leonard", "at": Vector2(132, 68),
		"got": "Dick Leonard's brass sighting compass, set on a post by your gear tent",
		"text": "A hinged brass compass on a chamfered post, its glass nicked from decades in a club pack. Dick Leonard says a bearing taken before you tie in saves more parties than any piton."},
	{"id": "polish_slate", "name": "Polish specimen", "quest": "matthes_tenaya_polish", "from": "francois_matthes", "at": Vector2(-16, 62),
		"got": "François Matthes's sample of glacial-polished granite by your gear tent",
		"text": "A flat slab of pale Tenaya granite resting on a wooden cradle, one face buffed bright by ice and the side inked with a USGS label. In low sun it gleams like frosted glass."},
]

## How settled you are: how many homestead things you need to be each kind
## of Yosemite local. Resident and Old-timer also need a winter in the
## Valley.
const RESIDENCY: Array[Dictionary] = [
	{"name": "Passing through", "need": 0},
	{"name": "Camper", "need": 3},
	{"name": "Seasonal", "need": 10},
	{"name": "Local", "need": 22},
	{"name": "Resident", "need": 38, "winter": true},
	{"name": "Old-timer", "need": 66, "winter": true},
]

## What every main-line quest leaves on the keepsake shelf: name, a few
## words, and how it's drawn on the shelf ("look").
const KEEPSAKES: Array[Dictionary] = [
	{"quest": "partner_apron", "name": "Wren's tick card", "look": "card", "text": "Firefall Slab, 5.5, with the date and Wren's initials as witness."},
	{"quest": "clark_cave", "name": "A sketch of the stacked stones", "look": "page", "text": "Galen Clark's pencil sketch of the cave behind the Ahwahnee, stacked shut, with a question mark where the way in should be."},
	{"quest": "leonard_belay", "name": "A whipped rope end", "look": "coil", "text": "The end of an old hemp rope, whipped with waxed thread. Dick Leonard says every climber should own one rope they never trust again."},
	{"quest": "eichorn_apron", "name": "A Glacier Point postcard", "look": "postcard", "text": "From the top of the Apron, addressed to your camp. Jennie Curry posted it for you."},
	{"quest": "robbins_clean", "name": "A hex nut", "look": "nut", "text": "An aluminum hex on a sling, from Royal Robbins. No hammer needed."},
	{"quest": "eichorn_spires", "name": "A copied summit register", "look": "page", "text": "Jules Eichorn's copy of the 1934 summit register from Higher Cathedral Spire, with your name added at the bottom."},
	{"quest": "salathe_steel", "name": "A hand-forged piton", "look": "piton", "text": "Salathé's hard steel, still blue from the forge. He says the old soft ones bent like hairpins."},
	{"quest": "johnson_astroman", "name": "A roll of tape", "look": "tape", "text": "Half a roll of finger tape from Beverly Johnson. Astroman's cracks ate the other half."},
	{"quest": "robbins_roof", "name": "A chalky handprint", "look": "hand", "text": "A card with a white handprint on it, from the lip of Separate Reality."},
	{"quest": "harding_summit", "name": "A bent bolt hanger", "look": "hanger", "text": "From the Nose, retired after years of hauling. Warren Harding says it's a souvenir. Royal Robbins says it's evidence."},
	{"quest": "muir_cathedral", "name": "A whitebark pine cone", "look": "cone", "text": "From under the trees below Cathedral Peak, where John Muir says he went to church."},
	{"quest": "clark_guardian_rounds", "name": "Five pages from the camps", "look": "page", "text": "One from each High Sierra Camp, in five hands, none of them signed, tied up with mule-string twine. Your own line is at the foot of every one."},
	{"quest": "muir_glacier", "name": "A glacier-polished pebble", "look": "pebble", "text": "Ground smooth under the Lyell ice. Muir says it's older than anything else on your shelf, and he's right."},
	{"quest": "clark_last_page", "name": "A pencil stub", "look": "pencil", "text": "The pencil you wrote the Register's last page with, sharpened down to a stub."},
	{"quest": "lost_guardian", "name": "The tin box", "look": "tin", "text": "The tin box from the cave under the Royal Arches. It's empty now. Everything that was in it was you."},
]

## The cabin's additions: id, name, the quest that brings it, who gives it
## (a character id), where it shows ("outside" on the cabin, "inside" in
## the room, or "both"), the reward line ("got") and what you read when you
## look at it ("text"). Inside things stand at "pos" in the room. Like
## PIECES, what you have is worked out from the quests you've finished, so
## nothing extra is saved and an old save gets its cabin when it loads.
const CABIN: Array[Dictionary] = [
	{"id": "roof_patch", "name": "Patched roof", "quest": "lamon_orchard", "from": "james_lamon", "where": "outside",
		"got": "a patched roof on Lamon's old cabin",
		"text": "Lamon's old roof, the holes stopped with a wagon sheet and battens. It won't win prizes. It keeps the rain off the bed."},
	{"id": "rope_bed", "name": "Rope bed", "quest": "lamon_orchard", "from": "james_lamon", "where": "inside", "pos": Vector2(72, 250),
		"got": "his old rope bed, so you're off the floor at last",
		"text": "A pine frame strung with rope, a tick stuffed with meadow hay, and a wool blanket. Lamon slept on it his first winter in the Valley, in 1859."},
	{"id": "table", "name": "Plank table", "quest": "degnan_bread", "from": "bridget_degnan", "where": "inside", "pos": Vector2(296, 250),
		"yield": {"item": "degnan_loaf", "count": 1, "every": 3},
		"got": "a plank table and a bread box from the Degnans' kitchen (a fresh loaf in it every few days)",
		"text": "A scrubbed plank table with a bench, and a tin bread box that is never quite empty. Bridget Degnan says a house without a table is only a shelter."},
	{"id": "window_box", "name": "Window box", "quest": "enid_press", "from": "enid_michael", "where": "outside",
		"got": "a window box of wildflowers for your cabin",
		"text": "A cedar box under the front window, planted with shooting stars, monkeyflower and a little lupine. Enid Michael says to let them go to seed."},
	{"id": "valley_map", "name": "Valley map", "quest": "matthes_reading_ice", "from": "francois_matthes", "where": "inside", "pos": Vector2(186, 100),
		"got": "a survey map of the Valley for your cabin wall",
		"text": "Matthes's own survey sheet of Yosemite Valley, every contour inked by hand, with the old glaciers' reach penciled in blue."},
	{"id": "bookshelf", "name": "Bookshelf", "quest": "shop_guidebook", "from": "mountain_shop", "where": "inside", "pos": Vector2(64, 108),
		"got": "a bookshelf for your cabin, with a few field guides on it",
		"text": "Three planks on brackets, holding field guides, a tide of maps, and your climbing guidebook, its corners already soft."},
	{"id": "porch_chair", "name": "Porch chair", "quest": "clark_big_trees", "from": "galen_clark", "where": "outside",
		"got": "a cedar porch chair, for sitting out the evenings",
		"text": "A chair of incense cedar with a seat of woven rawhide. Galen Clark says he did his best thinking sitting still."},
	{"id": "porch", "name": "Front porch", "quest": "anderson_half_dome", "from": "george_anderson", "where": "outside",
		"got": "a front porch on your cabin, with a forged iron latch on the door",
		"text": "A plank porch across the front of the cabin, its posts drilled and pinned the way George Anderson drilled his way up Half Dome. The door latch is his iron too."},
	{"id": "hearth", "name": "Stone hearth", "quest": "mccauley_firefall", "from": "james_mccauley", "where": "both", "pos": Vector2(256, 104),
		"got": "a stone hearth and chimney for your cabin",
		"text": "A granite hearth and a chimney of river stones, laid up by James McCauley, who knew a thing or two about fire. It draws well. It keeps the cabin warm all night."},
	{"id": "glass_windows", "name": "Glass windows", "quest": "hodges_first_night", "from": "clare_hodges", "where": "both",
		"got": "real glass windows for your cabin, in place of the shutters",
		"text": "Two six-pane windows, packed in from the ranger station in a crate of straw. Ranger Hodges says a lit window is the best trail sign there is."},
	{"id": "shake_roof", "name": "Shake roof", "quest": "lamon_winter", "from": "james_lamon", "where": "outside",
		"got": "a new roof of split sugar-pine shakes, and the logs chinked tight for winter",
		"text": "Sugar pine shakes, split by hand and laid in even rows, and every gap in the walls chinked with clay and moss. The wagon sheet is retired."},
	{"id": "kitchen", "name": "Lean-to kitchen", "quest": "degnan_snowbound", "from": "bridget_degnan", "where": "both", "pos": Vector2(592, 112),
		"got": "a lean-to kitchen on your cabin, with the Degnans' old cookstove",
		"text": "A lean-to on the east wall with a cast-iron cookstove, a dry sink and a shelf of crocks. Bridget Degnan says the snowbound winter taught her where a kitchen should be: indoors."},
	{"id": "loft", "name": "Sleeping loft", "quest": "harding_summit", "from": "warren_harding", "where": "both", "pos": Vector2(452, 124),
		"got": "a sleeping loft and ladder, and a window up under the roof",
		"text": "A loft over the back of the cabin, up a ladder Warren Harding built with what he swears were leftover bolts. Up there you can see the stars through the roof window."},
	{"id": "writing_desk", "name": "Writing desk", "quest": "muir_cathedral", "from": "john_muir", "where": "inside", "pos": Vector2(436, 250),
		"got": "a writing desk by the window, from John Muir",
		"text": "A slant-top desk with an inkwell and a stack of notebooks. Muir says to write things down while they're still alive in you."},
	{"id": "mailbox", "name": "Mailbox", "quest": "kochakji_general_delivery", "from": "michael_kochakji", "where": "outside",
		"got": "a mailbox for your cabin, on a post by the path",
		"text": "A tin mailbox on a cedar post, with a red flag. Michael Kochakji painted GENERAL DELIVERY on it, then crossed it out and painted your name."},
	{"id": "prints", "name": "Framed prints", "quest": "ansel_portfolio", "from": "ansel_adams", "where": "inside", "pos": Vector2(322, 100),
		"got": "two framed prints from Ansel Adams's portfolio, for your cabin wall",
		"text": "Two silver prints in plain frames: Half Dome in winter, and an oak at dawn by your own camp. On the back of one, in pencil: \"For the cabin.\""},
	{"id": "loop_map", "name": "Mary's loop map", "quest": "curry_six_days", "from": "jennie_curry", "where": "inside", "pos": Vector2(530, 100),
		"got": "Mary Tresidder's map of the High Sierra Camps, with your name at the bottom",
		"text": "Mary Curry Tresidder's map of the High Sierra loop, framed in pine: Tuolumne, Glen Aulin, May Lake, Sunrise, Merced Lake, Vogelsang, and home again, a star by every camp. At the bottom, under \"For whoever walks it next,\" your name."},
	{"id": "pass_print", "name": "Donohue Pass print", "quest": "ansel_muir_trail", "from": "ansel_adams", "where": "inside", "pos": Vector2(392, 100),
		"got": "a print of Donohue Pass from your own negative, printed by Ansel Adams",
		"text": "Donohue Pass in silver and black, the Lyell Fork running away below it. Your negative, his printing. On the back, in pencil: \"The negative is the score, the print is the performance. You wrote the score.\""},
	{"id": "trail_permit", "name": "John Muir Trail permit", "quest": "hodges_through_hike", "from": "clare_hodges", "where": "inside", "pos": Vector2(124, 100),
		"got": "your John Muir Trail permit, stamped at Donohue Pass, for your cabin wall",
		"text": "A wilderness permit, Happy Isles to Donohue Pass, creased from your pocket and stamped by Ranger Hodges: in gold, if you walked it in one go. Pinned beside it, a pressed scrap of Lyell Fork lodgepole bark."},
	{"id": "register_stand", "name": "Register stand", "quest": "clark_guardian_year", "from": "galen_clark", "where": "both", "pos": Vector2(170, 324),
		"got": "a stand for the Register by your door, and a nameplate over it",
		"text": "An oak stand by the door with the Register open on it, and over the door outside a carved board: THE GUARDIAN. Galen Clark says the job comes with a desk now."},
	# Outside, from the porch out.
	{"id": "stone_steps", "name": "Granite steps", "quest": "anderson_mist_steps", "from": "george_anderson", "where": "outside",
		"got": "granite steps up to your cabin door, cut and set by George Anderson",
		"text": "Three granite steps to the door, split from a boulder in the yard and set level on gravel, the way Anderson set them below Vernal Fall."},
	{"id": "porch_bench", "name": "Porch bench", "quest": "ansel_high_country", "from": "ansel_adams", "where": "outside",
		"got": "a long bench for your porch, for company",
		"text": "A plank bench along the porch wall, long enough for three. Ansel Adams says a cabin with one chair is a hermitage and a cabin with a bench is a camp."},
	{"id": "boot_scraper", "name": "Boot scraper", "quest": "hodges_canyon", "from": "clare_hodges", "where": "outside",
		"got": "an iron boot scraper by your cabin step",
		"text": "A bar of iron set in a granite block by the step, from the old El Portal ranger station. Hodges says she's tracked the whole canyon into enough cabins."},
	{"id": "homestead_sign", "name": "Homestead sign", "quest": "kochakji_sign_raid", "from": "michael_kochakji", "where": "outside",
		"got": "a trail sign for your homestead, made by the High Sierra Camps' crews",
		"text": "A routed sign on a post by the path, in the camps' brown and cream: LAMON HOMESTEAD, POP. 1. The crews made it so nobody would ever need to raid yours. Somebody has scratched a 2 over the 1 and scratched it out again."},
	# Inside: on the furniture you have, and in the corners that were bare.
	{"id": "quilt", "name": "Camp Curry quilt", "quest": "curry_marys_lake", "from": "jennie_curry", "where": "inside", "pos": Vector2(72, 252),
		"got": "a Camp Curry quilt for your bed",
		"text": "A patchwork quilt pieced from old Camp Curry tent flies and dining-room linen, with a lake in blue in the middle. Jennie Curry says Mary would have wanted somebody warm under it."},
	{"id": "brownie_shelf", "name": "The Box Brownie", "quest": "ansel_brownie", "from": "ansel_adams", "where": "inside", "pos": Vector2(64, 110),
		"got": "a place on your bookshelf for the Box Brownie and its album",
		"text": "The little Kodak Box Brownie on the top shelf, beside the album of your prints. Ansel Adams had one like it at fourteen, in 1916, on his first trip to the Valley. He says that was the start of everything."},
	{"id": "field_notebooks", "name": "Field notebooks", "quest": "grinnell_field_notes", "from": "joseph_grinnell", "where": "inside", "pos": Vector2(436, 252),
		"got": "a stack of bound field notebooks for your desk",
		"text": "Bound notebooks, Grinnell's kind: journal in front, species accounts behind, and every page dated and placed. He says if you didn't write it down, you didn't see it."},
	{"id": "zone_chart", "name": "Life-zone chart", "quest": "grinnell_life_zones", "from": "joseph_grinnell", "where": "inside", "pos": Vector2(712, 300),
		"got": "a life-zone chart of the Sierra on a stand, for your cabin",
		"text": "A hand-tinted chart of the mountain's bands from the foothills to the crest, on a folding stand: blue oak, yellow pine, fir, lodgepole, and the bare top. Your own sightings are penciled in."},
	{"id": "specimen_drawer", "name": "Specimen cabinet", "quest": "grinnell_century", "from": "joseph_grinnell", "where": "inside", "pos": Vector2(560, 300),
		"got": "a specimen cabinet for your cabin, with labeled drawers",
		"text": "A walnut cabinet of shallow drawers, each with a brass label holder, mostly empty. Grinnell says it's for whoever walks the transect a hundred years on. He'd like it to be you."},
	{"id": "easel", "name": "Sketching easel", "quest": "hill_painters_light", "from": "thomas_hill", "where": "inside", "pos": Vector2(352, 170),
		"got": "a sketching easel and paint box by your window",
		"text": "A folding field easel by the window with a half-finished study of the light on the far wall. Thomas Hill says the window faces the right way, and that's half of painting."},
	{"id": "exhibit_card", "name": "Exhibition card", "quest": "ansel_exhibition", "from": "ansel_adams", "where": "inside", "pos": Vector2(530, 166),
		"got": "the framed card from your own exhibition, for your cabin",
		"text": "The card from your wall at the studio, the one by the window, framed: your name, eighteen titles, and in Ansel Adams's hand, \"Yosemite, by somebody who lives here.\""},
	{"id": "curtains", "name": "Kitchen curtains", "quest": "ansel_sunrise", "from": "ansel_adams", "where": "inside", "pos": Vector2(676, 104),
		"got": "gingham curtains for the kitchen window, from the Sunrise camp cooks",
		"text": "Red-and-white gingham from the Sunrise camp's cookhouse, hung on a string on the east window. Open them, and the sunrise comes straight in onto the stove."},
	{"id": "herbarium_case", "name": "Herbarium case", "quest": "hodges_herbarium", "from": "clare_hodges", "where": "inside", "pos": Vector2(610, 300),
		"got": "a herbarium case from the ranger station, for your pressed sheets",
		"text": "A tin-lined case of pressed sheets, the station herbarium's spares, kept dry with a bag of camphor. Hodges says the station has two of everything now, thanks to you."},
	{"id": "rim_jar", "name": "Jar of rim flowers", "quest": "enid_rim", "from": "enid_michael", "where": "inside", "pos": Vector2(296, 252),
		"got": "a jar of dried rim flowers for your table",
		"text": "A canning jar of dried flowers from above the rim, every one picked where there were many: pussypaws, mule ears, a sprig of mountain pride. Enid Michael says to leave the label off. You'll remember."},
	{"id": "erratic", "name": "Erratic doorstop", "quest": "matthes_glacial_erratic", "from": "francois_matthes", "where": "inside", "pos": Vector2(292, 340),
		"got": "a glacier-polished granite doorstop",
		"text": "A fist of granite polished by ice, carried a long way and set down here. Matthes says your door is held open by something older than the Valley's floor."},
	{"id": "hetch_sketch", "name": "Hetch Hetchy sketch", "quest": "muir_valley_under_water", "from": "john_muir", "where": "inside", "pos": Vector2(632, 100),
		"got": "John Muir's pencil sketch of Hetch Hetchy Valley, before the water, for your wall",
		"text": "Hetch Hetchy in pencil, the meadow and Kolana Rock and the falls, drawn the year Muir first walked into it. Under it: \"Dam Hetch Hetchy! As well dam for water-tanks the people's cathedrals and churches.\""},
	{"id": "letter_rack", "name": "Letter rack", "quest": "kochakji_camp_mail", "from": "michael_kochakji", "where": "inside", "pos": Vector2(216, 340),
		"got": "a letter rack by your door, with a few letters already in it",
		"text": "A pine letter rack with three slots by the door: IN, OUT, and LATER. Michael Kochakji says LATER always fills up first. There are postcards in it from the camps' crews."},
	{"id": "patrol_map", "name": "The Army's patrol map", "quest": "hodges_blaze_government", "from": "clare_hodges", "where": "inside", "pos": Vector2(444, 100),
		"got": "Hodges's copy of the Army's old patrol map, for your cabin wall",
		"text": "A tracing of the Army's patrol map, Lyell Canyon to Long Meadow, the route inked in and a little T at every blaze. Five pins in it, yours. South and west of Long Meadow the line goes on in pencil for an inch, and stops."},
	{"id": "blaze_rubbings", "name": "Blaze rubbings", "quest": "hodges_blaze_gap", "from": "clare_hodges", "where": "inside", "pos": Vector2(262, 100),
		"got": "two charcoal rubbings in one frame, a T blaze and a herder's sheep",
		"text": "Two rubbings in one pine frame, charcoal on thin paper: on the left the Army's T from above Tenaya Canyon, on the right the herder's sheep from Long Meadow, curl and all. The troopers were sent up here to turn the herders out. Hodges framed the two marks side by side all the same."},
	{"id": "coat_tree", "name": "Coat tree", "quest": "hodges_patrol_log", "from": "clare_hodges", "where": "inside", "pos": Vector2(128, 336),
		"got": "a coat tree by your door, with a ranger's slicker on it",
		"text": "A bentwood coat tree with an old ranger's rubber slicker on it, and room for your own things. Hodges says the patrol log is full of troopers who got rained on. She'd rather you didn't."},
	{"id": "snowshoes", "name": "Snowshoes", "quest": "clark_under_arches", "from": "galen_clark", "where": "inside", "pos": Vector2(34, 198),
		"got": "Galen Clark's old snowshoes, for winter walks to the Arches",
		"text": "Ash frames laced with rawhide, leaned against the wall by the bookshelf. Galen Clark wore them between Wawona and the Valley in the deep winters, when nobody else came in. He says they know the way to the talus better than he does now."},
	{"id": "rail_lantern", "name": "Brakeman's lantern", "quest": "bellamy_winter_train", "from": "arthur_bellamy", "where": "inside", "pos": Vector2(724, 206),
		"got": "a brakeman's lantern off the Winter Express, by your window",
		"text": "A red-globed railroad lantern from the Yosemite Valley Railroad, its bail worn bright. Arthur Bellamy says it rode the last car down to El Portal every winter night for twenty years, and it's earned a warm window."},
	{"id": "mule_bell", "name": "Mule bell", "quest": "clark_guardian_rounds", "from": "galen_clark", "where": "inside", "pos": Vector2(344, 344),
		"got": "a packer's mule bell on a post by your door, sent down with the last page",
		"text": "A brass bell on a leather strap, hung from a post by the door. The camp crews sent it down the trail with the last of the pages, and Galen Clark passed it on. Ring it when you're home, the packers say, so the camp knows."},
	# Tie Sing's kitchen (TieSingKitchen): Matthes's field sheet of the way
	# there, Tie Sing's sourdough, and a cloth for the table.
	{"id": "rim_field_sheet", "name": "Survey field sheet", "quest": "tie_sing_survey_cook", "from": "francois_matthes", "where": "inside", "pos": Vector2(436, 252),
		"got": "François Matthes's plane-table sheet of the south rim, for your writing desk",
		"text": "A plane-table sheet in Matthes's fine pencil: the Glacier Point Road, Bridalveil Creek, the trail up to Ostrander Lake, and a small square by the lake marked COOK. Contours every fifty feet. He can't help it."},
	{"id": "sourdough_crock", "name": "Sourdough crock", "quest": "tie_sing_bread", "from": "tie_sing", "where": "inside", "pos": Vector2(304, 124),
		"yield": {"item": "survey_rolls", "count": 2, "every": 2},
		"got": "a crock of Tie Sing's sourdough starter for your hearth (2 Survey rolls every other morning)",
		"text": "A brown stoneware crock with a cloth tied over it, kept warm by the hearth. Tie Sing's starter has fed Survey camps from one end of the Sierra to the other. Feed it and it feeds you."},
	{"id": "linen_cloth", "name": "White linen tablecloth", "quest": "tie_sing_white_linen", "from": "tie_sing", "where": "inside", "pos": Vector2(296, 251),
		"got": "a white linen tablecloth for your table, from the Survey's kitchen",
		"text": "A white linen cloth on your table, ironed flat, the creases square. Tie Sing laid one like it on the granite of Taft Point. A clean cloth, he says, and people sit up straighter."},
	{"id": "photo_plates", "name": "Photo point plates", "quest": "enid_meadow_remembers", "from": "enid_michael", "where": "inside", "pos": Vector2(604, 214),
		"got": "two framed plates from the photo point below Cathedral Lakes: the gully as you found it, and the meadow now",
		"text": "Two photographs in one frame on a little stand, taken from the same stake a year apart. On the left, a gully and bare dust. On the right, the same ground, green to the edges and in flower. Enid Michael wrote under them: Same stake, same angle."},
]

## How many kinds of thing the camp chest holds, and how many more once the
## bear box is in.
const CHEST_SPACES := 10
const BEAR_BOX_SPACES := 6
## Extra stamina restored on belay ledges and rest stances once Camp Curry string lights are hung.
const STRING_LIGHTS_REST := 3
## Room cleared of the map's plants and rocks under each yard thing, from
## where it stands.
const YARD_CLEAR := {
	"apple_tree": Rect2(-34, -24, 68, 44), "kitchen_garden": Rect2(-52, -44, 104, 76),
	"rock_garden": Rect2(-40, -26, 80, 40), "redbud": Rect2(-24, -18, 48, 36),
	"food_pole": Rect2(-40, -20, 80, 44), "root_cellar": Rect2(-60, -40, 120, 72),
	"bike_rack": Rect2(-26, -28, 52, 40),
	"lily_bed": Rect2(-24, -40, 48, 52), "sedge_trough": Rect2(-34, -20, 68, 34),
	"snow_stake": Rect2(-20, -40, 40, 56), "cider_press": Rect2(-30, -36, 60, 52),
	"grafted_row": Rect2(-44, -36, 88, 52), "long_table": Rect2(-52, -36, 104, 52),
	"old_skis": Rect2(-28, -44, 56, 60), "second_chair": Rect2(-30, -36, 60, 52),
	"trail_post": Rect2(-24, -44, 48, 60),
}
## James Lamon's note, tacked up in the empty cabin on your first day: what
## the place is for, and how you come to belong to it.
const LAMON_NOTE := {"id": "lamon_note", "name": "Lamon's note", "where": "inside", "pos": Vector2(212, 100)}
const LAMON_NOTE_TITLE := "A note tacked to the wall"
const LAMON_NOTE_TEXT := "To whoever's sleeping under my roof:\n\nI built this cabin in '59, my first winter in the Valley. The roof leaks and the windows are boards, but the logs are sound. It's yours, if you mean to stay.\n\nHelp folks out and they'll help you fix it up. Everybody here has something to give a cabin, a yard or a gear tent. Stay a season and you're a camper. Winter over and you're a resident.\n\nCome and see me about that roof.\nJames Lamon"
## What's said when you step up the residency ladder (by RESIDENCY index).
const RESIDENCY_NEWS := ["",
	"You're a camper at Lamon's place now, not just passing through.",
	"You're a seasonal now: people in the Valley expect to see you next year.",
	"You're a local now. People give directions by your cabin.",
	"You're a Yosemite resident now. You've wintered over, and the Valley counts you as its own.",
	"You're an old-timer now. Newcomers ask you where to camp.",
]

## The camp chest: item id -> count.
var chest: Dictionary = {}
## Food in the chest: item id -> days left for each unit, oldest first (as
## in Larder.batches).
var chest_batches: Dictionary = {}
## What spoiled in the chest last night ("" if nothing), for the morning.
var last_spoiled := ""
## Day (Friendship.today()) the Ahwahnee hearth kettle was last poured.
var kettle_day := -1
## Toggles each night while field_table is present so chest food ages every other night.
var _field_table_skip := false
## Homestead things you've been given but haven't gone to see yet (ids).
## They twinkle at the homestead and flag it on the map until you walk up.
var unseen: Array[String] = []
## Piece id -> the day (Friendship.today()) you last picked what it grows.
var yield_day: Dictionary = {}
## Index into RESIDENCY you've been told about, so a step up is said once.
var residency_told := 0
## Whether you've read Lamon's note in the cabin (it opens by itself the
## first time you go in).
var note_read := false


func _ready() -> void:
	add_to_group("persist")
	GameClock.day_started.connect(_age_food.unbind(3))
	QuestLog.quest_completed.connect(_on_quest_completed)


func start_new_game() -> void:
	chest = {}
	chest_batches = {}
	last_spoiled = ""
	kettle_day = -1
	_field_table_skip = false
	unseen = []
	yield_day = {}
	residency_told = 0
	note_read = false
	changed.emit()


func _on_quest_completed(quest: QuestData) -> void:
	if QuestLog.just_repeated:
		return
	for thing: Dictionary in home_things():
		if thing.quest == quest.id and not thing.id in unseen and _drawn(thing):
			unseen.append(thing.id)
	changed.emit()


## True for things you can walk up to at the homestead (and so go and see).
func _drawn(thing: Dictionary) -> bool:
	return thing.has("pos") or thing.has("room") or thing.has("at") or thing.get("where", "") == "outside" or thing.id in ["gear_tent", "tent_floor"]


func get_piece(id: String) -> Dictionary:
	for list: Array[Dictionary] in [PIECES, CABIN, GEAR_TENT]:
		for piece: Dictionary in list:
			if piece.id == id:
				return piece
	return {}


## The cabin's additions you have, in CABIN order. [param where] keeps only
## those that show "inside" or "outside" ("both" counts for either).
func cabin_parts(where := "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for part: Dictionary in CABIN:
		if (where == "" or part.where == where or part.where == "both") and QuestLog.is_completed(part.quest):
			out.append(part)
	return out


## Whether the camp has [param id] yet.
func has(id: String) -> bool:
	var piece := get_piece(id)
	if piece.is_empty():
		return false
	if id == "summit_cairn":
		return Achievements.summit_count() > 0
	if id == "curio_shelf":
		return not Finds.keepsakes().is_empty()
	if id == "gear_tent":
		return QuestLog.is_completed(piece.quest) or GearTent.is_pitched()
	return QuestLog.is_completed(piece.quest)


## The camp things you have, in PIECES order.
func pieces() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for piece: Dictionary in PIECES:
		if has(piece.id):
			out.append(piece)
	return out


## The gear tent and its fittings you have, in GEAR_TENT order.
func tent_parts() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for part: Dictionary in GEAR_TENT:
		if has(part.id):
			out.append(part)
	return out


## The keepsakes on your shelf so far.
func keepsakes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for keepsake: Dictionary in KEEPSAKES:
		if QuestLog.is_completed(keepsake.quest):
			out.append(keepsake)
	return out


# ---------------------------------------------------------------- homestead

## Everything somebody gives your homestead for a quest: camp things, the
## cabin's additions, and the gear tent's fittings (keepsakes don't count;
## they're the shelf's).
func home_things() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for list: Array[Dictionary] in [PIECES, CABIN, GEAR_TENT]:
		for thing: Dictionary in list:
			if thing.quest != "":
				out.append(thing)
	return out


## How many homestead things you have.
func home_count() -> int:
	var n := 0
	for thing: Dictionary in home_things():
		if has(thing.id):
			n += 1
	return n


## Whether you've seen a winter through in the Valley.
func wintered() -> bool:
	return GameClock.year > 1 or GameClock.season == GameClock.Season.WINTER


## Your step on RESIDENCY (an index into it).
func residency() -> int:
	var count := home_count()
	var step := 0
	for i in RESIDENCY.size():
		if count >= int(RESIDENCY[i].need) and (not RESIDENCY[i].get("winter", false) or wintered()):
			step = i
	return step


func residency_name(step := -1) -> String:
	return str(RESIDENCY[residency() if step < 0 else step].name)


## A line about where you stand ("Local: 24 things at your homestead. 14
## more to Resident, and a winter in the Valley.").
func residency_line() -> String:
	var step := residency()
	var count := home_count()
	var text := "%s: %d %s at your homestead." % [RESIDENCY[step].name, count, "thing" if count == 1 else "things"]
	if step + 1 < RESIDENCY.size():
		var next: Dictionary = RESIDENCY[step + 1]
		var more := int(next.need) - count
		var needs := PackedStringArray()
		if more > 0:
			needs.append("%d more %s" % [more, "thing" if more == 1 else "things"])
		if next.get("winter", false) and not wintered():
			needs.append("a winter in the Valley")
		if not needs.is_empty():
			text += " %s to reach %s." % [" and ".join(needs), next.name]
	return text


## If you've just stepped up the ladder, the line that says so (once), else "".
func residency_news() -> String:
	var step := residency()
	if step <= residency_told:
		return ""
	residency_told = step
	return RESIDENCY_NEWS[step] if step < RESIDENCY_NEWS.size() else ""


## Whether you haven't gone to look at [param id] yet.
func is_new(id: String) -> bool:
	return id in unseen


func mark_seen(id: String) -> void:
	if id in unseen:
		unseen.erase(id)
		changed.emit()


## What's waiting to be seen, as names ("a kitchen garden, granite steps").
func unseen_names() -> PackedStringArray:
	var out := PackedStringArray()
	for id in unseen:
		var thing := get_piece(id)
		if not thing.is_empty():
			out.append(str(thing.name))
	return out


## Whether [param id] has something ready to pick (an apple tree in fall).
func can_harvest(id: String) -> bool:
	var piece := get_piece(id)
	if not piece.has("yield") or not has(id):
		return false
	var grow: Dictionary = piece["yield"]
	if grow.has("seasons") and not GameClock.season in grow.seasons:
		return false
	return not yield_day.has(id) or Friendship.today() - int(yield_day[id]) >= int(grow.every)


## Picks what [param id] grows. Returns what you got ("2 Lamon apples"), or "".
func harvest(id: String) -> String:
	if not can_harvest(id):
		return ""
	var grow: Dictionary = get_piece(id)["yield"]
	yield_day[id] = Friendship.today()
	Inventory.add(grow.item, int(grow.count))
	changed.emit()
	var item := ItemDB.get_item(grow.item)
	return ItemDB.count_name(int(grow.count), item.display_name if item else grow.item)


## The line a finished quest adds to its rewards ("For your homestead:
## ..."), or "" if it brings nothing home.
func reward_line(quest_id: String) -> String:
	var home := PackedStringArray()
	for list: Array[Dictionary] in [CABIN, PIECES, GEAR_TENT]:
		for thing: Dictionary in list:
			if thing.quest == quest_id and thing.got != "":
				home.append(thing.got % BEAR_BOX_SPACES if thing.got.contains("%d") else thing.got)
	var shelf := PackedStringArray()
	for keepsake: Dictionary in KEEPSAKES:
		if keepsake.quest == quest_id:
			shelf.append(keepsake.name.to_lower())
	var out := PackedStringArray()
	if not home.is_empty():
		out.append("For your homestead: %s." % "; ".join(home))
	if not shelf.is_empty():
		out.append("For your keepsake shelf: %s." % "; ".join(shelf))
	return " ".join(out)


## Who gave [param piece], as a display name ("" for things nobody gave).
func giver_name(piece: Dictionary) -> String:
	if piece.from == "":
		return ""
	var who := QuestLog.get_character(piece.from)
	return who.display_name if who else piece.from


## What you read when you look at a camp thing: its text, plus what it's
## showing now (your best fish, your summits, your press book, your rack).
func describe(id: String) -> String:
	var piece := get_piece(id)
	var text: String = piece.get("text", "")
	match id:
		"keepsake_shelf":
			var names := PackedStringArray()
			for keepsake: Dictionary in keepsakes():
				names.append(keepsake.name)
			if not names.is_empty():
				text += " On it: %s." % ", ".join(names)
		"curio_shelf":
			var names := PackedStringArray()
			for find: Dictionary in Finds.keepsakes():
				names.append(str(find.title))
			text += " On it: %s." % ", ".join(names)
		"summit_cairn":
			var tops := PackedStringArray()
			for summit: Dictionary in Achievements.SUMMITS:
				if Achievements.on_summit(summit.id):
					tops.append(summit.name)
			text += " %s." % ", ".join(tops)
		"fish_board":
			var best := biggest_fish()
			if best.is_empty():
				text += " It's still empty."
			else:
				text += " Traced on it now: a %d-inch %s." % [best.inches, best.name]
		"press_frames":
			text += " %d of %d plants in your press book." % [Herbarium.count(), Herbarium.total()]
		"gear_rack":
			var rack := PackedStringArray()
			for gear: GearData in Gear.GEAR:
				var n := 0 if gear.generic else Gear.cached_count(gear.id)
				if n > 0:
					rack.append(ItemDB.count_name(n, gear.display_name) if n > 1 else gear.display_name)
			text += " Your gear bag: %d of %d filled." % [Gear.bag_used(), Gear.bag_room()]
			if not rack.is_empty():
				text += " Hanging here: %s." % ", ".join(rack)
		"chest":
			text += " %d of %d spaces used." % [chest.size(), chest_spaces()]
		"hearth_kettle":
			text += " Fresh pot simmering." if can_pour_kettle() else " You already poured today's mug; more will simmer tomorrow."
	var who := giver_name(piece)
	if who != "":
		text += "\nFrom %s." % who
	return text


## True while the Ahwahnee hearth kettle has a fresh mug ready to pour today.
func can_pour_kettle() -> bool:
	return has("hearth_kettle") and kettle_day != Friendship.today()


## Pours one free mug of Bracebridge Spiced Wassail from the hearth kettle,
## once per day. Returns true if poured.
func pour_kettle() -> bool:
	if not can_pour_kettle():
		return false
	kettle_day = Friendship.today()
	Inventory.add("bracebridge_wassail", 1)
	changed.emit()
	return true


## Your biggest fish so far: {"name", "inches"}, or {} before the first.
func biggest_fish() -> Dictionary:
	var best := {}
	for id: String in Achievements.fish:
		var inches := int(Achievements.fish[id].get("biggest", 0))
		if inches > int(best.get("inches", 0)):
			var fish_name: String = FieldLog.get_animal(id).get("name", id.replace("_", " "))
			best = {"name": fish_name.to_lower(), "inches": inches}
	return best


# ------------------------------------------------------------------ the chest

## How many kinds of thing the chest holds now.
func chest_spaces() -> int:
	return CHEST_SPACES + (BEAR_BOX_SPACES if has("bear_box") else 0)


func chest_count(id: String) -> int:
	return int(chest.get(id, 0))


## True if [param id] can go in the chest: it's already there, or there's a
## free space.
func has_room_for(id: String) -> bool:
	return chest.has(id) or chest.size() < chest_spaces()


## Moves [param amount] of an item from your pack into the chest. Food takes
## its days left along with it. Returns how many went in.
func put_away(id: String, amount: int) -> int:
	amount = mini(amount, Inventory.count(id))
	if amount <= 0 or not has_room_for(id):
		return 0
	# the oldest leave the pack first (Larder works the same way)
	var days: Array = Larder.batches.get(id, []).slice(0, amount)
	Inventory.remove(id, amount)
	chest[id] = chest_count(id) + amount
	if not days.is_empty():
		var list: Array = chest_batches.get(id, [])
		list.append_array(days)
		list.sort()
		chest_batches[id] = list
	changed.emit()
	return amount


## Moves [param amount] of an item from the chest back into your pack, food
## as fresh as it was when it went in. Returns how many came out.
func take_out(id: String, amount: int) -> int:
	amount = mini(amount, chest_count(id))
	if amount <= 0:
		return 0
	chest[id] = chest_count(id) - amount
	if chest[id] <= 0:
		chest.erase(id)
	var days: Array = []
	var list: Array = chest_batches.get(id, [])
	if not list.is_empty():
		days = list.slice(0, amount)
		list = list.slice(amount)
		if list.is_empty():
			chest_batches.erase(id)
		else:
			chest_batches[id] = list
	Inventory.add(id, amount)
	if not days.is_empty():
		Larder.receive(id, days)
	changed.emit()
	return amount


## Ages the food in the chest a day, like Larder does for your pack.
## With Enid's pressed-flower field table, food in the chest ages every other night.
func _age_food() -> void:
	last_spoiled = ""
	if has("field_table"):
		_field_table_skip = not _field_table_skip
		if _field_table_skip:
			return
	var spoiled := {}
	for id: String in chest_batches.keys():
		var list: Array = chest_batches[id]
		for i in list.size():
			list[i] -= 1
		while not list.is_empty() and list[0] <= 0:
			list.pop_front()
			spoiled[id] = spoiled.get(id, 0) + 1
		if list.is_empty():
			chest_batches.erase(id)
	if spoiled.is_empty():
		return
	var names := PackedStringArray()
	for id: String in spoiled:
		chest[id] = chest_count(id) - int(spoiled[id])
		if chest[id] <= 0:
			chest.erase(id)
		var item := ItemDB.get_item(id)
		names.append(ItemDB.count_name(spoiled[id], item.display_name if item else id))
	last_spoiled = "Spoiled in your camp chest: %s." % ", ".join(names)
	changed.emit()


# ------------------------------------------------------------------ the map

## Puts the camp things at the homestead (StoryContent.attach calls this for
## every region). Each one shows itself once you have it.
func dress(region: Node) -> void:
	if region.get("region_id") == Cabin.ROOM_REGION and not region.entities.has_node("CabinRoom"):
		CabinRoom.furnish(region)
		return
	if region.get("region_id") != REGION or region.entities.has_node(CampPiece.node_name("chest")):
		return
	Cabin.build(region)
	GearTent.build(region)
	for piece: Dictionary in PIECES:
		if piece.has("room"):
			continue # CabinRoom.furnish hangs it up indoors
		if piece.id in YARD_CLEAR:
			clear_under(region, Rect2(piece.pos + YARD_CLEAR[piece.id].position, YARD_CLEAR[piece.id].size))
		region.entities.add_child(CampPiece.make(piece))
	for part: Dictionary in GEAR_TENT:
		if part.has("at"):
			var placed := part.duplicate()
			placed.pos = GearTent.POS + part.at
			clear_under(region, Rect2(placed.pos + Vector2(-24, -30), Vector2(48, 44)))
			region.entities.add_child(CampPiece.make(placed))
	# the supper after the finale, laid on here while it's waiting
	region.entities.add_child(GuardianFeast.new())


## Frees the map's plants and rocks (Dec_ nodes and wild dressing) whose
## feet are in [param area], so a homestead thing has room to stand.
static func clear_under(region: Node, area: Rect2) -> void:
	for parent: Node in [region.entities, region.entities.get_node_or_null("WildDressing"), region.entities.get_node_or_null("Flora")]:
		if parent == null:
			continue
		for child in parent.get_children():
			if not child is Node2D or (parent == region.entities and not str(child.name).begins_with("Dec_")):
				continue
			if area.has_point((child as Node2D).global_position if child.is_inside_tree() else (child as Node2D).position):
				child.free()


func save_data() -> Dictionary:
	return {"chest": chest, "batches": chest_batches, "kettle_day": kettle_day, "field_table_skip": _field_table_skip,
		"unseen": unseen, "yield_day": yield_day, "residency_told": residency_told, "note_read": note_read}


func load_data(data: Dictionary) -> void:
	chest = {}
	chest_batches = {}
	kettle_day = int(data.get("kettle_day", -1))
	_field_table_skip = bool(data.get("field_table_skip", false))
	unseen.assign(data.get("unseen", []))
	# an older save has been past its first day
	note_read = bool(data.get("note_read", true))
	yield_day = {}
	var grown: Dictionary = data.get("yield_day", {})
	for id in grown:
		yield_day[str(id)] = int(grown[id])
	# a save from before the ladder: you're told nothing you already were
	residency_told = int(data["residency_told"]) if data.has("residency_told") else residency()
	var saved: Dictionary = data.get("chest", {})
	for id in saved:
		if ItemDB.get_item(str(id)) and int(saved[id]) > 0:
			chest[str(id)] = int(saved[id])
	var batches: Dictionary = data.get("batches", {})
	for id in batches:
		if chest.has(str(id)):
			var list: Array = []
			for days in batches[id]:
				list.append(int(days))
			chest_batches[str(id)] = list
	changed.emit()
