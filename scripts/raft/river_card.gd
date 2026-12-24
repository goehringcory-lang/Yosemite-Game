class_name RiverCard
extends CanvasLayer
## The River Card: twelve things to do and see on the way down the Merced, a
## picture each, punched as you do them (Rafting.stamp). It's handed over at
## the take-out with the new holes put in one after another, and Wade keeps it
## for you at the stand. A full one gets you a crew cap, and no more lunches to
## pay for a raft.

signal closed

## What's on it, in the order of the pictures (tools/raft/card_art.py), and
## what each asks for.
const SPOTS := {
	"half_dome": "Look back at Half Dome",
	"yosemite_falls": "Look up at the falls",
	"sentinel_rock": "Look up at Sentinel",
	"beach": "Land on a beach",
	"swim": "Take a swim",
	"common_merganser": "Meet the mergansers",
	"great_blue_heron": "Drift past a heron",
	"belted_kingfisher": "Follow a kingfisher",
	"trout": "Float over trout",
	"hat": "Return a lost hat",
	"clean_run": "Touch nothing",
	"sentinel_beach": "Reach the take-out",
}
const PICTURES := preload("res://assets/sprites/raft/card.png")
const PICTURE := Vector2(72, 46)
## On the menus' 480x270 screen, where a pixel of the art is half of one.
const PAGE := Rect2(80, 39, 320, 192)
const FIRST := Vector2(99, 98)
const STEP := Vector2(49, 53)
## The river across the top of it: the middle of the water, and how far it runs.
const BAND := Rect2(96, 81, 288, 7)
const PX := 0.5
## Seconds before the first new hole, and from one to the next.
const WAIT := 0.55
const EACH := 0.42

## Punched since it was last looked at.
var fresh: Array = []
## Holes put in so far.
var _done := 0
var _t := 0.0
var _face: Control
## Paper dots falling out of the punch: [where, velocity, turn].
var _chads: Array = []


## Shows the card and waits till it's been put away.
static func show_card(player: Player) -> void:
	var held := player.can_act
	player.can_act = false
	var paused := GameClock.paused
	GameClock.paused = true
	var card := RiverCard.new()
	card.fresh = Rafting.fresh_holes()
	player.get_tree().root.add_child(card)
	await card.closed
	GameClock.paused = paused
	if is_instance_valid(player):
		player.can_act = held


func _ready() -> void:
	layer = 40
	name = "RiverCard"
	UiScale.layer(self)
	process_mode = Node.PROCESS_MODE_ALWAYS
	MenuInput.add_shade(self, 0.6)
	_face = Control.new()
	_face.size = UiScale.SCREEN
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.draw.connect(_draw_card)
	add_child(_face)
	MenuInput.pop_in(_face)


func _process(delta: float) -> void:
	_t += delta
	if _done < fresh.size() and _t > WAIT + _done * EACH:
		_punch(fresh[_done])
		_done += 1
	for chad: Array in _chads:
		chad[1].y += 260.0 * delta
		chad[0] += chad[1] * delta
	_chads = _chads.filter(func(chad: Array) -> bool: return chad[0].y < 280.0)
	_face.queue_redraw()


func _punch(id: String) -> void:
	Sound.play("card_punch", -4.0)
	Rumble.play("clip")
	var hole := _hole(SPOTS.keys().find(id))
	for i in 5:
		_chads.append([hole + Vector2(randf_range(-2, 2), 0), Vector2(randf_range(-26, 26), randf_range(-50, -10)), randf() * TAU])


func _unhandled_input(event: InputEvent) -> void:
	if not MenuInput.confirm(event) and not MenuInput.back(event):
		return
	get_viewport().set_input_as_handled()
	if _done < fresh.size():
		_t = maxf(_t, WAIT + fresh.size() * EACH) # all at once, then
		return
	if _t < 0.3:
		return
	Sound.play("ui_close", -6.0)
	set_process_unhandled_input(false)
	MenuInput.pop_out(_face)
	await get_tree().create_timer(0.12).timeout
	closed.emit()
	queue_free()


static func full() -> bool:
	return SPOTS.keys().all(func(id: String) -> bool: return Rafting.card.has(id))


static func _corner(i: int) -> Vector2:
	return FIRST + Vector2(i % 6, i / 6) * STEP


## The middle of the hole for the [param i]th picture.
static func _hole(i: int) -> Vector2:
	return _corner(i) + Vector2(31.0, 5.0)


func _draw_card() -> void:
	var ci := _face
	MiniArt.panel(ci, PAGE)
	var middle := PAGE.get_center().x
	ClimbUI.ink(ci, Vector2(middle, PAGE.position.y + 18.0), "The River Card", UiInk.TEXT, 14, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
	ClimbUI.ink(ci, Vector2(middle, PAGE.position.y + 30.0), "Curry Village to Sentinel Beach, 3 miles", UiInk.DIM, 8, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
	_draw_band()
	# torn off a pad, down both sides
	for y in range(int(PAGE.position.y) + 8, int(PAGE.end.y) - 6, 5):
		for x: float in [PAGE.position.x + 7.0, PAGE.end.x - 9.0]:
			ci.draw_rect(MiniArt.snap(Rect2(x, y, 1.5, 1.5)), Color(UiInk.DIM, 0.55))
	var ids := SPOTS.keys()
	for i in ids.size():
		var id: String = ids[i]
		var at := _corner(i)
		var box := Rect2(at, PICTURE * PX)
		var late := fresh.find(id)
		var have: bool = Rafting.card.has(id) and (late < 0 or late < _done)
		ci.draw_rect(MiniArt.snap(box.grow(1.0)), UiInk.OUTLINE)
		ci.draw_texture_rect_region(PICTURES, box, Rect2(Vector2(i % 6, i / 6) * PICTURE, PICTURE), Color.WHITE if have else Color(0.62, 0.58, 0.52, 0.42))
		if not have:
			ci.draw_rect(box, Color(UiInk.PAPER, 0.62))
		else:
			_draw_hole(_hole(i))
		var words := ClimbUI.wrap_lines(SPOTS[id], STEP.x - 5.0, 8)
		for k in words.size():
			ClimbUI.ink(ci, Vector2(box.get_center().x, box.end.y + 11.0 + k * 9.0), words[k], UiInk.TEXT if have else UiInk.DIM, 8, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
	var foot := "%d of %d punched" % [_shown(), ids.size()]
	if full() and _done >= fresh.size():
		foot = "Every hole punched. The crew's cap is yours, and so is any raft."
	ClimbUI.ink(ci, Vector2(middle, PAGE.end.y - 9.0), foot, UiInk.TEXT, 8, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
	for chad: Array in _chads:
		ci.draw_rect(MiniArt.snap(Rect2(chad[0], Vector2(1.5, 1.0))), UiInk.PAPER)


## The Merced right across the card, and a raft on its way down it.
func _draw_band() -> void:
	var middle := BAND.get_center().y
	var bend := func(x: float) -> float: return roundf((sin(x * 0.047) * 1.6 + sin(x * 0.021 + 1.0) * 1.4) / PX) * PX
	var x := BAND.position.x
	while x < BAND.end.x:
		var y: float = middle + bend.call(x)
		_face.draw_rect(MiniArt.snap(Rect2(x, y - 3.0, PX, 6.0)), Color("d8b878"))
		_face.draw_rect(MiniArt.snap(Rect2(x, y - 2.0, PX, 4.0)), Color("2f7f8a"))
		if int(x * 2.0 + _t * 9.0) % 23 < 9:
			_face.draw_rect(MiniArt.snap(Rect2(x, y - 1.0 + (int(x / 11.5) % 3), PX, PX)), Color("7cc4c4"))
		x += PX
	var at := BAND.end.x - fposmod(_t * 5.0, BAND.size.x - 12.0) - 6.0
	var on: float = middle + bend.call(at) + (PX if int(_t * 2.0) % 2 else 0.0)
	for part: Array in [[Rect2(-4.0, -2.0, 8.0, 4.0), "2a1c26"], [Rect2(-3.5, -1.5, 7.0, 3.0), "e8842a"], [Rect2(-3.5, -1.5, 7.0, 0.5), "f4a850"],
			[Rect2(-1.5, -0.5, 3.0, 1.0), "7a3a20"], [Rect2(-2.0, -3.0, 1.5, 2.0), "e2b23a"], [Rect2(0.5, -3.0, 1.5, 2.0), "c8503a"]]:
		_face.draw_rect(MiniArt.snap(Rect2((part[0] as Rect2).position + Vector2(at, on), (part[0] as Rect2).size)), Color(part[1]))


func _shown() -> int:
	var count := 0
	for id: String in SPOTS:
		var late := fresh.find(id)
		if Rafting.card.has(id) and (late < 0 or late < _done):
			count += 1
	return count


## A hole punched right through, dark behind, its lower edge catching the light.
func _draw_hole(at: Vector2) -> void:
	for y in range(-5, 6):
		var half := floorf(sqrt(maxf(30.0 - y * y, 0.0)))
		_face.draw_rect(Rect2(at + Vector2(-half, y) * PX, Vector2(half * 2.0 + 1.0, 1.0) * PX), Color("20161c"))
	for x in range(-3, 4):
		_face.draw_rect(Rect2(at + Vector2(x, 5) * PX, Vector2(1, 1) * PX), UiInk.PAPER)
