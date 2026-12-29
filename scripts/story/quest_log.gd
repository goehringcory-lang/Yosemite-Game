extends Node
## Tracks every quest's progress and runs conversations with quest givers.
##
## Conversations are returned as an Array of lines, each a Dictionary with
## "speaker" (a display name, or "" for a narrator line) and "text". The NPC
## hands them to a DialogueBox. Keeping the logic here makes it testable.
##
## To add a quest: create a QuestData resource in res://data/quests/ and add
## it to QUESTS below. To add a person: a CharacterData in res://data/characters/,
## added to CHARACTERS.

signal changed
signal quest_started(quest: QuestData)
signal quest_completed(quest: QuestData)
## Sent on a first ascent of a route.
signal ticked(route_id: String)

const QUESTS: Array[QuestData] = [
	# Right after the first climb, Clark sends you to find the stacked-shut
	# cave behind the Ahwahnee (the trunk's first mystery, StoryTree.TRUNK).
	# First in the list, so the main line points at him before Dick Leonard.
	preload("res://data/quests/clark_cave.tres"),
	preload("res://data/quests/leonard_belay.tres"),
	preload("res://data/quests/tabuce_acorns.tres"),
	preload("res://data/quests/tabuce_chuckah.tres"),
	# The full storyline (see STORY.md, "Quest chains")
	preload("res://data/quests/clark_register.tres"),
	preload("res://data/quests/shop_guidebook.tres"),
	preload("res://data/quests/shop_outfit.tres"),
	preload("res://data/quests/shop_puffy.tres"),
	preload("res://data/quests/partner_apron.tres"),
	preload("res://data/quests/lamon_orchard.tres"),
	preload("res://data/quests/tenaya_ahwahnee.tres"),
	preload("res://data/quests/degnan_bread.tres"),
	preload("res://data/quests/curry_starter.tres"),
	preload("res://data/quests/mccauley_firefall.tres"),
	preload("res://data/quests/enid_leave_some.tres"),
	preload("res://data/quests/hodges_patrol.tres"),
	# The camera (Photos): offered before his other stories, and the
	# portfolio is unhurried, so it never holds them up.
	preload("res://data/quests/ansel_brownie.tres"),
	preload("res://data/quests/ansel_portfolio.tres"),
	preload("res://data/quests/ansel_monolith.tres"),
	preload("res://data/quests/eichorn_apron.tres"),
	preload("res://data/quests/eichorn_spires.tres"),
	preload("res://data/quests/anderson_half_dome.tres"),
	preload("res://data/quests/robbins_clean.tres"),
	preload("res://data/quests/lucy_basket.tres"),
	preload("res://data/quests/salathe_steel.tres"),
	preload("res://data/quests/johnson_astroman.tres"),
	preload("res://data/quests/robbins_roof.tres"),
	# The first summer is the high country's: Muir takes anyone who has been
	# up the Spire, so Cathedral Peak, the Lyell ice and the camps' rounds
	# come before the Nose, which waits on the fall's acorns and is the last
	# tick in the book. (Either order still works: a player who climbs the
	# Nose first finds Muir as before.)
	preload("res://data/quests/muir_cathedral.tres"),
	preload("res://data/quests/muir_glacier.tres"),
	# The Guardian's Rounds (GuardianRounds): a page from each High Sierra
	# Camp, which the cave waits on.
	preload("res://data/quests/clark_guardian_rounds.tres"),
	preload("res://data/quests/harding_summit.tres"),
	preload("res://data/quests/bethel_trade.tres"),
	preload("res://data/quests/lebrado_villages.tres"),
	# More side stories, one or two per chapter
	preload("res://data/quests/wren_apron.tres"),
	preload("res://data/quests/lamon_winter.tres"),
	preload("res://data/quests/robbins_eyebolt.tres"),
	preload("res://data/quests/anderson_summit.tres"),
	preload("res://data/quests/bestor_arches.tres"),
	preload("res://data/quests/johnson_solo.tres"),
	preload("res://data/quests/ansel_high_country.tres"),
	preload("res://data/quests/clark_last_page.tres"),
	# Side stories for the seasons, the hours, and the hubs past the Valley.
	# They go last so each giver's earlier quests are offered first.
	preload("res://data/quests/clark_big_trees.tres"),
	preload("res://data/quests/enid_dawn_chorus.tres"),
	preload("res://data/quests/hodges_bear_season.tres"),
	preload("res://data/quests/degnan_snowbound.tres"),
	preload("res://data/quests/muir_soda_springs.tres"),
	preload("res://data/quests/ahwahnee_chef_larder.tres"),
	preload("res://data/quests/wren_slackline.tres"),
	preload("res://data/quests/wren_lightning.tres"),
	# Wren's own story: the climbing school, her first client, and the Arches
	preload("res://data/quests/wren_reference.tres"),
	preload("res://data/quests/wren_first_client.tres"),
	preload("res://data/quests/wren_long_way.tres"),
	preload("res://data/quests/greg_first_rod.tres"),
	# The first night out, and Half Dome from the back (Backcountry).
	preload("res://data/quests/hodges_first_night.tres"),
	# The backpacking pack: camp anywhere, and Leave No Trace (Backpacking).
	preload("res://data/quests/hodges_pack_setup.tres"),
	preload("res://data/quests/anderson_cables.tres"),
	preload("res://data/quests/ansel_diving_board.tres"),
	preload("res://data/quests/muir_south_dome.tres"),
	preload("res://data/quests/kochakji_general_delivery.tres"),
	# The rest of Ansel's shot list (Photos), after his other stories.
	preload("res://data/quests/ansel_exhibition.tres"),
	# The press book (QuestData.press_line): plants for the naturalists and
	# rangers, beside the tick list. See Herbarium.
	preload("res://data/quests/enid_press.tres"),
	preload("res://data/quests/hodges_herbarium.tres"),
	# Joseph Grinnell's field log, up the life zones (Naturalist).
	preload("res://data/quests/grinnell_field_notes.tres"),
	preload("res://data/quests/hodges_canyon.tres"),
	preload("res://data/quests/clark_grove_sprigs.tres"),
	preload("res://data/quests/enid_rim.tres"),
	preload("res://data/quests/grinnell_life_zones.tres"),
	preload("res://data/quests/muir_cassiope.tres"),
	preload("res://data/quests/enid_above_trees.tres"),
	preload("res://data/quests/grinnell_century.tres"),
	preload("res://data/quests/enid_full_press.tres"),
	# Seasonal festivity and natural-event quests, one per season.
	preload("res://data/quests/enid_spring_moonbow.tres"),
	preload("res://data/quests/curry_summer_firefall.tres"),
	preload("res://data/quests/lamon_fall_meadow.tres"),
	preload("res://data/quests/ansel_winter_horsetail.tres"),
	# Search and rescue from Camp 4 (Rescues). After the press book, so
	# Hodges offers her press quests before this one.
	preload("res://data/quests/hodges_rescue_team.tres"),
	preload("res://data/quests/jo_first_call.tres"),
	# The finale: it needs the last page written and the press book full.
	preload("res://data/quests/lost_guardian.tres"),
	# The trunk's own beats: Clark has you ask after the Guardian, then look
	# at the gap under the Royal Arches (StoryTree.TRUNK). After his other
	# stories and the finale, so they never stand in front of one, and unhurried, so they
	# don't hold one up either.
	preload("res://data/quests/clark_asking_after.tres"),
	preload("res://data/quests/clark_under_arches.tres"),
	# The Guardian's Year (QuestData.guardian_line): after the finale, one arc
	# of stewardship a season, each leaving the map changed. See Stewardship.
	preload("res://data/quests/anderson_mist_steps.tres"),
	preload("res://data/quests/enid_cooks_meadow.tres"),
	preload("res://data/quests/clark_grove_fire.tres"),
	preload("res://data/quests/hodges_bear_boxes.tres"),
	preload("res://data/quests/clark_guardian_year.tres"),
	# The Outer Keepers: seasonal and natural-event stories in Wawona, Glacier Point, and El Portal.
	preload("res://data/quests/hill_painters_light.tres"),
	preload("res://data/quests/hill_last_canvas.tres"),
	preload("res://data/quests/matthes_reading_ice.tres"),
	preload("res://data/quests/matthes_glacial_erratic.tres"),
	preload("res://data/quests/bellamy_first_bloom.tres"),
	preload("res://data/quests/bellamy_winter_train.tres"),
	# Hetch Hetchy: Muir's lost valley, seen from Kolana Overlook at dusk.
	preload("res://data/quests/muir_valley_under_water.tres"),
	# The meadow below Cathedral Lakes: sheep damage mended, then watched
	# coming back over the seasons after (Restoration).
	preload("res://data/quests/muir_hoofed_locusts.tres"),
	preload("res://data/quests/muir_sod_and_sedge.tres"),
	preload("res://data/quests/enid_meadow_remembers.tres"),
	# The High Sierra Camps (HighSierraStory): five canvas camps a day's walk
	# apart out of Tuolumne, one story each, in any order, then Jennie Curry's
	# loop of all five.
	preload("res://data/quests/kochakji_camp_mail.tres"),
	preload("res://data/quests/curry_marys_lake.tres"),
	preload("res://data/quests/ansel_sunrise.tres"),
	preload("res://data/quests/hodges_patrol_log.tres"),
	preload("res://data/quests/matthes_highest_camp.tres"),
	preload("res://data/quests/curry_six_days.tres"),
	# Into the wilderness, past the trailheads: Ansel's plate box comes up to
	# Glen Aulin on the mule string for the riddles at the back of his list,
	# then his John Muir Trail book; Ranger Hodges's permit for the whole of
	# the trail in the park, Happy Isles to Donohue Pass (ThroughHike).
	preload("res://data/quests/ansel_high_trip.tres"),
	preload("res://data/quests/ansel_muir_trail.tres"),
	preload("res://data/quests/hodges_through_hike.tres"),
	# Hodges's summer line on the Army's tree blazes (Blazes)
	preload("res://data/quests/hodges_blaze_government.tres"),
	preload("res://data/quests/hodges_blaze_sheep.tres"),
	preload("res://data/quests/hodges_blaze_gap.tres"),
	# Badger Pass: Marit Solberg's cross-country class, which earns your skis
	# for the Eagle chair (SkiArea).
	preload("res://data/quests/solberg_kick_and_glide.tres"),
	# Then Nic Fiore, who ran the Yosemite ski school from 1947, sends you
	# down the green run: "where do the beginners ski?"
	preload("res://data/quests/fiore_beginners.tres"),
	# ...and on to his ski test, whose skis open the high country in winter
	# (SkiTouring).
	preload("res://data/quests/fiore_linked_turns.tres"),
	preload("res://data/quests/fiore_slow_zone.tres"),
	preload("res://data/quests/fiore_ski_test.tres"),
	preload("res://data/quests/fiore_high_snow.tres"),
	# A prank between camp crews (SignRaid), after the camp mail.
	preload("res://data/quests/kochakji_sign_raid.tres"),
	# The camps' festivals (Festivals.CAMP_FESTIVALS): each needs something
	# fetched from the Valley first, by someone there who knows where it is.
	preload("res://data/quests/marchand_prom_gown.tres"),
	preload("res://data/quests/greg_beach_ball.tres"),
	preload("res://data/quests/reyes_space_scope.tres"),
	preload("res://data/quests/kessler_megatron_cardboard.tres"),
	# Cobble at Glen Aulin: twelve cans and a bottle, and you light Megatron
	preload("res://data/quests/cobble_megatron_match.tres"),
	# Up the gear ladder, where it was thin. John Salathé and the Lost
	# Arrow: the spire from Yosemite Point after Hard Steel, then the five
	# days in the chimney once Astroman has made a wall climber of you.
	preload("res://data/quests/salathe_lost_arrow.tres"),
	preload("res://data/quests/salathe_five_days.tres"),
	# François Matthes and the living ice, after Muir's glacier: Muir's stake
	# line on the Maclure (ice axe and crampons), then the old ice's work at
	# Tioga Pass, Gaylor Lakes and Mono Pass (QuestSights).
	preload("res://data/quests/matthes_inch_a_day.tres"),
	preload("res://data/quests/matthes_little_ice_age.tres"),
	# The summer High Sierra: three trips into the country the Tioga Road
	# opens, each with a night out, each paying toward the Nose's food.
	# Michael Kochakji's dead letter and the 1883 wagon road to the Tioga
	# mines; John Muir's walk down the Grand Canyon of the Tuolumne to the
	# dam; Greg's high lakes and Joseph Grinnell's frogs (QuestSights).
	preload("res://data/quests/kochakji_dead_letter.tres"),
	preload("res://data/quests/kochakji_wagon_road.tres"),
	preload("res://data/quests/muir_tuolumne_canyon.tres"),
	preload("res://data/quests/greg_high_lakes.tres"),
	preload("res://data/quests/grinnell_silent_shore.tres"),
	# Tie Sing's kitchen (TieSingKitchen): the Survey's cook at Ostrander
	# Lake, cooking well far from any road. Summer, while the camps are open.
	preload("res://data/quests/tie_sing_survey_cook.tres"),
	preload("res://data/quests/tie_sing_bread.tres"),
	preload("res://data/quests/tie_sing_white_linen.tres"),
	preload("res://data/quests/dara_star_party.tres"),
	preload("res://data/quests/dara_dark_sky.tres"),
	# Tina's Bike Share (Bikes): a bike ridden over to the Village's rack, and
	# three strays to bring in, for a bike of your own.
	preload("res://data/quests/tina_borrowed_wheels.tres"),
	preload("res://data/quests/tina_strays.tres"),
	# Late-game climbing ladder & unvisited park areas: Warren Harding and Dot
	# Pemberton at El Capitan Meadow (5.12a), Dick Leonard across North Dome and
	# Eagle Peak (5.9), and François Matthes along Tenaya Canyon and Tenaya Lake.
	preload("res://data/quests/harding_scope_check.tres"),
	preload("res://data/quests/leonard_north_rim.tres"),
	preload("res://data/quests/matthes_tenaya_polish.tres"),
	# Year two and after (docs/QUESTS.md "After the story"): winter and spring
	# work once the Guardian is found, the yearly ones coming round again.
	preload("res://data/quests/hodges_snow_course.tres"),
	preload("res://data/quests/matthes_snowmelt.tres"),
	preload("res://data/quests/lamon_grafting.tres"),
	preload("res://data/quests/lamon_apple_harvest.tres"),
	preload("res://data/quests/jo_cold_water.tres"),
	preload("res://data/quests/solberg_ostrander_tour.tres"),
	preload("res://data/quests/fiore_black_run.tres"),
	preload("res://data/quests/degnan_midwinter.tres"),
	preload("res://data/quests/clark_teach_someone.tres"),
	preload("res://data/quests/clark_first_walk.tres"),
	# The Tuolumne winter rangers, once Nic Fiore's cross-country skis get
	# you over the snow to them.
	preload("res://data/quests/pilewski_snow_survey.tres"),
	preload("res://data/quests/pilewski_hut_to_hut.tres"),
]

const CHARACTERS: Array[CharacterData] = [
	preload("res://data/characters/dick_leonard.tres"),
	preload("res://data/characters/maggie_howard.tres"),
	preload("res://data/characters/galen_clark.tres"),
	preload("res://data/characters/james_lamon.tres"),
	preload("res://data/characters/tenaya.tres"),
	preload("res://data/characters/bridget_degnan.tres"),
	preload("res://data/characters/jules_eichorn.tres"),
	preload("res://data/characters/bestor_robinson.tres"),
	preload("res://data/characters/jennie_curry.tres"),
	preload("res://data/characters/james_mccauley.tres"),
	preload("res://data/characters/enid_michael.tres"),
	preload("res://data/characters/clare_hodges.tres"),
	preload("res://data/characters/ansel_adams.tres"),
	preload("res://data/characters/lucy_telles.tres"),
	preload("res://data/characters/maria_lebrado.tres"),
	preload("res://data/characters/george_anderson.tres"),
	preload("res://data/characters/royal_robbins.tres"),
	preload("res://data/characters/john_salathe.tres"),
	preload("res://data/characters/warren_harding.tres"),
	preload("res://data/characters/beverly_johnson.tres"),
	preload("res://data/characters/john_muir.tres"),
	preload("res://data/characters/carrie_bethel.tres"),
	preload("res://data/characters/thomas_hill.tres"),
	preload("res://data/characters/francois_matthes.tres"),
	preload("res://data/characters/tie_sing.tres"),
	preload("res://data/characters/joseph_grinnell.tres"),
	preload("res://data/characters/nic_fiore.tres"),
]

## Invented staff (CharacterData.staff): the Mountain Shop's two, the
## Ahwahnee's head chef, Greg, Curry Village's fishing guide, and Jo
## Tolliver, who runs the Camp 4 rescue site (Rescues), with Mateo Reyes,
## who keeps its cache, Michael Kochakji at the Tuolumne Meadows post
## office, and Tina, who runs the Bike Share. They give quests (and Wren partners on climbs, and
## Greg trades flies), but they aren't in the Register's cast above. The clerk's id is the shop's
## talk_target, so talking at the counter reaches them.
const STAFF: Array[CharacterData] = [
	preload("res://data/characters/staff/mountain_shop_clerk.tres"),
	preload("res://data/characters/staff/wren_alvarez.tres"),
	preload("res://data/characters/staff/ahwahnee_chef.tres"),
	preload("res://data/characters/staff/greg.tres"),
	preload("res://data/characters/staff/jo_tolliver.tres"),
	preload("res://data/characters/staff/mateo_reyes.tres"),
	preload("res://data/characters/staff/michael_kochakji.tres"),
	preload("res://data/characters/staff/arthur_bellamy.tres"),
	preload("res://data/characters/staff/marit_solberg.tres"),
	preload("res://data/characters/staff/cobble.tres"),
	preload("res://data/characters/staff/dara_whitlow.tres"),
	preload("res://data/characters/staff/tina.tres"),
]

## Real people who work in the park now (CharacterData.works_here_today): the
## Tuolumne Meadows winter rangers (WinterRangers). They give quests, but they
## aren't history, so not in the Register, and not invented, so not staff: the
## game makes up no hearts or private talk for them.
const RANGERS: Array[CharacterData] = [
	preload("res://data/characters/rangers/laura_pilewski.tres"),
	preload("res://data/characters/rangers/rob_pilewski.tres"),
]

## People met once, on one quest (a "talk" step's target), like the lost Pacific
## Crest Trail hiker Michael Kochakji sends you to. They aren't in the cast: no
## hearts, no Register page, no everyday talk (get_character doesn't find them).
const ONE_OFF: Array[CharacterData] = [
	preload("res://data/characters/hikers/switchback.tres"),
	preload("res://data/characters/hikers/scope_regular.tres"),
]

## What the player can write on the Register's last page, after The Last Page.
## "choice" is the menu option, "entry" what goes in the book, "reply" Clark's
## answer.
const LAST_PAGE_QUEST := "clark_last_page"
## Clark's first mystery, just after the first climb: find the stacked-shut
## cave behind the Ahwahnee, hear what's said of it, and try to get in.
const CAVE_QUEST := "clark_cave"
## The finale, which Clark offers once the last page is written and the press
## book is full (see GuardianMirror for how it ends).
const FINALE_QUEST := "lost_guardian"
## Set when the player looks in the mirror in the Guardian's cave.
const GUARDIAN_FOUND := "guardian_found"
const FINAL_ENTRIES: Array[Dictionary] = [
	{"choice": "Write down every voice you heard",
		"entry": "Many people looked after this valley, and they didn't all agree. I wrote down what they told me.",
		"reply": "Many hands, and not one of them mine alone. Good."},
	{"choice": "Write a thank-you",
		"entry": "Thank you to everyone who shared a story, and to everyone who chose not to.",
		"reply": "Saying thanks is a fine way to end a book. Most of mine forgot to."},
	{"choice": "List the climbs, route by route",
		"entry": "Firefall Slab to the Lyell Glacier. Every pitch was somebody's gift: a rope, a rack, a meal, a story.",
		"reply": "A tick list. Muir would call it a hymn."},
	{"choice": "Leave it blank",
		"entry": "",
		"reply": "Another blank page. Some things are better kept than written."},
]

## What Galen Clark says as he hands the finished Register back.
const EPILOGUE := [
	"When the State gave me this job, I thought a guardian was a man who stood at the gate and kept count. I was wrong about that, as about a good many things.",
	"Keep the book with you. And when you read it, start at the front.",
]

## The line after the last page: the Register is done, the mystery isn't.
const AFTER_EPILOGUE := "The Guardian's Register is finished, with your page at the back. But the Valley's Guardian is still missing, and the press book's old labels still say \"Collected for the Guardian of Yosemite.\""

## What Galen Clark says once the Register is finished.
const AFTER_LAST_PAGE := [
	"The book's yours now. I read it some evenings, the parts that aren't mine especially.",
	"The Valley keeps going. So should you: there's always someone new on the trail with a story.",
]

## What he says once the lost Guardian is found.
const AFTER_FINALE := [
	"Guardian. It suits you better than it ever suited me.",
	"There's work in every season, and someone in each one who could use your hands.",
]
## The Guardian's Year ends with Clark's quest of that name.
const GUARDIAN_YEAR_QUEST := "clark_guardian_year"

## Quest id -> index of the current step. Missing = not started.
var active: Dictionary = {}
var completed: Array[String] = []
var climbed: Array[String] = []
var unlocks: Array[String] = []
## Index into FINAL_ENTRIES once the player has written the last page, or -1.
var final_entry := -1
## Story beats already heard, as "<character id>:<quest id>" (see
## CharacterData.story_beats).
var heard_beats: Array[String] = []

var _quests_by_id: Dictionary = {}
var _characters_by_id: Dictionary = {}

## Quest id -> the game year it was last finished, for the yearly ones.
var done_year: Dictionary = {}
## True while [signal quest_completed] is for a yearly quest done again, so
## what's only given once (homestead things) stays quiet.
var just_repeated := false

func _ready() -> void:
	add_to_group("persist")
	for quest: QuestData in QUESTS:
		_quests_by_id[quest.id] = quest
	for character: CharacterData in CHARACTERS + STAFF + RANGERS:
		_characters_by_id[character.id] = character


func start_new_game() -> void:
	done_year = {}
	just_repeated = false
	active = {}
	completed = []
	climbed = []
	unlocks = []
	final_entry = -1
	heard_beats = []
	changed.emit()


func get_quest(id: String) -> QuestData:
	return _quests_by_id.get(id)


func get_character(id: String) -> CharacterData:
	return _characters_by_id.get(id)


func is_completed(quest_id: String) -> bool:
	return quest_id in completed


func is_unlocked(ability: String) -> bool:
	return ability in unlocks


## Records that the player witnessed a natural event or milestone [param ability]
## in the world. Returns true the first time, and shows [param note] on the HUD
## if provided.
func mark_event(ability: String, note := "") -> bool:
	if is_unlocked(ability):
		return false
	unlocks.append(ability)
	if note != "" and is_inside_tree():
		get_tree().call_group("hud", "show_message", note)
	changed.emit()
	return true


func has_climbed(route_id: String) -> bool:
	return route_id in climbed


## Ticks a route in the guidebook. Returns true the first time.
func record_climb(route_id: String) -> bool:
	if has_climbed(route_id):
		return false
	climbed.append(route_id)
	changed.emit()
	ticked.emit(route_id)
	return true


## What to tell the player right after a first ascent: the tick, and which
## quests that climb finished (their givers hand over the reward when you
## talk to them).
func tick_report(route_id: String) -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	var route_name := route_id.capitalize()
	for route in Guidebook.routes():
		if route.id == route_id:
			route_name = route.display_name
	var grade := ""
	var hardest := Guidebook.hardest_tick()
	for route in Guidebook.routes():
		if route.id == route_id:
			grade = " (%s)" % (Guidebook.yds_label(route.grade) if Guidebook.yds(route.grade) > 0.0 else route.grade)
			if hardest == route and Guidebook.yds(route.grade) > 0.0:
				grade += ", your hardest grade yet,"
	lines.append({"speaker": "", "text": "Ticked! %s%s goes in your tick list (%d of %d routes in the guidebook)." % [
		route_name, grade, Guidebook.ticked_count(), Guidebook.routes().size()]})
	for quest: QuestData in QUESTS:
		var step := current_step(quest)
		if step.get("type") == "climbed" and step.route == route_id and quest.steps.back() == step:
			var giver := get_character(quest.giver)
			lines.append({"speaker": "", "text": "%s is waiting to hear about it. Tell %s how it went to finish \"%s\"." % [
				giver.display_name if giver else quest.giver, giver.display_name if giver else "them", quest.title]})
	return lines


func has_guidebook() -> bool:
	return is_unlocked(Guidebook.ABILITY)


## The current step of the main storyline: {"quest", "objective"}, or {}.
func main_objective() -> Dictionary:
	for quest: QuestData in QUESTS:
		if quest.main_line and active.has(quest.id):
			var objective := objective_text(quest)
			# On the Nose in the fall with the high country still to do: the
			# road up there shuts soon.
			if quest.id == "harding_summit" and GameClock.season == GameClock.Season.FALL and Park.is_open("tioga_road") \
					and HIGH_COUNTRY_QUESTS.any(func(id: String) -> bool: return not is_completed(id)):
				objective += " (The Tioga Road to the high country closes on Fall %d.)" % TIOGA_CLOSES_DAY
			return {"quest": quest, "objective": objective}
	# Between quests: point at the next person on the main line.
	# One that's only given in another season (the Guardian's Rounds, in
	# summer) gives way to the next that can be done now, and is named only
	# if nothing else is left.
	var later := {}
	for quest: QuestData in QUESTS:
		if not quest.main_line or is_completed(quest.id):
			continue
		if quest.id == FINALE_QUEST and final_entry < 0:
			continue # write the last page first
		var unmet := Array(quest.requires).filter(func(r: String) -> bool: return not is_completed(r))
		if not unmet.is_empty() and unmet.all(func(r: String) -> bool: return not get_quest(r).main_line):
			var titles := PackedStringArray()
			for r: String in unmet:
				# Name the quest the player can act on now, not one that is
				# itself waiting on another (Maria Lebrado waits on Tenaya).
				var side := _first_open(get_quest(r))
				var side_giver := get_character(side.giver)
				var title := "%s from %s" % [side.title, side_giver.display_name if side_giver else side.giver]
				if side.id == "tabuce_acorns" and not active.has(side.id) and GameClock.season != GameClock.Season.FALL:
					title += " (the oaks drop acorns in fall)"
				titles.append(title)
			if quest.id == LAST_PAGE_QUEST:
				return {"quest": quest, "objective": "Before the last page, hear everyone out: %s" % ", ".join(titles)}
			if quest.id == FINALE_QUEST:
				# Whatever the cave still waits on: the press book, the camps.
				return {"quest": quest, "objective": "The cave under the Royal Arches won't let you in yet. Clark thinks the answer is with %s" % titles[0]}
			var next_giver := get_character(quest.giver)
			return {"quest": quest, "objective": "Before %s will take you on, finish %s" % [
				next_giver.display_name if next_giver else quest.giver, ", ".join(titles)]}
		if unmet.is_empty() and not offered_now(quest):
			if later.is_empty():
				later = {"quest": quest, "objective": "In %s, talk to %s" % [_seasons_text(quest), _who_and_where(quest.giver)]}
			continue
		if unmet.is_empty():
			var objective := "Talk to %s" % _who_and_where(quest.giver)
			# Muir waits up in Tuolumne, and the Tioga Road shuts for winter.
			if quest.id == "muir_cathedral" and not Park.is_open("tioga_road"):
				objective += ". " + snowed_in_text()
			elif quest.id == "muir_cathedral" and GameClock.season == GameClock.Season.FALL:
				objective += ". Go soon: the Tioga Road closes for winter on Fall %d." % TIOGA_CLOSES_DAY
			elif quest.id == GuardianRounds.QUEST:
				objective += GuardianRounds.closing_warning()
			return {"quest": quest, "objective": objective}
	return later


## Whether [param quest]'s giver would hand it over today: its seasons, and
## for a camp story (QuestData.camps_open), the camps open (its own camp,
## when it names one: QuestData.camp).
func offered_now(quest: QuestData) -> bool:
	return quest.is_offered_in(GameClock.season) and (not quest.camps_open or HighSierraCamps.is_open(quest.camp))


## The seasons [param quest] is given in, as words ("summer", "spring or fall").
static func _seasons_text(quest: QuestData) -> String:
	if quest.camps_open:
		return "summer or early fall"
	var names := PackedStringArray()
	for season in 4:
		if quest.is_offered_in(season):
			names.append(GameClock.SEASON_NAMES[season].to_lower())
	return " or ".join(names)


## The day of fall the Tioga Road closes (Park.SEASONAL).
const TIOGA_CLOSES_DAY := 23
## Main-line and press-book quests that need the high country.
const HIGH_COUNTRY_QUESTS := ["muir_cathedral", "muir_glacier", "muir_cassiope", GuardianRounds.QUEST, "enid_above_trees", "grinnell_century"]


## True while the snow has shut the Tioga Road and the story is waiting on
## the high country: Muir would take you (the Spire is climbed), his quests
## aren't done, and nothing on the main line can be done down here instead.
func snowed_in() -> bool:
	if Park.is_open("tioga_road") or not Array(get_quest("muir_cathedral").requires).all(is_completed):
		return false
	if not HIGH_COUNTRY_QUESTS.any(func(id: String) -> bool: return not is_completed(id)):
		return false
	var next: QuestData = main_objective().get("quest")
	return next == null or next.id in HIGH_COUNTRY_QUESTS or next.id in [LAST_PAGE_QUEST, FINALE_QUEST]


## What the Quests card says while the story is snowed in: when the road
## opens, what you can do in the meantime, and the tent.
func snowed_in_text() -> String:
	var text := "The Tioga Road is %s. It reopens on Summer 1" % (
			"still closed by snow" if GameClock.season == GameClock.Season.SPRING else "closed for winter")
	var nights := Park.nights_until_open("tioga_road")
	if nights > 0:
		text += ", %d night%s from now" % [nights, "" if nights == 1 else "s"]
	text += "."
	var meanwhile := things_to_do_now(3)
	if not meanwhile.is_empty():
		text += " Meanwhile: %s." % ", ".join(meanwhile)
	if SkiTouring.can_ski():
		text += " Or go up now on your cross-country skis."
	text += " Or sleep through to the thaw in your cabin."
	return text


## Up to [param limit] stories someone would start with you today, as
## "Title from Name": the side stories and press-book quests not held up by
## anything, for the weeks the main line is waiting on the snow.
func things_to_do_now(limit := 3) -> PackedStringArray:
	var out := PackedStringArray()
	for quest: QuestData in QUESTS:
		if out.size() >= limit:
			break
		if quest.main_line or active.has(quest.id) or is_completed(quest.id):
			continue
		if available_from(quest.giver) != quest:
			continue
		var giver := get_character(quest.giver)
		out.append("%s from %s" % [quest.title, giver.display_name if giver else quest.giver])
	return out


## The press book's next step, shown beside the main story: {"quest",
## "objective"}, or {} before the press and once the book's quests are done.
func press_objective() -> Dictionary:
	for quest: QuestData in QUESTS:
		if quest.press_line and active.has(quest.id):
			return {"quest": quest, "objective": objective_text(quest)}
	for quest: QuestData in QUESTS:
		if not quest.press_line or is_completed(quest.id):
			continue
		var unmet := Array(quest.requires).filter(func(r: String) -> bool: return not is_completed(r))
		if unmet.is_empty():
			return {"quest": quest, "objective": "Talk to %s" % _who_and_where(quest.giver)}
		# Waiting on the tick list (a road or a mentor further up the ladder).
		if unmet.all(func(r: String) -> bool: return not get_quest(r).press_line):
			var gate := _first_open(get_quest(unmet[0]))
			return {"quest": quest, "objective": "%s has plants to ask for once you've finished %s" % [
				_who_and_where(quest.giver), gate.title]}
	return {}


## The Guardian's Year's next step, once the lost Guardian is found:
## {"quest", "objective"}, or {} before the finale and once the year's done.
## Between arcs it names the next season's work and who has it.
func guardian_objective() -> Dictionary:
	if not is_completed(FINALE_QUEST):
		return {}
	for quest: QuestData in QUESTS:
		if quest.guardian_line and active.has(quest.id):
			return {"quest": quest, "objective": objective_text(quest)}
	var next: QuestData = null
	var wait := 99
	for quest: QuestData in QUESTS:
		# (after the first year, the arcs that come round again)
		if not quest.guardian_line or (is_completed(quest.id) and not quest.yearly) or not Array(quest.requires).all(is_completed):
			continue
		var seasons := _seasons_until(quest)
		if seasons < wait:
			next = quest
			wait = seasons
	if next == null:
		return {}
	if wait == 0:
		return {"quest": next, "objective": "%s %s" % ["Visit" if Memorials.is_gone(next.giver) else "Talk to", _who_and_where(next.giver)]}
	var season: String = GameClock.SEASON_NAMES[(GameClock.season + wait) % 4]
	if Memorials.is_gone(next.giver):
		return {"quest": next, "objective": "Come %s, there's work to take up at %s" % [season.to_lower(), _who_and_where(next.giver)]}
	return {"quest": next, "objective": "Come %s, %s has work for you" % [season.to_lower(), _who_and_where(next.giver)]}


## Seasons until [param quest] is offered: 0 if it is now, or 99 if never.
func _seasons_until(quest: QuestData) -> int:
	var done := int(done_year.get(quest.id, 1)) if is_completed(quest.id) else 0
	for wait in 8:
		var year := GameClock.year + (GameClock.season + wait) / 4
		if quest.is_offered_in((GameClock.season + wait) % 4) and year > done:
			return wait
	return 99


## "Enid Michael (Museum garden)": a person and where they are now.
func _who_and_where(character_id: String) -> String:
	var character := get_character(character_id)
	if character == null:
		return character_id
	if Memorials.is_gone(character_id):
		return "the grave of %s (%s)" % [character.display_name, Memorials.near(character_id)]
	var home := character.home_now(is_completed)
	# Their day can take them off that spot (Routines): say where they are
	# this hour too, so the card never sends you to an empty gate.
	var away := "" if character.at_early_home(is_completed) else Routines.away_text(character_id)
	if home != "" and away != "":
		return "%s (%s; %s)" % [character.display_name, home, away]
	return "%s (%s)" % [character.display_name, home] if home != "" else character.display_name


## The first quest in [param quest]'s chain of requirements that the player
## hasn't finished, which is the one they can start or are already doing.
func _first_open(quest: QuestData) -> QuestData:
	for r: String in quest.requires:
		if not is_completed(r):
			return _first_open(get_quest(r))
	return quest


## True once The Last Page is done and the player hasn't written their entry.
func final_entry_pending() -> bool:
	return is_completed(LAST_PAGE_QUEST) and final_entry < 0


## Writes the player's last page (an index into FINAL_ENTRIES) and returns
## the epilogue lines. The game carries on afterwards: the season turns.
func write_final_entry(index: int) -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	if not final_entry_pending() or index < 0 or index >= FINAL_ENTRIES.size():
		return lines
	final_entry = index
	var choice: Dictionary = FINAL_ENTRIES[index]
	var clark := get_character("galen_clark")
	if choice.entry != "":
		lines.append({"speaker": "", "text": "You write: \"%s\"" % choice.entry})
	else:
		lines.append({"speaker": "", "text": "You close the book and leave the last page blank."})
	var clark_name := clark.display_name if clark else "Galen Clark"
	lines.append({"speaker": clark_name, "text": choice.reply})
	# Clark leafs back through what the player gathered.
	var pages := RegisterPages.written()
	var hands := {}
	for page: Dictionary in pages:
		hands[page.by] = true
	var leafing := "Clark turns back through the book: %d pages, in %d hands." % [pages.size(), hands.size()]
	if not pages.is_empty() and pages[0].by == "Tenaya":
		leafing += " Tenaya's page is still at the front, where Clark put it."
	lines.append({"speaker": "", "text": leafing})
	_add_lines(lines, clark_name, EPILOGUE)
	lines.append({"speaker": "", "text": "The season turns. Looking after the Valley doesn't end, and it was never one person's job."})
	lines.append({"speaker": "", "text": AFTER_EPILOGUE})
	# Point the way to what the cave still waits on, so the end of the book
	# isn't a dead end.
	var finale := get_quest(FINALE_QUEST)
	if finale:
		for id: String in finale.requires:
			if id == LAST_PAGE_QUEST or is_completed(id):
				continue
			var waiting := _first_open(get_quest(id))
			lines.append({"speaker": "", "text": "Still waiting: %s, from %s." % [waiting.title, _who_and_where(waiting.giver)]})
	changed.emit()
	return lines


## Called when the player looks in the mirror in the Guardian's cave: marks
## the Guardian found and finishes the finale there and then, with Clark
## speaking (he's standing behind you). Returns his lines, the Register page
## and the reward; [] unless the finale is under way.
func find_guardian() -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	var quest := get_quest(FINALE_QUEST)
	if not active.has(FINALE_QUEST) or current_step(quest).get("ability") != GUARDIAN_FOUND:
		return lines
	if not is_unlocked(GUARDIAN_FOUND):
		unlocks.append(GUARDIAN_FOUND)
	var clark := get_character(quest.giver)
	_add_lines(lines, clark.display_name if clark else quest.giver, current_step(quest).get("done", []))
	_advance(quest, lines)
	return lines


## True when a yearly quest (QuestData.yearly) done in an earlier year is
## there to be taken on again.
func comes_round(quest: QuestData) -> bool:
	return quest.yearly and is_completed(quest.id) and not active.has(quest.id) \
			and GameClock.year > int(done_year.get(quest.id, 1))


## The next quest this person would offer, or null. New stories come first,
## then the yearly work that's come round again.
func available_from(character_id: String) -> QuestData:
	var found := _available(character_id, false)
	return found if found else _available(character_id, true)


func _available(character_id: String, again: bool) -> QuestData:
	for quest: QuestData in QUESTS:
		if quest.giver != character_id or active.has(quest.id):
			continue
		if comes_round(quest) != again or (is_completed(quest.id) and not again):
			continue
		if quest.id == FINALE_QUEST and final_entry < 0:
			continue # Clark hands you the last page to write first
		if quest.id in StoryTree.BEFORE_LAST_PAGE and is_completed(LAST_PAGE_QUEST):
			continue # the trunk's beats on the way; past the last page they'd be stale
		if Array(quest.requires).all(is_completed) and offered_now(quest):
			return quest
	return null


## What to show over this person's head: "!" when they have a new quest for
## you or a quest has sent you to them, "?" when you can finish a quest of
## theirs by talking to them, and "" otherwise.
func marker_for(character_id: String) -> String:
	for quest: QuestData in QUESTS:
		if not active.has(quest.id):
			continue
		var step := current_step(quest)
		if step.get("type") == "talk" and step.get("target") == character_id:
			return "!"
		if quest.giver == character_id and step.get("type") != "talk" and is_step_done(step):
			return "?"
	return "!" if available_from(character_id) else ""


## A quest this person would offer if it were the right season, or null.
func waiting_for_season(character_id: String) -> QuestData:
	for quest: QuestData in QUESTS:
		if quest.giver != character_id or active.has(quest.id) or is_completed(quest.id):
			continue
		if Array(quest.requires).all(is_completed) and not offered_now(quest):
			return quest
	return null


## What this person says about a quest of theirs that's waiting on a side
## story (QuestData.waiting_on), or "". Only once the main line has caught up,
## so nobody nags about it early; a main-line quest the player is on, or can
## start now, can be named any time (Dick Leonard waits for you to see Clark
## about the cave first, though Wren has already sent you to him).
func waiting_hint(character_id: String) -> String:
	for quest: QuestData in QUESTS:
		if quest.giver != character_id or quest.waiting_on.is_empty() or active.has(quest.id) or is_completed(quest.id):
			continue
		var main_done := Array(quest.requires).all(func(id: String) -> bool:
			return is_completed(id) or not get_quest(id).main_line)
		for id: String in quest.waiting_on:
			if is_completed(id):
				continue
			var waited := get_quest(id)
			var under_way := waited != null and waited.main_line \
					and (active.has(id) or Array(waited.requires).all(is_completed))
			if main_done or under_way:
				return quest.waiting_on[id]
			break
	return ""


func current_step(quest: QuestData) -> Dictionary:
	if not active.has(quest.id):
		return {}
	return quest.steps[active[quest.id]]


## The items a "have" step takes: its "item", then any it also takes in its
## place ("or"), as Beverly Johnson takes the whitebark pine nuts you can
## gather in Tuolumne as well as the pinyon nuts traded over the crest.
static func have_items(step: Dictionary) -> Array[String]:
	var ids: Array[String] = [str(step.get("item", ""))]
	for id in step.get("or", []):
		ids.append(str(id))
	return ids


## How many of what a "have" step asks for you're carrying.
static func have_count(step: Dictionary) -> int:
	var total := 0
	for id in have_items(step):
		total += Inventory.count(id)
	return total


## Takes what a "have" step asks for out of the pack: its own item first.
static func take_have(step: Dictionary) -> void:
	var left := int(step.get("count", 1))
	for id in have_items(step):
		var amount := mini(left, Inventory.count(id))
		if amount > 0:
			Inventory.remove(id, amount)
			left -= amount


func is_step_done(step: Dictionary) -> bool:
	match step.get("type", ""):
		"have":
			return have_count(step) >= int(step.get("count", 1))
		"have_food":
			return FoodDB.carried_energy() >= int(step.energy)
		"pay":
			return Barter.can_afford(int(step.energy), _buyer(step)) if step.has("shop") else Barter.can_afford_food(int(step.energy))
		"chuckah":
			return Granary.chuckahs_built >= int(step.get("count", 1))
		"stored":
			return Granary.acorns >= int(step.count)
		"made":
			return Recipes.times_made.get(step.recipe, 0) >= int(step.get("count", 1))
		"climbed":
			return has_climbed(step.route)
		"talk":
			return false # only finished by talking to the target
		"return":
			return true # finished as soon as you talk to the giver again
		"time":
			return GameClock.hour_in_range(int(step.from), int(step.to))
		"pressed":
			return Herbarium.has_all(step.get("plants", [])) and Herbarium.count(step.get("hub", "")) >= int(step.get("count", 0)) \
					and Naturalist.pressed_extras_done(step)
		"unlocked":
			return is_unlocked(step.ability)
		"logged":
			return Naturalist.logged_step_done(step)
		"work":
			return Stewardship.count(step.task) >= int(step.get("count", 1))
		"restored":
			return Restoration.has_reached(str(step.site), str(step.stage))
		"photographed":
			return _photo_progress(step) >= int(step.get("count", 0)) \
					and step.get("shots", []).all(func(id: String) -> bool: return Photos.is_listed(id))
	push_error("Unknown quest step type: %s" % step.get("type", ""))
	return false


## How many shot-list pictures count toward a "photographed" step: the whole
## list, or one group of it when the step names a "group".
func _photo_progress(step: Dictionary) -> int:
	if step.has("group"):
		return Photos.listed_in(str(step.group))
	return Photos.listed_count()


## One line per active quest, for the quest list: "Title: objective".
func objectives() -> PackedStringArray:
	var result := PackedStringArray()
	for quest: QuestData in QUESTS:
		if active.has(quest.id):
			result.append("%s%s: %s" % ["* " if quest.main_line or quest.press_line else "", quest.title, objective_text(quest)])
	return result


## The person who gave [param quest], for "Tell ...": by name, or their grave
## once they've passed away.
func _giver_text(quest: QuestData) -> String:
	var giver := get_character(quest.giver)
	var who := giver.display_name if giver else quest.giver
	return "it at the grave of %s" % who if Memorials.is_gone(quest.giver) else who


## The quest's current objective. A climb that's already ticked says who to
## tell, since the quest finishes when you report it.
func objective_text(quest: QuestData) -> String:
	var text := _objective_text(quest)
	# down off the rim for the winter (CharacterData.winters_at_early_home)
	var mccauley := get_character("james_mccauley")
	if "McCauley" in text and mccauley != null and mccauley.at_early_home(is_completed) and not Memorials.is_gone(mccauley.id):
		text = text.replace("at Glacier Point", "at Curry Village").replace("on Glacier Point", "at Curry Village")
	return text


func _objective_text(quest: QuestData) -> String:
	var step := current_step(quest)
	if step.get("type") == "climbed" and is_step_done(step):
		return "Ticked! Tell %s" % _giver_text(quest)
	if step.get("type") == "unlocked" and step.get("ability") == ThroughHike.DONE and ThroughHike.started():
		return "%s. %s" % [step.get("objective", ""), ThroughHike.progress_text()]
	if step.get("type") == "pressed":
		return step.get("objective", "") + _pressed_progress(step)
	if step.get("type") == "logged":
		return step.get("objective", "") + Naturalist.logged_progress(step)
	if step.get("type") == "photographed":
		if is_step_done(step):
			return "%s (done). Show %s" % [step.get("objective", ""), _giver_text(quest)]
		if step.has("shots") and int(step.get("count", 0)) == 0:
			var shots: Array = step.shots
			return "%s (%d of %d)" % [step.get("objective", ""), shots.filter(func(id: String) -> bool: return Photos.is_listed(id)).size(), shots.size()]
		return "%s (%d of %d)" % [step.get("objective", ""), _photo_progress(step), int(step.get("count", 0))]
	if step.get("type") == "unlocked" and Blazes.is_blaze_ability(str(step.get("ability", ""))):
		return step.get("objective", "") + Blazes.progress_text(str(step.ability))
	if step.get("ability") == WinterHuts.ALL:
		if is_step_done(step):
			return "%s (done). Tell %s" % [step.get("objective", ""), _giver_text(quest)]
		return step.get("objective", "") + WinterHuts.progress_text()
	if step.get("ability") == GuardianRounds.WALKED:
		return step.get("objective", "") + GuardianRounds.progress_text()
	if step.get("type") == "unlocked" and not QuestSights.round_sights(str(step.get("ability", ""))).is_empty():
		# a round of things to see: how many so far, then who to tell
		if is_step_done(step):
			return "%s (done). Tell %s" % [step.get("objective", ""), _giver_text(quest)]
		return step.get("objective", "") + QuestSights.progress_text(str(step.ability))
	if step.get("type") == "restored":
		var site := str(step.get("site", ""))
		if Restoration.has_reached(site, str(step.get("stage", ""))):
			return "%s (it has). Tell %s" % [step.get("objective", ""), _giver_text(quest)]
		var next := Restoration.next_stage_text(site)
		return "%s (now: %s%s)" % [step.get("objective", ""), Restoration.stage_name(site).to_lower(), "; next change by " + next if next != "" else ""]
	if step.get("type") == "work":
		# a run of work steps goes on to the next one without a talk between
		var work := Stewardship.next_work_step(quest)
		if work.is_empty():
			return "All done. Tell %s" % _giver_text(quest)
		return "%s (%d of %d done)" % [work.get("objective", ""), Stewardship.count(work.task), int(work.get("count", 1))]
	return step.get("objective", "")


## " (2 of 3 pressed)" for a press-book step, or " Show <giver>" once it's done.
func _pressed_progress(step: Dictionary) -> String:
	if is_step_done(step):
		return " (all pressed)"
	var parts := PackedStringArray()
	var plants: Array = step.get("plants", [])
	if not plants.is_empty():
		var missing := PackedStringArray()
		for id: String in plants:
			if not Herbarium.has(id):
				missing.append(Herbarium.get_plant(id).get("name", id))
		if not missing.is_empty():
			parts.append("still to find: %s" % ", ".join(missing))
	var need := int(step.get("count", 0))
	var got := Herbarium.count(step.get("hub", ""))
	if need > 0 and got < need:
		parts.append("%d of %d pressed" % [got, need])
	parts.append_array(Naturalist.pressed_extras_progress(step))
	return " (%s)" % "; ".join(parts) if not parts.is_empty() else ""


## Runs a conversation with [param character_id], updating quests along the
## way, and returns the lines to show. [param places] are where they're
## standing (their spot or timetable stop, and the region), for small talk.
## With nothing else to say, the lines are everyday talk (SmallTalk, marked
## "everyday"), or none while a heart scene waits (HeartScenes).
## For someone who has passed away this is a visit to their stone
## (Gravestone): their quests go on, but nobody dead says anything.
func talk_to(character_id: String, speaker_name := "", places := PackedStringArray()) -> Array[Dictionary]:
	var lines := _talk_to(character_id, speaker_name, places)
	return Memorials.quiet(lines, character_id if Memorials.is_gone(character_id) else "")


func _talk_to(character_id: String, speaker_name: String, places: PackedStringArray) -> Array[Dictionary]:
	var character := get_character(character_id)
	var speaker := speaker_name if speaker_name != "" else (character.display_name if character else character_id)
	var lines: Array[Dictionary] = []

	# Someone else's quest sent the player here.
	for quest: QuestData in QUESTS:
		var step := current_step(quest)
		if step.get("type") == "talk" and step.get("target") == character_id:
			_add_lines(lines, speaker, step.get("done", []))
			_advance(quest, lines)

	# This person's own quests, in progress. Someone can carry a side story
	# and a main-line quest at the same time.
	var had_own := false
	var finished_now := false
	for quest: QuestData in QUESTS:
		if quest.giver != character_id or not active.has(quest.id):
			continue
		# A press-book quest takes days of walking, so it doesn't hold up
		# the giver's other stories.
		# Nor does work that has come round again (it is already completed).
		had_own = had_own or not (quest.press_line or quest.unhurried or is_completed(quest.id))
		var progressed := false
		while active.has(quest.id):
			var step := current_step(quest)
			if step.get("type") == "talk" or not is_step_done(step):
				break
			if step.get("type") == "have" and step.get("consume", false):
				take_have(step)
			if step.get("type") == "pay":
				var paid := Barter.pay(int(step.energy), _buyer(step)) if step.has("shop") else Barter.pay_food(int(step.energy))
				lines.append({"speaker": "", "text": "You hand over %s." % Barter.describe(paid)})
			_add_lines(lines, speaker, step.get("done", []))
			_advance(quest, lines)
			progressed = true
		finished_now = finished_now or not active.has(quest.id)
		if not progressed and active.has(quest.id):
			_add_lines(lines, speaker, [current_step(quest).get("reminder", "")])

	# A new quest from this person, next time you talk. A side story in
	# progress never holds up the main line, but otherwise one at a time
	# (an unhurried one, like a press-book quest, holds nothing up).
	var offer := available_from(character_id)
	if finished_now or (had_own and not (offer and (offer.main_line or offer.press_line))):
		return lines
	if offer:
		var again := is_completed(offer.id)
		_add_lines(lines, speaker, offer.again_intro if again and not offer.again_intro.is_empty() else offer.intro)
		_start_afresh(offer)
		active[offer.id] = 0
		for ability: String in offer.start_unlocks:
			if not is_unlocked(ability):
				unlocks.append(ability)
				var got := "Received the %s." % ability.replace("_", " ")
				if ability == Herbarium.ABILITY:
					got += " The press book is in your journal (P). Walk up to a plant to press a sprig."
				if ability == Bikes.ABILITY:
					got = "You're signed up for the Bike Share. Take a blue bike from the rack, and leave it at any Bike Share rack when you're done."
				if ability == Photos.ABILITY:
					got += " Raise it with %s (RB on a gamepad), move the frame over what you want, and press the shutter." % Settings.key_label(Settings.key_for("camera"))
				lines.append({"speaker": "", "text": got})
		var handed := _give_step_rewards({"items": offer.start_items})
		if handed != "":
			lines.append({"speaker": "", "text": handed})
		lines.append({"speaker": "", "text": "New quest: %s. %s" % [offer.title, current_step(offer).get("objective", "")]})
		quest_started.emit(offer)
		changed.emit()
		return lines

	# At a gravestone there's no news and no small talk.
	if Memorials.is_gone(character_id):
		return lines

	# With nothing of the story to say, a waiting heart scene comes before
	# "come back in winter" and Clark's talk of the book, or it would never play.
	if lines.is_empty() and HeartScenes.ready_for(character_id) > 0:
		return lines

	# A quest that's ready but for the season: say when to come back.
	var seasonal: QuestData = waiting_for_season(character_id) if lines.is_empty() else null
	if seasonal and not seasonal.out_of_season.is_empty():
		_add_lines(lines, speaker, seasonal.out_of_season)
		Calendar.waiting_quest(seasonal)
		# and what can be done meanwhile (Clark's Rounds wait for summer,
		# but the last page waits on people you can go and see now)
		var meanwhile := waiting_hint(character_id)
		if meanwhile != "":
			_add_lines(lines, speaker, [meanwhile])
	# After the last page, Clark talks about the book you wrote, not the job.
	elif lines.is_empty() and character_id == "galen_clark" and final_entry >= 0:
		_add_lines(lines, speaker, AFTER_FINALE if is_completed(FINALE_QUEST) else AFTER_LAST_PAGE)
	elif lines.is_empty() and character:
		# News of the main line first, once; then their usual lines.
		var beat := character.latest_beat(is_completed, heard_beats)
		if not beat.is_empty() and not beat.key in heard_beats:
			heard_beats.append(beat.key)
			_add_lines(lines, speaker, beat.lines)
			# that was the news, so they won't bring up what you did as well
			Friendship.hear_news(character_id)
			return lines
		# A quest held up by a side story: say who to go and see.
		var waiting := waiting_hint(character_id)
		if waiting != "":
			_add_lines(lines, speaker, [waiting])
			return lines
		lines.append_array(SmallTalk.talk(character, speaker, places))
	return lines


## Clears what a quest asks to be done anew: its work spots, if it has come
## round again, and whatever its "fresh" steps want seen or done from now.
func _start_afresh(quest: QuestData) -> void:
	for step: Dictionary in quest.steps:
		if step.get("type") == "work" and is_completed(quest.id):
			Stewardship.forget(str(step.task))
		if step.get("fresh", false):
			var ability := str(step.ability)
			unlocks.erase(ability)
			for sight: Dictionary in QuestSights.round_sights(ability):
				unlocks.erase(str(sight.event))


func _advance(quest: QuestData, lines: Array[Dictionary]) -> void:
	var finished: Dictionary = quest.steps[active[quest.id]]
	var gift := _give_step_rewards(finished)
	if gift != "":
		lines.append({"speaker": "", "text": gift})
	var next: int = active[quest.id] + 1
	if next < quest.steps.size():
		active[quest.id] = next
		lines.append({"speaker": "", "text": "Next: %s" % quest.steps[next].get("objective", "")})
		changed.emit()
		return
	active.erase(quest.id)
	just_repeated = is_completed(quest.id)
	if not just_repeated:
		completed.append(quest.id)
	done_year[quest.id] = GameClock.year
	var giver := get_character(quest.giver)
	var outro := quest.again_outro if just_repeated and not quest.again_outro.is_empty() else quest.outro
	_add_lines(lines, giver.display_name if giver else quest.giver, outro)
	if just_repeated:
		lines.append({"speaker": "", "text": _give_again(quest)})
	else:
		# The story goes in the Register, with its note on what's history.
		lines.append_array(RegisterPages.on_completed(quest.id))
		lines.append({"speaker": "", "text": _give_rewards(quest)})
	quest_completed.emit(quest)
	changed.emit()


## Gifts a step hands over when it's done ("unlock", "gear", "items",
## "recipes"), after taking back what it asks for ("take"). Returns a line
## describing them, or "".
func _give_step_rewards(step: Dictionary) -> String:
	var got := PackedStringArray()
	var gave := PackedStringArray()
	var taken: Dictionary = step.get("take", {})
	for id: String in taken:
		var amount := mini(int(taken[id]), Inventory.count(id))
		if amount > 0:
			Inventory.remove(id, amount)
			var item := ItemDB.get_item(id)
			gave.append(ItemDB.count_name(amount, item.display_name if item else id))
	var ability: String = step.get("unlock", "")
	if ability != "" and not is_unlocked(ability):
		unlocks.append(ability)
		got.append("the %s" % ability.replace("_", " "))
	var gear: Dictionary = step.get("gear", {})
	for id: String in gear:
		var amount := int(gear[id])
		Gear.add(id, amount)
		var gear_name := Gear.get_gear(id).display_name
		got.append(gear_name if amount == 1 else ItemDB.count_name(amount, gear_name))
	var items: Dictionary = step.get("items", {})
	for id: String in items:
		Inventory.add(id, int(items[id]))
		var item := ItemDB.get_item(id)
		got.append(ItemDB.count_name(int(items[id]), item.display_name if item else id))
	for id: String in step.get("recipes", []):
		if not Recipes.knows(id):
			Recipes.learn(id)
			got.append("recipe: %s" % Recipes.get_recipe(id).display_name)
	var said := "You hand over %s." % ", ".join(gave) if not gave.is_empty() else ""
	if not got.is_empty():
		said += (" " if said != "" else "") + "Received %s." % ", ".join(got)
	return said


## A yearly quest done again: only its repeat gift.
func _give_again(quest: QuestData) -> String:
	var got := PackedStringArray()
	for id: String in quest.again_items:
		var amount := int(quest.again_items[id])
		Inventory.add(id, amount)
		var item := ItemDB.get_item(id)
		got.append(ItemDB.count_name(amount, item.display_name if item else id))
	var text := "Done for another year: %s." % quest.title
	if not got.is_empty():
		text += " Received %s." % ", ".join(got)
	return text


## Hands out the rewards and returns a "Quest complete" line describing them.
func _give_rewards(quest: QuestData) -> String:
	var got := PackedStringArray()
	for id: String in quest.reward_gear:
		var amount := int(quest.reward_gear[id])
		Gear.add(id, amount)
		var name := Gear.get_gear(id).display_name
		got.append(name if amount == 1 else ItemDB.count_name(amount, name))
	for id: String in quest.reward_items:
		var amount := int(quest.reward_items[id])
		Inventory.add(id, amount)
		var item := ItemDB.get_item(id)
		got.append(ItemDB.count_name(amount, item.display_name if item else id))
	for id: String in quest.reward_recipes:
		Recipes.learn(id)
		got.append("recipe: %s" % Recipes.get_recipe(id).display_name)
	for ability: String in quest.reward_unlocks:
		if not is_unlocked(ability):
			unlocks.append(ability)
		# "hub:<id>" opens a locked part of the park, like a road to the high country.
		if ability.begins_with("hub:"):
			var hub_id := ability.trim_prefix("hub:")
			Park.unlock_hub(hub_id)
			got.append("the way to %s" % Park.get_hub(hub_id).display_name)
	var text := "Quest complete: %s!" % quest.title
	if not got.is_empty():
		text += " Received %s." % ", ".join(got)
	var camp := Camp.reward_line(quest.id)
	if camp != "":
		text += " " + camp
	# a step up from camper to local to resident, said once
	var settled := Camp.residency_news()
	if settled != "":
		text += " " + settled
	var perk := Perks.quest_perk_line(quest.id)
	if perk != "":
		text += " " + perk
	return text


func _add_lines(lines: Array[Dictionary], speaker: String, texts) -> void:
	for text: String in texts:
		if text != "":
			lines.append({"speaker": speaker, "text": text})


## The shop a "pay" step trades with (its "shop" key), or null.
func _buyer(step: Dictionary) -> ShopData:
	var path := "res://data/shops/%s.tres" % step.get("shop", "")
	return load(path) as ShopData if ResourceLoader.exists(path) else null


func save_data() -> Dictionary:
	return {"active": active, "completed": completed, "climbed": climbed, "unlocks": unlocks, "final_entry": final_entry, "heard_beats": heard_beats, "done_year": done_year}


func load_data(data: Dictionary) -> void:
	active = {}
	var saved: Dictionary = data.get("active", {})
	for id in saved:
		# A save from before a quest was rewritten can name a quest that's
		# gone, or a step past its last one: drop the one, and put the other
		# on its last step, so talking to anyone doesn't break.
		var quest := get_quest(str(id))
		if quest == null or quest.steps.is_empty():
			continue
		active[str(id)] = clampi(int(saved[id]), 0, quest.steps.size() - 1)
	completed.assign(data.get("completed", []))
	climbed.assign(data.get("climbed", []))
	unlocks.assign(data.get("unlocks", []))
	final_entry = int(data.get("final_entry", -1))
	heard_beats.assign(data.get("heard_beats", []))
	done_year = {}
	var years: Dictionary = data.get("done_year", {})
	for id in years:
		done_year[str(id)] = int(years[id])
	_migrate_cave_quest()
	changed.emit()


## A save from before Something Behind the Ahwahnee (CAVE_QUEST) that's
## already past it, asking after the Guardian or climbing beyond the Apron,
## counts it done, so Clark doesn't send an old hand off to discover a cave
## the story has long since talked about.
func _migrate_cave_quest() -> void:
	if is_completed(CAVE_QUEST) or active.has(CAVE_QUEST):
		return
	var past := ["leonard_belay", "eichorn_apron", "clark_asking_after", "clark_grove_sprigs", LAST_PAGE_QUEST, FINALE_QUEST]
	if past.any(func(id: String) -> bool: return is_completed(id) or active.has(id)):
		completed.append(CAVE_QUEST)
