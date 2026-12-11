class_name GuardianGap
extends RegionDoor
## The gap in the talus under the Royal Arches, behind the Ahwahnee: the way
## into the Guardian's cave. Galen Clark walled it up long ago, stone on stone,
## to keep it for whoever had done the walking, so it stays stacked shut (in
## the open world too) until every quest the ending needs is done and Clark
## sends you in (The Lost Guardian). Then he sets the stones aside in a cairn
## by the mouth and the way is open. As the leads pile up
## (GuardianSearch.board), it changes:
##
##   0  two fallen blocks, the gap between them stacked shut with talus
##   1  cold air coming out of a crack at the top (once Clark has told you
##      about the tin box, at the end of What Grows Under the Giants)
##   2  frost on the blocks in any season (once the press book is full or the
##      Register's last page is written)
##   3  the stones set aside and a glint deep inside (once Clark sends you
##      in): the way is open
##
## It's the story's first mystery, too. Just after the first climb Clark
## sends you to find "something behind the Ahwahnee" without saying what
## (Something Behind the Ahwahnee, QuestLog.CAVE_QUEST): you find the cave,
## he tells you the Guardian is said to sleep in the rocks, and you go back
## and try to get in. The stones won't give, and he sends you off to learn
## about the Guardian instead. (He walled it up himself; he owns up to that
## in The Lost Guardian.)
##
## The first time you look at it, the Journal's case board says so.

## Set the first time you look at the gap (QuestLog.unlocks).
const SEEN := "talus_gap_seen"
## Set when you try to get in while Clark has sent you to (Something Behind
## the Ahwahnee's second step).
const TRIED := "talus_gap_tried"
## Set when you look at the gap while Clark has asked you to (Under the
## Arches).
const VISITED := "talus_gap_visited"
const VISIT_QUEST := "clark_under_arches"
## The quest steps that wait on the gap itself (for the map and the pointer).
const ABILITIES := [SEEN, TRIED, VISITED]

const LOOKS := [
	"Two fallen blocks lean together at the foot of the Royal Arches. Somebody has stacked the gap between them shut with talus, stone on stone, neat as a wall.",
	"Somebody has stacked the gap shut with talus, stone on stone, neat as a wall. Cold air breathes out of a crack at the top, smelling of wet stone. Somewhere in there is the tin box Clark never opened. Whoever built the wall meant it to wait until the work was done.",
	"Somebody has stacked the gap shut with talus, stone on stone, neat as a wall. There's frost on the stones whatever the season, and the cold air sighs out of the crack at the top. The work's nearly done. Clark would want to know first.",
]
## In winter the gap gives itself away the other way round: the cave is
## warmer than the snow (a real cave's air keeps near the year's average), so
## the stones stand bare and the gap breathes mist. By stage (1 and 2).
const WINTER_LOOKS := [
	"Somebody has stacked the gap shut with talus, stone on stone, neat as a wall. Snow lies everywhere in the talus but here: around the stacked stones the ground is bare and wet, and the gap breathes a little mist into the cold. Somewhere in there is the tin box Clark never opened.",
	"Somebody has stacked the gap shut with talus, stone on stone, neat as a wall. Snow lies everywhere in the talus but here. Around the stacked stones the ground is bare and wet, and the gap breathes a little mist into the cold. The work's nearly done. Clark would want to know first.",
]
## Finding it the first time, while Clark has sent you looking.
const FOUND_LOOK := "Behind the hotel, two great blocks of fallen granite lean together at the foot of the Royal Arches. Between them is the dark mouth of a cave, stacked shut with stones, neat as a wall. This must be what Clark meant."
## Trying to get in, once Clark has said what's said of it.
const TRY_LOOK := "You get your fingers around the stones and pull. They're stacked so that each one holds the next, and not one of them gives."
## The gap stacked shut (until Clark sends you in), and open.
const SEALED_TEXTURE := preload("res://assets/sprites/cave/cave_mouth_sealed.png")
const OPEN_TEXTURE := preload("res://assets/sprites/cave/cave_mouth.png")

var _time := 0.0


## How far along the gap is (see the class notes).
static func stage() -> int:
	if QuestLog.active.has(QuestLog.FINALE_QUEST) or QuestLog.is_completed(QuestLog.FINALE_QUEST):
		return 3
	if QuestLog.is_completed("enid_full_press") or QuestLog.is_completed(QuestLog.LAST_PAGE_QUEST):
		return 2
	# Only once Clark has said there's a tin box, so the gap never talks
	# about one before you've heard of it.
	if QuestLog.is_completed("clark_grove_sprigs"):
		return 1
	return 0


## The case board's line about the gap.
static func journal_line() -> String:
	if QuestLog.is_completed(QuestLog.FINALE_QUEST):
		return "The cave under the Royal Arches: a looking-glass, and a tin box, empty now."
	match stage():
		3:
			return "Clark has set the stones aside and sent you into the gap in the talus under the Royal Arches, behind the Ahwahnee."
		2:
			if GameClock.season == GameClock.Season.WINTER:
				return "The stacked-shut gap in the talus under the Royal Arches stands bare in the snow, breathing mist. Ask Clark."
			return "The stacked-shut gap in the talus under the Royal Arches has frost around it now, in any season. Ask Clark."
		1:
			if QuestLog.is_unlocked(SEEN):
				return "Cold air breathes out of the stacked-shut gap in the talus under the Royal Arches. Clark's tin box is in there somewhere."
			return "Clark remembers a gap in the talus under the Royal Arches, behind the Ahwahnee, and a tin box he left alone."
	if QuestLog.is_unlocked(TRIED) or QuestLog.is_completed(QuestLog.CAVE_QUEST):
		return "The cave behind the Ahwahnee, under the Royal Arches, is stacked shut and won't give. Clark thinks the more you learn about the Guardian, the nearer you are to the way in."
	if QuestLog.is_unlocked(SEEN):
		return "You've found a cave in the talus under the Royal Arches, behind the Ahwahnee, stacked shut with stones."
	return "Nobody has said where to look yet."


func _ready() -> void:
	set_process(true)
	_show_seal()
	var overlay := Node2D.new()
	overlay.name = "Breath"
	overlay.z_index = 1
	overlay.draw.connect(_draw_breath.bind(overlay))
	add_child(overlay)


func _process(delta: float) -> void:
	_time += delta
	_show_seal()
	var breath: Node2D = get_node_or_null("Breath")
	if breath and stage() >= 1:
		breath.queue_redraw()


func get_prompt() -> String:
	if not is_unlocked():
		if _trying():
			return "Try to get into %s" % label
		return "Look at %s" % label
	return "Go into %s" % label


## True while Clark has sent you back to try the stones.
static func _trying() -> bool:
	var quest := QuestLog.get_quest(QuestLog.CAVE_QUEST)
	return quest != null and QuestLog.current_step(quest).get("ability") == TRIED


## What looking at the stacked-shut gap shows now.
static func look_text() -> String:
	if _trying():
		return TRY_LOOK
	var quest := QuestLog.get_quest(QuestLog.CAVE_QUEST)
	if quest != null and QuestLog.current_step(quest).get("ability") == SEEN:
		return FOUND_LOOK
	var now := stage()
	if GameClock.season == GameClock.Season.WINTER and (now == 1 or now == 2):
		return WINTER_LOOKS[now - 1]
	return LOOKS[mini(now, LOOKS.size() - 1)]


func interact(player: Player) -> void:
	# Clark asked you to look (the stones are still there, so you only look).
	if QuestLog.active.has(VISIT_QUEST):
		QuestLog.mark_event(VISITED)
	if not is_unlocked():
		var text := look_text()
		var first := not QuestLog.is_unlocked(SEEN)
		if first:
			QuestLog.unlocks.append(SEEN)
		if text == TRY_LOOK and not QuestLog.is_unlocked(TRIED):
			QuestLog.unlocks.append(TRIED)
			Sound.play("ui_back", -6.0)
		elif first:
			Sound.play("discover", -4.0, 0.0)
		QuestLog.changed.emit()
		get_tree().call_group("hud", "show_message", text)
		return
	super.interact(player)


## The stacked stones while the way is shut, the open gap once it isn't.
func _show_seal() -> void:
	var sprite: Sprite2D = get_node_or_null("Sprite")
	if sprite == null:
		return
	var want: Texture2D = OPEN_TEXTURE if is_unlocked() else SEALED_TEXTURE
	if sprite.texture == want:
		return
	sprite.texture = want
	var breath: Node2D = get_node_or_null("Breath")
	if breath:
		breath.queue_redraw()


## Cold air drifting out of the gap, frost on the blocks, and a glint deep
## inside, depending on [method stage].
func _draw_breath(on: Node2D) -> void:
	var now := stage()
	if now <= 0:
		return
	# the open gap's middle, or the crack left at the top of the stones
	var mouth := Vector2(0, -22) if is_unlocked() else Vector2(0, -44)
	for i in 5:
		var t := fmod(_time * 0.35 + i / 5.0, 1.0)
		var at := mouth + Vector2(sin(t * TAU + i) * 6.0 + (i - 2) * 3.0, -t * 26.0)
		var alpha := sin(t * PI) * 0.35
		on.draw_rect(Rect2(at, Vector2(6 - i % 2 * 2, 2)), Color(0.9, 0.95, 1.0, alpha))
	if now >= 2:
		for spot in [Vector2(-22, -30), Vector2(-14, -40), Vector2(16, -34), Vector2(22, -24), Vector2(-26, -18), Vector2(8, -42)]:
			on.draw_rect(Rect2(spot, Vector2(3, 1)), Color(0.92, 0.97, 1.0, 0.8))
			on.draw_rect(Rect2(spot + Vector2(1, -1), Vector2(1, 1)), Color(1, 1, 1, 0.9))
	if is_unlocked():
		_draw_cairn(on)
	if now >= 3:
		var pulse := 0.5 + 0.5 * sin(_time * 3.0)
		on.draw_rect(Rect2(mouth + Vector2(-1, 4), Vector2(2, 2)), Color(1, 0.95, 0.7, 0.6 + 0.4 * pulse))
		on.draw_rect(Rect2(mouth + Vector2(-3, 5), Vector2(6, 1)), Color(1, 0.95, 0.7, 0.25 * pulse))
		on.draw_rect(Rect2(mouth + Vector2(0, 2), Vector2(1, 6)), Color(1, 0.95, 0.7, 0.25 * pulse))


## The stones Clark took out of the gap, stacked in a cairn beside the mouth.
func _draw_cairn(on: Node2D) -> void:
	var base := Vector2(-50, -2)
	var edge := Color(0.17, 0.16, 0.19)
	var rock := Color(0.42, 0.42, 0.44)
	var light := Color(0.58, 0.57, 0.56)
	# [offset from the base, width, height], bottom to top
	for stone: Array in [[Vector2(-9, -6), 18, 7], [Vector2(-7, -12), 14, 6], [Vector2(-5, -17), 10, 5], [Vector2(-3, -21), 6, 4]]:
		var at: Vector2 = base + stone[0]
		var w: int = stone[1]
		var h: int = stone[2]
		on.draw_rect(Rect2(at + Vector2(1, 0), Vector2(w - 2, h)), edge)
		on.draw_rect(Rect2(at + Vector2(0, 1), Vector2(w, h - 2)), edge)
		on.draw_rect(Rect2(at + Vector2(1, 1), Vector2(w - 2, h - 2)), rock)
		on.draw_rect(Rect2(at + Vector2(2, 1), Vector2(w - 5, 1)), light)
