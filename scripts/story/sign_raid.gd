extends Node
## The Sign Raid: a prank between High Sierra Camp crews. The Glen Aulin
## crew sends a dare down with the laundry (Michael Kochakji's quest
## "kochakji_sign_raid"): lift the Vogelsang camp sign off its posts while
## the Vogelsang crew is at supper or asleep, carry it down Rafferty Creek,
## through Tuolumne Meadows and down the river, and hang it over the Glen
## Aulin dining tent. A few days later Vogelsang quietly takes it home.
##
## The sign goes through four states:
##   HOME     on its posts at Vogelsang
##   CARRIED  under your arm (the hsc_vogelsang_sign item), bare posts at
##            Vogelsang
##   HUNG     over the Glen Aulin dining tent, bare posts at Vogelsang
##   RETURNED back on its posts, HOME_AFTER days after it was hung (or when
##            the camps close), with a note left at Glen Aulin
## The regions themselves are never edited: the camp's InfoSign is dressed
## at runtime (its sprite, prompt and what reading it does), and the board
## over the Glen Aulin dining tent is a sprite added beside it.
##
## The crews notice (crew_line, said before a crew member's usual line, once
## a day each), and so do the packers and the other camps' crews if you walk
## past them with it. Crew lore, invented for the game: the crews are
## invented people, and the sign always goes home.

signal changed

const QUEST := "kochakji_sign_raid"
const ITEM := "hsc_vogelsang_sign"
## Set when the sign comes off its posts, and when it's hung at Glen Aulin
## (the quest's step).
const LIFTED := "hsc_sign_lifted"
const HUNG := "hsc_sign_hung"

const FROM_CAMP := "vogelsang"
const TO_CAMP := "glen_aulin"
## The InfoSign node of each camp's sign, in the camp's region.
const SIGN_NODE := {"vogelsang": "CampSign", "glen_aulin": "CampSign"}
const POSTS_TEXTURE := preload("res://assets/sprites/sign_raid/vogelsang_posts.png")
const BOARD_TEXTURE := preload("res://assets/sprites/sign_raid/vogelsang_board.png")

## When the Vogelsang crew isn't looking (hours, from inclusive, to
## exclusive, wrapping past midnight): supper in the dining tent, and after
## everyone's gone to bed until the cook gets up.
const SUPPER := Vector2i(18, 20)
const NIGHT := Vector2i(22, 5)
## How near the Glen Aulin dining tent (pixels) you hang it.
const HANG_REACH := 120.0
## Where the board hangs, from the dining tent marker.
const HANG_OFFSET := Vector2(-4, -72)
## Days it hangs at Glen Aulin before Vogelsang takes it home.
const HOME_AFTER := 4
## Days the crews still talk about it once it's home.
const TALK_AFTER := 7

enum State { HOME, CARRIED, HUNG, RETURNED }

const PACKERS := ["tuolumne_packer_lead", "tuolumne_packer"]

## What each crew says, by camp and the sign's state ("before" is the quest
## started and the sign still home). Each list is said one line a day, in
## turn, by whichever of the crew you talk to; a role's own line wins if it
## has one ("<camp>:<role>" keys).
const LINES := {
	"glen_aulin:before": {
		"cook": "Vogelsang hung OUR sign over THEIR dining tent last summer. For a week. I served pancakes under it in my dreams.",
		"housekeeper": "The Vogelsang crew sits down to supper at six, same as us. Nobody watches a sign at supper.",
		"manager": "I manage a camp. I see nothing. I hear nothing. Supper's at six.",
	},
	"glen_aulin:carried": {
		"cook": "Is that... it is! Over the dining tent, quick, before somebody comes down the trail!",
		"housekeeper": "You carried that the whole way? Hang it over the dining tent. I'll hold the ladder. We don't have a ladder.",
		"manager": "I don't see a sign. Over the dining tent would be a nice place for it, if there were one.",
	},
	"glen_aulin:hung": {
		"cook": "Look at it up there. Supper tastes better under it. Science.",
		"housekeeper": "I polished it this morning. Is that weird? That's a little weird.",
		"manager": "What sign? I manage a camp. ...It does look good up there.",
	},
	"glen_aulin:returned": {
		"cook": "It's GONE. They left a note on the tent pole: \"Nice try. -V.\" Fine. Next summer.",
		"housekeeper": "Somebody walked twelve miles in the dark for that sign. Twice now. I respect it.",
		"manager": "Signs come, signs go. The cake stays.",
	},
	"vogelsang:before": {
		"cook": "Glen Aulin sends their regards, I bet. They always do, about this time of summer.",
		"housekeeper": "Highest camp on the loop, and the handsomest sign. Look at it on its posts.",
		"manager": "Lovely evening. Supper's at six. Everybody comes to supper. Every single one of us.",
	},
	"vogelsang:carried": {
		"cook": "Hm? No, I didn't see anything. I was at the stove.",
		"housekeeper": "Somebody borrowed our sign. I have suspicions, and they live by a waterfall.",
		"manager": "Has anyone seen our... no. Never mind. I'm sure it's fine. I'm sure it's FINE.",
	},
	"vogelsang:hung": {
		"cook": "Mind the splinters, did you? Good.",
		"housekeeper": "Our posts look so lonely. Look at them. Two posts and no sign.",
		"manager": "We'll get it back. Revenge is a dish best served at ten thousand feet.",
	},
	"vogelsang:returned": {
		"cook": "Our sign came home. Walked in by itself in the night, funny thing.",
		"housekeeper": "Tell Glen Aulin we said hello. Nicely.",
		"manager": "It's back on its posts. Crew business, all settled. Guests, don't get ideas.",
	},
}
## Any other camp's crew, while you carry it in (with %s their own camp).
const BYSTANDER := "Is that Vogelsang's sign under your arm? I didn't see anything. Crew business. %s's sign is staying right where it is, thanks."
## The packers at Tuolumne, while you carry it.
const PACKER_LINES := {
	"tuolumne_packer_lead": "That's Vogelsang's sign. I carry their eggs up that hill twice a week. I never saw you.",
	"tuolumne_packer": "Want it on a mule? ...No. If Hank finds it in a pannier he'll have to tell Vogelsang. Keep walking.",
}
## The bare posts at Vogelsang, read while the sign is away.
const POSTS_TITLE := "Two Bare Posts"
const POSTS_TEXT := "Two posts, four bolt holes and no sign. Somebody has been here with a wrench. Pinned to one post, in pencil: \"Whoever you are, Glen Aulin, we know where you sleep. -V\""

var state := State.HOME
## The day (Friendship.today()) the sign was hung at Glen Aulin.
var hung_day := -1
## The day it went home to Vogelsang.
var returned_day := -1
## Crew id -> the day they last said a prank line, so it's once a day each.
var _said: Dictionary = {}

var _poll := 0.0
## Stands in for the World in tests (anything with a region).
var world_override: Node


func _ready() -> void:
	add_to_group("persist")
	GameClock.day_started.connect(_on_day_started.unbind(3))


func start_new_game() -> void:
	state = State.HOME
	hung_day = -1
	returned_day = -1
	_said = {}
	changed.emit()


func is_active() -> bool:
	return QuestLog.active.has(QUEST)


# ------------------------------------------------------------------ lifting

## Whether the Vogelsang crew is busy enough now (supper, or asleep).
static func crew_busy(hour_in_range: Callable = GameClock.hour_in_range) -> bool:
	return hour_in_range.call(SUPPER.x, SUPPER.y) or hour_in_range.call(NIGHT.x, NIGHT.y)


## Whether the sign on its posts at Vogelsang can come off now (the quest is
## on and it's still home).
func can_lift() -> bool:
	return is_active() and state == State.HOME and not QuestLog.is_unlocked(HUNG) and HighSierraCamps.is_open(FROM_CAMP)


## You try to take the sign: it comes off if the crew's busy. Returns the
## message to show.
func try_lift() -> String:
	if not can_lift():
		return ""
	if not crew_busy():
		return "Walt Pruitt is watching from the kitchen door, drying a pot very slowly. Better come back at supper, or after the camp's gone to bed."
	state = State.CARRIED
	Inventory.add(ITEM)
	var note := "You lift the Vogelsang sign off its posts. Tucked behind it is a folded note: \"Took you long enough. Mind the splinters. -W\""
	QuestLog.mark_event(LIFTED)
	changed.emit()
	_refresh_shown()
	return note


# ------------------------------------------------------------------ hanging

## At Glen Aulin with the sign, near the dining tent: up it goes.
func try_hang(near_dining_tent: bool) -> bool:
	if state != State.CARRIED or Inventory.count(ITEM) == 0 or not near_dining_tent or not HighSierraCamps.is_open(TO_CAMP):
		return false
	Inventory.remove(ITEM, Inventory.count(ITEM))
	state = State.HUNG
	hung_day = Friendship.today()
	QuestLog.mark_event(HUNG, "You hang the Vogelsang sign over the Glen Aulin dining tent. Ben Takahashi comes out of the kitchen with a spatula, looks at it for a long moment, and starts to laugh.")
	changed.emit()
	_refresh_shown()
	return true


# ------------------------------------------------------------------ going home

func _on_day_started() -> void:
	if state == State.HUNG and Friendship.today() - hung_day >= HOME_AFTER:
		go_home()
	elif state == State.HUNG and not HighSierraCamps.is_open(TO_CAMP):
		go_home()


## Vogelsang takes their sign home in the night.
func go_home() -> void:
	if state != State.HUNG:
		return
	state = State.RETURNED
	returned_day = Friendship.today()
	_said = {}
	changed.emit()
	_refresh_shown()


# ------------------------------------------------------------------ crews

## The camp and state key for LINES, or "".
func _state_key() -> String:
	match state:
		State.HOME:
			return "before" if is_active() else ""
		State.CARRIED:
			return "carried"
		State.HUNG:
			return "hung"
		State.RETURNED:
			return "returned" if Friendship.today() - returned_day < TALK_AFTER else ""
	return ""


## What [param character_id] says about the sign today, or "" (said once a
## day each). Camp crews are "hsc_<camp>_<role>".
func crew_line(character_id: String) -> String:
	var line := line_for(character_id)
	if line == "" or int(_said.get(character_id, -1)) == Friendship.today():
		return ""
	_said[character_id] = Friendship.today()
	return line


## What [param character_id] would say about the sign now, or "".
func line_for(character_id: String) -> String:
	var key := _state_key()
	if key == "":
		return ""
	if character_id in PACKERS:
		return PACKER_LINES.get(character_id, "") if state == State.CARRIED else ""
	if not character_id.begins_with("hsc_"):
		return ""
	var role := character_id.get_slice("_", character_id.get_slice_count("_") - 1)
	var camp := character_id.trim_prefix("hsc_").trim_suffix("_" + role)
	if camp == FROM_CAMP or camp == TO_CAMP:
		return str(LINES.get("%s:%s" % [camp, key], {}).get(role, ""))
	if state == State.CARRIED:
		return BYSTANDER % _camp_short(camp)
	return ""


func _camp_short(camp: String) -> String:
	var info: Dictionary = HighSierraCamps.info(camp)
	return str(info.get("short", camp.capitalize()))


# ------------------------------------------------------------------ the world

func _world() -> Node:
	if is_instance_valid(world_override):
		return world_override
	if not is_inside_tree():
		return null
	return get_tree().get_first_node_in_group("world")


func _process(delta: float) -> void:
	_poll -= delta
	if _poll > 0.0:
		return
	_poll = 0.3
	var world := _world()
	if world == null or world.get("region") == null:
		return
	var region: Region = world.region
	var camp := HighSierraCamps.camp_in(region.region_id)
	if camp != FROM_CAMP and camp != TO_CAMP:
		return
	_dress(region, camp)
	if camp == TO_CAMP and state == State.CARRIED:
		var player: Node2D = world.get("player")
		var tent := region.get_spawn(HighSierraCamps.marker(TO_CAMP, "dining_tent"))
		if player and tent and player.global_position.distance_to(tent.global_position) <= HANG_REACH:
			try_hang(true)


## Puts the camp's sign (and the hung board) the way the raid has them.
func _refresh_shown() -> void:
	var world := _world()
	if world == null or world.get("region") == null:
		return
	var camp := HighSierraCamps.camp_in(world.region.region_id)
	if camp == FROM_CAMP or camp == TO_CAMP:
		_dress(world.region, camp)


func _dress(region: Region, camp: String) -> void:
	if region.entities == null:
		return
	if camp == FROM_CAMP:
		var sign := region.entities.get_node_or_null(SIGN_NODE[FROM_CAMP]) as InfoSign
		if sign == null:
			return
		var sprite := sign.get_node_or_null("Sprite") as Sprite2D
		if not sign.has_meta("raid_texture") and sprite:
			sign.set_meta("raid_texture", sprite.texture)
		var away := state == State.CARRIED or state == State.HUNG
		if sprite:
			sprite.texture = POSTS_TEXTURE if away else sign.get_meta("raid_texture")
		sign.read_instead = _read_posts if away or can_lift() else Callable()
		sign.prompt_instead = _lift_prompt if can_lift() else Callable()
	elif camp == TO_CAMP:
		var board := region.entities.get_node_or_null("RaidBoard") as Sprite2D
		var show := state == State.HUNG
		if show and board == null:
			var tent := region.get_spawn(HighSierraCamps.marker(TO_CAMP, "dining_tent"))
			if tent == null:
				return
			board = Sprite2D.new()
			board.name = "RaidBoard"
			board.texture = BOARD_TEXTURE
			board.offset = Vector2(0, -BOARD_TEXTURE.get_height())
			region.entities.add_child(board)
			board.global_position = tent.global_position + HANG_OFFSET + Vector2(0, BOARD_TEXTURE.get_height())
		elif not show and board:
			board.queue_free()


## Reading the sign at Vogelsang: lift it, if the quest is on.
func _lift_prompt() -> String:
	return "Lift: Vogelsang camp sign"


## Reading the bare posts (or lifting the sign while the quest is on).
func _read_posts(sign: InfoSign) -> bool:
	if can_lift():
		sign.get_tree().call_group("hud", "show_message", try_lift())
		return true
	if state == State.CARRIED or state == State.HUNG:
		sign.get_tree().call_group("hud", "show_info", POSTS_TITLE, POSTS_TEXT)
		return true
	return false


func save_data() -> Dictionary:
	return {"state": state, "hung_day": hung_day, "returned_day": returned_day}


func load_data(data: Dictionary) -> void:
	state = clampi(int(data.get("state", State.HOME)), State.HOME, State.RETURNED) as State
	hung_day = int(data.get("hung_day", -1))
	returned_day = int(data.get("returned_day", -1))
	_said = {}
	changed.emit()
