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
##   feet tall made of the summer's mule-string boxes. Bring the camp five
##   flattened boxes (any camp's cook or housekeeper has one a day for you)
##   and he gets his head.
## Each camp's crew is dressed for it (CampFestivalField) and has something
## to say that day (camp_talk). Wilderness rules hold: no fire, no amplified
## music, everything packs out on the mules.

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
## you come, and what they give (items, and friendship points).
const FESTIVALS := [
	{"id": "wildflower_walk", "name": "The Wildflower Walk", "season": 0, "day": 12, "hours": [9, 13],
		"host": "enid_michael",
		"lines": [
			"You came! Good. We walk slowly and we look closely. That's the whole of it.",
			"See the miner's lettuce, the leaf wrapped right round the stem? The forty-niners ate it against scurvy. Taste one.",
			"And that's a shooting star, nodding over the wet ground. Every flower here had a name before mine, remember.",
		],
		"reward": {"spring_greens": 2, "yerba_buena_tea": 2, "pine_nuts": 1}, "points": 100},
	{"id": "fourth_of_july", "name": "The Fourth at Camp Curry", "season": 1, "day": 4, "hours": [17, 22],
		"host": "jennie_curry",
		"lines": [
			"Happy Fourth! Supper's on the long tables tonight, and everyone eats.",
			"Stay till nine. When David calls up to Glacier Point, the whole camp goes quiet for the Firefall.",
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
## id in HighSierraCamps); the host is its manager. "needs" is what you
## bring (item ids, any one of them, "needs_count" of it), "ask_lines" what
## the host says when you haven't got it, "done_lines" when you hand it
## over; "crew" are lines for the rest of the crew that day, by role.
## "dance" (prom), "serve" (the Beach Party) and "stars" (Space Camp) add a
## choice before the reward.
const CAMP_FESTIVALS := [
	{"id": "sunrise_prom", "name": "Sunrise Prom", "camp": "sunrise", "season": 1, "day": 14, "hours": [18, 21],
		"host": "hsc_sunrise_manager",
		"lines": [
			"Welcome to Sunrise Prom! The theme is \"A Night Under the Actual Stars.\"",
			"Formal wear is required. Formal wear is whatever you carried up the trail.",
		],
		"needs": ["paper_corsage"], "needs_count": 1,
		"ask_lines": ["You can't come to prom without a corsage! See the housekeeper, she's making them by the dining tent."],
		"done_lines": [
			"Oh, look at that corsage. Paper, of course. We don't pick the meadow, we just try to dress like it.",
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
		"reward": {"tinfoil_crown": 1, "chocolate_bar": 2, "wildflower_honey_cake": 1}, "points": 100},
	{"id": "beach_party", "name": "The Merced Lake Beach Party", "camp": "merced_lake", "season": 1, "day": 21, "hours": [16, 20],
		"host": "hsc_merced_lake_manager",
		"lines": [
			"Surf's up! Well, the lake's flat. Welcome to the Merced Lake Beach Party anyway!",
			"Grass skirts from the packers, sunglasses from the lost and found, and the volleyball final at six: crew against guests.",
		],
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
		"stars": "What will you find first?",
		"star_lines": [
			"There, the Big Dipper, low over Fletcher Peak. Follow the two end stars up and you've found the North Star. Mission accomplished.",
			"The Milky Way, right down the middle, from Scorpius to Cassiopeia. At ten thousand feet you can see the dust lanes in it.",
			"A satellite! Steady light, no blinking, crossing the whole sky in about four minutes. Wave at it. Everybody does.",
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
			"He's only missing his head. Bring me five flattened boxes and we'll finish him before the parade.",
		],
		"needs": ["flattened_box"], "needs_count": 5, "needs_label": "Flattened boxes",
		"ask_lines": ["Any camp's cook or housekeeper will have a flattened box for you, one a day. Five makes a head."],
		"done_lines": [
			"Five boxes! Up the ladder they go. And the pie tins for eyes... there. Megatron is complete.",
			"Megatron is the only bear allowed in the dining tent. He's also the only one who's never tried.",
			"Now the parade, once round camp by lantern, pot lids for the band. Then cocoa, and everybody signs him.",
			"Tomorrow he gets flattened and rides out on the string. Pack it in, pack it out. Even gods.",
		],
		"crew": {
			"cook": ["Pie tins for the eyes. Those were last night's pies. You're welcome."],
			"housekeeper": ["I've been saving boxes since June. Megatron has a whole leg that used to be toilet paper."],
		},
		"reward": {"megatron_ear": 1, "chocolate_bar": 2, "bread_pudding": 1}, "points": 100},
]
## Megatron's head: flattened boxes, a day's worth from each crew member who
## has one.
const BOX := "flattened_box"
const CORSAGE := "paper_corsage"
const BOX_GIVERS := ["cook", "housekeeper"]
const BOX_LINES := [
	"Megatron's going to need a head. Here, a flattened box off this morning's string. Take it to Glen Aulin.",
	"This one held forty pounds of oatmeal. Now it's going to be part of a bear. Take it up to Glen Aulin.",
	"Flattened it myself. Megatron gets the best boxes. Glen Aulin's the place, the night before we close.",
]

## Festival id -> the year you last went (talked with its host on the day).
var attended: Dictionary = {}
## Crew member id -> the date ("y-s-d") they last gave you a box.
var boxes_given: Dictionary = {}


func _ready() -> void:
	add_to_group("persist")
	GameClock.day_started.connect(_on_day_started.unbind(3))


func start_new_game() -> void:
	attended = {}
	boxes_given = {}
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
	var where := host.home_now(QuestLog.is_completed) if host else ""
	return "%s to %s%s" % [_hour_text(festival.hours[0]), _hour_text(festival.hours[1]), ", at %s" % where if where != "" else ""]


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
	var festival := today()
	if festival.is_empty():
		return
	# after the night's page, so the morning note isn't lost under it
	await get_tree().create_timer(4.0).timeout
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


## True while Megatron still wants boxes this year: the camps are open and
## his night isn't over, you haven't brought them, and you've fewer than he
## needs.
func wants_boxes() -> bool:
	var megatron := get_festival("megatron")
	if not _camp_built(megatron.camp) or not HighSierraCamps.is_open() or went_this_year("megatron"):
		return false
	var past: bool = GameClock.season > megatron.season or (GameClock.season == megatron.season \
		and (GameClock.day > megatron.day or (GameClock.day == megatron.day and GameClock.hour >= megatron.hours[1])))
	return not past and Inventory.count(BOX) < int(megatron.needs_count)


## True if camp crew member [param character_id] has festival business with
## you now (camp_talk says it).
func has_camp_talk(character_id: String) -> bool:
	var crew := crew_of(character_id)
	if crew.is_empty():
		return false
	if crew[1] in BOX_GIVERS and wants_boxes() and boxes_given.get(character_id, "") != _date_key():
		return true
	var festival := camp_today(crew[0])
	if festival.is_empty():
		return false
	if crew[1] == "manager":
		return is_on() and not went_this_year(festival.id)
	return festival.get("crew", {}).has(crew[1])


## What camp crew member [param character_id] has for you today: a box for
## Megatron, their festival lines, or (the manager, while it's on) the
## festival itself. Returns false if they had nothing.
## [param player] lets the Beach Party's final be played on the court.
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
		await _host(box, festival, speaker, player)
		return true
	if not festival.is_empty() and festival.get("crew", {}).has(role):
		var said: Array = festival.crew[role]
		lines.append({"speaker": speaker, "text": said[GameClock.day % said.size()], "mood": "happy"})
		if festival.id == "sunrise_prom" and role == "housekeeper" and Inventory.count(CORSAGE) == 0 \
				and not went_this_year(festival.id):
			Inventory.add(CORSAGE, 1)
			lines.append({"speaker": speaker, "text": "And you need a corsage! Paper flowers and a bit of bandana. Hold out your wrist.", "mood": "happy"})
			lines.append({"speaker": "", "text": "Received a Paper Corsage."})
	if role in BOX_GIVERS and wants_boxes() and boxes_given.get(character_id, "") != _date_key():
		boxes_given[character_id] = _date_key()
		Inventory.add(BOX, 1)
		lines.append({"speaker": speaker, "text": BOX_LINES[hash(character_id + _date_key()) % BOX_LINES.size()]})
		lines.append({"speaker": "", "text": "Received a Flattened Box. Megatron needs %d (%s %d, at Glen Aulin)." % [
			int(get_festival("megatron").needs_count), GameClock.SEASON_NAMES[get_festival("megatron").season], get_festival("megatron").day]})
	if lines.is_empty():
		return false
	await box.say(lines)
	return true


## The host's part: what they say, what you bring, any choice, the reward.
func _host(box: DialogueBox, festival: Dictionary, speaker: String, player: Node = null) -> void:
	var lines: Array[Dictionary] = []
	for text: String in festival.lines:
		lines.append({"speaker": speaker, "text": text, "mood": "happy"})
	var needs: Array = festival.get("needs", [])
	if not needs.is_empty():
		var want := int(festival.get("needs_count", 1))
		var have := ""
		for id: String in needs:
			if Inventory.count(id) >= want:
				have = id
				break
		if have == "":
			for text: String in festival.ask_lines:
				lines.append({"speaker": speaker, "text": text})
			if want > 1:
				lines.append({"speaker": "", "text": "%s: %d of %d." % [festival.get("needs_label", needs[0]), Inventory.count(needs[0]), want]})
			await box.say(lines)
			return
		Inventory.remove(have, want)
		for text: String in festival.get("done_lines", []):
			lines.append({"speaker": speaker, "text": text, "mood": "happy"})
	await box.say(lines)
	lines = []
	if festival.has("dance"):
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
		var pick := await box.choose(festival.stars, ["The North Star", "The Milky Way", "A satellite"], speaker)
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


func save_data() -> Dictionary:
	return {"attended": attended, "boxes_given": boxes_given}


func load_data(data: Dictionary) -> void:
	attended = {}
	var saved: Dictionary = data.get("attended", {})
	for key in saved:
		attended[str(key)] = int(saved[key])
	boxes_given = {}
	var given: Dictionary = data.get("boxes_given", {})
	for key in given:
		boxes_given[str(key)] = str(given[key])
	changed.emit()
