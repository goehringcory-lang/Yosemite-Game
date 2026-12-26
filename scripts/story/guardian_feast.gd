class_name GuardianFeast
extends Node2D
## After the looking-glass: everyone walks you home from the cave, and
## there's a supper round the fire at your camp (the Ahwahnee's chef brings
## the kitchen). You can talk to each of them once, and the sign goes up:
## the Guardian's camp. When you're ready, turn in at your cabin: the credits
## roll, and in the morning the Guardian's Year begins.
##
## It's waiting from the moment the finale is done until you've slept
## through it (QuestLog.unlocks FEAST_DONE), so quitting halfway just means
## the supper is still going when you come back to camp.
##
## Who comes: the people with a line below. Native characters' words wait on
## tribal review (STORY.md), and so does whether they're part of a scene the
## game invented, so the feast doesn't put them in it.

const FEAST_DONE := "guardian_feast"
## The supper starts this hour (24h), if you come out of the cave earlier.
const EVENING := 18
const NAME := "GuardianFeast"

## Each guest's one line at the supper: [character id, line].
const LINES := [
	["galen_clark", "Sit down, Guardian. No, there. That's your fire. I'll take the stump."],
	["james_lamon", "First night you slept in my old cabin I nearly told you whose spot it was out front. Glad I didn't. You'd have moved."],
	["jennie_curry", "There. The Guardian has a camp. David would have put a sign up the first day, and spelled it wrong."],
	["ahwahnee_chef", "Bread, a roast, and a pudding in your own Dutch oven, if you've got one. Don't tell the hotel."],
	["enid_michael", "Look at that bird bath. You'll have a junco in it at dawn, and a field guide's worth of company by summer."],
	["clare_hodges", "I've closed the Guardian file. One name in it. It took me a while to look at who was standing in my office."],
	["dick_leonard", "We tied in on Swan Slab, and look at you now. Pass the bread down, would you? Belayer's privilege."],
	["jules_eichorn", "I've been wanting to ask: when you topped out on the Spire, did you sign the register? Good. Then it's official."],
	["bestor_robinson", "The Section's going to want you on the practice days. As an instructor, this time."],
	["royal_robbins", "I won't ask how many pitons you placed. I'll just assume none."],
	["warren_harding", "Somebody find me a glass. A Guardian's camp ought to have a toast in it, and I volunteer."],
	["john_salathe", "That pot crane will outlast all of us. Good steel. Good fire. Good."],
	["beverly_johnson", "You did most of it alone. That's not the same as doing it by yourself. You figured that out."],
	["george_anderson", "I drilled my way up Half Dome to see the top. You walked the whole park to see the people. Better climb."],
	["james_mccauley", "No Firefall tonight, I'm afraid. Just this one. It'll do."],
	["ansel_adams", "I printed that negative again. You can make out the face now. I'll bring it around."],
	["bridget_degnan", "I brought the first loaves. Somebody had to, and it was always going to be me."],
	["john_muir", "The mountains are glad of you. I'm nearly sure of it. I'm quite sure of it, in fact."],
	["wren_alvarez", "First tick to last. I'm still calling you Guardian on belay, and you can't stop me."],
	["mountain_shop", "Marty here. I've already put a sign in the shop window: Outfitters to the Guardian. You don't mind."],
	["greg", "Your fish board's coming along. Next season we'll fill it."],
	["jo_tolliver", "Everybody gets found. The Guardian too. Eat something, you look like you walked the whole park."],
	["mateo_reyes", "I brought the first-aid kit to a supper. Old habit. Pass me a roll."],
	["michael_kochakji", "I closed the post office early for this. First time in nine summers. The boxes can wait."],
	["thomas_hill", "Look at that firelight on the oak bark. Do not move a muscle. I am remembering this for tomorrow's canvas."],
	["francois_matthes", "I left the contour map on the table at Glacier Point. Tonight belongs to the people who live inside the lines."],
	["arthur_bellamy", "Left the switch lantern burning down in El Portal and caught the last stage up. Wouldn't miss the Guardian's supper."],
	["marit_solberg", "I skied down from Badger Pass and hitched the rest. Somebody pass me a plate before my legs notice."],
	["tina", "I brought a pie up in my basket. It got here. I won't say what shape it's in."],
	["dara_whitlow", "Supper under the open sky. When the fire burns low, look up. I'll show you where to start."],
	["cobble", "I walked down from Glen Aulin with a can in each pocket. One's for you, Guardian. The other one's also for me."],
	["nic_fiore", "Bon appétit, Guardian! I came down from Badger Pass for this. The snow will wait. The snow always waits."],
	["joseph_grinnell", "Great horned owl, behind the cabin, two hoots and three. Don't look at me like that. I'm off duty, mostly."],
]
## The ring of guests round the campfire (offsets from the fire).
const SEATS := [
	Vector2(-64, -40), Vector2(-20, -60), Vector2(28, -58), Vector2(70, -36), Vector2(84, 6), Vector2(70, 46),
	Vector2(30, 66), Vector2(-14, 70), Vector2(-60, 54), Vector2(-88, 14), Vector2(-112, -32), Vector2(-68, -84),
	Vector2(-14, -100), Vector2(44, -96), Vector2(102, -70), Vector2(128, -18), Vector2(126, 40), Vector2(96, 92),
	Vector2(40, 108), Vector2(-24, 112), Vector2(-86, 98), Vector2(-130, 60), Vector2(-150, 4), Vector2(-138, -66),
	Vector2(-100, -112), Vector2(14, -130), Vector2(132, -96), Vector2(-56, -128), Vector2(76, -128), Vector2(-160, -40),
	Vector2(160, 72), Vector2(-112, 126), Vector2(168, -32),
]
const FIRE := Vector2(420, 400)

const NPC_SCENE := preload("res://scenes/story/npc.tscn")

## Guests talked to at this supper (not saved: the supper is one evening).
var talked: Dictionary = {}
## The guests seated round the fire. Kept here, not looked up by group: the
## group can't see them while the homestead is out of the tree (World keeps
## the regions you've left) or before they're added (that's deferred), and a
## look that found nobody seated everyone again, on every quest change.
var _guests: Array = []


## True from the end of the finale until you've slept the supper off.
static func is_pending() -> bool:
	return QuestLog.is_completed(QuestLog.FINALE_QUEST) and not QuestLog.is_unlocked(FEAST_DONE)


## The supper at the homestead, if one is laid on there (null otherwise).
static func at(tree: SceneTree) -> GuardianFeast:
	for node in tree.get_nodes_in_group("guardian_feast"):
		if node.is_inside_tree() and node.is_visible_in_tree() and not Region.staged(node) and is_pending():
			return node
	return null


func _ready() -> void:
	name = NAME
	add_to_group("guardian_feast")
	QuestLog.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	_guests = _guests.filter(func(guest) -> bool: return is_instance_valid(guest) and not guest.is_queued_for_deletion())
	var pending := is_pending()
	if pending and _guests.is_empty():
		_seat_guests()
	elif not pending and not _guests.is_empty():
		for guest in _guests:
			guest.queue_free()
		_guests.clear()


## A guest's line changes if a side story of theirs is done: character id ->
## [quest id, line]. Wren, once she's guiding, says so at the supper.
const LINES_AFTER := {
	"wren_alvarez": ["wren_long_way", "Assistant guide Alvarez, reporting for supper. My first client gets the best seat. ...You're already in it. Good."],
}


## What [param entry]'s guest says at the supper.
static func line_for(entry: Array) -> String:
	var after: Array = LINES_AFTER.get(entry[0], [])
	if not after.is_empty() and QuestLog.is_completed(after[0]):
		return after[1]
	return entry[1]

## Seats everyone with a line round the campfire, facing it.
func _seat_guests() -> void:
	var entities := get_parent()
	if entities == null:
		return
	var seat := 0
	for entry: Array in LINES:
		var character := QuestLog.get_character(entry[0])
		if character == null or character.needs_tribal_review or seat >= SEATS.size():
			continue
		# a lantern keeps the seat of someone who has passed away
		if Memorials.is_gone(character.id):
			var lantern := Sprite2D.new()
			lantern.name = "Lantern_" + character.id
			lantern.texture = GuardianMirror.LANTERN
			lantern.offset = Vector2(0, -GuardianMirror.LANTERN.get_height() / 2.0)
			lantern.position = FIRE + SEATS[seat]
			entities.add_child.call_deferred(lantern)
			_guests.append(lantern)
			seat += 1
			continue
		var npc: NPC = NPC_SCENE.instantiate()
		npc.name = "Guest_" + character.id
		npc.character = character
		npc.stands_still = true
		var at: Vector2 = FIRE + SEATS[seat]
		npc.position = at
		var toward := FIRE - at
		npc.facing = Vector2i(signi(int(toward.x)), 0) if absf(toward.x) > absf(toward.y) else Vector2i(0, signi(int(toward.y)))
		npc.say_instead = PackedStringArray([line_for(entry)])
		npc.add_to_group("feast_guest")
		npc.talked_to.connect(func() -> void: talked[character.id] = true)
		entities.add_child.call_deferred(npc)
		_guests.append(npc)
		seat += 1


## What you hear when you walk in, and what the HUD says.
static func arrival_lines() -> Array[Dictionary]:
	var lines := GuardianMirror.narrate([
		"Everyone walks you home: down the talus, across the meadow in the last light, to your camp under the oaks.",
		"Somebody has lit your fire. The Ahwahnee's chef has brought the kitchen. There's a new sign by your cabin door, carved by a lot of people and not very well: THE GUARDIAN'S CAMP.",
	])
	if not Memorials.gone.is_empty():
		lines.append({"speaker": "", "text": "The lanterns have come down from the cave as well. Each one has been given a seat by the fire."})
	return lines


## The first morning after the credits, the first of the Guardian's Year:
## said when you wake (World.sleep), once.
const MORNING_AFTER := "Morning. Smoke from the fire ring under the apple trees: somebody kept it in for you. The first day of the Guardian's Year."
static var morning_after := false

const HINT := "Talk to everyone around the fire. When you're ready, go to bed in your cabin."


## Ends the supper: the game's last words, the credits, and the guests go
## home. Your bed then puts you to bed as usual.
func finish() -> void:
	await end_supper(get_tree())


## [method finish] from anywhere (your bed is indoors, away from the fire).
static func end_supper(tree: SceneTree) -> void:
	if not is_pending():
		return
	var world := tree.get_first_node_in_group("world")
	var player: Player = world.player if world else null
	var headless := DisplayServer.get_name() == "headless"
	if player and not headless:
		player.can_act = false
		var box := DialogueBox.open(player)
		await box.say(GuardianMirror.closing_lines())
		box.close()
	if not QuestLog.is_unlocked(FEAST_DONE):
		QuestLog.unlocks.append(FEAST_DONE)
	if not headless:
		await EndCredits.roll(tree).finished
	# the next morning says so (World.sleep: MORNING_AFTER)
	morning_after = true
	QuestLog.changed.emit()
	if player:
		player.can_act = true
