extends Node
## The Valley's calendar of festivals (autoload "Festivals"), one a season,
## like Stardew Valley's: on the day, a note in the morning says what's on,
## where and when, everyone's in a good mood (a first talk that day counts
## double), and the host has something for you while it's on.
##
## They're the park's own, and true to their history:
## - The Wildflower Walk (spring): Enid Michael led wildflower walks as a
##   ranger-naturalist from 1921 and kept the Museum's wildflower garden.
## - Fourth of July at Camp Curry (summer): the Currys' camp kept the Fourth
##   with a big supper, and the night ended with the Firefall from Glacier
##   Point, which the game already plays every evening.
## - The Yosemite Facelift (fall): since 2004 climbers have gathered each
##   fall to clean up the park. Litter turns up around the Valley that day;
##   bring some to Wren at the foot of Firefall Slab.
## - The Bracebridge Dinner (winter): a Christmas pageant and feast at the
##   Ahwahnee since 1927, which Ansel Adams staged for decades.
## Native gatherings (an acorn time, Indian Field Days) wait for the tribal
## review, like the rest of the Native cast's new lines.
##
## And the High Sierra Camps (HighSierraCamps) keep summer parties of their
## own, the crews' own traditions (invented for the game), each hosted by the
## camp's manager, at the camp, on a summer evening (CAMP_FESTIVALS):
## - Sunrise Prom: a high school prom in hiking boots, under the full moon.
## - The Merced Lake Beach Party: grass skirts, lemonade, and the volleyball
##   final, crew against guests.
## - Space Camp at Vogelsang, on the new moon: cardboard rockets and the
##   darkest sky in the park.
## - Megatron at Glen Aulin, the night before the camps close: a bear eleven
##   feet tall made of cardboard boxes, his head hauled up from the Valley,
##   and at the end of the night he burns. Cobble, of the trail crew, has
##   lit him every year; do his quest ("Megatron's Match": twelve cans of
##   King Cobra and a bottle of whiskey) and he hands you the torch
##   ([constant LIGHTER], [method _light_megatron]).
## Each has a lead-up quest given in the Valley (see CAMP_FESTIVALS).
## Each camp's crew is dressed for it (CampFestivalField) and has something
## to say that day (camp_talk). Wilderness rules hold otherwise: no amplified
## music, and everything (Megatron's ash too) packs out on the mules.

signal changed

## Talk points on a festival day are multiplied by this.
const TALK_BONUS := 2
## Litter spread round each Valley area on Facelift day, and how much Wren
## wants.
const LITTER_PER_AREA := 4
const LITTER_WANTED := 5
const LITTER := "litter"

## Each festival: its day (season, day of the season), its hours (from,
## to), its host (it's wherever they are that day), what the host says when
## you come, and what they give (items, and friendship points). One hosted by
## someone who can pass away (Memorials) has "memorial" lines for after.
const FESTIVALS := [
	{"id": "wildflower_walk", "name": "The Wildflower Walk", "season": 0, "day": 12, "hours": [9, 13],
		"host": "enid_michael",
		"lines": [
			"You came! Good. We walk slowly and we look closely.",
			"See the miner's lettuce, the leaf wrapped right around the stem? The forty-niners ate it against scurvy. Taste one.",
			"And that's a shooting star, nodding over the wet ground. Every flower here had a name before mine, remember.",
		],
		"memorial": [
			"The Wildflower Walk starts here now, at Enid Michael's stone. A dozen visitors have come, and somebody has brought her plant list.",
			"You all go slowly and look closely, the way she would have. Somebody tastes the miner's lettuce, and somebody else finds a shooting star.",
		],
		"reward": {"spring_greens": 2, "yerba_buena_tea": 2, "pine_nuts": 1}, "points": 100},
	{"id": "fourth_of_july", "name": "The Fourth at Camp Curry", "season": 1, "day": 4, "hours": [17, 22],
		"host": "jennie_curry",
		"lines": [
			"Happy Fourth! Supper's on the long tables tonight, and everyone eats.",
			"Stay till nine. When David calls up to Glacier Point, the whole camp goes quiet for the Firefall.",
		],
		"memorial": [
			"Supper is on the long tables again, the way Jennie Curry always laid it. Somebody has set a full plate by her stone.",
			"At nine a voice calls up to Glacier Point, and the whole camp goes quiet for the Firefall.",
		],
		"reward": {"bread_pudding": 2, "degnan_loaf": 1, "chocolate_bar": 2}, "points": 100},
	{"id": "facelift", "name": "The Yosemite Facelift", "season": 2, "day": 20, "hours": [8, 18],
		"host": "wren_alvarez",
		"lines": [
			"Facelift day! Climbers from everywhere come and clean up the park. Grab a bag!",
			"Cans, wrappers, old tape at the base of the routes. Bring me five pieces of litter and I'll trade you something good.",
		],
		"done_lines": [
			"Five! The Valley looks better already. Thanks for pitching in.",
		],
		"reward": {"chocolate_bar": 2, "trail_mix": 2, "king_cobra": 1, "rusty_piton": 1}, "points": 120},
	{"id": "bracebridge", "name": "The Bracebridge Dinner", "season": 3, "day": 24, "hours": [17, 22],
		"host": "ahwahnee_chef",
		"lines": [
			"Welcome to Bracebridge Hall! For one night the Dining Room is an English manor at Christmas.",
			"The squire, the parson, carols, and seven courses with a fanfare for each. Mr. Adams staged it for years, you know.",
			"Here, a plate from the kitchen for the road. Joyeux Noël.",
		],
		"reward": {"cheddar_wedge": 2, "bread_pudding": 2, "chocolate_bar": 2, "lamon_apple": 2}, "points": 100},
]

## The High Sierra Camps' festivals, like FESTIVALS plus "camp" (the camp's
## id in HighSierraCamps); the host is its manager. Each needs its lead-up
## quest ("quest", given in the Valley): "ready" is the ability the quest
## sets when you hand its "deliver" items to the camp's manager (any day the
## camps are open), or for the prom "ready_item" is the gown you wear, and
## "sets" is marked at the party. "ask_lines" are what the host says when
## it isn't ready, "done_lines" when it is; "crew" are lines for the rest of
## the crew that day, by role.
## "dance" (prom), "serve" (the Beach Party) and "stars" (Space Camp) add a
## choice before the reward.
## "crowns" is a reward put straight on you (Wardrobe), and the prom's gown
## goes on when the host sees you have it.
const CAMP_FESTIVALS := [
	{"id": "sunrise_prom", "name": "Sunrise Prom", "camp": "sunrise", "season": 1, "day": 14, "hours": [18, 21],
		"host": "hsc_sunrise_manager",
		"lines": [
			"Welcome to Sunrise Prom! The theme is \"A Night Under the Actual Stars.\"",
			"Formal wear is required. Formal wear is whatever you carried up the trail.",
		],
		"quest": "marchand_prom_gown", "ready_item": "prom_dress", "sets": "hsc_prom_danced",
		"ask_lines": ["No gown? Oh, honey. Hiking shorts are formal wear up here, but you'd shine in a real one. They say the Ahwahnee's chef keeps a whole trunk of them."],
		"done_lines": [
			"Look at you! A real gown, and hiking boots under it. That's the Sunrise look exactly.",
			"The band is a guitar and a washtub bass. They know three songs. This is the slow one.",
		],
		"dance": "Who will you ask to dance?",
		"after_lines": [
			"And now, by a vote of everyone still awake, your Prom Royalty! Hold still, the crown is tinfoil.",
			"Last dance at nine. Quiet hours wait for no prom king, and no prom queen either.",
		],
		"crew": {
			"cook": ["The punch is powdered lemonade. I made it with snowmelt, so it's fancy.",
				"Leftover cake goes straight back in the bear box. Even on prom night."],
			"housekeeper": ["Every prom needs a photo backdrop. Ours is a bedsheet painted like the Cathedral Range, in front of the actual Cathedral Range."],
		},
		"reward": {"tinfoil_crown": 1, "chocolate_bar": 2, "wildflower_honey_cake": 1}, "crowns": "tinfoil_crown", "points": 100},
	{"id": "beach_party", "name": "The Merced Lake Beach Party", "camp": "merced_lake", "season": 1, "day": 21, "hours": [16, 20],
		"host": "hsc_merced_lake_manager",
		"lines": [
			"Surf's up! Well, the lake's flat. Welcome to the Merced Lake Beach Party anyway!",
			"Grass skirts from the packers, sunglasses from the lost and found, and the volleyball final at six: crew against guests.",
		],
		"quest": "greg_beach_ball", "ready": "hsc_ball_delivered",
		"deliver": {"items": {"beach_volleyball": 1}, "lines": [
			"A brand new ball! Well, a river-washed one. Ours has more patches than a packer's jeans.",
			"It's going straight in the crate for the Beach Party. Summer 21, by the lake. Bring your best serve."]},
		"ask_lines": ["The final's off unless somebody finds us a ball. Ours split on a granite serve. Greg down on the Merced in the Valley swears he hooked one once."],
		"serve": "Which side will you play for in the final?",
		"after_lines": [
			"What a match! The Golden Spatula goes to the best player on the sand, and tonight that's you.",
			"It's a real spatula, sprayed gold. The cook wants it back by breakfast. Last swim before dark, and stay off the meadow.",
		],
		"crew": {
			"cook": ["Lemonade on ice. The ice is snow from up by Vogelsang, carried down in a cooler on a mule. Luxury.",
				"I'm the crew's secret weapon. Twenty summers flipping pancakes, I can bump anything."],
			"housekeeper": ["Sunscreen, everybody! We're at seven thousand feet, the sun doesn't care that it's a party.",
				"I keep score in chalk on the dining tent step. Nobody checks my math."],
		},
		"reward": {"golden_spatula": 1, "bread_pudding": 2, "trail_mix": 1}, "points": 100},
	{"id": "space_camp", "name": "Space Camp at Vogelsang", "camp": "vogelsang", "season": 1, "day": 27, "hours": [19, 21],
		"host": "hsc_vogelsang_manager",
		"lines": [
			"Welcome to Space Camp! Highest camp on the loop, darkest sky in the park, and the new moon's on our side tonight.",
			"Mission control is the dining tent. The rockets are cardboard. The stars are real.",
		],
		"quest": "reyes_space_scope", "ready": "hsc_scope_delivered",
		"deliver": {"items": {"spotting_scope": 1}, "lines": [
			"Is that... a real spotting scope? Search and Rescue's old one? Oh, Saturn is going to be so embarrassed.",
			"It goes on the tripod by the dining tent for Space Camp, Summer 27. And it goes back down to Mateo when the camps close. Promise."]},
		"ask_lines": ["Space Camp's no good with only eyeballs. We need a telescope, and we haven't got one. Mateo Reyes keeps Search and Rescue's cache in Camp 4; he might know where one is."],
		"stars": "Where will you point the scope first?",
		"star_lines": [
			"Saturn! The rings, tilted, like a hat brim. Everybody in line says \"oh\" exactly the same way.",
			"Jupiter and four little moons in a row, just like Galileo drew them. Come back in an hour and they'll have moved.",
			"The Milky Way, down the middle, from Scorpius to Cassiopeia. In the scope it breaks into a million stars. At ten thousand feet you can see the dust lanes too.",
		],
		"after_lines": [
			"Graduation! Every cadet gets a patch. Sewn by hand, by headlamp, by me.",
			"Lights out at nine. Out here even the stars keep quiet hours.",
		],
		"crew": {
			"cook": ["Astronaut food tonight: freeze-dried ice cream. It came up on a mule, which is not how NASA does it."],
			"housekeeper": ["I made the rocket out of three boxes and a stovepipe. Glen Aulin wants the boxes back for Megatron."],
		},
		"reward": {"space_camp_patch": 1, "chocolate_bar": 2, "trail_mix": 1}, "points": 100},
	{"id": "megatron", "name": "Megatron", "camp": "glen_aulin", "season": 2, "day": 9, "hours": [18, 21],
		"host": "hsc_glen_aulin_manager",
		"lines": [
			"Megatron night! Every box that came up on a mule this summer is in that bear. He's eleven feet tall and structurally a suggestion.",
		],
		"quest": "kessler_megatron_cardboard", "ready": "hsc_megatron_cardboard",
		"deliver": {"items": {"flattened_box": 6}, "lines": [
			"Six boxes, all the way up from the Valley? You beautiful pack mule. That's his head, right there.",
			"He goes up through the first days of fall, and on Fall 9 we finish him. Come to Megatron night."]},
		"ask_lines": ["He's headless, poor thing. The mules bring boxes up, but never enough. Marty at the Mountain Shop in Curry Village knows where the Valley's cardboard goes."],
		"done_lines": [
			"Up the ladder goes his head, the one you hauled up from the Valley. And the pie tins for eyes... there. Megatron is complete.",
			"Megatron is the only bear allowed in the dining tent. He's also the only one who's never tried.",
			"Now the parade, once around camp by lantern, pot lids for the band. Then cocoa, and everybody signs him.",
		],
		"after_lines": [
			"There he goes. Every box that came up on a mule this summer, going up at once.",
			"In the morning his ash goes in a coffee can and rides out on the string. Pack it in, pack it out. Even gods.",
		],
		"crew": {
			"cook": ["Pie tins for the eyes. Those were last night's pies. You're welcome."],
			"housekeeper": ["I've been saving boxes since June. Megatron has a whole leg that used to be toilet paper."],
		},
		"reward": {"megatron_ear": 1, "chocolate_bar": 2, "bread_pudding": 1}, "points": 100},
]
## Megatron's burning: Cobble lights him at the end of the night unless
## you've earned the torch from him (this ability, from his quest
## cobble_megatron_match); then you do. LIT_BY_YOU is marked the first time.
const LIGHTER := "hsc_megatron_lighter"
const LIT_BY_YOU := "hsc_megatron_lit"
const COBBLE := "cobble"
## Seconds the dialogue stays out of the way while you light him and he
## catches (in the world, with the player there).
const IGNITE_WATCH := 4.5
## The last time Megatron was lit, as Time.get_ticks_msec(), so his flames
## climb from the feet only right after the torch (a saved game finds him
## burning full).
static var lit_ticks := -1
const BOX := "flattened_box"
const CORSAGE := "paper_corsage"
## Megatron's cardboard: the recycling cages in the Valley (CardboardCage)
## hand over this many boxes each, once a year, while the quest is on.
const BOXES_PER_CAGE := 2

## Festival id -> the year you last went (talked with its host on the day).
var attended: Dictionary = {}
## Recycling cage id -> the year it last gave you boxes for Megatron.
var cages_used: Dictionary = {}


func _ready() -> void:
	add_to_group("persist")
	GameClock.day_started.connect(_on_day_started.unbind(3))


func start_new_game() -> void:
	attended = {}
	cages_used = {}
	changed.emit()


## Every festival: the Valley's, then the camps' (only camps built in the
## game).
static func all() -> Array:
	var out: Array = FESTIVALS.duplicate()
	for festival: Dictionary in CAMP_FESTIVALS:
		if _camp_built(festival.camp):
			out.append(festival)
	return out


static func _camp_built(camp: String) -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var camps: Node = tree.root.get_node_or_null("HighSierraCamps") if tree else null
	return camps != null and camps.has_camp(camp) and camps.is_built(camp)


func get_festival(id: String) -> Dictionary:
	for festival: Dictionary in FESTIVALS + CAMP_FESTIVALS:
		if festival.id == id:
			return festival
	return {}


## The festival on today's date, or {}.
func today() -> Dictionary:
	return on_date(GameClock.season, GameClock.day)


func on_date(season: int, day: int) -> Dictionary:
	for festival: Dictionary in all():
		if festival.season == season and festival.day == day:
			return festival
	return {}


## The camp festival at [param camp] today, or {}.
func camp_today(camp: String) -> Dictionary:
	var festival := today()
	return festival if festival.get("camp", "") == camp else {}


## True while today's festival is on (within its hours).
func is_on() -> bool:
	var festival := today()
	return not festival.is_empty() and GameClock.hour_in_range(festival.hours[0], festival.hours[1])


func went_this_year(id: String) -> bool:
	return int(attended.get(id, 0)) == GameClock.year


## "Summer 4, 5 PM to 10 PM, at Camp Curry": the day, the hours, and where
## the host is.
static func when_text(festival: Dictionary) -> String:
	return "%s %d, %s" % [GameClock.SEASON_NAMES[festival.season], festival.day, hours_text(festival)]


## "5 PM to 10 PM, at Camp Curry".
static func hours_text(festival: Dictionary) -> String:
	var host := host_of(festival)
	var where := place_of(host)
	return "%s to %s%s" % [_hour_text(festival.hours[0]), _hour_text(festival.hours[1]), ", " + where if where != "" else ""]


## Where [param host] holds a festival: "at Camp Curry", or by their stone.
static func place_of(host: CharacterData) -> String:
	if host == null:
		return ""
	if Memorials.is_gone(host.id):
		return Memorials.near(host.id)
	var home := host.home_now(QuestLog.is_completed)
	return "at " + home if home != "" else ""


static func _hour_text(hour: int) -> String:
	var h12 := hour % 12
	return "%d %s" % [12 if h12 == 0 else h12, "AM" if hour < 12 else "PM"]


## Days until [param festival] comes round (0 on the day).
static func days_until(festival: Dictionary) -> int:
	var now := GameClock.season * GameClock.DAYS_PER_SEASON + GameClock.day
	var then: int = festival.season * GameClock.DAYS_PER_SEASON + festival.day
	return posmod(then - now, 4 * GameClock.DAYS_PER_SEASON)


## Who hosts [param festival]: one of the cast, or a camp's manager.
static func host_of(festival: Dictionary) -> CharacterData:
	return character_of(festival.host)


static func character_of(id: String) -> CharacterData:
	var character := QuestLog.get_character(id)
	if character == null and ResourceLoader.exists("res://data/characters/staff/%s.tres" % id):
		character = load("res://data/characters/staff/%s.tres" % id)
	return character


func _on_day_started() -> void:
	if GameClock.skipping:
		return
	var festival := today()
	if festival.is_empty():
		return
	Calendar.learn("festival:" + festival.id, "from the morning's news", true)
	var start_day := Friendship.today()
	# after the night's page, so the morning note isn't lost under it
	await get_tree().create_timer(4.0).timeout
	if Friendship.today() != start_day:
		return
	get_tree().call_group("hud", "show_message", "Today: %s, %s." % [festival.name, hours_text(festival)])


## Talk points for a first talk today: doubled on a Valley festival day
## (a camp's party is the camp's own).
func talk_points(points: int) -> int:
	var festival := today()
	return points * TALK_BONUS if not festival.is_empty() and not festival.has("camp") else points


## What [param character_id] has to say for today's festival, as dialogue
## lines, and the gift that goes with it. Empty unless they're its host and
## it's on.
func talk_to(character_id: String) -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	var festival := today()
	if festival.is_empty() or festival.has("camp") or festival.host != character_id or not is_on() or went_this_year(festival.id):
		return lines
	var speaker := _who(character_id)
	if festival.id == "facelift":
		return _facelift(festival, speaker)
	# once its host has passed away, it's kept in their memory, at their stone
	if Memorials.is_gone(character_id):
		for text: String in festival.memorial:
			lines.append({"speaker": "", "text": text})
		lines.append({"speaker": "", "text": _give(festival)})
		return lines
	for text: String in festival.lines:
		lines.append({"speaker": speaker, "text": text, "mood": "happy"})
	lines.append({"speaker": "", "text": _give(festival)})
	return lines


## Wren's Facelift: the first talk tells you what to do; with five pieces of
## litter in your pack she takes them and gives the reward.
func _facelift(festival: Dictionary, speaker: String) -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	if Inventory.count(LITTER) < LITTER_WANTED:
		for text: String in festival.lines:
			lines.append({"speaker": speaker, "text": text, "mood": "happy"})
		lines.append({"speaker": "", "text": "Litter collected: %d of %d." % [Inventory.count(LITTER), LITTER_WANTED]})
		return lines
	Inventory.remove(LITTER, Inventory.count(LITTER))
	for text: String in festival.done_lines:
		lines.append({"speaker": speaker, "text": text, "mood": "happy"})
	lines.append({"speaker": "", "text": _give(festival)})
	return lines


func _give(festival: Dictionary) -> String:
	attended[festival.id] = GameClock.year
	var got := PackedStringArray()
	for id: String in festival.reward:
		var amount := int(festival.reward[id])
		Inventory.add(id, amount)
		var item := ItemDB.get_item(id)
		got.append(ItemDB.count_name(amount, item.display_name if item else id))
	# the prom's tinfoil crown goes straight on your head
	if festival.has("crowns") and Wardrobe.wear(festival.crowns):
		got.append("and it's on your head")
	# the camps' crews keep no hearts
	if QuestLog.get_character(festival.host):
		Friendship.add(festival.host, int(festival.points))
	changed.emit()
	return "%s! Received %s." % [festival.name, ", ".join(got)]


## Pieces of litter to scatter round an area of [param hub_id] today.
func litter_today(hub_id: String) -> int:
	return LITTER_PER_AREA if today().get("id", "") == "facelift" and hub_id == "yosemite_valley" else 0


func _who(character_id: String) -> String:
	var character := character_of(character_id)
	return character.display_name if character else character_id


# --- The High Sierra Camps' festivals -------------------------------------

## The camp and role of a camp crew id "hsc_<camp>_<role>", or [] if it
## isn't one.
static func crew_of(character_id: String) -> Array:
	if not character_id.begins_with("hsc_"):
		return []
	for role: String in CampCrews.ROLES:
		if character_id.ends_with("_" + role):
			return [character_id.trim_prefix("hsc_").trim_suffix("_" + role), role]
	return []


## The Merced Lake volleyball court, if [param player] is at it and it's
## free.
func _court(player: Node) -> VolleyballCourt:
	if player == null or not player.is_inside_tree():
		return null
	var court := player.get_tree().root.find_child("VolleyballCourt", true, false) as VolleyballCourt
	return court if court and court.is_inside_tree() and not court.is_busy() else null


static func _date_key() -> String:
	return "%d-%d-%d" % [GameClock.year, GameClock.season, GameClock.day]


## True if [param festival]'s lead-up is done: its quest's delivery made,
## or (the prom) the gown in your pack.
static func is_ready(festival: Dictionary) -> bool:
	if festival.has("ready_item"):
		return Inventory.count(festival.ready_item) > 0
	return not festival.has("ready") or QuestLog.is_unlocked(festival.ready)


## The camp festival whose delivery you could hand to [param camp]'s
## manager right now (its quest on, the camps open, the things in your
## pack), or {}.
func delivery_at(camp: String) -> Dictionary:
	if not HighSierraCamps.is_open(camp):
		return {}
	for festival: Dictionary in CAMP_FESTIVALS:
		if festival.camp != camp or not festival.has("deliver") or QuestLog.is_unlocked(festival.ready):
			continue
		if not QuestLog.active.has(festival.get("quest", "")):
			continue
		var items: Dictionary = festival.deliver.items
		if items.keys().all(func(id: String) -> bool: return Inventory.count(id) >= int(items[id])):
			return festival
	return {}


## True while Megatron's quest wants boxes from the Valley's recycling cages.
func wants_boxes() -> bool:
	var megatron := get_festival("megatron")
	return QuestLog.active.has(megatron.quest) and not QuestLog.is_unlocked(megatron.ready) \
		and Inventory.count(BOX) < boxes_wanted()


## How many boxes Megatron's head takes.
func boxes_wanted() -> int:
	return int(get_festival("megatron").deliver.items[BOX])


## Boxes recycling cage [param cage_id] has for you now: BOXES_PER_CAGE while
## Megatron's quest wants them and it hasn't given any this year, else 0.
func cage_boxes(cage_id: String) -> int:
	return BOXES_PER_CAGE if wants_boxes() and int(cages_used.get(cage_id, 0)) != GameClock.year else 0


## Takes the boxes from recycling cage [param cage_id]; returns how many.
func take_cage_boxes(cage_id: String) -> int:
	var count := cage_boxes(cage_id)
	if count > 0:
		cages_used[cage_id] = GameClock.year
		Inventory.add(BOX, count)
		changed.emit()
	return count


## True if camp crew member [param character_id] has festival business with
## you now (camp_talk says it).
func has_camp_talk(character_id: String) -> bool:
	var crew := crew_of(character_id)
	if crew.is_empty():
		return false
	if crew[1] == "manager" and not delivery_at(crew[0]).is_empty():
		return true
	var festival := camp_today(crew[0])
	if festival.is_empty():
		return false
	if crew[1] == "manager":
		return is_on() and not went_this_year(festival.id)
	return festival.get("crew", {}).has(crew[1])


## What camp crew member [param character_id] has for you today: (the
## manager) a festival's delivery taken off your hands, or the festival
## itself while it's on; (the others) their festival lines. Returns false if
## they had nothing. [param player] lets the Beach Party's final be played
## on the court.
func camp_talk(box: DialogueBox, character_id: String, player: Node = null) -> bool:
	var crew := crew_of(character_id)
	if crew.is_empty() or not has_camp_talk(character_id):
		return false
	var speaker := _who(character_id)
	var camp: String = crew[0]
	var role: String = crew[1]
	var festival := camp_today(camp)
	var lines: Array[Dictionary] = []
	if role == "manager":
		var delivery := delivery_at(camp)
		if not delivery.is_empty():
			_deliver(delivery, speaker, lines)
			if festival.is_empty() or not is_on() or went_this_year(festival.id):
				await box.say(lines)
				return true
			await box.say(lines)
		await _host(box, festival, speaker, player)
		return true
	if not festival.is_empty() and festival.get("crew", {}).has(role):
		var said: Array = festival.crew[role]
		lines.append({"speaker": speaker, "text": said[GameClock.day % said.size()], "mood": "happy"})
		if festival.id == "sunrise_prom" and role == "housekeeper" and Inventory.count(CORSAGE) == 0 \
				and not went_this_year(festival.id):
			Inventory.add(CORSAGE, 1)
			Wardrobe.wear(CORSAGE)
			lines.append({"speaker": speaker, "text": "And you need a corsage! Paper flowers and a bit of bandana. Hold out your wrist.", "mood": "happy"})
			lines.append({"speaker": "", "text": "Received a Paper Corsage."})
	if lines.is_empty():
		return false
	await box.say(lines)
	return true


## Hands [param festival]'s delivery to the camp: the things go, the quest's
## step is done.
func _deliver(festival: Dictionary, speaker: String, lines: Array[Dictionary]) -> void:
	var items: Dictionary = festival.deliver.items
	for id: String in items:
		Inventory.remove(id, int(items[id]))
	if not QuestLog.is_unlocked(festival.ready):
		QuestLog.unlocks.append(festival.ready)
		QuestLog.changed.emit()
	for text: String in festival.deliver.lines:
		lines.append({"speaker": speaker, "text": text, "mood": "happy"})
	var giver := QuestLog.get_character(QuestLog.get_quest(festival.quest).giver) if QuestLog.get_quest(festival.quest) else null
	lines.append({"speaker": "", "text": "Delivered for %s. %s will want to hear about it." % [festival.name, giver.display_name if giver else "Whoever sent you"]})
	changed.emit()


## The host's part: what they say, what you bring, any choice, the reward.
func _host(box: DialogueBox, festival: Dictionary, speaker: String, player: Node = null) -> void:
	var lines: Array[Dictionary] = []
	for text: String in festival.lines:
		lines.append({"speaker": speaker, "text": text, "mood": "happy"})
	if not is_ready(festival):
		for text: String in festival.get("ask_lines", []):
			lines.append({"speaker": speaker, "text": text})
		var quest := QuestLog.get_quest(festival.get("quest", ""))
		if quest and not QuestLog.active.has(quest.id) and not QuestLog.is_completed(quest.id):
			var giver := QuestLog.get_character(quest.giver)
			lines.append({"speaker": "", "text": "%s needs \"%s\" first: ask %s." % [festival.name, quest.title, giver.display_name if giver else quest.giver]})
		await box.say(lines)
		return
	if festival.has("sets") and not QuestLog.is_unlocked(festival.sets):
		QuestLog.unlocks.append(festival.sets)
		QuestLog.changed.emit()
	if festival.has("ready_item") and Wardrobe.is_wearable(festival.ready_item) and not Wardrobe.is_worn(festival.ready_item):
		# formal wear is required: into the gown, hiking boots and all
		Wardrobe.wear(festival.ready_item)
		lines.append({"speaker": "", "text": "You change into the %s." % ItemDB.get_item(festival.ready_item).display_name})
	for text: String in festival.get("done_lines", []):
		lines.append({"speaker": speaker, "text": text, "mood": "happy"})
	await box.say(lines)
	lines = []
	if festival.id == "megatron":
		await _light_megatron(box, player, lines)
	elif festival.has("dance"):
		var partners: Array[String] = []
		var names: Array[String] = []
		for role: String in CampCrews.ROLES:
			var id := "hsc_%s_%s" % [festival.camp, role]
			partners.append(id)
			names.append(_who(id))
		names.append("Dance with everyone")
		var pick := await box.choose(festival.dance, names, speaker)
		if pick >= 0 and pick < partners.size():
			lines.append({"speaker": names[pick], "text": "Me? Oh, all right. Mind my boots, they've done fourteen miles today.", "mood": "happy"})
			lines.append({"speaker": "", "text": "You slow-dance with %s on the dirt by the dining tent while the washtub bass thumps along." % names[pick]})
		else:
			lines.append({"speaker": "", "text": "You dance with everyone at once, in a circle, in hiking boots. It counts."})
	elif festival.has("stars"):
		var pick := await box.choose(festival.stars, ["Saturn", "Jupiter", "The Milky Way"], speaker)
		lines.append({"speaker": speaker, "text": festival.star_lines[maxi(pick, 0)], "mood": "happy"})
	elif festival.has("serve") and _court(player) != null:
		# the final on the real court: you and a guest against the crew
		var court: VolleyballCourt = _court(player)
		await box.say([{"speaker": speaker, "text": "It's the final! You and a guest against the crew. First to the score takes it. Go get 'em!", "mood": "happy"}])
		box.visible = false
		var result := [false]
		court.game_finished.connect(func(won: bool, _games: int) -> void: result[0] = won, CONNECT_ONE_SHOT)
		await court.play(player)
		box.visible = true
		if result[0]:
			lines.append({"speaker": "", "text": "The guests win the final! The whole beach cheers, and somebody falls in the lake on purpose."})
		else:
			lines.append({"speaker": "", "text": "The crew takes the final, just. Nobody on the sand dove harder than you did."})
	elif festival.has("serve"):
		var pick := await box.choose(festival.serve, ["The guests", "The crew"], speaker)
		if pick == 1:
			lines.append({"speaker": "", "text": "You join the crew. The cook bumps, the housekeeper sets, and you hit one over the rope net. Crew wins, 15 to 13."})
		else:
			lines.append({"speaker": "", "text": "You play for the guests. A long rally, one dive into the sand, and a serve the cook can't reach. Guests win, 15 to 12."})
	for text: String in festival.get("after_lines", []):
		lines.append({"speaker": _who(festival.host), "text": text, "mood": "happy"})
	lines.append({"speaker": "", "text": _give(festival)})
	await box.say(lines)


## True if you've earned Cobble's torch for Megatron night.
static func has_torch() -> bool:
	return QuestLog.is_unlocked(LIGHTER)


## The end of Megatron night: he burns. With Cobble's torch, you light him
## (the player turns to him and reaches, and the dialogue steps aside while
## the flames climb); without it, Cobble does, and the narration says so.
## Adds the lines that follow to [param lines].
func _light_megatron(box: DialogueBox, player: Node, lines: Array[Dictionary]) -> void:
	var cobble := _who(COBBLE)
	if not has_torch():
		_burn()
		lines.append({"speaker": "", "text": "When the parade's done, Cobble from the trail crew steps up with a torch, the same as every year. The whole camp counts down from ten, and he touches it to Megatron's feet."})
		lines.append({"speaker": cobble, "text": "Fourteen years. One of these Falls I'll find somebody to hand this to.", "mood": "happy"})
		return
	await box.say([
		{"speaker": cobble, "text": "Hold the cocoa! Before he goes up. This year somebody else has the match.", "mood": "happy"},
		{"speaker": "", "text": "Cobble pushes through the crowd with a torch: a lodgepole stick wrapped in an old wool sock and dipped in bacon grease from the kitchen. He lights it off a lantern and puts it in your hand."},
		{"speaker": "", "text": "Megatron stands on the sand by the pool. The crew has the river buckets lined up, and the granite around him is wetted down."},
		{"speaker": cobble, "text": "Twelve cans and a bottle. A deal's a deal. Feet first, so he goes up slow.", "mood": "happy"},
	])
	var pick := await box.choose("Megatron waits, eleven feet of cardboard and pie tins. The whole camp is watching you.",
		["Light his feet", "Wait for the countdown"], cobble)
	QuestLog.mark_event(LIT_BY_YOU)
	_burn()
	if player is Player and is_instance_valid(player) and player.is_inside_tree():
		_reach_for_megatron(player as Player)
		box.visible = false
		await get_tree().create_timer(IGNITE_WATCH).timeout
		box.visible = true
	if pick == 1:
		lines.append({"speaker": "", "text": "\"Ten! Nine! Eight!\" Forty people and one mule count down. On \"one!\" you touch the torch to his cardboard feet."})
	else:
		lines.append({"speaker": "", "text": "You don't wait for anybody. You touch the torch to his cardboard feet, and somebody yells \"HEY, the countdown!\" and then everybody laughs."})
	lines.append({"speaker": "", "text": "The flame catches the packing tape first, then the boxes. It climbs his legs, his belly, the pie-tin eyes, and Megatron goes up all at once, a bear of fire against the dark of the canyon, sparks riding up over the White Cascade."})
	lines.append({"speaker": cobble, "text": "Ha! Look at him go! Now the toast. One sip each, crew first, and you're crew.", "mood": "laugh"})
	lines.append({"speaker": "", "text": "The whiskey goes around. Cobble raises the bottle to the fire and doesn't say anything, and nobody needs him to."})


## Megatron catches: the party counts as had (so the camp's dressing puts
## him on fire, CampFestivalSite.state_for), and his flames start climbing.
func _burn() -> void:
	attended["megatron"] = GameClock.year
	lit_ticks = Time.get_ticks_msec()
	changed.emit()


## Turns [param player] toward Megatron and has them reach out with the torch.
func _reach_for_megatron(player: Player) -> void:
	var site := player.get_tree().root.find_child("CampFestivalSite", true, false) as Node2D
	if site:
		var away := site.global_position - player.global_position
		player.facing = Vector2i(signi(roundi(away.x)), 0) if absf(away.x) > absf(away.y) else Vector2i(0, signi(roundi(away.y)))
		if player.facing == Vector2i.ZERO:
			player.facing = Vector2i.UP
	player.pose("reach", 1.2)


func save_data() -> Dictionary:
	return {"attended": attended, "cages_used": cages_used}


func load_data(data: Dictionary) -> void:
	attended = {}
	var saved: Dictionary = data.get("attended", {})
	for key in saved:
		attended[str(key)] = int(saved[key])
	cages_used = {}
	var used: Dictionary = data.get("cages_used", {})
	for key in used:
		cages_used[str(key)] = int(used[key])
	changed.emit()
