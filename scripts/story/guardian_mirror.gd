class_name GuardianMirror
extends StaticBody2D
## The looking-glass at the back of the Guardian's cave, where the story
## ends. The press's old sheets were labeled "Collected for the Guardian of
## Yosemite"; the last one holds this mirror. Look in it during The Lost
## Guardian and everyone in the Register is standing behind you, and every
## sighting of the missing Guardian (GuardianSearch) turns out to be yours.
##
## Nothing here is magic (STORY.md): it's a mirror someone hung on a rock,
## and people who walked up the talus after you.

## Lit where someone who has passed away (Memorials) would have stood.
const LANTERN := preload("res://assets/sprites/homestead/yard/candle_lantern.png")
const NPC_SCENE := preload("res://scenes/story/npc.tscn")
## What the player sees, before turning round.
const LOOKING := [
	"A tin box sits open on a ledge of rock, in the light that comes down a chimney in the roof. In it is a sheet from the same stack as the bare one in your pack. Its label reads: \"The Guardian of Yosemite.\"",
	"There's no plant on it, and no outline of one. Where the specimen should be the sheet is cut away, and behind it, hung on the rock, is a small looking-glass.",
	"You lean in to read the collector's line. Your own face looks back at you, with pine needles in your hair and the press under your arm.",
	"That is the specimen. The Lost Guardian of Yosemite is you.",
	"Collected for the Guardian of Yosemite. Every label meant you.",
	# (here the sightings are read back, branch by branch: read_back())
	"Sand shifts behind you. You turn around.",
	"They're all here. Everyone you've met is standing in the sand of the cave floor, as if they'd been walking up the talus behind you the whole way.",
]
## The last of LOOKING once some of them have passed away (Memorials).
const SOME_GONE := "They're here. Everyone who still can be is standing in the sand of the cave floor, and there's a lit lantern for everyone who can't."
## Where in LOOKING the sightings are read back (before this line).
const READ_BACK_AT := 5
## Where the looking-glass fills the screen (GuardianReveal): after you lean
## in and see your own face.
const LEAN_IN := 3
## Each sighting (GuardianSearch.SIGHTINGS, by quest) as a few words for the
## read-back. "" leaves it out (Clark's opening news isn't a sighting). A
## sighting not listed here is read back as "what <witness> heard".
const SHORT := {
	"clark_register": "",
	"partner_apron": "the speck on the Apron at sunrise",
	"eichorn_apron": "the walker who went up to the rim without the trail",
	"robbins_clean": "the climber who left no scratch on Nutcracker",
	"salathe_steel": "the one axle taken at El Portal",
	"johnson_astroman": "the figure in Ansel Adams's negative",
	"harding_summit": "the headlamp on the Nose",
	"muir_glacier": "the climber on the Lyell ice",
	"enid_rim": "the snow plant drawn and never picked",
	"muir_cassiope": "the figure in the Tuolumne heather",
	"clark_last_page": "the Register carried the length of the Valley",
	"enid_full_press": "the plants pressed and never signed",
	"clark_guardian_rounds": "the pages left at the five camps",
	"ansel_muir_trail": "the John Muir Trail mailed to Washington, unsigned",
	"hodges_through_hike": "the walker on Donohue Pass at sunrise",
	"hodges_blaze_gap": "the rubbing taken at the old blaze on Snow Creek",
}
## In GATHERING, where the narrator names the Native keepers you've met.
const NATIVE_KEEPERS := "native_keepers"
const NATIVE_CAST: Array[String] = ["tenaya", "maggie_howard", "lucy_telles", "maria_lebrado", "carrie_bethel"]
## What they say, in order: [character id, line]. An empty id is the narrator,
## and NATIVE_KEEPERS is the narrator naming the Native keepers.
const GATHERING := [
	["galen_clark", "It was you. It was you all along."],
	["james_lamon", "Moved in right beside the Guardian's camp the very first night. I ought to have said something."],
	["enid_michael", "I gave you a press full of empty sheets, and you filled every one. Nobody else was ever going to."],
	["clare_hodges", "I looked for a name in the files. It couldn't have been there. You hadn't done the walking yet."],
	["dick_leonard", "You held the rope for every one of us, one way or another. That's a Guardian's work too."],
	["royal_robbins", "And you left the rock the way you found it."],
	["warren_harding", "Mostly."],
	["beverly_johnson", "I told you. Look for the work, not the person."],
	["ansel_adams", "I'll print that negative again tonight. I think I'll be able to make out the face."],
	["bridget_degnan", "You never once came by without carrying something for somebody."],
	["jennie_curry", "I'll give that empty tent to somebody who needs one. The Guardian has a camp."],
	["john_muir", "The mountains did notice. I'm nearly sure of it now."],
	["wren_alvarez", "First tick to last. I knew on Firefall Slab."],
	["ahwahnee_chef", "Somebody had better feed all these people. I've sent a pot down to your camp, Guardian."],
	["greg", "Two clean stops, every time. I could tell from your first back cast."],
	["jo_tolliver", "Everybody gets found. I told you. Even the Guardian."],
	["mateo_reyes", "I brought a litter, just in case."],
	["michael_kochakji", "Somebody's always looking for somebody. I just never thought it'd be the whole park."],
	["thomas_hill", "I painted the light on these cliffs for thirty years, and never once caught a better subject than this."],
	["francois_matthes", "Rivers, glaciers, and now you. Every era leaves a careful mark on the Valley."],
	["arthur_bellamy", "Every train I ever signed for brought something the Valley needed. Turns out the best arrival walked in on foot."],
	["marit_solberg", "Kick, and glide. I said it to you once at Badger Pass. You were listening the whole time, weren't you?"],
	["tina", "I left my bike at the rack and walked up. No riding on the dirt, not even for this."],
	["dara_whitlow", "I turned my headlamp off to come in. Old habit. I wanted to see it the way the dark sees it."],
	["cobble", "Fourteen years I held that torch for Megatron. Then I handed it to you. Best trade I ever made, and I've traded for a lot of King Cobra."],
	["nic_fiore", "Where do the beginners ski? I asked that in 1947. Now I know: they start anywhere, and some of them end up here."],
	["joseph_grinnell", "Date, place, height, and who was there. You'll want to write this one down."],
	[NATIVE_KEEPERS, ""],
	["galen_clark", "Every one of us kept this valley for a while, and every one of us was afraid there'd be nobody after. We were all looking for the Guardian, and the whole time you were the one doing the looking."],
	["galen_clark", "You had to do all of it to find this out. None of it was ever a test. It was the work, and the work is what a Guardian is. Who hung that glass, I can't tell you. Somebody who knew the job better than I did."],
]
## Where the crowd stands: five rows across the cave, with the way to the
## mirror left open down the middle.
const COLUMNS := [120, 200, 280, 360, 600, 680, 760, 840]
const ROWS := [288, 336, 384, 432, 480]
## Seconds between one row of the crowd coming in and the next.
const ROW_DELAY := 0.55

var _busy := false


func get_prompt() -> String:
	return "Look in the looking-glass"


func interact(player: Player) -> void:
	if _busy:
		return
	if QuestLog.is_completed(QuestLog.FINALE_QUEST):
		get_tree().call_group("hud", "show_info", "The Guardian of Yosemite", "The looking-glass, the tin box, and the last sheet. It's still you.")
		return
	if not QuestLog.active.has(QuestLog.FINALE_QUEST):
		get_tree().call_group("hud", "show_message", "A small looking-glass, hung on the rock over a tin box.")
		return
	_busy = true
	player.can_act = false
	var box := DialogueBox.open(player)
	if DisplayServer.get_name() == "headless":
		# the tests: the words alone
		await box.say(narrate(LOOKING.slice(0, READ_BACK_AT)))
		await box.say(narrate(read_back()))
	else:
		# you lean in, and the looking-glass fills the screen (GuardianReveal):
		# your face in the cut-away, your name on the label, the sightings
		await box.say(narrate(LOOKING.slice(0, LEAN_IN)))
		box.close()
		var reveal := GuardianReveal.play_for(player)
		await reveal.finished
		box = DialogueBox.open(player)
		if reveal.is_skipped():
			await box.say(narrate(LOOKING.slice(LEAN_IN, READ_BACK_AT)))
			await box.say(narrate(read_back()))
		else:
			# the reveal said "That is the specimen..." itself
			await box.say(narrate(LOOKING.slice(LEAN_IN + 1, READ_BACK_AT)))
	await box.say(narrate(LOOKING.slice(READ_BACK_AT, LOOKING.size() - 1)))
	gather()
	player.facing = Vector2i.DOWN
	player.interaction_area.position = Vector2(player.facing) * 24.0
	await box.say(narrate([LOOKING.back() if Memorials.gone.is_empty() else SOME_GONE]))
	await box.say(gathering_lines())
	await box.say(QuestLog.find_guardian())
	await box.say(walk_out_lines())
	box.close()
	# the theme fades as you walk home; the world's sounds come back
	Sound.score("")
	Sound.set_ambience("world")
	# everyone walks you home to a supper at your camp (GuardianFeast); the
	# credits roll when you turn in, and then comes the Guardian's Year
	walk_home()
	player.can_act = true
	_busy = false


## Narrator lines for a DialogueBox.
static func narrate(texts: Array) -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	for text: String in texts:
		lines.append({"speaker": "", "text": text})
	return lines


## The sightings read back, a line for each branch of the story they came
## from (StoryTree): the walls, the press book, the lens, the backcountry.
## Only the ones the player has, so an optional branch they never walked
## isn't read back to them.
static func read_back() -> PackedStringArray:
	var out := PackedStringArray()
	for group: Dictionary in StoryTree.sightings_by_branch():
		var words := PackedStringArray()
		for sighting: Dictionary in group.sightings:
			var short: String = SHORT.get(sighting.quest, "")
			if not SHORT.has(sighting.quest):
				var who := QuestLog.get_character(sighting.who)
				short = "what %s heard" % (who.display_name if who else String(sighting.who))
			if short != "":
				words.append(short)
		if words.is_empty():
			continue
		var label: String = group.branch.get("mirror", "And in the Register")
		out.append("%s: %s." % [label, _list(words)])
	out.append("Every sighting, the whole time.")
	return out


## "a, b and c".
static func _list(words: PackedStringArray) -> String:
	if words.size() == 1:
		return words[0]
	return "%s and %s" % [", ".join(words.slice(0, words.size() - 1)), words[words.size() - 1]]


## Whether the player has met [param character_id] (talked with them, or
## done something for them), so nobody they've never met speaks in the cave.
static func has_met(character_id: String) -> bool:
	return character_id == "" or character_id == "galen_clark" \
		or int(Friendship.points.get(character_id, 0)) > 0 or Friendship.talked.has(character_id)


## The narrator names the Native keepers the player has met, by name only:
## nothing is put in their mouths (approved by Cory, 2026-12-16).
static func native_keepers_line() -> String:
	var names: Array[String] = []
	for id: String in NATIVE_CAST:
		if has_met(id):
			var character := QuestLog.get_character(id)
			names.append(character.display_name if character else id)
	if names.is_empty():
		return ""
	var who := names[0]
	if names.size() == 2:
		who = "%s and %s" % names
	elif names.size() > 2:
		who = ", ".join(PackedStringArray(names.slice(0, -1))) + " and " + names[-1]
	var lanterns := NATIVE_CAST.filter(func(id: String) -> bool: return has_met(id) and Memorials.is_gone(id)).size()
	if lanterns > 0:
		return "%s kept this valley longest of all. %s" % [who, "There's a lantern lit in the sand for %s." % who if names.size() == 1
				else "There's a lantern lit for each of them." if lanterns == names.size()
				else "Some of them are here, and there's a lantern lit for each one who isn't."]
	return "%s %s here too, who kept this valley longest of all." % [who, "is" if names.size() == 1 else "are"]


## GATHERING as lines for a DialogueBox, each under its speaker's name: Clark,
## the narrator, and everyone else the player has met.
static func gathering_lines() -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	var gone := PackedStringArray()
	for entry: Array in GATHERING:
		if entry[0] == NATIVE_KEEPERS:
			var native_line := native_keepers_line()
			if native_line != "":
				lines.append({"speaker": "", "text": native_line})
			continue
		if not has_met(entry[0]):
			continue
		var character := QuestLog.get_character(entry[0])
		if Memorials.is_gone(entry[0]):
			gone.append(character.display_name)
			continue
		lines.append({"speaker": character.display_name if character else "", "text": entry[1]})
	# Clark's last words close it, so the lanterns come just before them
	if not gone.is_empty():
		var at := maxi(0, lines.size() - 2)
		lines.insert(at, {"speaker": "", "text": "%s here only as %s. You know what each of them would have said." % [
			"%s is" % gone[0] if gone.size() == 1 else "%s are" % Memorials._list(gone),
			"a lantern, lit and set down in the sand" if gone.size() == 1 else "lanterns, lit and set down in the sand"]})
	return lines


## Leaving the cave.
static func walk_out_lines() -> Array[Dictionary]:
	var lines := narrate(["Outside, the light is going gold on the Royal Arches. Somebody has brought bread. Somebody has brought a rope, out of habit."])
	lines.append_array(GuardianFeast.arrival_lines())
	return lines


## Takes you home to the supper at your camp, in the evening.
func walk_home() -> void:
	# By the minutes, not the hour: after midnight the hour reads 0 or 1, and
	# "wait for the evening" ran the clock on into the 2 AM curfew.
	var evening := GuardianFeast.EVENING * 60
	if GameClock.minutes < evening:
		GameClock.advance_minutes(evening - GameClock.minutes)
	get_tree().call_group("world", "go_to_region", Park.HOME_REGION, Park.HOME_SPAWN, 0)
	get_tree().call_group("hud", "show_message", GuardianFeast.HINT)


## The game's last words (at the end of the supper, before the credits).
static func closing_lines() -> Array[Dictionary]:
	return narrate([
		"The fire burns down. One by one they say goodnight and go home by their own trails, and the meadow is quiet, and the camp is yours.",
		# (the numbers are on the credits now: EndCredits.stats)
		"The end of Valley Days. The Valley is still open, and it has a Guardian.",
	])


## One sentence on how far each branch of the story got: routes, plants,
## animals, photographs and High Sierra Camps, leaving out what you never
## started.
static func tally() -> String:
	var parts := PackedStringArray(["%d of %d routes on your tick list" % [Guidebook.ticked_count(), Guidebook.routes().size()],
		"%d of %d plants in your press book" % [Herbarium.count(), Herbarium.total()]])
	if FieldLog.count() > 0:
		parts.append("%d of %d animals in your field log" % [FieldLog.count(), FieldLog.total()])
	if Photos.has_camera() and Photos.listed_count() > 0:
		parts.append("%d of %d pictures from Ansel's list" % [Photos.listed_count(), Photos.SHOT_LIST.size()])
	return "You finished with %s." % _list(parts)


## Where the [param i]th of the cast stands, from the mirror.
static func _place_of(i: int) -> Vector2:
	return Vector2(COLUMNS[i % COLUMNS.size()] - 480, ROWS[(i / COLUMNS.size()) % ROWS.size()] - 192)


## Stands everyone in the Register (and the invented staff) in the cave
## behind the player, facing the mirror. Safe to call again.
func gather() -> void:
	var entities := get_parent()
	if not get_tree().get_nodes_in_group("guardian_crowd").is_empty():
		return
	var cast: Array[CharacterData] = QuestLog.CHARACTERS + QuestLog.STAFF
	for i in cast.size():
		if Memorials.is_gone(cast[i].id):
			var lantern := Sprite2D.new()
			lantern.name = "Lantern_" + cast[i].id
			lantern.texture = LANTERN
			lantern.offset = Vector2(0, -LANTERN.get_height() / 2.0)
			lantern.position = entities.to_local(global_position) + _place_of(i)
			lantern.add_to_group("guardian_lanterns")
			entities.add_child(lantern)
			continue
		var npc: NPC = NPC_SCENE.instantiate()
		npc.name = "Crowd_" + cast[i].id
		npc.character = cast[i]
		npc.stands_still = true
		npc.facing = Vector2i.UP
		npc.position = entities.to_local(global_position) + _place_of(i)
		npc.add_to_group("guardian_crowd")
		npc.modulate.a = 0.0
		entities.add_child(npc)
		# row by row, the back of the cave first, as if they'd just come in
		var row := (i / COLUMNS.size()) % ROWS.size()
		var delay := (ROWS.size() - 1 - row) * ROW_DELAY
		npc.create_tween().tween_property(npc, "modulate:a", 1.0, 0.8).set_delay(delay)
	for row in ROWS.size():
		get_tree().create_timer(row * ROW_DELAY).timeout.connect(func() -> void: Sound.play("step_dirt", -8.0))
