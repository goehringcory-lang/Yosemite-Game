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
## The first time you look at it, the Journal's case board says so.

## Set the first time you look at the gap (QuestLog.unlocks).
const SEEN := "talus_gap_seen"
## Set when you look at the gap while Clark has asked you to (Under the
## Arches).
const VISITED := "talus_gap_visited"
const VISIT_QUEST := "clark_under_arches"

const LOOKS := [
	"Two fallen blocks lean together at the foot of the Royal Arches. Somebody has stacked the gap between them shut with talus, stone on stone, neat as a wall. Whoever built it meant it to wait until the work was done.",
	"Somebody has stacked the gap shut with talus, stone on stone, neat as a wall. Cold air breathes out of a crack at the top, smelling of wet stone. Somewhere in there is the tin box Clark never opened. Whoever built the wall meant it to wait until the work was done.",
	"Somebody has stacked the gap shut with talus, stone on stone, neat as a wall. There's frost on the stones whatever the season, and the cold air sighs out of the crack at the top. The work's nearly done. Clark would want to know first.",
]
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
			return "The stacked-shut gap in the talus under the Royal Arches has frost around it now, in any season. Ask Clark."
		1:
			if QuestLog.is_unlocked(SEEN):
				return "Cold air breathes out of the stacked-shut gap in the talus under the Royal Arches. Clark's tin box is in there somewhere."
			return "Clark remembers a gap in the talus under the Royal Arches, behind the Ahwahnee, and a tin box he left alone."
	if QuestLog.is_unlocked(SEEN):
		return "You've seen a gap in the talus under the Royal Arches, behind the Ahwahnee, stacked shut with stones. It isn't yours to go into yet."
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
		return "Look at %s" % label
	return "Go into %s" % label


func interact(player: Player) -> void:
	# Clark asked you to look (the stones are still there, so you only look).
	if QuestLog.active.has(VISIT_QUEST):
		QuestLog.mark_event(VISITED)
	if not is_unlocked():
		if not QuestLog.is_unlocked(SEEN):
			QuestLog.unlocks.append(SEEN)
			QuestLog.changed.emit()
		get_tree().call_group("hud", "show_message", LOOKS[mini(stage(), LOOKS.size() - 1)])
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
