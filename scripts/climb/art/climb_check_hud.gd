class_name ClimbCheckHud
extends RefCounted
## The panels for the climbing screen's work with gear (ClimbCheck): picking
## and seating a piece, the piton's hammer and depth, and the haul line with
## the bag coming up it, in the same cream and oak as the panels (ClimbHud,
## ClimbUi). The moves themselves play on the wall (ClimbCruxStage).

const UI := preload("res://scripts/climb/art/climb_ui.gd")
const SCREEN := Vector2(480, 270)
const TRACK := UiInk.WELL
## The steel of a piton, and the haul bag's canvas.
const STEEL := Color("bdb8ae")
const BAG := Color("b3362b")


## The title on a check's panel.
static func title(kind: String, name: String) -> String:
	match kind:
		"nail":
			return "AID: NAIL A PIN"
		"haul":
			return "HAUL THE BAG"
		"place":
			return "PLACE GEAR"
	return "CRUX: " + name.to_upper()


## Draws the panel for [param check], the rules of a [param kind] check.
static func draw(ci: CanvasItem, kind: String, name: String, check: ClimbCheck) -> void:
	var r := Rect2(SCREEN.x * 0.5 - 110, 54 if kind == "place" else 60, 220, 100 if kind == "place" else 72)
	UI.panel(ci, r)
	UI.ink(ci, Vector2(r.position.x + 110, r.position.y + 17), title(kind, name), UI.WARN_DARK, 10, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
	match kind:
		"nail":
			_nail(ci, r, check as NailCheck)
		"haul":
			_haul(ci, r, check as HaulCheck)
		"place":
			_place(ci, r, check as PlaceCheck)
	_time_bar(ci, r, check)


## The time left: a thin gold line along the bottom of the panel.
static func _time_bar(ci: CanvasItem, r: Rect2, check: ClimbCheck) -> void:
	if check.time_total <= 0.0:
		return
	var frac := clampf(check.time_left / check.time_total, 0.0, 1.0)
	ci.draw_rect(Rect2(r.position.x + 16, r.end.y - 9, 188 * frac, 2), UI.GOLD)


## A framed horizontal track for a bar.
static func _track(ci: CanvasItem, bar: Rect2) -> void:
	MiniArt.trough(ci, bar)


## The marker on a bar: a dark post with a light line down it.
static func _marker(ci: CanvasItem, bar: Rect2, at: float) -> void:
	var mx := bar.position.x + bar.size.x * clampf(at, 0.0, 1.0)
	MiniArt.box(ci, Rect2(mx - 1, bar.position.y - 3, 2, bar.size.y + 6), UiInk.PAPER)
	ci.draw_rect(MiniArt.snap(Rect2(mx - 0.5, bar.position.y - 2, 1, bar.size.y + 4)), Color("b3362b"))


## The green from [param from] to [param to] on a bar, with its bright middle
## (a perfect) when [param perfect].
static func _green(ci: CanvasItem, bar: Rect2, from: float, to: float, perfect := true) -> void:
	var zone := Rect2(bar.position.x + bar.size.x * from, bar.position.y, bar.size.x * (to - from), bar.size.y)
	ci.draw_rect(zone, UI.GOOD_DARK)
	UI.zone_ends(ci, zone)
	if perfect:
		var mid := (from + to) / 2.0
		var w := (to - from) * ClimbCheck.PERFECT_SHARE
		var p := Rect2(bar.position.x + bar.size.x * (mid - w / 2.0), bar.position.y, bar.size.x * w, bar.size.y)
		ci.draw_rect(p, UI.GOOD)
		ci.draw_rect(Rect2(p.position.x, p.position.y, p.size.x, 2), UI.GOOD.lightened(0.4))


static func _nail(ci: CanvasItem, r: Rect2, n: NailCheck) -> void:
	# The hammer's swing: higher is a harder blow.
	UI.ink(ci, Vector2(r.position.x + 14, r.position.y + 32), "Swing", UI.INK_SOFT, 10)
	UI.ink(ci, Vector2(r.position.x + 14, r.position.y + 46), "Pin", UI.INK_SOFT, 10)
	var hammer := Rect2(r.position.x + 50, r.position.y + 25, 154, 6)
	_track(ci, hammer)
	ci.draw_rect(Rect2(hammer.position.x, hammer.position.y, hammer.size.x * n.swing, hammer.size.y), Color(UI.GOLD, 0.6))
	_marker(ci, hammer, n.swing)
	# The pin's depth: the green is seated, past it over-driven.
	var pin := Rect2(r.position.x + 50, r.position.y + 37, 154, 10)
	_track(ci, pin)
	_green(ci, pin, n.seat_from(), n.seat_to())
	ci.draw_rect(Rect2(pin.position.x + pin.size.x * n.seat_to(), pin.position.y, pin.size.x * (1.0 - n.seat_to()), pin.size.y), Color(UI.WARN, 0.55))
	ci.draw_rect(Rect2(pin.position.x, pin.position.y + 3, pin.size.x * n.depth, pin.size.y - 6), STEEL)
	_marker(ci, pin, n.depth)
	var prompt := "[%s] Strike   [%s] Step on it" % [UI.button(ci, "Space", "X"), UI.button(ci, "Up", "Stick up")]
	if n.strikes == 0:
		prompt = "[%s] Strike: high on the swing hits harder" % UI.button(ci, "Space", "X")
	UI.keys(ci, Vector2(r.position.x + 110, r.position.y + 58), prompt, UI.INK_SOFT, 10, HORIZONTAL_ALIGNMENT_CENTER)


static func _haul(ci: CanvasItem, r: Rect2, h: HaulCheck) -> void:
	# The haul line: the anchor at the top, the bag coming up it.
	var x := r.position.x + 24
	var top := r.position.y + 24
	var bottom := r.position.y + 58
	ci.draw_line(Vector2(x, top), Vector2(x, bottom), UI.INK_SOFT, 1.0)
	ci.draw_rect(Rect2(x - 3, top - 2, 6, 3), STEEL)
	for i in h.snags.size():
		var y := lerpf(bottom, top, h.snags[i])
		var col := UI.WARN if i == h.snag else (UI.GOOD if h.freed.has(i) else UI.INK_SOFT)
		ci.draw_line(Vector2(x - 8, y - 2), Vector2(x - 2, y + 1), col, 2.0)
	var by := lerpf(bottom, top, h.height)
	var bag := Rect2(x - 4, by, 8, 10)
	ci.draw_rect(bag.grow(1), UI.WOOD_DARK)
	ci.draw_rect(bag, BAG)
	ci.draw_rect(Rect2(bag.position.x, bag.position.y + 3, bag.size.x, 1), UI.WOOD_DARK)
	# The stroke, and the strength wasted.
	var stroke := Rect2(r.position.x + 44, r.position.y + 27, 160, 10)
	_track(ci, stroke)
	ci.draw_rect(Rect2(stroke.position.x, stroke.position.y, stroke.size.x * h.stroke, stroke.size.y), UI.GOOD if h.snag < 0 else UI.WARN)
	var strain := Rect2(r.position.x + 44, r.position.y + 41, 160, 3)
	_track(ci, strain)
	ci.draw_rect(Rect2(strain.position.x, strain.position.y, strain.size.x * clampf(h.strain / HaulCheck.GOOD_STRAIN, 0.0, 1.0), strain.size.y), UI.WARN)
	var prompt := "Hold [%s] to haul, let go to reset" % UI.button(ci, "Space", "X")
	if h.snag >= 0:
		var arrow := "<" if h.next_side() == "left" else ">"
		prompt = "Snagged! %s Wiggle Left, Right %s" % [arrow, arrow]
		if Settings.hold_taps:
			prompt = "Snagged! Hold Left or Right"
	elif h.stroke >= 1.0:
		prompt = "Let go, then pull again"
	UI.keys(ci, Vector2(r.position.x + 124, r.position.y + 58), prompt, UI.INK_SOFT, 10, HORIZONTAL_ALIGNMENT_CENTER)


## Placing a piece (PlaceCheck): your rack along the top, the crack's width,
## and the trigger bar with its green for the piece you've picked.
static func _place(ci: CanvasItem, r: Rect2, c: PlaceCheck) -> void:
	var crack := "%s crack (%s fits)" % [ClimbRack.width_name(c.width).capitalize(), ClimbRack.width_size(c.width)]
	ClimbGearArt.crack_tick(ci, Vector2(r.position.x + 18, r.position.y + 27), c.width)
	UI.ink(ci, Vector2(r.position.x + 26, r.position.y + 31), crack, UI.INK_SOFT, 10)
	# The rack: every piece you can pick, the cursor on the one in hand.
	var n := c.pieces.size()
	var step := minf(18.0, 196.0 / maxf(n, 1))
	var x0 := r.position.x + 110 - step * (n - 1) / 2.0
	for i in n:
		var at := Vector2(roundf(x0 + i * step), r.position.y + 46)
		if i == c.cursor:
			ci.draw_rect(Rect2(at + Vector2(-6.5, -9.5), Vector2(14, 19)), UiInk.OUTLINE)
			ci.draw_rect(Rect2(at + Vector2(-6, -9), Vector2(13, 18)), UiInk.TAB)
		ClimbGearArt.icon(ci, at, c.pieces[i], not c.can_use(i))
		var left := int(c.pieces[i].get("left", 0))
		if c.pieces[i].get("kind", "") != "sling" and left > 1:
			UI.ink(ci, at + Vector2(5, 9), str(left), UI.INK, 8)
	# What you're holding, and how it fits.
	var piece := c.selected()
	var fit := "fits"
	var fit_color := UI.GOOD_INK
	match ClimbRack.misfit_side(piece, c.width):
		1:
			fit = "a size big: don't over-cam it"
			fit_color = UI.WARN_DARK
		-1:
			fit = "a size small: it may tip out"
			fit_color = UI.WARN_DARK
	if piece.get("kind", "") == "sling":
		fit = "always holds a short fall, no more"
		fit_color = UI.WARN_DARK
	UI.ink(ci, Vector2(r.position.x + 110, r.position.y + 68), "%s: %s" % [piece.get("name", "Cam"), fit], fit_color, 10, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
	# The trigger bar.
	var bar := Rect2(r.position.x + 16, r.position.y + 72, 188, 5)
	if piece.get("kind", "") != "sling":
		_track(ci, bar)
		var g := c.green()
		_green(ci, bar, clampf(g.x - g.y / 2.0, 0.0, 1.0), clampf(g.x + g.y / 2.0, 0.0, 1.0), ClimbRack.misfit(piece, c.width) == 0)
		if not c.is_nut():
			var over := clampf(g.x + g.y / 2.0, 0.0, 1.0)
			ci.draw_rect(Rect2(bar.position.x + bar.size.x * over, bar.position.y, bar.size.x * (1.0 - over), bar.size.y), Color(UI.WARN, 0.45))
		ci.draw_rect(Rect2(bar.position.x, bar.position.y + 1, bar.size.x * c.pull, bar.size.y - 2), STEEL)
		_marker(ci, bar, c.pull)
	var prompt := "[%s] Pick   Hold [%s], let go in the green   [%s] Back" % [UI.button(ci, "Left/Right", "Stick"), UI.button(ci, "Space", "X"), UI.button(ci, "Esc", "B")]
	# The long line ran off the board's right edge; fall back to a shorter one.
	if UI.keys_width(prompt, 10) > r.size.x - 12.0:
		prompt = "[%s] Pick   Hold [%s] to set   [%s] Back" % [UI.button(ci, "Left/Right", "Stick"), UI.button(ci, "Space", "X"), UI.button(ci, "Esc", "B")]
	if c.phase == "seat":
		prompt = "Let go in the green" if not c.is_nut() else "Let go to seat it"
	elif piece.get("kind", "") == "sling":
		prompt = "[%s] Pick   [%s] Sling it" % [UI.button(ci, "Left/Right", "Stick"), UI.button(ci, "Space", "X")]
	UI.keys(ci, Vector2(r.position.x + 110, r.position.y + 88), prompt, UI.INK_SOFT, 10, HORIZONTAL_ALIGNMENT_CENTER)
