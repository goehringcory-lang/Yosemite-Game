class_name ClimbMomentsArt
extends RefCounted
## Draws what the wall is doing (WallMoments): stones on their way down, a
## gust's streaks, a hold about to go, swifts, and who's sitting in the crack.

const UI := preload("res://scripts/climb/art/climb_ui.gd")
const INK := Color(0.08, 0.07, 0.1)
const STONE := Color("8d867c")
const STONE_LIT := Color("c9c1b2")
const STONE_DARK := Color("4b4650")
## Each stone: sideways px, how far behind the first it falls, and its size.
const STONES := [[0.0, 0.0, 5], [-9.0, 0.09, 3], [8.0, 0.14, 4], [-3.0, 0.22, 3], [12.0, 0.27, 2], [-13.0, 0.3, 2]]

## Pixel art, a character a pixel (half a menu pixel each, so they're as fine
## as the climber).
const FROG_COLORS := {"g": Color("6f9a3a"), "G": Color("a4c85a"), "d": Color("3f5e28"), "k": Color("1b1722"), "w": Color("f2ead2"), "m": Color("5a3b2c")}
const FROG := [
	"...GG....GG...",
	"..GwkG..GwkG..",
	"..GkkGGGGkkG..",
	".GmmGGGGGGmmG.",
	".gGGGGGGGGGGg.",
	".gdGGGGGGGGdg.",
	"gGgdddddddddgG",
	"gGg.gwwwwg.gGg",
	".gG.gwwwwg.Gg.",
	"dd.dd....dd.dd",
]
const LIZARD_COLORS := {"b": Color("6d5a48"), "B": Color("9a8468"), "k": Color("2a2230"), "u": Color("4a7fb0"), "d": Color("43372f")}
const LIZARD := [
	"......BB......",
	".....BkkB.....",
	".....BBBB.....",
	".dd..bBBb..dd.",
	"..dbbbBBbbbd..",
	".....ubbu.....",
	".....ubbu.....",
	".....bBBb.....",
	"..dbbbBBbbbd..",
	".dd...bb...dd.",
	"......bb......",
	"......bb......",
	".......b......",
	"........b.....",
	"........d.....",
]


static func sprite(ci: CanvasItem, art: Array, colors: Dictionary, at: Vector2, alpha := 1.0, squash := 0) -> void:
	var w: int = (art[0] as String).length()
	var o := (at - Vector2(w, art.size()) * 0.25).round()
	# A dark edge all round, so they read against any rock.
	for pass_i in 2:
		for y in art.size():
			var row: String = art[y]
			for x in w:
				var ch := row[x]
				if ch == ".":
					continue
				var p := o + Vector2(x, y + (squash if y < 3 else 0)) * 0.5
				if pass_i == 0:
					ci.draw_rect(Rect2(p - Vector2(0.5, 0.5), Vector2(1.5, 1.5)), Color(INK, 0.9 * alpha))
				else:
					ci.draw_rect(Rect2(p, Vector2(0.5, 0.5)), Color(colors[ch], alpha))


## Draws the moment playing. [param at] turns (row, column) into a screen
## point, [param torso] is the climber, [param view] the screen.
static func draw(ci: CanvasItem, m: WallMoments, at: Callable, torso: Vector2, time: float, tucked: bool) -> void:
	if m.active.is_empty():
		return
	var t := float(m.active.t)
	match String(m.active.kind):
		"rock":
			var x: float = (at.call(0.0, float(m.active.col)) as Vector2).x
			_rock(ci, x, torso.y, t, float(m.active.warn), float(m.active.span), time)
			_prompt(ci, torso, tucked)
		"gust":
			_gust(ci, t, float(m.active.warn), float(m.active.span), time)
			_prompt(ci, torso, tucked)
		"loose":
			var left := 1.0 - t / float(m.active.span)
			var p: Vector2 = at.call(float(m.active.row), float(m.active.col))
			crumble(ci, p + Vector2(sin(time * 70.0) * (1.0 - left) * 1.5, 0), 1.0 - left)
			UI.tag(ci, torso + Vector2(0, 40), "It's coming off! Move!", UI.WARN, 10, HORIZONTAL_ALIGNMENT_CENTER)
			var r := Rect2((torso + Vector2(-20, 45)).round(), Vector2(40, 2))
			ci.draw_rect(r.grow(1), Color(INK, 0.85))
			ci.draw_rect(Rect2(r.position, Vector2(roundf(40.0 * left), 2)), UI.WARN)
		"swifts":
			_swifts(ci, torso + Vector2(18, -30), t, time)
		"frog", "lizard":
			var p: Vector2 = at.call(float(m.active.row), float(m.active.col))
			var blink := fmod(time, 2.7) < 0.12
			var breath := 1 if fmod(time, 1.1) < 0.45 else 0
			if m.active.kind == "frog":
				sprite(ci, FROG, FROG_COLORS, p + Vector2(0, -5), 1.0, breath)
				if blink:
					ci.draw_rect(Rect2((p + Vector2(-3, -7)).round(), Vector2(6, 0.5)), FROG_COLORS.G)
			else:
				# Push-ups, as fence lizards do.
				sprite(ci, LIZARD, LIZARD_COLORS, p + Vector2(0, -5 - (0.5 if fmod(time, 0.5) < 0.25 and fmod(time, 4.0) < 1.6 else 0.0)))


## "Down: tuck in", under the climber.
static func _prompt(ci: CanvasItem, torso: Vector2, tucked: bool) -> void:
	if tucked:
		UI.tag(ci, torso + Vector2(0, 40), "Tucked in", UI.GOOD, 10, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		var s := "[%s] Tuck in" % UI.button(ci, "Down", "Stick down")
		var w := UI.keys_width(s, 10)
		var r := Rect2((torso + Vector2(-w * 0.5 - 5, 29)).round(), Vector2(w + 10, 16))
		UI.panel(ci, r)
		UI.keys(ci, Vector2(r.position.x + 5, r.position.y + 12), s, UI.INK, 10)


static func _rock(ci: CanvasItem, x: float, y: float, t: float, warn: float, span: float, time: float) -> void:
	if t < warn:
		# Grit runs down the column first, and a marker at the top flashes.
		var u := t / warn
		for i in 16:
			var h := fposmod(i * 0.137 + time * (0.9 + 0.13 * (i % 4)), 1.0)
			var gx := x + sin(i * 12.9) * 12.0
			ci.draw_rect(Rect2(Vector2(gx, h * (y + 10.0)).round(), Vector2(1, 2 if i % 3 == 0 else 1)), Color(STONE_LIT, 0.35 + 0.5 * u))
		if fmod(time, 0.24) < 0.15:
			for i in 5:
				var w := 4.0 - i
				ci.draw_rect(Rect2(Vector2(x - w - 1, 41.0 + i * 2), Vector2(w * 2.0 + 2, 2)), INK)
				ci.draw_rect(Rect2(Vector2(x - w, 41.0 + i * 2), Vector2(w * 2.0, 1)), UI.WARN)
	var fall := span - warn
	for s: Array in STONES:
		var u := (t - warn - (float(s[1]) - 0.3) * fall) / fall
		if u <= 0.0:
			continue
		var p := Vector2(x + float(s[0]), lerpf(-14.0, y - 12.0, u * u)).round()
		if p.y > 280.0:
			continue
		var n: int = s[2]
		for k in 3:
			ci.draw_rect(Rect2(p + Vector2(0, -n - 5 - k * 5), Vector2(1, 3)), Color(STONE_LIT, 0.45 - k * 0.12))
		_stone(ci, p, n, int(s[0]))


## A broken block of granite [param n] units from middle to edge, a row of
## screen pixels at a time: corners knocked off, a lit top facet, a dark
## underside. [param shape] varies the corners.
static func _stone(ci: CanvasItem, p: Vector2, n: int, shape: int) -> void:
	var px := MiniArt.PX
	var cut := [0.35 + 0.1 * posmod(shape, 4), 0.7 - 0.1 * posmod(shape, 5), 0.65 - 0.1 * posmod(shape, 3), 0.3 + 0.1 * posmod(shape, 6)]
	var rows := n * 4
	var spans: Array[Vector2] = []
	for i in rows:
		var y := -n + (i + 0.5) * px
		var end := (absf(y) / n - 0.45) / 0.55
		var l := maxf(end, 0.0) * float(cut[0] if y < 0.0 else cut[2])
		var r := maxf(end, 0.0) * float(cut[1] if y < 0.0 else cut[3])
		spans.append(Vector2(snappedf(-n * (1.0 - l), px), snappedf(n * (1.0 - r), px)))
	for i in rows:
		var at := p + Vector2(spans[i].x, -n + i * px)
		ci.draw_rect(Rect2(at - Vector2(px, px), Vector2(spans[i].y - spans[i].x + px * 2.0, px * 3.0)), INK)
	for i in rows:
		var u := i / float(rows)
		var x0 := spans[i].x
		var x1 := spans[i].y
		var y := p.y - n + i * px
		# The top facet slants down to the left, the underside up to the right.
		var lit := snappedf(lerpf(x0, x1, clampf((0.55 - u) / 0.35, 0.0, 0.8)), px)
		var dark := snappedf(lerpf(x1, x0, clampf((u - 0.4) / 0.6, 0.0, 0.85)), px)
		ci.draw_rect(Rect2(p.x + x0, y, x1 - x0, px), STONE)
		if lit > x0:
			ci.draw_rect(Rect2(p.x + x0, y, lit - x0, px), STONE_LIT)
		if dark < x1:
			ci.draw_rect(Rect2(p.x + dark, y, x1 - dark, px), STONE_DARK)


## Streaks of air across the wall: thin and far apart as it builds, then thick.
static func _gust(ci: CanvasItem, t: float, warn: float, span: float, time: float) -> void:
	var u := clampf(t / warn, 0.0, 1.0)
	var blow := t >= warn
	var fade := clampf((span - t) / 0.4, 0.0, 1.0)
	var n := 30 if blow else int(4 + 9 * u)
	for i in n:
		var speed := (520.0 if blow else 230.0) + 90.0 * (i % 5)
		var y := fposmod(i * 47.3 + floorf((time * speed + i * 131.0) / 620.0) * 29.0, 250.0)
		var x := 550.0 - fposmod(time * speed + i * 131.0, 620.0)
		var w := (34.0 if blow else 16.0) + 9.0 * (i % 4)
		var bend := sin(x * 0.02 + i) * 3.0
		var a := (0.55 if blow else 0.3) * fade
		ci.draw_rect(Rect2(Vector2(x, y + bend).round(), Vector2(w, 1)), Color(UI.CREAM, a))
		ci.draw_rect(Rect2(Vector2(x + w * 0.4, y + bend + 1).round(), Vector2(w * 0.5, 0.5)), Color(UI.CREAM, a * 0.6))
		if blow and i % 5 == 0:
			# Leaves and needles going with it.
			ci.draw_rect(Rect2(Vector2(x + 8, y + 6 + sin(time * 20.0 + i) * 3.0).round(), Vector2(2, 1)), Color("7a8a3a") if i % 2 else Color("a8672c"))


## A hold that's cracked through, [param how] (0..1) far gone.
static func crumble(ci: CanvasItem, at: Vector2, how: float) -> void:
	var p := at.round()
	var c := Color(INK, 0.85)
	for d: Vector2 in [Vector2(-5, -3), Vector2(-4, -2), Vector2(-3, -2), Vector2(-2, -1), Vector2(-1, 0), Vector2(0, 0), Vector2(1, -1), Vector2(2, 0), Vector2(3, 1), Vector2(4, 1), Vector2(5, 2),
			Vector2(-1, 1), Vector2(-2, 2), Vector2(-2, 3), Vector2(1, -2), Vector2(2, -3), Vector2(2, -4)]:
		ci.draw_rect(Rect2(p + d, Vector2(1, 1)), c)
		ci.draw_rect(Rect2(p + d + Vector2(0, 1), Vector2(1, 0.5)), Color(UI.CREAM, 0.35))
	for i in int(2 + how * 9):
		var u := fposmod(i * 0.31 + Time.get_ticks_msec() * 0.0011 * (0.8 + how), 1.0)
		ci.draw_rect(Rect2((p + Vector2(sin(i * 7.7) * 6.0, 3.0 + u * u * 26.0)).round(), Vector2(1, 1)), Color(STONE_LIT, 1.0 - u))


## A dozen swifts bursting out and scything round the view.
static func _swifts(ci: CanvasItem, from: Vector2, t: float, time: float) -> void:
	for i in 14:
		var s := t - i * 0.055
		if s <= 0.0:
			continue
		var turn := 0.5 + 0.22 * (i % 5)
		var a := -0.9 + 0.35 * (i % 4) + s * turn * (1.0 if i % 2 else -0.7)
		var r := s * (150.0 + 22.0 * (i % 6))
		var p := (from + Vector2(cos(a), sin(a) * 0.75) * r).round()
		var up := int(time * 16.0 + i) % 2 == 0
		var dark := Color("241f2b")
		# A sickle: swept wings either side of a white-throated body.
		ci.draw_rect(Rect2(p + Vector2(-1, 0), Vector2(3, 1)), dark)
		ci.draw_rect(Rect2(p + Vector2(1, 0), Vector2(0.5, 1)), UI.CREAM)
		var y := -1.0 if up else 1.0
		for k in 3:
			ci.draw_rect(Rect2(p + Vector2(-1 - k, y * (k + 1)), Vector2(1.5, 1)), dark)
			ci.draw_rect(Rect2(p + Vector2(1 - k * 0.5, -y * (k + 1) * 0.5), Vector2(1, 0.5)), dark)
