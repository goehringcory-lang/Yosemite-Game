class_name QuestMarker
extends Node2D
## The little speech bubble over someone's head when they have something for
## you: an orange "!" for a new quest (or a quest that sent you to them), a
## blue "?" when talking to them finishes one (see QuestLog.marker_for), and
## a pink heart when a friend has a heart scene to share (HeartScenes). It
## bobs gently, and hides while you're talking. NPC and Vendor each add one.

## Seconds between checks of whether they have something for you.
const CHECK := 0.5
## The bubble's height over their feet, and its bob.
const HEIGHT := -68.0
const BOB := 3.0
const INK := Color("2a1b14")
const BUBBLE := Color("faf3e0")
const BUBBLE_SHADE := Color("dfd0b4")
const LIT := Color("fffdf4")
const SHADOW := Color(0.08, 0.05, 0.04, 0.25)
const NEW := Color("e88a2a")
const DONE := Color("2f7ca3")
const HEART := Color("df4c6b")
## Glyphs for the bubble, one character to a pixel: "#" ink, "+" lit, "-" shade.
const GLYPHS := {
	"!": [".++.", "++##", "+###", "###-", "###-", ".##-", ".#-.", "....", ".+#.", "###-", ".#-."],
	"?": ["..+++..", ".++###.", "++#..##", "##...##", "....##-", "...##-.", "..##-..", "..#-...", ".......", "..+#...", "..#-..."],
	"heart": [".++...##.", "++##.####", "+########", "#########", "########-", ".######-.", "..####-..", "...##-...", "....-...."],
}

## Whose quests to check (a character id, or a shop's talk target).
var character_id := ""
## "!", "?" or "heart" while showing, or "".
var marker := ""
## Set while the person is talking with you.
var hidden_while_talking := false
var _check := 0.0
var _time := 0.0


func _init(id := "") -> void:
	character_id = id
	z_index = 20
	_check = randf() * CHECK
	add_to_group("photo_hidden") # a photograph is of the person, not the bubble


func _process(delta: float) -> void:
	_check -= delta
	if _check <= 0.0:
		_check = CHECK
		refresh()
	if marker != "":
		_time += delta
		position.y = roundf(sin(_time * TAU * 0.8) * BOB)


func refresh() -> void:
	var kind := "" if hidden_while_talking or character_id == "" else QuestLog.marker_for(character_id)
	if kind == "" and not hidden_while_talking and character_id != "" and HeartScenes.ready_for(character_id) > 0:
		kind = "heart"
	if kind != marker:
		marker = kind
		queue_redraw()


func _draw() -> void:
	if marker == "":
		return
	var top := HEIGHT
	draw_bubble(self, Rect2(-10, top - 2, 22, 19), 1)
	var glyph: Array = GLYPHS[marker]
	var ink: Color = {"!": NEW, "?": DONE, "heart": HEART}[marker]
	var size := Vector2(String(glyph[0]).length(), glyph.size())
	# centered in the bubble, which is centered on x = 1
	var at := Vector2(1 - floorf(size.x / 2.0), top - 2 + floorf((19 - size.y) / 2.0))
	for y in glyph.size():
		for x in String(glyph[y]).length():
			var cell: String = glyph[y][x]
			if cell != ".":
				var col := ink.lightened(0.32) if cell == "+" else (ink.darkened(0.22) if cell == "-" else ink)
				draw_rect(Rect2(at + Vector2(x, y), Vector2.ONE), col)


## An outlined, rounded warm-parchment bubble filling [param box], with a lit
## rim, a shaded lower lip and a tail under [param tail_x]. Emote's too.
static func draw_bubble(on: CanvasItem, box: Rect2, tail_x: int) -> void:
	var x := box.position.x
	var y := box.position.y
	var w := box.size.x
	var h := box.size.y
	# the soft shadow beneath
	on.draw_rect(Rect2(x + 4, y + h + 1, w - 8, 1), SHADOW)
	# how far each of the top and bottom rows is pulled in: a 1 px round corner
	var inset := [4, 2, 1, 1]
	for row in int(h):
		var from_edge := mini(row, int(h) - 1 - row)
		var i: int = inset[from_edge] if from_edge < inset.size() else 0
		on.draw_rect(Rect2(x + i, y + row, w - i * 2, 1), INK)
		if from_edge == 0:
			continue
		var next := (int(inset[from_edge - 1]) if from_edge <= inset.size() else 0) - i
		var pad := maxi(1, next)
		var left := x + i + pad
		var wide := w - (i + pad) * 2
		on.draw_rect(Rect2(left, y + row, wide, 1), BUBBLE)
		if row >= h - 4:
			on.draw_rect(Rect2(left, y + row, wide, 1), BUBBLE_SHADE)
		on.draw_rect(Rect2(left + wide - 1, y + row, 1, 1), BUBBLE_SHADE)
		if row > 2 and row < h - 6:
			on.draw_rect(Rect2(left, y + row, 1, 1), LIT)
	on.draw_rect(Rect2(x + 5, y + 1, w - 12, 1), LIT)
	# the tail: stepped a pixel at a time to a point
	for i in 4:
		var half := 3 - i
		on.draw_rect(Rect2(tail_x - half - 1, y + h - 1 + i, half * 2 + 2, 1), INK)
		if half > 0:
			on.draw_rect(Rect2(tail_x - half, y + h - 1 + i, half * 2, 1), BUBBLE_SHADE)
	on.draw_rect(Rect2(tail_x - 1, y + h + 3, 2, 1), INK)
