class_name Emote
extends Node2D
## A little bubble that pops up over someone's head for a moment, as
## Stardew's villagers show what they feel: "!" when they're surprised, a
## note when they're glad, a sweat drop when it's hard to say, a heart, a
## sparkle, "..." while they think, and "Zzz" when they're asleep on their
## feet. People show them as they talk (NPC.on_line), when a friend walks up,
## and through the night.
##
##   Emote.pop(npc, "surprised")
##
## Drawn in the quest marker's style: an outlined white bubble with a tail,
## painted a pixel at a time. It sits just above the quest marker's height so
## the two never overlap (the marker hides while you talk).

const INK := Color("2a1b14")
const BUBBLE := Color("faf3e0")
const BUBBLE_SHADE := Color("dfd0b4")
const SHADOW := Color(0.08, 0.05, 0.04, 0.25)
const HEIGHT := -64.0
## How long the bubble stays up, after popping in.
const HOLD := 1.3
## Glyphs, 14 wide x 14 tall, one character to a pixel: "." clear, else a
## colour from COLORS.
const GLYPHS := {
	"surprised": ["..............", ".....rrrr.....", "....rrrrrr....", "....rrrrrr....", "....rrrrrr....", ".....rrrr.....", ".....rrrr.....", ".....rrrr.....", "......rr......", "..............", ".....rrrr.....", ".....rrrr.....", ".....rrrr.....", ".............."],
	"question": ["....bbbbbb....", "..bbbbbbbbbb..", ".bbbb....bbbb.", ".bbb......bbb.", ".bb.......bbb.", "..........bbb.", ".........bbbb.", ".......bbbbb..", ".....bbbb.....", ".....bbb......", "..............", ".....bbb......", "....bbbbb.....", ".....bbb......"],
	"heart": ["..............", "..rrr....rrr..", ".rwwrr..rrrrr.", "rwwrrrrrrrrrrr", "rwrrrrrrrrrrrr", "rrrrrrrrrrrrrr", ".rrrrrrrrrrrr.", ".rrrrrrrrrrrr.", "..rrrrrrrrrr..", "...rrrrrrrr...", "....rrrrrr....", ".....rrrr.....", "......rr......", ".............."],
	"glad": [".......ggggggg", "....gggggggggg", "....ggggg...gg", "....gg......gg", "....gg......gg", "....gg......gg", "....gg......gg", "....gg......gg", ".gggg....ggggg", "ggggg...gggggg", "ggggg...gggggg", ".ggg.....gggg.", "..............", ".............."],
	"sad": ["......bb......", "......bb......", ".....bbbb.....", ".....bbbb.....", "....bbbbbb....", "...bbbbbbbb...", "..bbwbbbbbbb..", "..bwwbbbbbbb..", "..bwbbbbbbbb..", "..bbwbbbbbbb..", "...bbbbbbbb...", "....bbbbbb....", "..............", ".............."],
	"thinking": ["..............", "..............", "..............", "..............", "..............", ".kk...kk...kk.", "kkkk.kkkk.kkkk", "kkkk.kkkk.kkkk", ".kk...kk...kk.", "..............", "..............", "..............", "..............", ".............."],
	"sparkle": ["......yy......", "......yy......", ".....yyyy.....", ".....ywwy.....", "..yyyywwyyyy..", "yyyywwwwwwyyyy", "..yyyywwyyyy..", ".....ywwy.....", ".....yyyy.....", "......yy..y...", "......yy.yyy..", "..y.......y...", ".yyy..........", "..y..........."],
	"cold": ["......bb......", "..b...bb...b..", "..bb.bbbb.bb..", "...bb.bb.bb...", "..bbbbbbbbbb..", ".....bwwb.....", "bbbbbwwwwbbbbb", "bbbbbwwwwbbbbb", ".....bwwb.....", "..bbbbbbbbbb..", "...bb.bb.bb...", "..bb.bbbb.bb..", "..b...bb...b..", "......bb......"],
	"sleep": ["kkkkkkk.......", "kkkkkkk.......", "....kk........", "...kk.........", "..kk..........", ".kk...........", "kkkkkkk.......", "kkkkkkk.......", ".......kkkkk..", "..........kk..", ".........kk...", "........kk....", ".......kkkkk..", ".............."],
}
const COLORS := {
	"r": Color("c8402e"), "b": Color("3a86a8"), "g": Color("4a8a4a"),
	"y": Color("e8b040"), "k": Color("5a4a3e"), "w": Color.WHITE,
}

var kind := ""


## Shows [param emote_kind] (a key of GLYPHS) over [param anchor] and returns
## the bubble, or null if there's no such emote. A newer bubble replaces the
## one already showing.
static func pop(anchor: Node2D, emote_kind: String) -> Emote:
	if anchor == null or not anchor.is_inside_tree() or not GLYPHS.has(emote_kind):
		return null
	for child in anchor.get_children():
		if child is Emote:
			# out of the way now, so the new bubble can take the name
			anchor.remove_child(child)
			child.queue_free()
	var bubble := Emote.new()
	bubble.kind = emote_kind
	bubble.name = "Emote"
	anchor.add_child(bubble)
	return bubble


## Like [method pop], for what people show by themselves (a wave, dozing, a
## chat with a neighbour): nothing while a conversation or a scene has you
## (you can't act), so bubbles don't crowd what the story is showing.
static func ambient(anchor: Node2D, emote_kind: String) -> Emote:
	if anchor == null or not anchor.is_inside_tree():
		return null
	var tree := anchor.get_tree()
	for box in tree.get_nodes_in_group("dialogue_box"):
		if not box.is_queued_for_deletion():
			return null
	var world := tree.get_first_node_in_group("world")
	var player: Node = world.player if world and "player" in world else null
	if player and "can_act" in player and not player.can_act:
		return null
	return pop(anchor, emote_kind)


## The emote a line of dialogue reads as, from its mood (Portraits.mood_for)
## and its words: "" when it reads as nothing much.
static func for_line(text: String, mood: String) -> String:
	match mood:
		"surprised":
			return "surprised"
		"sad":
			return "sad"
		"laugh":
			return "glad"
		"thinking":
			return "thinking"
		"happy":
			var lower := text.to_lower()
			if "love" in lower or "thank" in lower:
				return "heart"
			return "glad"
	var trimmed := text.strip_edges()
	if trimmed.ends_with("?"):
		return "question"
	if trimmed.begins_with("...") or trimmed.begins_with("Hm") or trimmed.begins_with("Well,"):
		return "thinking"
	return ""


func _ready() -> void:
	z_index = 31
	# the node sits at the bubble's middle, so it pops out of itself
	position = Vector2(0, HEIGHT)
	scale = Vector2(0.3, 0.3)
	modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.08)
	tween.parallel().tween_property(self, "scale", Vector2(1.15, 1.15), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", Vector2.ONE, 0.08)
	tween.tween_interval(HOLD)
	tween.tween_property(self, "position:y", HEIGHT - 6.0, 0.3)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.3)
	tween.tween_callback(queue_free)


func _draw() -> void:
	var glyph: Array = GLYPHS.get(kind, [])
	if glyph.is_empty():
		return
	var top := -10.0
	QuestMarker.draw_bubble(self, Rect2(-12, top - 2, 24, 23), 1)
	for y in glyph.size():
		var row: String = glyph[y]
		for x in row.length():
			var cell := row[x]
			if cell != "." and COLORS.has(cell):
				var col: Color = COLORS[cell]
				if cell != "w":
					col = col.lightened(0.22) if y <= 3 else (col.darkened(0.14) if y >= 10 else col)
				draw_rect(Rect2(-7 + x, top + 2 + y, 1, 1), col)
