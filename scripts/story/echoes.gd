extends Node
## Word gets around (autoload "Echoes"): the park remembers what you've done.
##
## The big things (finding the Guardian, the Nose, the top of Half Dome, ten
## days alone on El Capitan, the walk to Donohue Pass, your photographs at
## Best's Studio, a festival you went to, lighting Megatron, settling in at
## the homestead) are DEEDS. Each one is talked about:
##
## - Fresh (FRESH_DAYS): nobody knows the day it happens. The next day the
##   people in its own hub have heard, and the day after that the rest of the
##   park. A person who's heard tells you once, the first time you talk to
##   them (SmallTalk.talk, after any news), never more than one deed a day,
##   and only HUB_SPEAKERS people per hub, so a whole village doesn't parrot
##   the same story. Whoever gave you the quest (or hosted the festival) has
##   their own words already ("after" lines), so they're left out.
## - Remembered: the biggest ones (tier "a") come up again now and then long
##   after (REMEMBER_AFTER), as one more everyday line (SmallTalk.choices,
##   REMEMBERED_WEIGHT), at most once a week from any one person.
## - Strangers know you: once you're a Camper at the homestead (or have two
##   of the big ones behind you), travelers on the road and people you pass
##   on the trail sometimes say they know who you are (stranger_line).
## - Clippings: the bulletin boards (Camp 4's, and the ones at Tuolumne and
##   Wawona) keep a corner of clippings about you, newest first (clippings,
##   BoardRequests.read).
##
## The Native characters (SmallTalk.AWAITING_REVIEW, or any marked for
## tribal review) say none of this: new lines for them wait on the tribes'
## review. None of the deeds are their stories, either.
##
## Until you've found the Guardian (QuestLog.FINALE_QUEST), the deeds that
## are also sightings of the Guardian (GuardianSearch.SIGHTINGS: the Nose,
## Washington Column, the walk to Donohue Pass) are "veiled": people pass
## them on as talk of the Guardian, not of you, and the board's clipping
## asks the same question. Their remembered and stranger lines wait for the
## reveal, and the sighting's own witness leaves the talk to their story.
##
## Each deed: kind (quest: its id is the quest's; festival: Festivals' id;
## lit: Megatron lit by your hand; rank: a step on Camp.RESIDENCY), hub
## (where word starts), tier ("a" are remembered, "b" just fade), not (who
## doesn't gossip about it), lines (one is picked for each person), voiced
## (a person's own words instead), remembered, stranger and clip.

signal changed

## Days after a deed it's fresh talk: its own hub from day 1, the rest of
## the park from day 2 (WORD_TRAVELS), until FRESH_DAYS. Festivals fade
## faster (FESTIVAL_DAYS).
const FRESH_DAYS := 5
const FESTIVAL_DAYS := 2
const WORD_TRAVELS := 2
## Most people in one hub who tell you the same fresh deed.
const HUB_SPEAKERS := 3
## Days before a big deed is talked of as something people remember, and
## days between one person bringing one up.
const REMEMBER_AFTER := 6
const REMEMBER_EVERY := 7
const REMEMBERED_WEIGHT := 1
## Chances a stranger says they know you: a traveler on the road, a
## passerby on the trail (TrailTales.tip_for).
const TRAVELER_CHANCE := 0.35
const TRAIL_CHANCE := 0.25
## Stranger talk waits until you're this far up Camp.RESIDENCY, or have
## this many big (tier "a") deeds behind you.
const STRANGER_RANK := 1
const STRANGER_BIG_DEEDS := 2
## How many clippings the board keeps.
const CLIPPINGS := 3
## The day a deed from an older save is put down as: long ago, so it's
## remembered but never fresh.
const LONG_AGO := -100000

## In order of how much it matters: strangers and the remembered lines
## reach for the first ones first.
const DEEDS := {
	"lost_guardian": {"kind": "quest", "hub": "yosemite_valley", "tier": "a", "not": ["galen_clark"],
		"lines": [
			"Is it true? They're saying the Guardian's cave opened, and it was you who walked in. Well. Whatever you found in there, the Valley's glad it's you.",
			"Word is you're the Guardian now. I don't know what that means on paper, but I know who I'd call if a tree came down across the road.",
			"People keep pointing at you and saying, that's the one. The one who went into the cave behind the Ahwahnee. I tell them I knew you before.",
		],
		"voiced": {
			"wren_alvarez": "You went IN. Into the actual cave! And came out the Guardian! I've told everyone at Camp 4 I taught you to tie in. That's mostly true.",
			"jo_tolliver": "Guardian, huh? Good. That's one more person I can call at two in the morning who'll actually pick up.",
			"ahwahnee_chef": "The scraps by my back door are mine again, and the porter says the cave behind the hotel is open, and that it was you. I am making you a cake. Do not argue.",
			"mateo_reyes": "I had to put a new line in the station book: Guardian, and then your name. I checked the spelling three times.",
		},
		"remembered": "I still hear people say \"ask the Guardian\" and mean you. Takes some getting used to, doesn't it?",
		"stranger": "Excuse me, are you the Guardian? The new one? Somebody at the bakery pointed you out. I only wanted to say thank you. For the park, I mean.",
		"clip": "The Valley has a Guardian again"},
	"harding_summit": {"kind": "quest", "hub": "yosemite_valley", "tier": "a", "not": ["warren_harding"],
		"lines": [
			"Somebody had binoculars on El Cap all week and swears that was you on the Nose. Is it true? All the way up?",
			"They're saying you topped out on the Nose. I looked up at that wall this morning and got dizzy standing in the meadow.",
			"The Nose! People at the store are talking about nothing else. I'd have needed a month and a lot more nerve than I've got.",
		],
		"voiced": {
			"wren_alvarez": "THE NOSE. You did the Nose. I need you to tell me every pitch, slowly, starting with the Stovelegs.",
			"jo_tolliver": "We had a scope on you the whole way up the Nose. Not officially. Officially we were checking the King Swing for stuck ropes.",
			"mountain_shop": "Half the shop wants to know what was on your rack for the Nose. The other half wants to know what you ate. I told them both to ask you.",
			"greg": "Saw you on El Cap from the river. Little speck on all that granite. I said, that's my fishing buddy up there. Nobody believed me.",
		},
		"veiled": {"not": ["mountain_shop"],
			"lines": [
				"Did you see it? A headlamp on the Nose, three nights running. Half the Valley swears it was the Guardian, come back at last.",
				"Somebody had binoculars on El Cap all week. A climber on the Nose, they said, moving like they'd done it a hundred times. People are saying it was the Guardian.",
			],
			"voiced": {
				"wren_alvarez": "There was a headlamp on the Nose! Three nights! Everyone at Camp 4 says it's the Guardian. Wait, weren't you up there too? Did you SEE them?",
				"jo_tolliver": "We had a scope on the Nose all week. Somebody up there climbing like they owned the place. People keep saying Guardian. I keep saying, tie in.",
			},
			"clip": "Headlamp on the Nose: is the Guardian back?"},
		"remembered": "I still think about that headlamp on the Nose. Half the Valley swore it was the Guardian. Well, they weren't wrong, were they?",
		"stranger": "Hey, weren't you the climber on the Nose? We watched from the meadow with a pair of binoculars. You looked so small up there.",
		"clip": "Up the Nose of El Capitan"},
	"anderson_summit": {"kind": "quest", "hub": "yosemite_valley", "tier": "a", "not": ["george_anderson"],
		"lines": [
			"You stood on top of Half Dome? I've looked at it every day for years and never once from up there.",
			"Heard you made the top of the Dome. Is it true you can see clear to the high country from up there?",
			"Somebody said they saw a figure waving from the top of Half Dome, and that it was you. I waved back, just in case.",
		],
		"voiced": {
			"wren_alvarez": "Half Dome! Did you lie on your belly and look over the edge? Everyone says don't. Everyone does.",
			"mateo_reyes": "Logged a summit of the Dome in the station book under your name. Unofficial, but I underlined it.",
			"ahwahnee_chef": "From our terrace I can see the top of Half Dome, and I am told you stood there. Tonight's soup is named for you. Nobody will know but us.",
		},
		"remembered": "I still look up at Half Dome and think: somebody I know stood on that.",
		"stranger": "You're the one who made the top of Half Dome, aren't you? How was the view? I'm still working up my nerve.",
		"clip": "A wave from the top of Half Dome"},
	"johnson_solo": {"kind": "quest", "hub": "yosemite_valley", "tier": "a", "not": ["beverly_johnson"],
		"lines": [
			"Ten days alone on El Cap, they're saying. Ten! I get lonely on a long drive.",
			"People say you went up the big wall by yourself and spent ten days on it. Did you talk to yourself? I would have.",
			"Alone on El Capitan for ten days. When I heard, I had to sit down.",
		],
		"voiced": {
			"jo_tolliver": "Ten days solo on El Cap and you never called us once. I've never been prouder of somebody not needing me.",
			"wren_alvarez": "Solo. Ten days. I tried sleeping in a hammock at Camp 4 once and gave up by midnight.",
		},
		"remembered": "When I can't sleep I think of you on El Cap alone. If you could manage ten nights on a ledge, I can manage one in a bed.",
		"stranger": "Aren't you the one who soloed El Cap? Ten days up there by yourself? My friends bet me you'd be taller.",
		"clip": "Ten days alone on El Capitan"},
	"lit_megatron": {"kind": "lit", "hub": "tuolumne_meadows", "tier": "a", "not": ["cobble"],
		"lines": [
			"You lit Megatron! All those years Cobble kept the torch, and he finally handed it to somebody, and it was you.",
			"The whole high country's talking about Megatron going up. They say you were the one holding the torch.",
		],
		"voiced": {
			"mateo_reyes": "I heard about Megatron. For the record, the ranger in me says fire safety. The rest of me says I wish I'd seen it.",
		},
		"remembered": "Every time I smell a campfire I think of Megatron going up, and you with the torch.",
		"stranger": "You're the one who lit Megatron at Glen Aulin! I was in the crowd. Best night of my whole trip.",
		"clip": "Megatron burns at Glen Aulin, a new hand on the torch"},
	"hodges_through_hike": {"kind": "quest", "hub": "yosemite_valley", "tier": "a", "not": ["clare_hodges"],
		"lines": [
			"Did you really walk from Happy Isles clear up to Donohue Pass? My feet hurt just hearing about it.",
			"People are saying you walked out of the Valley and didn't stop till the park ran out. Over Donohue Pass, they said.",
			"They tell me you walked the whole trail to Donohue Pass. That's the park end to end, on your own two feet.",
		],
		"voiced": {
			"mateo_reyes": "Saw your permit stub come back through the station. Happy Isles to Donohue. I pinned a copy over my desk, for motivation.",
			"greg": "Walked clear to the end of the park, I hear. Bet you passed some fine trout water and never stopped. That's the only part that hurts me.",
		},
		"veiled": {"not": ["jennie_curry"],
			"lines": [
				"A packer says somebody walked from Happy Isles clear to Donohue Pass and left every camp just as they found it. The old-timers say that's the Guardian's walk.",
				"Did you hear? A walker on Donohue Pass at sunrise, all the way up from the Valley. People say the Guardian walks the whole trail once, and nobody sees them start.",
			],
			"voiced": {
				"mateo_reyes": "A permit came back through the station: Happy Isles to Donohue, and a name I can't read. The packers say it's the Guardian's walk. I'm keeping the stub, just in case.",
				"greg": "Packer told me somebody walked clear to the end of the park and never once stopped to fish. Folks say Guardian. I say, what a waste of good trout water.",
			},
			"clip": "Mystery walker crosses Donohue Pass"},
		"remembered": "Remember the walker on Donohue Pass everybody said was the Guardian? I do. I only didn't know I was talking to them.",
		"stranger": "You walked to Donohue Pass from the Valley, didn't you? A ranger told us about you at the trailhead. Any advice for the climb out of Lyell Canyon?",
		"clip": "Happy Isles to Donohue Pass on foot"},
	"ansel_exhibition": {"kind": "quest", "hub": "yosemite_valley", "tier": "a", "not": ["ansel_adams"],
		"lines": [
			"Your photographs are up on the wall at Best's Studio! I went in for a postcard and there they were.",
			"People are lining up at Best's Studio to see your pictures. I heard one man say he'd never seen the Valley look like that.",
			"I saw your name on a card at Best's Studio, under a photograph. I stood there a good while.",
		],
		"voiced": {
			"wren_alvarez": "I saw your pictures at Best's! There's one of the Apron where you can see the chalk on the holds. I may have cried a little.",
			"ahwahnee_chef": "A guest asked me who made the photographs on the back wall at Best's. I said, a regular. Eats here. Always takes the bread pudding.",
		},
		"remembered": "I went back to Best's Studio to look at your photographs again. They hold up. They hold up better every time.",
		"stranger": "Wait, you took those photographs at Best's Studio? The ones on the back wall? I bought a print. Would you sign it?",
		"clip": "New photographs on the back wall at Best's Studio"},
	"clark_guardian_year": {"kind": "quest", "hub": "yosemite_valley", "tier": "a", "not": ["galen_clark"],
		"lines": [
			"A whole year of the Guardian's work: the Mist Trail steps, the meadow, the big trees, the bear boxes. People notice, you know. Even when they don't say so.",
			"I walked up the Mist Trail on the new steps and thought, somebody set every one of these by hand. Then I heard it was you.",
			"They say you've done a full turn of the seasons as Guardian. The park looks cared for. That's no accident, is it?",
		],
		"remembered": "The meadow's greener, the steps hold, and the bears stay out of the coolers. I know whose work that is.",
		"stranger": "Are you the Guardian? The steps on the Mist Trail, the bear boxes at the campground... thank you. Really.",
		"clip": "The Guardian's first year: steps, meadow, grove and bear boxes"},
	"johnson_astroman": {"kind": "quest", "hub": "yosemite_valley", "tier": "b", "not": ["beverly_johnson"],
		"lines": [
			"Heard you were up the East Face of Washington Column. That's the one they call the hardest crack in the Valley, isn't it?",
			"Somebody at the store said you climbed Astroman. I nodded like I knew what that meant. Then I asked. Goodness.",
		],
		"voiced": {
			"wren_alvarez": "Astroman! The Harding Slot! Did you get stuck? Everyone gets stuck. Tell me you got a little stuck.",
		},
		"veiled": {"not": ["ansel_adams"],
			"lines": [
				"Somebody went up the East Face of Washington Column clean as a whistle. The climbers at the store say only the Guardian climbs like that.",
				"They say there's a figure on Washington Column in one of Mr. Adams's negatives, high in the last light. Folks think it's the Guardian.",
			],
			"voiced": {
				"wren_alvarez": "Somebody did Astroman and didn't even grunt in the Harding Slot, they say! That has to be the Guardian. Or a very bendy person.",
			},
			"clip": "A figure on Washington Column at dusk"},
		"stranger": "Didn't I see you on Washington Column? The East Face? I've been working up to that one for two summers.",
		"clip": "Free up the East Face of Washington Column"},
	"hodges_rescue_team": {"kind": "quest", "hub": "yosemite_valley", "tier": "b", "not": ["jo_tolliver", "clare_hodges"],
		"lines": [
			"Heard you signed on with search and rescue. Honestly, that makes me feel better about my own hiking.",
			"A rescue volunteer! The yellow shirt suits you. If I ever get lost out there, I hope it's you who finds me.",
		],
		"stranger": "You're with search and rescue, aren't you? I saw the yellow shirt at Camp 4. Thank you for doing that.",
		"clip": "New volunteer joins Yosemite Search and Rescue"},
	"mccauley_firefall": {"kind": "quest", "hub": "glacier_point", "tier": "b", "not": ["james_mccauley"],
		"lines": [
			"They say you were up at Glacier Point helping push the Firefall over. I watched from the meadow and wondered who was up there with the rake.",
			"Was that you on the rim with the Firefall crew? It came down especially fine that night.",
		],
		"clip": "A hand on the rake at the Firefall"},
	"kochakji_sign_raid": {"kind": "quest", "hub": "tuolumne_meadows", "tier": "b", "not": ["michael_kochakji"],
		"lines": [
			"Did you hear? Somebody carried the Vogelsang sign all the way to Glen Aulin. Everybody says it was you. I'm not asking. I'm only saying.",
			"The camps are still laughing about the sign raid. The Vogelsang crew wants revenge. You might sleep with one eye open for a while.",
		],
		"clip": "Vogelsang's sign seen at Glen Aulin. No suspects"},
	"wildflower_walk": {"kind": "festival", "hub": "yosemite_valley", "tier": "b", "not": ["enid_michael"],
		"lines": [
			"Were you on the wildflower walk? I saw a whole line of people bent double over the meadow, smiling at the ground.",
			"I hear you can tell a shooting star from a monkeyflower now. The wildflower walk will do that to a person.",
		]},
	"fourth_of_july": {"kind": "festival", "hub": "yosemite_valley", "tier": "b", "not": ["jennie_curry"],
		"lines": [
			"Wasn't the Fourth at Camp Curry something? I could hear the singing clear across the Valley.",
			"I saw you at the long tables on the Fourth. Did you stay for the Firefall? Everybody goes quiet. Every year.",
		]},
	"facelift": {"kind": "festival", "hub": "yosemite_valley", "tier": "b", "not": ["wren_alvarez"],
		"lines": [
			"The Valley looks scrubbed after the Facelift. I hear you filled a bag or two yourself. Thank you for that.",
			"Somebody hauled an old tire out from behind the boulders on Facelift day. People are calling it a trophy. Was that your crew?",
		],
		"clip": "Climbers clean up the Valley at the Facelift"},
	"bracebridge": {"kind": "festival", "hub": "yosemite_valley", "tier": "b", "not": ["ahwahnee_chef"],
		"lines": [
			"Were you at the Bracebridge Dinner? I heard there were seven courses and a fanfare for every one.",
			"They say the Ahwahnee was all candles and carols for Bracebridge. I hope you saved room for the pudding.",
		]},
	"sunrise_prom": {"kind": "festival", "hub": "tuolumne_meadows", "tier": "b", "not": ["hsc_sunrise_manager"],
		"lines": [
			"I heard you went to Sunrise Prom in hiking boots and came home with a tinfoil crown. Is that true?",
			"Prom at Sunrise! The crews talk about it all season. I hope somebody asked you to dance.",
		]},
	"beach_party": {"kind": "festival", "hub": "tuolumne_meadows", "tier": "b", "not": ["hsc_merced_lake_manager"],
		"lines": [
			"Heard about the volleyball final at Merced Lake. They say you dove into the sand like it was the ocean.",
			"A beach party at Merced Lake, of all places. Somebody said you held the Golden Spatula for a whole night.",
		]},
	"space_camp": {"kind": "festival", "hub": "tuolumne_meadows", "tier": "b", "not": ["hsc_vogelsang_manager"],
		"lines": [
			"Space Camp at Vogelsang! I hear the sky up there was so dark you could see the dust between the stars.",
			"They tell me you spent a night at Vogelsang looking at the moonless sky through a real telescope. I'm jealous.",
		]},
	"megatron": {"kind": "festival", "hub": "tuolumne_meadows", "tier": "b", "not": ["hsc_glen_aulin_manager", "cobble"],
		"lines": [
			"Did you see Megatron burn at Glen Aulin? A bear of fire, people said, eleven feet tall.",
			"They say the whole of Glen Aulin was out for Megatron. Sparks clear up over the White Cascade.",
		]},
	"camp_christmas": {"kind": "festival", "hub": "tuolumne_meadows", "tier": "b",
		"not": ["hsc_glen_aulin_manager", "hsc_may_lake_manager", "hsc_sunrise_manager", "hsc_merced_lake_manager", "hsc_vogelsang_manager"],
		"lines": [
			"I heard you spent Christmas at the High Camps. In July! Did you get anything good?",
			"The packers say every mule had a present on it for High Camp Christmas. One of them had a bow on her tail.",
		],
		"clip": "Christmas comes to the High Camps, in July"},
	"rank_2": {"kind": "rank", "hub": "yosemite_valley", "tier": "b", "not": ["james_lamon"],
		"lines": [
			"I hear you're staying on through the seasons now. Good. The Valley likes faces it can count on.",
			"So you're a seasonal now. Next year when the dogwood blooms, I'll be looking for you.",
		]},
	"rank_3": {"kind": "rank", "hub": "yosemite_valley", "tier": "b", "not": ["james_lamon"],
		"lines": [
			"People give directions by your cabin now, did you know? Past Lamon's old place, where the new local lives.",
			"A local! You've got the look now. Nobody local stops in the road to stare at the falls. Well, not for long.",
		],
		"clip": "A new local at Lamon's old cabin"},
	"rank_4": {"kind": "rank", "hub": "yosemite_valley", "tier": "b", "not": ["james_lamon"],
		"lines": [
			"You wintered over and kept the cabin warm. That makes you a resident, around here. Welcome home.",
			"A whole winter at the homestead! Most folks leave with the first snow. You stayed. That counts for a lot.",
		],
		"clip": "Lamon's old cabin has a year-round resident"},
	"rank_5": {"kind": "rank", "hub": "yosemite_valley", "tier": "b", "not": ["james_lamon"],
		"lines": [
			"Somebody called you an old-timer at the store and nobody laughed. That's how you know it's true.",
			"Old-timer. It suits you. You know which trails flood in spring and which bears raid which campsites.",
		],
		"clip": "The homestead's keeper is an old-timer now"},
}

## Deed id -> the day it happened (Friendship.today), or LONG_AGO.
var deeds: Dictionary = {}
## character id -> {deed id: day told}, for the fresh talk.
var told: Dictionary = {}
## "deed@hub" -> how many people there have told it.
var spoken: Dictionary = {}
## character id -> the day they last brought up something remembered.
var remembered: Dictionary = {}
## The step on Camp.RESIDENCY word has gone around about; -1 until it's
## first looked at (a new game, or a save from before this), when it's
## taken as it stands without any talk.
var rank := -1

## character id -> the remembered line just offered (SmallTalk.choices), so
## note_said knows it was the one picked.
var _offered: Dictionary = {}
## Stranger keys -> the day they last said they knew you.
var _stranger_said: Dictionary = {}


func _ready() -> void:
	add_to_group("persist")
	QuestLog.quest_completed.connect(_on_quest_completed)
	Festivals.changed.connect(_check_festival)
	GameClock.day_started.connect(func(_day: int, _season: int, _year: int) -> void: _check_rank())


func start_new_game() -> void:
	deeds = {}
	told = {}
	spoken = {}
	remembered = {}
	rank = -1
	_offered = {}
	_stranger_said = {}
	changed.emit()


# ---------------------------------------------------------------- the deeds

## Puts [param deed_id] down as done on [param day] (today, if not given).
## A deed done again (a festival the next year) starts the talk over.
func record(deed_id: String, day := -1) -> void:
	if not DEEDS.has(deed_id):
		return
	deeds[deed_id] = Friendship.today() if day == -1 else day
	for id: String in told:
		(told[id] as Dictionary).erase(deed_id)
	for key: String in spoken.keys():
		if key.begins_with(deed_id + "@"):
			spoken.erase(key)
	changed.emit()


## True once [param deed_id] has happened.
func is_done(deed_id: String) -> bool:
	_catch_up()
	return deeds.has(deed_id)


## How many days ago [param deed_id] happened, or -1 if it hasn't.
func days_since(deed_id: String) -> int:
	return Friendship.today() - int(deeds[deed_id]) if deeds.has(deed_id) else -1


func _on_quest_completed(quest: QuestData) -> void:
	if quest and DEEDS.has(quest.id) and DEEDS[quest.id].kind == "quest":
		record(quest.id)
	_check_rank()


## Today's festival, once you've been (Festivals.went_this_year). Megatron
## lit by your own hand is its own, bigger deed.
func _check_festival() -> void:
	var festival := Festivals.today()
	if festival.is_empty() or not Festivals.went_this_year(festival.id):
		return
	var id: String = festival.id
	if id == "megatron" and QuestLog.is_unlocked(Festivals.LIT_BY_YOU):
		id = "lit_megatron"
	if DEEDS.has(id) and int(deeds.get(id, LONG_AGO - 1)) < Friendship.today():
		record(id)


## A step up the homestead's residency ladder (Camp.residency).
func _check_rank() -> void:
	var now := Camp.residency()
	if rank < 0:
		rank = now
		return
	if now <= rank:
		return
	rank = now
	if DEEDS.has("rank_%d" % now):
		record("rank_%d" % now)


## A game saved before word got around: what's already done goes down as
## long ago, so it's remembered but never fresh news.
func _catch_up() -> void:
	for id: String in DEEDS:
		if deeds.has(id):
			continue
		var kind: String = DEEDS[id].kind
		if (kind == "quest" and QuestLog.is_completed(id)) or (kind == "lit" and QuestLog.is_unlocked(Festivals.LIT_BY_YOU)):
			deeds[id] = LONG_AGO
	if rank < 0:
		rank = Camp.residency()


# ---------------------------------------------------------------- who says it

## True if [param character_id] can't pass on talk of [param deed_id]:
## the Native characters (their new lines wait on the tribes' review), and
## whoever gave or hosted it.
static func keeps_quiet(character_id: String, deed_id := "") -> bool:
	if character_id == "" or character_id in SmallTalk.AWAITING_REVIEW:
		return true
	var character := QuestLog.get_character(character_id)
	if character and character.needs_tribal_review:
		return true
	if deed_id == "":
		return false
	return character_id in DEEDS.get(deed_id, {}).get("not", []) or character_id in veil(deed_id).get("not", [])


## True once you've found the Guardian, and the sightings were you all along.
static func revealed() -> bool:
	return QuestLog.is_completed(QuestLog.FINALE_QUEST)


## [param deed_id]'s veiled words while the Guardian's still a mystery (see
## the class notes), or {} if it's told openly.
static func veil(deed_id: String) -> Dictionary:
	var deed: Dictionary = DEEDS.get(deed_id, {})
	return {} if not deed.has("veiled") or revealed() else deed.veiled


## The hub [param places] are in (QuestTarget.hub_of), or "".
static func hub_of(places: PackedStringArray) -> String:
	for place: String in places:
		var hub := QuestTarget.hub_of(place)
		if hub != "":
			return hub
	return ""


## What [param character_id] would say about [param deed_id]: their own
## words, or one of the deed's lines (always the same one for them).
static func line_of(character_id: String, deed_id: String) -> String:
	var deed: Dictionary = DEEDS.get(deed_id, {})
	if not veil(deed_id).is_empty():
		deed = veil(deed_id)
	var voiced: Dictionary = deed.get("voiced", {})
	if voiced.has(character_id):
		return voiced[character_id]
	var lines: Array = deed.get("lines", [])
	return "" if lines.is_empty() else lines[absi(hash(character_id + ":" + deed_id)) % lines.size()]


## The fresh deed [param character] has heard and not told you yet, standing
## at [param places], as {deed, hub, text}; or {}.
func fresh_for(character: CharacterData, places := PackedStringArray()) -> Dictionary:
	if character == null or keeps_quiet(character.id):
		return {}
	_catch_up()
	var mine: Dictionary = told.get(character.id, {})
	var today := Friendship.today()
	if mine.values().has(today):
		return {}
	var hub := hub_of(places)
	var best := {}
	var best_day := LONG_AGO
	for id: String in deeds:
		var deed: Dictionary = DEEDS.get(id, {})
		var day := int(deeds[id])
		var age := today - day
		var lasts := FESTIVAL_DAYS if deed.get("kind", "") == "festival" else FRESH_DAYS
		var heard_from := 1 if hub == deed.get("hub", "") else WORD_TRAVELS
		if day == LONG_AGO or age < heard_from or age > lasts or day <= best_day:
			continue
		if mine.has(id) or keeps_quiet(character.id, id):
			continue
		if int(spoken.get("%s@%s" % [id, hub], 0)) >= HUB_SPEAKERS:
			continue
		var text := line_of(character.id, id)
		if text != "":
			best = {"deed": id, "hub": hub, "text": text}
			best_day = day
	return best


## [param character_id] has told you [param fresh] (from fresh_for).
func tell(character_id: String, fresh: Dictionary) -> void:
	var mine: Dictionary = told.get(character_id, {})
	mine[fresh.deed] = Friendship.today()
	told[character_id] = mine
	var key := "%s@%s" % [fresh.deed, fresh.get("hub", "")]
	spoken[key] = int(spoken.get(key, 0)) + 1
	changed.emit()


## Something big [param character] remembers you did, as an everyday line
## (SmallTalk.choices), or "" if they've brought one up this week.
func remembered_for(character: CharacterData) -> String:
	if character == null or keeps_quiet(character.id):
		return ""
	_catch_up()
	var today := Friendship.today()
	if remembered.has(character.id) and today - int(remembered[character.id]) < REMEMBER_EVERY:
		return ""
	var picks := PackedStringArray()
	for id: String in DEEDS:
		var deed: Dictionary = DEEDS[id]
		if deed.tier != "a" or not deeds.has(id) or not deed.has("remembered") or not veil(id).is_empty():
			continue
		if today - int(deeds[id]) < REMEMBER_AFTER or keeps_quiet(character.id, id):
			continue
		picks.append(deed.remembered)
		if picks.size() == 2:
			break
	if picks.is_empty():
		return ""
	var text := picks[absi(hash("%s:%d" % [character.id, today / REMEMBER_EVERY])) % picks.size()]
	_offered[character.id] = text
	return text


## SmallTalk picked [param text] for [param character_id]: if it was a
## remembered line, they won't bring one up again for a week.
func note_said(character_id: String, text: String) -> void:
	if text != "" and _offered.get(character_id, "") == text:
		remembered[character_id] = Friendship.today()
		changed.emit()
	_offered.erase(character_id)


# ---------------------------------------------------------------- strangers

## True once people you've never met might know who you are.
func known_to_strangers() -> bool:
	_catch_up()
	if Camp.residency() >= STRANGER_RANK:
		return true
	var big := 0
	for id: String in deeds:
		if DEEDS.get(id, {}).get("tier", "") == "a":
			big += 1
	return big >= STRANGER_BIG_DEEDS


## Now and then (at [param chance]), a stranger who knows you by your
## biggest deeds says so; [param key] is who's talking (once a day each),
## [param character_id] their character, if any. "" most of the time.
func stranger_line(key: String, chance: float, character_id := "") -> String:
	if character_id != "" and keeps_quiet(character_id):
		return ""
	if int(_stranger_said.get(key, LONG_AGO)) == Friendship.today() or not known_to_strangers():
		return ""
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("echo_stranger:%s:%d" % [key, Friendship.today()])
	if rng.randf() >= chance:
		return ""
	# the newest of the last fortnight first, then the biggest
	var picks: Array[String] = []
	var recent := ""
	for id: String in deeds:
		if not DEEDS.get(id, {}).has("stranger") or not veil(id).is_empty() or (character_id != "" and keeps_quiet(character_id, id)):
			continue
		if days_since(id) >= 0 and days_since(id) <= 14 and (recent == "" or int(deeds[id]) > int(deeds[recent])):
			recent = id
	if recent != "":
		picks.append(recent)
	for id: String in DEEDS:
		if picks.size() >= 2:
			break
		if deeds.has(id) and DEEDS[id].has("stranger") and not id in picks and veil(id).is_empty() \
				and not (character_id != "" and keeps_quiet(character_id, id)):
			picks.append(id)
	if picks.is_empty():
		return ""
	_stranger_said[key] = Friendship.today()
	return DEEDS[picks[rng.randi_range(0, picks.size() - 1)]].stranger


# ---------------------------------------------------------------- clippings

## The clippings about you on the bulletin boards (BoardRequests.read): the
## newest CLIPPINGS deeds that made the news, dated; or "" before any.
func clippings() -> String:
	_catch_up()
	var ids: Array = deeds.keys().filter(func(id: String) -> bool: return DEEDS.get(id, {}).has("clip"))
	if ids.is_empty():
		return ""
	ids.sort_custom(func(a: String, b: String) -> bool: return int(deeds[a]) > int(deeds[b]))
	var who := PlayerLook.player_name.strip_edges()
	var lines := PackedStringArray()
	for id: String in ids.slice(0, CLIPPINGS):
		var day := int(deeds[id])
		lines.append("\"%s\"%s" % [veil(id).get("clip", DEEDS[id].clip), "" if day == LONG_AGO else " (%s)" % date_text(day)])
	return "Clippings about %s, pinned in the corner:\n%s" % [who if who != "" else "you", "\n".join(lines)]


## A Friendship.today day number as the calendar says it: "Summer 4", with
## the year ("Summer 4, Year 2") if it wasn't this year.
static func date_text(day: int) -> String:
	var per_year := 4 * GameClock.DAYS_PER_SEASON
	var year := (day - 1) / per_year + 1
	var left := (day - 1) % per_year
	var date := "%s %d" % [GameClock.SEASON_NAMES[left / GameClock.DAYS_PER_SEASON], left % GameClock.DAYS_PER_SEASON + 1]
	return date if year == GameClock.year else "%s, Year %d" % [date, year]


func save_data() -> Dictionary:
	return {"deeds": deeds, "told": told, "spoken": spoken, "remembered": remembered, "rank": rank}


func load_data(data: Dictionary) -> void:
	deeds = {}
	var saved: Dictionary = data.get("deeds", {})
	for id in saved:
		deeds[str(id)] = int(saved[id])
	told = {}
	var heard: Dictionary = data.get("told", {})
	for id in heard:
		var mine := {}
		for deed in heard[id]:
			mine[str(deed)] = int(heard[id][deed])
		told[str(id)] = mine
	spoken = {}
	var counts: Dictionary = data.get("spoken", {})
	for key in counts:
		spoken[str(key)] = int(counts[key])
	remembered = {}
	var last: Dictionary = data.get("remembered", {})
	for id in last:
		remembered[str(id)] = int(last[id])
	rank = int(data.get("rank", -1))
	_offered = {}
	_stranger_said = {}
	changed.emit()
