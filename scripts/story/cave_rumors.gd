class_name CaveRumors
extends RefCounted
## Talk of the Guardian's cave: once Clark has told the player what's said of
## the stacked-shut cave they found behind the Ahwahnee (Something Behind the
## Ahwahnee, QuestLog.CAVE_QUEST), people say the Guardian lives in a cave
## somewhere in Yosemite. Most say it's in the talus behind the Ahwahnee,
## and that something comes down from it at night for the kitchen's scraps,
## but nobody's sure. The talk grows as the story does, and it points at the
## end: the gap in the talus under the Royal Arches (GuardianGap), stacked
## shut until every quest the ending needs is done.
##
##   1  a cave somewhere, maybe behind the Ahwahnee; scraps go missing
##   2  (once Clark has told of the tin box) the gap stacked shut with stones, cold air; "it opens when the work's done"
##   3  frost on the stones in any season: nearly time
##
## Nobody talks of it once Clark has sent the player in. It's hearsay, never
## a map pin, and it never names the tin box (only Clark knows of that).
## Everyday talk mixes these in (SmallTalk.choices), and passersby on the
## trail pass the word on (TrailTales.tip_for). The Native characters
## (SmallTalk.AWAITING_REVIEW) aren't given any: new lines for them wait on
## the tribes' review.

## How likely a rumor is in everyday talk, against the other lines that fit
## (see SmallTalk.WEIGHTS).
const WEIGHT := 2
## How likely a passerby on the trail is to pass the word on, when nobody's
## waiting on you.
const TRAIL_CHANCE := 0.3

## What each person says at each stage: [stage 1, stage 2, stage 3]. "" says
## nothing at that stage.
const LINES := {
	"ahwahnee_chef": [
		"Between us: something has been at the scraps by the kitchen's back door at night. The night porter swears it's the Guardian, living in a cave up in the talus behind the hotel. I say ringtail. I leave the good crusts out anyway.",
		"The scraps still go missing. And the porter says the cold air coming off the talus behind the hotel smells of wet stone, like a cellar nobody built. He says there's a wall up there, stacked by hand.",
		"I left extra crusts at the back door last night. I have a feeling about this week, and so does the porter.",
	],
	"bridget_degnan": [
		"There's talk the Guardian's living rough in a cave somewhere in the Valley. Some say up in the rocks behind the Ahwahnee, eating the hotel's scraps. They'd only to knock here. I'd give them a whole loaf.",
		"They say the gap behind the Ahwahnee is stacked shut with stones, neat as a baker's shelf. Somebody meant that. Somebody's keeping it for someone.",
		"Frost on those stones behind the Ahwahnee whatever the weather, they say. Whatever's in there, it's nearly time. You'll come and tell me first, won't you?",
	],
	"james_lamon": [
		"Folks say the Guardian's holed up in a cave somewhere hereabouts. Could be. The Valley's all crannies, if you count the gaps under the fallen rock. Some say behind the Ahwahnee.",
		"You pulled at those stones behind the Ahwahnee, I hear. I'd not, again. Some walls aren't for keeping folks out. They're for keeping a place for somebody.",
		"Nearly there, I'd say. That gap's been breathing cold all season. Ask Clark. He's been up there more than he lets on.",
	],
	"dick_leonard": [
		"Rumor at the climbers' fire: the Guardian lives in a cave in the talus behind the Ahwahnee and comes down at night for the hotel's leftovers. Nobody's ever seen it. Climbers will say anything after the second pot of coffee.",
		"A fellow scrambled up the talus behind the Ahwahnee looking for the Guardian's cave. Found a wall of stacked stones with a crack breathing cold air, and came straight back down. Said it felt like knocking on a stranger's door.",
		"Word is the stones behind the Ahwahnee are frosting over, any season. It's like the top of a long route: the hard part's behind you, and you're not up yet.",
	],
	"jennie_curry": [
		"My kitchen girls say the Guardian lives in a cave somewhere in Yosemite and borrows from our scrap bins at night. I've told them that's raccoons. Mostly I've told them.",
		"Our guests have started walking up behind the Ahwahnee to see the Guardian's cave. They come back saying it's only a heap of stacked stones and a cold draft. Then they go and look again.",
		"",
	],
	"clare_hodges": [
		"There's no file on it, but people say the Guardian keeps to a cave somewhere in the park. The talus behind the Ahwahnee, most say. I don't put rumors in the files. I do remember them.",
		"Visitors keep asking me about the stacked stones behind the Ahwahnee. I tell them it isn't a trail and it isn't theirs to open. I'm not sure whose it is.",
		"",
	],
	"jo_tolliver": [
		"Search and rescue has its own campfire story: the Guardian living in a cave somewhere in the park. Some put it in the talus behind the Ahwahnee. We've never been called out for them, so I figure they're fine.",
		"Had a kid go pulling at those stacked stones behind the Ahwahnee. I told him what everybody says: it opens when the work's done. Don't ask me which work.",
		"Frost on the stones, they say. I've got a feeling whoever goes into that cave is somebody I know.",
	],
	"wren_alvarez": [
		"Did you hear? People say the Guardian lives in a cave. An actual cave, in the boulders behind the Ahwahnee, and sneaks down for the kitchen's scraps. I want that to be true so much.",
		"You found that cave before anyone! All stacked shut with stones, and now there's cold air coming out. Everyone says it'll open when the work's done. Which work? All of it, I guess.",
		"Everyone's saying the cave's about to open. And everybody looks at you when they say it. Have you noticed that?",
	],
	"greg": [
		"Fella at the fly shop swears the Guardian lives in a cave in the rocks behind the Ahwahnee and comes down for the hotel's fish heads. Fish heads! Now that's a rumor I can respect.",
		"They say that gap behind the Ahwahnee is stacked up tight as a good fly box. No lifting the lid till it's time.",
		"",
	],
	"mateo_reyes": [
		"Ranger gossip: there's a cave somewhere in the park where the Guardian sleeps. Behind the Ahwahnee, some say. Nobody has coordinates, which is how you know it's a good story.",
		"Somebody logged it, finally: a stacked rock wall in the talus behind the Ahwahnee, cold air from a crack at the top. Not on any map. I've left it off mine too.",
		"",
	],
	"michael_kochakji": [
		"People are always mailing me theories. Latest one: the Guardian lives in a cave down in the Valley, in the rocks behind the Ahwahnee, and raids the kitchen at night. No return address, of course.",
		"",
		"Got a postcard of those stacked stones behind the Ahwahnee. On the back somebody wrote: \"Any day now.\" Addressed to the Guardian, General Delivery. I'm holding it.",
	],
	"tina": [
		"One of my bikes keeps turning up behind the Ahwahnee with crumbs in the basket. The porter says it's the Guardian, who sleeps in a cave up there. They could just sign up. It's free.",
		"Somebody rode right up to those stacked stones behind the Ahwahnee and left the bike. When I went to fetch it, the seat was as cold as a cellar floor.",
		"There was frost on one of my bikes behind the Ahwahnee this morning. Just the one. I didn't wipe it off.",
	],
	"marit_solberg": [
		"At the lodge they say the Guardian has a cave somewhere in Yosemite, a snug one. Down in the Valley, behind the big hotel. In Norway we'd call that sensible.",
		"",
		"",
	],
}

## What a passerby on the trail says, by stage (one picked at random).
const TRAIL := [
	[
		"Heard a funny one down in the Valley: folks say the Guardian lives in a cave somewhere in Yosemite. Some say it's in the talus behind the Ahwahnee, and they come out at night for kitchen scraps. Nobody's sure.",
		"Up here they tell it different, that the Guardian sleeps in some high cave. But the Valley folks swear it's in the rocks behind the Ahwahnee, handy for the hotel's leftovers.",
	],
	[
		"They say there's a gap behind the Ahwahnee stacked shut with stones, cold air breathing out of it. That's the Guardian's cave, if you believe it. It opens when the work's done, they say.",
		"Ever seen the stacked stones in the talus behind the Ahwahnee? Folks call it the Guardian's door. Nobody's opened it. Nobody seems to want to try.",
	],
	[
		"Valley folks say the stones behind the Ahwahnee have frost on them now, whatever the season. If that's the Guardian's cave, it's nearly ready for somebody.",
	],
]


## How far the talk has got (see the class notes): 0 before Clark sends you
## out asking, and again once he sends you into the cave.
static func stage() -> int:
	# The cave is Clark's to reveal (Something Behind the Ahwahnee): nobody
	# talks of it until he's told you what's said of it.
	if not _clark_has_told():
		return 0
	var gap := GuardianGap.stage()
	if gap >= 3:
		return 0
	if gap == 2:
		return 3
	if gap == 1:
		return 2
	return 1


## True once Clark has told you the Guardian is said to sleep in the rocks
## (the cave quest past its first step), or in a save from before it.
static func _clark_has_told() -> bool:
	if QuestLog.is_completed(QuestLog.CAVE_QUEST):
		return true
	var quest := QuestLog.get_quest(QuestLog.CAVE_QUEST)
	return quest != null and QuestLog.active.has(quest.id) and int(QuestLog.active[quest.id]) > 0


## What [param character_id] says about the cave now, or "". Someone with
## nothing new to say at this stage keeps to their last word on it.
static func line_for(character_id: String) -> String:
	if character_id in SmallTalk.AWAITING_REVIEW:
		return ""
	var now := stage()
	var said: Array = LINES.get(character_id, [])
	for at in range(mini(now, said.size()) - 1, -1, -1):
		if str(said[at]) != "":
			return str(said[at])
	return ""


## What a passerby says now (picked with [param rng]), or "".
static func trail_line(rng: RandomNumberGenerator) -> String:
	var now := stage()
	if now <= 0:
		return ""
	var pool: Array = TRAIL[mini(now, TRAIL.size()) - 1]
	return str(pool[rng.randi_range(0, pool.size() - 1)])


## Every rumor line, for checking them over.
static func all_lines() -> PackedStringArray:
	var out := PackedStringArray()
	for id: String in LINES:
		for text: String in LINES[id]:
			if text != "":
				out.append(text)
	for pool: Array in TRAIL:
		for text: String in pool:
			out.append(text)
	return out
