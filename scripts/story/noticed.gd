class_name Noticed
extends RefCounted
## The smaller things people notice about you, on top of SmallTalk's news (a
## first ascent, a rescue, a big fish, a sighting) and Echoes' big deeds:
##
## - News (Friendship.note_news): a fall ("fall"), backing off a climb
##   ("backoff"), going back and doing it with no falls ("clean"), signing a
##   summit register ("summit"), staying out till you dropped ("passout") and
##   finishing somebody's side story ("help", %s is who). These are MINOR:
##   a person mentions the bigger news and any Echoes deed first.
## - What you're wearing (WEARING, on top of the "wearing" lines in
##   SmallTalk.LINES), and the odd stranger on the trail (passer_line).
##
## The Native characters (SmallTalk.AWAITING_REVIEW) have no lines here, and
## favors done for them aren't passed around either.

const MINOR := ["fall", "backoff", "clean", "summit", "passout", "help"]
## The kinds with a %s for the thing itself ("passout" has none).
const NAMED := ["fall", "backoff", "clean", "summit", "help"]
## A send with this many falls is worth talking about, though you got up.
const MANY_FALLS := 3
## Moves (v2) before backing off counts as having been on the route at all.
const REAL_MOVES := 4
## Summit registers that are on top of something, by Challenges id.
const SUMMIT_REGISTERS := {
	"register_half_dome": "Half Dome",
	"register_glacier_point": "Sentinel Dome",
	"register_tuolumne_meadows": "Lembert Dome",
	"register_wawona": "Wawona Point",
}
## Chance a passing hiker remarks on what you've got on (once a day each).
const PASSER_CHANCE := 0.3

const NEWS := {
	"dick_leonard": {
		"fall": "I hear you took a fall on %s. Did the rope hold and the belayer too? Then it was a lesson, not a loss.",
		"backoff": "Coming down off %s was a sound choice. The rock will be there. I want you there as well.",
		"clean": "No falls on %s, I'm told. That is the whole art: climb as though you mustn't fall, and then don't.",
	},
	"jules_eichorn": {
		"fall": "Somebody heard you shout on %s. In music we'd call that a wrong note. You play the bar again.",
		"clean": "Clean on %s! That's a whole piece played without stopping. I'd have clapped.",
	},
	"bestor_robinson": {
		"fall": "A fall on %s? Write down where, and why. Then it goes in the plan and doesn't happen twice.",
		"backoff": "You turned back on %s. Quite right. Retreat is a line in any good plan.",
		"clean": "%s with no falls! Splendid. That goes on my list with a tick and an underline.",
	},
	"royal_robbins": {
		"fall": "You fell on %s. Fine. What matters is how you got back on.",
		"backoff": "You came down from %s rather than force it. That is good style too.",
		"clean": "%s, clean. You went back and did it properly. I respect that more than the first time.",
	},
	"john_salathe": {
		"fall": "You fell on %s. The piton held? Good. Good steel is a good friend.",
		"backoff": "You came down from %s. This is not shame. I have come down many times. I am still here.",
		"clean": "%s and no fall. Ja. Very quiet climbing. The best kind.",
	},
	"warren_harding": {
		"fall": "Heard you took a whipper on %s. Congratulations, you're a real climber now. Have some wine.",
		"backoff": "Bailed off %s? Some of my finest work was going down. Then I went back with more bolts.",
		"clean": "%s without a fall? Show-off. I'm proud of you. Don't tell anybody.",
	},
	"beverly_johnson": {
		"fall": "You fell on %s. Check your harness, your knot and your rope before you go again. Then go again.",
		"backoff": "Good call coming off %s. Knowing when is most of it.",
		"clean": "Clean on %s. Nice. You're moving like you've got time.",
	},
	"wren_alvarez": {
		"fall": "You fell on %s! Are you okay? Okay. Good. How far? No, wait, don't tell me. Okay, tell me.",
		"backoff": "You backed off %s? I've backed off so many things. We can have a club. Meetings are never.",
		"clean": "No falls on %s? I fell off that just looking at it! Okay, not really. Kind of really.",
		"summit": "You signed the book on %s? Did you write something good? I always panic and write my name.",
		"help": "So you helped out %s. You're collecting people. I'm glad I got in early.",
	},
	"mountain_shop": {
		"fall": "Heard you aired it out on %s. Bring the rope in sometime. I'll check the sheath, no charge.",
		"backoff": "Came down off %s, huh? Cheapest decision in climbing. Coffee's in the back.",
		"clean": "Clean send of %s. There goes my sale on new tape.",
	},
	"tina": {
		"passout": "I heard you ran out of day. Next time put a light on the front and a snack in the basket. It fixes most things.",
		"help": "You gave %s a hand, didn't you? That's one for my list.",
	},
	"george_anderson": {
		"fall": "Word is you came off %s. Iron held, did it? Then up you go again.",
		"summit": "You've put your name down on top of %s. A good climb is one you can sign for.",
	},
	"jo_tolliver": {
		"fall": "Heard somebody took a long one on %s. Was that you? Yeah. Tie in, double check, carry on.",
		"backoff": "You walked away from %s on your own two feet. Best kind of call: the one I never get.",
		"passout": "Heard you got driven home asleep. Carry a light, carry food, and turn around before you're done in.",
	},
	"mateo_reyes": {
		"fall": "Saw a rope with a fresh kink in it. %s, was it? Run it through your hands before next time.",
		"passout": "Night patrol says they gave you a lift home. Station's always got coffee, if it's the late nights.",
	},
	"clare_hodges": {
		"backoff": "You turned around on %s. That's one rescue I don't have to write up. Thank you.",
		"passout": "A ranger drove you home, I see. I'm not scolding. I'm mentioning it. Once.",
		"summit": "Your name's in the register on %s. I check those. It's how I know who made it down.",
		"help": "I hear you lent %s a hand. That's half a ranger's job, and you did it for nothing.",
	},
	"bridget_degnan": {
		"passout": "Out till you dropped, I hear! Sure, you need feeding. Sit down before you fall down again.",
		"help": "Word over the counter is you did %s a good turn. There's a bit of crust in it for you, in spirit.",
		"summit": "All the way up %s? And what did you eat at the top? Don't say raisins.",
	},
	"jennie_curry": {
		"passout": "Somebody carried you home to bed, dear. In my camp we turn in at a decent hour. Mostly.",
		"help": "I heard what you did for %s. Oh, my! David would have announced it from the porch.",
		"summit": "You signed the book on %s! I'll tell the porch. They love to hear who's been up high.",
	},
	"galen_clark": {
		"help": "I'm told you gave %s your time. I've written it down. It's the sort of thing that should be.",
		"summit": "So your name is on %s now. Mind you look down as long as you looked at the book.",
	},
	"james_lamon": {
		"help": "Heard you did right by %s. A good neighbor's worth ten apple trees.",
		"passout": "Fell asleep out there, did you? Done it myself. Woke up with a deer looking at me.",
	},
	"greg": {
		"passout": "Heard you fell asleep on your feet. Partner, that's what riverbanks are for. Sit first.",
		"help": "%s tells me you're all right. Told them I knew that already. I've seen you lose a fish politely.",
	},
	"ahwahnee_chef": {
		"passout": "You slept where you stopped? Ah! This is what comes of no supper. There is always supper.",
		"help": "You helped %s, I am told. Good. A person who helps is a person who eats well here.",
	},
	"john_muir": {
		"summit": "You've been up %s! Did you stay long enough to hear it? A summit is in no hurry, and neither should you be.",
		"help": "They tell me you stopped to help %s. A walk that stops for people is a good walk.",
	},
	"enid_michael": {
		"summit": "Up %s, were you? Please tell me you looked in the cracks on top. Something always blooms there.",
		"help": "You did %s a kindness, I hear. I've written it in the margin, next to a very small gentian.",
	},
	"ansel_adams": {
		"summit": "You signed the register on %s. What was the light doing? That's the entry I'd want to read.",
		"help": "I hear you helped %s. If there had been a picture in it, I hope someone would have fetched me.",
	},
}

## Wardrobe id -> what each of these says when you walk up wearing it.
const WEARING := {
	"dick_leonard": {"swami_belt": "A swami! Four wraps and a good knot. Tie it snug: it's only as good as the tying.",
		"climbing_helmet": "A hard hat on a climber. Sensible. The mountain throws things."},
	"royal_robbins": {"swami_belt": "That's my old swami. It looks right on you."},
	"warren_harding": {"climbing_helmet": "Look at that helmet. Somebody plans on living forever.",
		"golden_slippers": "Golden shoes! I've done whole walls in worse, and none in better."},
	"beverly_johnson": {"big_wall_harness": "My big-wall harness. Clip the gear loops from the front, and it'll treat you right."},
	"wren_alvarez": {"golden_slippers": "Where did you get those? They're GOLD. I need to sit down.",
		"lightning_headband": "The headband! You wear it better than I did. Don't tell anyone I tried it on.",
		"tinfoil_crown": "Is that a crown? Are you royalty now? Do I have to curtsy on the slab?"},
	"mountain_shop": {"green_slippers": "Green slippers. Good on slab. Don't walk to lunch in them.",
		"purple_velcros": "Downturns. Your toes will write to complain.",
		"rain_shell": "The rain shell. Good. Now it can stop raining on my merchandise."},
	"greg": {"bucket_hat": "That's my hat! Looks better on you, and you can keep that to yourself.",
		"rain_shell": "Good shell. The fish don't care if it's raining, so why should you?"},
	"bridget_degnan": {"trapper_hat": "Still smells of bread, that hat. Sure, it's the best thing a hat can smell of.",
		"flannel_shirt": "A grand warm shirt. You look like you could carry a sack of flour."},
	"ansel_adams": {"high_trip_hat": "My spare hat! Keep the brim level and you'll never squint through a viewfinder.",
		"glacier_glasses": "Dark glasses on a bright day. Sensible. Take them off before you judge the light."},
	"francois_matthes": {"glacier_glasses": "My glacier glasses! Splendid. The snow on the Lyell will not blind you now."},
	"joseph_grinnell": {"binoculars": "My field glasses. Note the date, the place and the weather when you lift them."},
	"clare_hodges": {"jmt_sun_cap": "That cap has seen thirty-seven miles. It can see a few more.",
		"sar_shirt": "Rescue yellow. Folks will ask you for help now. Say yes if you can."},
	"marit_solberg": {"nordic_toboggan": "Good hat. Warm head, warm hands. Now, kick, and glide."},
	"jennie_curry": {"curry_cap": "One of our caps! You're advertising, dear, and I'm not charging you a cent.",
		"straw_sun_hat": "A straw hat! Now you look like you're on your holidays at last."},
	"john_muir": {"straw_sun_hat": "A broad brim! Sensible. Though I'd take it off for a good storm."},
	"tina": {"bike_share_cap": "Look at you in the cap! It suits you. It suits everybody, but it really suits you.",
		"climbing_helmet": "A helmet, and you're not even on a bike! I could hug you."},
}

## What a hiker says in passing about the things anybody would notice.
const PASSER := {
	"tinfoil_crown": "Your Majesty. Nice day for it.",
	"prom_dress": "That's the finest thing I've seen on this trail all year.",
	"sar_shirt": "Oh, good, a yellow shirt. Is it much farther? I'm only asking.",
	"climbing_helmet": "Going climbing, or are the squirrels that bad up ahead?",
	"golden_slippers": "Are your shoes glowing, or have I been out in the sun too long?",
	"binoculars": "Seen anything good with those? We saw a squirrel. A big one.",
}

static var _passer_said: Dictionary = {}


## The kinds of minor news [param character_id] has a line for.
static func kinds(character_id: String) -> Array:
	return NEWS.get(character_id, {}).keys()


static func line(character_id: String, kind: String, what: String) -> String:
	var text: String = NEWS.get(character_id, {}).get(kind, "")
	return text % what if kind in NAMED and text != "" else text


## Everything they might say about what you're wearing right now.
static func wearing(character_id: String) -> PackedStringArray:
	var out := PackedStringArray()
	var own: Dictionary = WEARING.get(character_id, {})
	for id: String in own:
		if Wardrobe.is_worn(id):
			out.append(own[id])
	return out


## Now and then a hiker passing you says something about your clothes, or "".
static func passer_line(key: String, roll := randf()) -> String:
	var today := Friendship.today()
	if int(_passer_said.get(key, -1)) == today or roll >= PASSER_CHANCE:
		return ""
	for id: String in PASSER:
		if Wardrobe.is_worn(id):
			_passer_said[key] = today
			return PASSER[id]
	return ""


## A climb is over (ClimbStart). [param state] is the finished ClimbState or
## V2Result; [param ticked] that this send was its first, which is news of
## its own; [param had_medal] the best medal before it.
static func after_climb(route: RouteData, success: bool, state: Variant, ticked: bool, had_medal: int) -> void:
	# coming off a boulder onto the pad is just bouldering
	if route == null or state == null or route.boulder:
		return
	var what := Friendship.route_words(route.id)
	var falls: int = state.falls
	if success:
		if falls >= MANY_FALLS:
			Friendship.note_news("fall", what)
		elif not ticked and falls == 0 and Achievements.medal_for(state) > maxi(had_medal, Achievements.BRONZE):
			Friendship.note_news("clean", what)
	elif falls > 0:
		Friendship.note_news("fall", what)
	elif _got_somewhere(state):
		Friendship.note_news("backoff", what)


static func _got_somewhere(state: Variant) -> bool:
	if state is ClimbState:
		return state.pitch > 0 or state.row > 1
	return state.moves >= REAL_MOVES


## A side story finished: word that you helped whoever it was. The giver
## doesn't tell you about it, and the big deeds are Echoes' to tell.
static func quest_done(quest: QuestData) -> void:
	if quest == null or Echoes.DEEDS.has(quest.id) or quest.main_line or quest.press_line:
		return
	if quest.giver in SmallTalk.AWAITING_REVIEW:
		return
	var who := QuestLog.get_character(quest.giver)
	if who and not who.needs_tribal_review:
		Friendship.note_news("help", who.display_name, quest.giver)


static func register_signed(register: Dictionary) -> void:
	var summit: String = SUMMIT_REGISTERS.get(str(register.get("id", "")), "")
	if summit != "":
		Friendship.note_news("summit", summit)
