class_name GuardianRounds
extends RefCounted
## The Guardian's Rounds: the main story's walk round the High Sierra Camps
## (STORY.md, "The Guardian's Rounds"). Hank Lyle's packers tell Galen Clark
## that someone walks the five camps out of Tuolumne most summers and leaves a
## page with each crew "for whoever comes walking after". Clark sends the
## player to fetch them (quest QUEST), and the finale in the cave waits on it.
##
## At each camp the manager (CampCrews, "hsc_<camp>_manager") hands over that
## camp's page, any day the camps are open, and has you write a line in the
## blank space at its foot. The page is an item (PAGES[camp].item) you can
## read in your pack. Once all five are in hand, WALKED is set and Clark takes
## them in. Each page is in a different hand, unsigned and undated: nobody
## wrote all five, and the line at the bottom of every one is now yours. That
## is the main story's reveal on a small scale, and nothing in it is magic.
##
## What you've picked up is kept as abilities ("rounds_page_<camp>"), so the
## save needs nothing of its own. No page, crew or line comes from a Native
## character, and no page claims anything for them.

const QUEST := "clark_guardian_rounds"
## Set once you're carrying all five pages: Clark's step waits on it.
const WALKED := "guardian_rounds_walked"

## The five camps in loop order from Tuolumne (HighSierraStory.FALLBACK),
## each with its page: the item, whose hand it's in, what it says, and what
## the manager says handing it over.
const PAGES := {
	"glen_aulin": {
		"item": "rounds_page_glen_aulin",
		"hand": "a big round hand in soft pencil, on the back of a camp menu",
		"text": "The ouzel was out on the rocks below White Cascade again this morning, bobbing, then walking straight in under the water after its breakfast. They say it sings all winter, when there's nobody here to hear it. The crew had letters from home at supper and read them out, all of them, even the weather. Somebody should see the mail gets through to them.",
		"hand_over": ["You're asking about the page? Then you've been talking to the packers.", "Someone leaves one with us most summers. We keep it in the office, in the cookie tin. The rule is you take it if you're the one who comes asking, and you write a line at the bottom first."],
	},
	"may_lake": {
		"item": "rounds_page_may_lake",
		"hand": "small, neat ink on a page torn from a school notebook",
		"text": "Hoffmann takes the first light before anything else up here, and the lake holds it upside down until the wind gets up. They say the mountain stands near the middle of the park. You could stand on top and see most of what there is to look after. I sat by the water till it went dark, just looking. Somebody ought to, every so often.",
		"hand_over": ["The page? It's been pinned over my desk since the snow went. I read it most mornings.", "Take it, it's meant to travel. Write your line first, at the bottom. Everyone who's carried it has."],
	},
	"sunrise": {
		"item": "rounds_page_sunrise",
		"hand": "a fast, slanting hand in blue ink, on a flattened sack-lunch bag",
		"text": "Out on the rock before the stove was lit. Long Meadow was white with frost, and the shadows came off it one tree at a time as the sun cleared the ridge. After breakfast, walk up to Cathedral Pass and the peak is right there, the one Muir climbed. Two climbers on it already, two dots. I hope they're down before the thunder.",
		"hand_over": ["That page came up the trail with someone at the start of the season and stayed. The cook uses it as a bookmark.", "Here. Put a line at the bottom before you go, that's the rule. Mind the coffee ring."],
	},
	"merced_lake": {
		"item": "rounds_page_merced_lake",
		"hand": "careful printed capitals in pencil, on a leaf from a field notebook",
		"text": "BEAR THROUGH CAMP LAST NIGHT. TOOK NOTHING: THE CREW KEEPS EVERY CRUMB LOCKED UP. JEFFREY PINE AND ASPEN DOWN HERE, THE LOWEST OF THE FIVE. THIS WATER GOES ON OVER NEVADA AND VERNAL AND DOWN TO HAPPY ISLES. FOLLOW IT AND I'D BE HOME BY SUPPER. NOT YET.",
		"hand_over": ["The page. Yes. It's in the office with the patrol log. Whoever leaves it never stays for supper.", "You're meant to have it, if you came asking. Write a line at the bottom, then it's yours to carry."],
	},
	"vogelsang": {
		"item": "rounds_page_vogelsang",
		"hand": "a shaky pencil, as if written with cold fingers, on the back of a weather card",
		"text": "Ice on the wash basin again. Pikas shouting in the talus, and a nutcracker burying whitebark seeds it will mostly remember where it put. Fletcher Peak over the tents. The highest of the five. The ice up the canyons is smaller than the old-timers say it was. Somebody ought to keep an eye on it. Somebody ought to keep an eye on all of it.",
		"hand_over": ["The page is under a rock on my desk, or the wind would have it in Fletcher Creek by now.", "Write a line at the bottom. Then take it down to whoever sent you. This one's always the last one people come for."],
	},
}

## The camps in loop order.
const ORDER := ["glen_aulin", "may_lake", "sunrise", "merced_lake", "vogelsang"]

## A manager's working day (CampCrews.DAYS.manager): first stop at 6:30,
## turned in at 21:30. Outside it there's nobody up to ask for the page.
const MANAGER_UP := 6 * 60 + 30
const MANAGER_DOWN := 21 * 60 + 30

## The camp whose manager owes you its page at breakfast: set when you take
## a tent cabin there with the page still to fetch (HighSierraCamps.stay),
## handed over when you wake (World.sleep). So arriving after the crew has
## turned in costs you nothing but a night in camp.
static var breakfast_camp := ""


static func is_on() -> bool:
	return QuestLog.active.has(QUEST)


static func page_ability(camp: String) -> String:
	return "rounds_page_" + camp


## True once camp [param camp]'s manager has given you its page.
static func has_page(camp: String) -> bool:
	return QuestLog.is_unlocked(page_ability(camp))


static func pages_count() -> int:
	return ORDER.filter(has_page).size()


## The next camp round the loop whose page you haven't got, or "".
static func next_camp() -> String:
	for camp: String in ORDER:
		if not has_page(camp):
			return camp
	return ""


## True while the camps' crews are up for the season.
static func camps_open() -> bool:
	return HighSierraCamps.is_open()


## What the Quests card adds to Clark's step: how many pages, which are
## still out there, and whether the crews are up.
static func progress_text() -> String:
	if QuestLog.is_unlocked(WALKED):
		return " (all five pages). Bring them to Galen Clark"
	var missing := PackedStringArray()
	for camp: String in ORDER:
		if not has_page(camp):
			missing.append(camp_name(camp))
	var text := " (%d of 5; still to fetch: %s)" % [pages_count(), ", ".join(missing)]
	var waiting := PackedStringArray()
	for camp: String in ORDER:
		if not has_page(camp) and HighSierraCamps.phase(camp) == HighSierraCamps.SETTING_UP:
			waiting.append("%s opens %s" % [camp_name(camp), HighSierraCamps.opening_text(HighSierraCamps.opens(camp))])
	var first := HighSierraCamps.opening_text(HighSierraCamps.first_opening())
	if not camps_open() and waiting.is_empty() and GameClock.season == GameClock.Season.SUMMER:
		text += ". The setup crew hasn't got the camps up yet; the first opens on %s" % first
	elif not camps_open() and waiting.is_empty():
		text += ". The camps' crews have gone down for the winter; the first camp opens again on %s, once the setup crew's been round" % first
	elif not waiting.is_empty():
		text += ". The setup crew is still putting camps up: %s" % ", ".join(waiting)
	elif not managers_up():
		text += ". The managers turn in at 9:30 PM: take a tent cabin for the night, and you'll have the page at breakfast"
	return text + closing_warning()


## In the camps' last days of the season, when they come down: miss them and
## the pages (and the cave after them) wait for next summer. "" otherwise.
static func closing_warning() -> String:
	var shut := HighSierraCamps.closes()
	if not camps_open() or GameClock.season != shut[0]:
		return ""
	return ". The camps come down after %s" % HighSierraCamps.opening_text(shut)


## True while the camp managers are up and about (6:30 AM to 9:30 PM).
static func managers_up(minutes := -1) -> bool:
	var m := GameClock.minutes if minutes < 0 else minutes
	return m >= MANAGER_UP and m < MANAGER_DOWN


## The manager of [param camp]'s name, as the camp's character file has it.
static func manager_name(camp: String) -> String:
	var path := "res://data/characters/staff/hsc_%s_manager.tres" % camp
	if ResourceLoader.exists(path):
		var character := load(path) as CharacterData
		if character and character.display_name != "":
			return character.display_name
	return "The manager"


## Called when you take a bed at [param camp]: if its page is still owed,
## the manager will have it at breakfast.
static func stayed_at(camp: String) -> void:
	breakfast_camp = camp if has_crew_talk("hsc_%s_manager" % camp) else ""


## The lines for breakfast after a night at a camp whose page you were owed
## (the page handed over), or [] if none. Clears the promise either way.
static func breakfast_talk() -> Array[Dictionary]:
	var camp := breakfast_camp
	breakfast_camp = ""
	var lines: Array[Dictionary] = []
	var id := "hsc_%s_manager" % camp
	if camp == "" or not has_crew_talk(id):
		return lines
	var speaker := manager_name(camp)
	lines.append({"speaker": "", "text": "At breakfast, %s sets a folded page down beside your coffee." % speaker})
	lines.append_array(crew_talk(id, speaker))
	return lines


static func camp_name(camp: String) -> String:
	var info := HighSierraStory.camp(camp)
	if not info.is_empty():
		return str(info.name)
	return camp.capitalize()


## The camp a crew id "hsc_<camp>_manager" keeps, or "" for anyone else.
static func manager_camp(character_id: String) -> String:
	if not character_id.begins_with("hsc_") or not character_id.ends_with("_manager"):
		return ""
	var camp := character_id.trim_prefix("hsc_").trim_suffix("_manager")
	return camp if PAGES.has(camp) else ""


## True if [param character_id] is a camp manager with a page for you now.
static func has_crew_talk(character_id: String) -> bool:
	var camp := manager_camp(character_id)
	return camp != "" and is_on() and not has_page(camp)


## The manager hands over the page: returns the lines to say (and gives the
## item, writes your line), or [] if they have nothing for you.
static func crew_talk(character_id: String, speaker: String) -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	if not has_crew_talk(character_id):
		return lines
	var camp := manager_camp(character_id)
	var page: Dictionary = PAGES[camp]
	for text: String in page.hand_over:
		lines.append({"speaker": speaker, "text": text})
	lines.append({"speaker": "", "text": "The page is in %s, unsigned and undated. It reads:" % page.hand})
	lines.append({"speaker": "", "text": "\"%s\"" % page.text})
	lines.append({"speaker": "", "text": "Under it the earlier lines run down the page, each in a different hand, and at the foot there's a space left blank. You write a line of your own in it."})
	Inventory.add(page.item, 1)
	QuestLog.mark_event(page_ability(camp))
	lines.append({"speaker": "", "text": "Received the %s page (%d of 5)." % [camp_name(camp), pages_count()]})
	if pages_count() >= ORDER.size():
		QuestLog.mark_event(WALKED)
		lines.append({"speaker": "", "text": "That's all five camps. Galen Clark will want to read them."})
	return lines


## The region of the next camp still to visit, for the map's flag ("" when
## the pages are all in hand and the flag goes back to Clark).
static func next_region() -> String:
	var camp := next_camp()
	if camp == "" or QuestLog.is_unlocked(WALKED):
		return ""
	var info := HighSierraStory.camp(camp)
	return str(info.get("region", camp))
