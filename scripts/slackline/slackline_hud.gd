class_name SlacklineHud
extends RefCounted
## The slackline screen's overlays, on the menus' cream paper and oak
## (MiniArt, UiInk): the balance arc over the walker, the line plate with your
## progress, the score and flow, the card for the pose you're holding, the
## pop-up callouts, the card where you pick a line, and the results card with
## its medal.

const UI := preload("res://scripts/climb/art/climb_ui.gd")
const SCREEN := Vector2(480, 270)
const RED := Color("b3362b")
const OUTLINE := Color("15141c")
## Bronze, silver and gold: face, rim (shade) and shine.
const MEDALS := [
	[Color("b0703a"), Color("7e4a22"), Color("e0a070")],
	[Color("c8ccd4"), Color("8a8e9a"), Color("f5f5f8")],
	[Color("f1cf6a"), Color("ad7a22"), Color("fff4c0")],
]
const MEDAL_NAMES := ["", "Bronze", "Silver", "Gold"]
## The balance arc: how far over the walker's feet it bends (menu units), how
## far round it runs each way (radians, a full lean), and its beads each side.
const ARC_R := 88.0
const ARC_SPAN := 0.62
const BEADS := 15


# ---------------------------------------------------------------- walking

## A small cream card for the walking overlays. [param alpha] fades the whole
## card, so the trees and the line show through while you're steady.
static func chip(ci: CanvasItem, r: Rect2, alpha := 1.0) -> void:
	MiniArt.panel(ci, r, alpha)


## Where a lean sits: 0 steady, 1 stopping to steady yourself, 2 nearly off.
static func zone(lean: float) -> int:
	var a := absf(lean)
	if a >= SlacklineState.EDGE:
		return 2
	return 1 if a >= SlacklineState.STEADY_LEAN else 0


## The colour that goes with a lean.
static func zone_color(lean: float) -> Color:
	return [UI.GOOD, UI.WARN, Color("e0493a")][zone(lean)]


## Where a lean of [param lean] (-1..1) is on the arc over [param feet].
static func arc_point(feet: Vector2, lean: float, r := ARC_R) -> Vector2:
	var a := clampf(lean, -1.08, 1.08) * ARC_SPAN
	return feet + Vector2(sin(a), -cos(a)) * r


## The balance arc: a bow of beads over the walker's head, so the body itself
## is the needle. Green in the middle where you're steady, orange where you
## stop to catch yourself, red at the ends where you come off, with a pale post
## at each change of colour. The big bead is where you're leaning; the hollow
## one ahead of it is where that lean is taking you in a moment, which is the
## one to steer. It is faint while you're steady and firms up as you tip.
static func arc(ci: CanvasItem, state: SlacklineState, feet: Vector2, time: float) -> void:
	var w := state.warning()
	var going := state.heading(0.35)
	var alarm := clampf(maxf(absf(state.lean), absf(going)) / SlacklineState.STEADY_LEAN, 0.0, 1.0)
	if not w.is_empty() or state.posing():
		alarm = 1.0
	var a := lerpf(0.4, 1.0, alarm)
	for i in range(-BEADS, BEADS + 1):
		var lean := float(i) / BEADS
		var p := arc_point(feet, lean)
		var big := absi(i) == roundi(SlacklineState.STEADY_LEAN * BEADS) or absi(i) == roundi(SlacklineState.EDGE * BEADS)
		var col := zone_color(lean)
		if big:
			_bead(ci, p, 4.0, UI.CREAM, a)
		else:
			_bead(ci, p, 3.0 if i != 0 else 4.0, col.lightened(0.25) if absf(lean) < SlacklineState.CENTER else col, a)
	# where the lean is going, then where it is
	var tip := arc_point(feet, going)
	_bead(ci, tip, 6.0, OUTLINE, a)
	_bead(ci, tip, 4.0, Color(zone_color(going).lightened(0.45), 0.9), a)
	_bead(ci, tip, 2.0, OUTLINE, a)
	var at := arc_point(feet, state.lean)
	var col := UI.CREAM if zone(state.lean) == 0 else zone_color(state.lean).lightened(0.3)
	var down := (feet - at).normalized()
	for k in 5:
		_bead(ci, at + down * (4.0 + k * 1.0), 7.0 - k * 1.5, OUTLINE, maxf(a, 0.8))
	for k in 4:
		_bead(ci, at + down * (4.0 + k * 1.0), 5.0 - k * 1.5, col, maxf(a, 0.8))
	_bead(ci, at, 8.0, OUTLINE, maxf(a, 0.8))
	_bead(ci, at, 6.0, col, maxf(a, 0.8))
	if absf(state.lean) >= SlacklineState.STEADY_LEAN:
		# press this way: against the tip
		var dir := -1 if state.lean > 0.0 else 1
		var beat := 1.5 if fmod(time, 0.36) < 0.18 and Settings.screen_shake else 0.0
		for k in 2:
			_chevron(ci, (at + Vector2(dir * (13.0 + k * 7.0 + beat), 0)).round(), dir, Color(col, 1.0 - k * 0.4))
	if not w.is_empty():
		var side: int = w.side
		if fmod(time, 0.2) < 0.13 or float(w.t) >= 1.0:
			var from := arc_point(feet, -1.0 * side) + Vector2(-side * 16.0, 4.0)
			for k in 3:
				_chevron(ci, (from + Vector2(side * (k * 7.0 + float(w.t) * 4.0 - 8.0), 0)).round(), side, Color("9fd8d9"))
			UI.outlined(ci, (from + Vector2(-side * 6.0, -10.0)).round(), "Gust!", Color("d6f1ee"), 10, -1.0, HORIZONTAL_ALIGNMENT_CENTER)


## A square bead [param size] menu units across, on whole game pixels.
static func _bead(ci: CanvasItem, at: Vector2, size: float, col: Color, alpha := 1.0) -> void:
	var r := Rect2(((at - Vector2(size, size) * 0.5) * 2.0).round() * 0.5, Vector2(size, size))
	if col != OUTLINE and size > 2.0:
		ci.draw_rect(r.grow(0.5), Color(OUTLINE, alpha))
	ci.draw_rect(r, Color(col, col.a * alpha))
	if col != OUTLINE and size > 2.0:
		ci.draw_rect(Rect2(r.position, Vector2(size, 0.5)), Color(1, 1, 1, 0.35 * alpha))


## A soft tint creeping in from the screen's edges as you near falling, red
## on the side you're tipping toward. Static (it doesn't flicker).
static func edge_tint(ci: CanvasItem, lean: float) -> void:
	var t := clampf((absf(lean) - SlacklineState.STEADY_LEAN) / (SlacklineState.EDGE + 0.1 - SlacklineState.STEADY_LEAN), 0.0, 1.0)
	if t <= 0.0:
		return
	for side in [-1, 1]:
		var strength := t * (1.0 if side == (1 if lean > 0.0 else -1) else 0.45)
		for i in 7:
			var w := 3.0 + i * 5.0
			var x := 0.0 if side < 0 else SCREEN.x - w
			ci.draw_rect(Rect2(x, 0, w, SCREEN.y), Color(0.7, 0.12, 0.1, strength * 0.05))


## A pixel chevron pointing [param dir] (1 right, -1 left), centered on [param at].
static func _chevron(ci: CanvasItem, at: Vector2, dir: int, col: Color) -> void:
	for i in 5:
		var dx := (2 - absi(i - 2)) * dir
		ci.draw_rect(Rect2(at.x + dx - 1, at.y - 5 + i * 2, 3, 2), OUTLINE)
	for i in 5:
		var dx := (2 - absi(i - 2)) * dir
		ci.draw_rect(Rect2(at.x + dx, at.y - 5 + i * 2, 2, 2), col)


## The line's plate, top left: its name and best medal, the metres you've
## walked, and a strip showing how far along you are with a tick at each quarter.
static func plate(ci: CanvasItem, line: Dictionary, state: SlacklineState, best_medal := 0) -> void:
	var r := Rect2(6, 8, 130, 24)
	chip(ci, r)
	var x := r.position.x + 8
	if best_medal > 0:
		medal(ci, Vector2(x + 3, r.position.y + 10), best_medal)
		x += 11
	UI.ink(ci, Vector2(x, r.position.y + 12), line.name, UiInk.TEXT, 10)
	var meters := int(roundf(state.progress * float(line.meters)))
	UI.ink(ci, Vector2(r.end.x - 8, r.position.y + 12), "%d/%d m" % [meters, line.meters], UiInk.DIM, 10, -1.0, HORIZONTAL_ALIGNMENT_RIGHT)
	var track := Rect2(r.position.x + 8, r.end.y - 7, r.size.x - 16, 2)
	ci.draw_rect(track, Color(0, 0, 0, 0.45))
	ci.draw_rect(Rect2(track.position, Vector2(track.size.x * state.progress, track.size.y)), UiInk.HEADING)
	for q in range(1, 4):
		ci.draw_rect(Rect2(track.position.x + track.size.x * q / 4.0, track.position.y - 1, 1, 4), UiInk.TEXT if state.progress * 4.0 >= q else Color(UiInk.TEXT, 0.3))
	var mx := roundf(track.position.x + track.size.x * state.progress)
	ci.draw_rect(Rect2(mx - 1, track.position.y - 2, 3, 6), OUTLINE)
	ci.draw_rect(Rect2(mx, track.position.y - 1, 1, 4), UiInk.TEXT)


## The score, top right, counting up to the real one, your best on this line
## under it, and the flow multiplier as three pips. [param best] is your best
## score on the line from before this walk (0 if none): the score turns gold
## when you pass it.
static func score_box(ci: CanvasItem, state: SlacklineState, shown: int, pulse: float, best := 0) -> void:
	var r := Rect2(SCREEN.x - 136, 8, 130, 27)
	chip(ci, r)
	var beating := best > 0 and shown > best
	var col := UiInk.TEXT.lerp(UiInk.HEADING, maxf(pulse, 1.0 if beating else 0.0))
	UI.ink(ci, r.position + Vector2(8, 12), "%d" % shown, col, 12)
	var sub := "New best!" if beating else ("Best %d" % best if best > 0 else "")
	if sub != "":
		UI.ink(ci, r.position + Vector2(8, 22), sub, UiInk.HEADING if beating else UiInk.DIM, 10)
	var f := state.flow()
	var fcol: Color = [UiInk.DIM, UiInk.GOOD, UiInk.HEADING][f - 1]
	var grow := pulse * 1.5
	UI.ink(ci, Vector2(r.end.x - 8, r.position.y + 12 - grow), "x%d" % f, fcol, 12, -1.0, HORIZONTAL_ALIGNMENT_RIGHT)
	# flow pips: one per step earned, the next one filling
	var steps: Array = SlacklineState.FLOW_STEPS
	var frac := 1.0
	if f <= steps.size():
		var lo: float = 0.0 if f == 1 else steps[f - 2]
		frac = clampf((state.steady_time - lo) / (float(steps[f - 1]) - lo), 0.0, 1.0)
	for i in 3:
		var px := r.end.x - 8 - 3 * 7 + i * 7
		var py := r.end.y - 6
		ci.draw_rect(Rect2(px, py, 6, 2), Color(0, 0, 0, 0.45))
		if i < f:
			ci.draw_rect(Rect2(px, py, 6, 2), fcol if i == f - 1 and f > 0 else Color(fcol, 0.9))
		elif i == f:
			ci.draw_rect(Rect2(px, py, 6.0 * frac, 2), Color(fcol, 0.7))


## The card for the pose you're holding, just over the balance arc ([param y0]
## its top): its name and where it
## is in its chain, the bar that fills as it sticks, what's in the pot, and the
## two things to do next. [param more] and [param up] are the names of the keys
## that push it further and stand up.
static func pose_card(ci: CanvasItem, state: SlacklineState, more: String, up: String, time: float, y0 := 60.0) -> void:
	var t := state.trick
	var next := state.next_pose()
	var r := Rect2(SCREEN.x / 2.0 - 104, y0, 208, 39)
	chip(ci, r)
	var x := r.position.x + 9
	UI.ink(ci, Vector2(x, r.position.y + 13), t.name, UiInk.HEADING, 12)
	# one pip for each pose of the chain on this line
	var px := x + UI.text_width(t.name, 12) + 7
	var n := 0
	while not state.pose_at(t.chain, n).is_empty():
		n += 1
	for i in n:
		var done: bool = i < int(t.step) or (i == int(t.step) and state.stuck)
		var pip := Rect2(px + i * 7, r.position.y + 6, 5, 5)
		MiniArt.box(ci, pip, UI.GOLD if done else UiInk.WELL)
		if i == int(t.step) and not state.stuck and fmod(time, 0.4) < 0.2:
			ci.draw_rect(pip, UiInk.OAK_LIT)
	if int(t.points) > 0:
		UI.ink(ci, Vector2(r.end.x - 9, r.position.y + 13), "%d" % state.pot if state.pot > 0 else "+%d" % (int(t.points) * state.flow()),
			UiInk.GOOD if state.pot > 0 else UiInk.DIM, 12, -1.0, HORIZONTAL_ALIGNMENT_RIGHT)
	MiniArt.bar(ci, Rect2(x, r.position.y + 17, r.size.x - 18, 4), state.trick_age / float(t.time), UI.GOLD if not state.stuck else UI.GOOD)
	var y := r.end.y - 7
	if state.stuck:
		UI.keys(ci, Vector2(x, y), ("[%s] Stand up, keep it" if int(t.points) > 0 else "[%s] Back on your feet") % up, UiInk.TEXT, 10, HORIZONTAL_ALIGNMENT_LEFT)
		if not next.is_empty():
			UI.keys(ci, Vector2(r.end.x - 9, y), "[%s] %s" % [more, next.name], UiInk.HEADING, 10, HORIZONTAL_ALIGNMENT_RIGHT)
	else:
		UI.ink(ci, Vector2(x, y), "Hold it..." if int(t.points) > 0 else "Steady now...", UiInk.DIM, 10)
		if not next.is_empty():
			UI.ink(ci, Vector2(r.end.x - 9, y), "then %s" % next.name, UiInk.DIM, 10, -1.0, HORIZONTAL_ALIGNMENT_RIGHT)


## The moment you have to catch the line: what to press, and how long is left
## ([param left], 1 down to 0).
static func slip_card(ci: CanvasItem, key: String, left: float) -> void:
	var text := "[%s] Catch the line!" % key
	var w := UI.keys_width(text, 12) + 24
	var r := Rect2(roundf((SCREEN.x - w) / 2.0), 214, w, 28)
	chip(ci, r)
	UI.keys(ci, Vector2(r.get_center().x, r.position.y + 15), text, UiInk.HEADING, 12, HORIZONTAL_ALIGNMENT_CENTER)
	MiniArt.bar(ci, Rect2(r.position.x + 9, r.end.y - 8, w - 18, 4), left, Color("e0493a"))


## The bet on this walk, on a slip of paper under the line's plate. It fades
## once you're going, and comes back when you've won it.
static func dare(ci: CanvasItem, dares: SlackDares, age: float) -> void:
	if dares.dare.is_empty():
		return
	var a := 1.0 if dares.won else lerpf(1.0, 0.65, clampf(age - 4.0, 0.0, 1.0))
	var r := Rect2(6, 34 if Settings.timing == 0 else 48, 130, 15)
	chip(ci, r, a)
	var at := Vector2(r.position.x + 11, r.get_center().y)
	ci.draw_rect(Rect2(at - Vector2(3, 3), Vector2(6, 6)), Color(UiInk.TEXT, a))
	ci.draw_rect(Rect2(at - Vector2(2, 2), Vector2(4, 4)), Color(UI.GOLD if dares.won else UiInk.CARD, a))
	UI.ink(ci, Vector2(r.position.x + 18, r.position.y + 11), dares.dare.text, Color(UiInk.GOOD if dares.won else UiInk.TEXT, a), 8, r.size.x - 24)


## A small tag under the line's plate naming a Timing assist that's on, so a slowed
## line doesn't look like a bug.
static func assist_tag(ci: CanvasItem) -> void:
	if Settings.timing == 0:
		return
	var label := "Pace: %s" % Settings.TIMING_NAMES[Settings.timing]
	UI.outlined(ci, Vector2(9, 45), label, Color(UI.CREAM_SOFT, 0.7), 10, -1.0, HORIZONTAL_ALIGNMENT_LEFT, 0.7)


## A key hint along the bottom (the first walk shows how to lean).
static func hint(ci: CanvasItem, text: String, y: float, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var w := UI.keys_width(text, 10) + 16
	var r := Rect2((SCREEN.x - w) / 2.0, y, w, 16)
	chip(ci, r, alpha)
	UI.keys(ci, Vector2(r.position.x + 8, r.position.y + 12), text, UiInk.TEXT, 10, HORIZONTAL_ALIGNMENT_LEFT, alpha)


## Callouts that pop up and float away: {"text", "color", "age", "at", "big"}.
static func popups(ci: CanvasItem, list: Array[Dictionary]) -> void:
	for p: Dictionary in list:
		var age: float = p.age
		var life := 1.4 if p.big else 1.1
		if age > life:
			continue
		var a := clampf((life - age) * 4.0, 0.0, 1.0)
		var rise := age * 14.0
		var pop := 1.0 + maxf(0.0, 0.25 - age) * 2.0
		var size := 16 if p.big else 10
		var at: Vector2 = p.at - Vector2(0, rise)
		if pop > 1.01:
			ci.draw_set_transform(at, 0.0, Vector2(pop, pop))
			UI.outlined(ci, Vector2.ZERO, p.text, p.color, size, -1.0, HORIZONTAL_ALIGNMENT_CENTER, a)
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			UI.outlined(ci, at.round(), p.text, p.color, size, -1.0, HORIZONTAL_ALIGNMENT_CENTER, a)


## "Ready..." then "Walk!" as you step off the tree.
static func countdown(ci: CanvasItem, age: float, total: float) -> void:
	var walk := age >= total - 0.45
	var text := "Walk!" if walk else "Ready..."
	var local := age - (total - 0.45) if walk else age
	var pop := 1.0 + maxf(0.0, 0.2 - local) * 2.5
	ci.draw_set_transform(Vector2(SCREEN.x / 2.0, 62), 0.0, Vector2(pop, pop))
	UI.outlined(ci, Vector2.ZERO, text, UI.GOLD if walk else UI.CREAM, 16, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ---------------------------------------------------------------- medals

## A medal on its ribbon, centered at [param at]. [param tier] 1 bronze, 2
## silver, 3 gold; 0 draws an empty socket for one not won yet.
static func medal(ci: CanvasItem, at: Vector2, tier: int, big := false, shine := 0.0) -> void:
	var r := 7.0 if big else 4.0
	at = at.round()
	if tier <= 0:
		ci.draw_circle(at, r + 1, OUTLINE)
		ci.draw_circle(at, r, UiInk.CARD)
		ci.draw_circle(at, r - 1.5, UiInk.WELL)
		return
	var cols: Array = MEDALS[tier - 1]
	# the ribbon, a V of red and cream
	if big:
		ci.draw_rect(Rect2(at.x - 6, at.y - 18, 5, 12), OUTLINE)
		ci.draw_rect(Rect2(at.x + 1, at.y - 18, 5, 12), OUTLINE)
		ci.draw_rect(Rect2(at.x - 5, at.y - 17, 3, 11), RED)
		ci.draw_rect(Rect2(at.x + 2, at.y - 17, 3, 11), UI.CREAM)
	ci.draw_circle(at, r + 1, OUTLINE)
	ci.draw_circle(at, r, cols[1])
	ci.draw_circle(at - Vector2(0.5, 0.5), r - 1, cols[0])
	ci.draw_rect(Rect2(at.x - r * 0.5, at.y - r * 0.6, maxf(r * 0.4, 1), maxf(r * 0.3, 1)), cols[2])
	if big:
		# a star stamped in the middle
		ci.draw_rect(Rect2(at.x - 1, at.y - 3, 2, 6), cols[1])
		ci.draw_rect(Rect2(at.x - 3, at.y - 1, 6, 2), cols[1])
	if shine > 0.0:
		var sx := at.x - r + fmod(shine, 1.0) * r * 2.0
		ci.draw_rect(Rect2(sx, at.y - r + 1, 1, r * 2.0 - 2), Color(1, 1, 1, 0.7))


# ---------------------------------------------------------------- cards

## The card where you pick a line. [param rows] has, for each line in
## SlacklineState.LINES: {"line", "open", "medal", "best"}.
static func select_card(ci: CanvasItem, rows: Array[Dictionary], chosen: int, age: float, keys: String, legend: bool) -> void:
	ci.draw_rect(Rect2(Vector2.ZERO, SCREEN), Color(0.03, 0.03, 0.06, 0.35 * minf(age * 4.0, 1.0)))
	var w := 330.0
	var line: Dictionary = rows[chosen].line
	var blurb := UI.wrap_lines(line.blurb if rows[chosen].open else _locked_text(line), w - 32, 10)
	var h := 76.0 + rows.size() * 24.0 + blurb.size() * 12.0 + 26.0
	var slide := 1.0 - pow(1.0 - minf(age * 3.5, 1.0), 3.0)
	var r := Rect2((SCREEN.x - w) / 2.0, lerpf(SCREEN.y + 10, (SCREEN.y - h) / 2.0 + 6, slide), w, h)
	MiniArt.panel(ci, r)
	var x := r.position.x + 16
	UI.ink(ci, Vector2(r.get_center().x, r.position.y + 22), "The Camp 4 Slacklines", UiInk.HEADING, 16, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
	if legend:
		UI.ink(ci, Vector2(r.get_center().x, r.position.y + 36), "Camp 4 Legend: gold on every line", UiInk.GOOD, 10, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		UI.ink(ci, Vector2(r.get_center().x, r.position.y + 36), "Walk them end to end. Style earns silver and gold.", UiInk.DIM, 10, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
	ci.draw_rect(Rect2(x, r.position.y + 42, w - 32, 1), UiInk.CARD)
	var y := r.position.y + 50
	for i in rows.size():
		var row: Dictionary = rows[i]
		var l: Dictionary = row.line
		var rr := Rect2(x - 4, y, w - 24, 22)
		if i == chosen:
			ci.draw_rect(rr, UiInk.CARD)
			ci.draw_rect(Rect2(rr.position, Vector2(2, rr.size.y)), UiInk.HEADING)
			# the cursor nudges toward the row
			var nudge := sin(age * 8.0) * 1.0
			_chevron(ci, Vector2(rr.position.x - 6 + nudge, rr.get_center().y + 1), 1, UiInk.HEADING)
		var open: bool = row.open
		var col := UiInk.TEXT if open else UiInk.DIM
		medal(ci, Vector2(x + 8, y + 11), int(row.medal) if open else 0)
		UI.ink(ci, Vector2(x + 20, y + 10), l.name if open else "%s (locked)" % l.name, col, 10)
		UI.ink(ci, Vector2(x + 20, y + 20), "%d m · %s%s" % [l.meters, l.height, "" if int(row.get("dares", Vector2i.ZERO).x) == 0 else " · bets %d/%d" % [row.dares.x, row.dares.y]], UiInk.DIM, 10)
		if open and int(row.best) > 0:
			UI.ink(ci, Vector2(rr.end.x - 8, y + 10), "Best %d" % row.best, UiInk.TEXT, 10, -1.0, HORIZONTAL_ALIGNMENT_RIGHT)
		if open:
			UI.ink(ci, Vector2(rr.end.x - 8, y + 20), "Silver %d · Gold %d" % [l.silver, l.gold], UiInk.DIM, 10, -1.0, HORIZONTAL_ALIGNMENT_RIGHT)
		y += 24.0
	ci.draw_rect(Rect2(x, y + 2, w - 32, 1), UiInk.CARD)
	for i in blurb.size():
		UI.ink(ci, Vector2(x, y + 16 + i * 12), blurb[i], UiInk.TEXT, 10)
	UI.keys(ci, Vector2(r.get_center().x, r.end.y - 10), keys, UiInk.DIM, 10, HORIZONTAL_ALIGNMENT_CENTER)


static func _locked_text(line: Dictionary) -> String:
	if line.needs == "slackline_walked":
		return "Walk the Camp 4 Line end to end first. Then somebody'll string the long one."
	return "Not strung yet."


## The results card. [param info]: {"title", "rows": [[label, value]], "total",
## "medal", "new_best", "prize": Texture2D or null, "prize_text", "line",
## "note"}. The rows count up one by one ([param age] seconds in), then the
## medal stamps down.
static func result_card(ci: CanvasItem, info: Dictionary, age: float, keys: String) -> void:
	ci.draw_rect(Rect2(Vector2.ZERO, SCREEN), Color(0.03, 0.03, 0.06, 0.5 * minf(age * 3.0, 1.0)))
	var w := 300.0
	var rows: Array = info.rows
	var note := UI.wrap_lines(info.note, w - 32, 10)
	var detail := UI.wrap_lines(str(info.get("detail", "")), w - 32, 10) if str(info.get("detail", "")) != "" else PackedStringArray()
	var h := 64.0 + rows.size() * 13.0 + 22.0 + detail.size() * 12.0 + note.size() * 12.0 + (34.0 if info.prize else 0.0) + 14.0
	var slide := 1.0 - pow(1.0 - minf(age * 3.5, 1.0), 3.0)
	var r := Rect2((SCREEN.x - w) / 2.0, lerpf(SCREEN.y + 10, (SCREEN.y - h) / 2.0, slide), w, h)
	MiniArt.panel(ci, r)
	var x := r.position.x + 16
	var walked: bool = info.medal > 0
	UI.ink(ci, Vector2(r.get_center().x, r.position.y + 24), info.title, UiInk.GOOD if walked else UiInk.SHORT, 16, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
	UI.ink(ci, Vector2(r.get_center().x, r.position.y + 38), info.line, UiInk.DIM, 10, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
	ci.draw_rect(Rect2(x, r.position.y + 44, w - 32, 1), UiInk.CARD)
	var y := r.position.y + 58
	var t := tally_time(rows.size())
	for i in rows.size():
		var shown_at := 0.35 + i * 0.28
		if age < shown_at:
			break
		var row: Array = rows[i]
		var f := clampf((age - shown_at) / 0.22, 0.0, 1.0)
		UI.ink(ci, Vector2(x, y + i * 13), str(row[0]), UiInk.TEXT, 10)
		var value := str(row[1])
		if value.is_valid_int():
			value = str(int(roundf(int(value) * f)))
		UI.ink(ci, Vector2(r.end.x - 120, y + i * 13), value, UiInk.TEXT, 10, 104.0, HORIZONTAL_ALIGNMENT_RIGHT)
	y += rows.size() * 13.0
	ci.draw_rect(Rect2(x, y - 6, w - 32, 1), UiInk.CARD)
	if age >= t:
		UI.ink(ci, Vector2(x, y + 8), "Score", UiInk.HEADING, 12)
		UI.ink(ci, Vector2(r.end.x - 120, y + 8), "%d" % info.total, UiInk.HEADING, 12, 104.0, HORIZONTAL_ALIGNMENT_RIGHT)
		var before := int(info.get("best_before", 0))
		if info.new_best:
			if fmod(age, 0.8) < 0.6:
				UI.ink(ci, Vector2(x + 46, y + 8), "New best!", UiInk.GOOD, 10)
			if before > 0:
				UI.ink(ci, Vector2(r.end.x - 16, y + 8), "was %d" % before, UiInk.DIM, 10, -1.0, HORIZONTAL_ALIGNMENT_RIGHT)
		elif before > 0:
			UI.ink(ci, Vector2(r.end.x - 16, y + 8), "Best %d (%d short)" % [before, before - int(info.total)], UiInk.DIM, 10, -1.0, HORIZONTAL_ALIGNMENT_RIGHT)
	y += 22.0
	for i in detail.size():
		UI.ink(ci, Vector2(x, y - 2 + i * 12), detail[i], UiInk.HEADING, 10)
	y += detail.size() * 12.0
	for i in note.size():
		UI.ink(ci, Vector2(x, y + i * 12), note[i], UiInk.DIM, 10)
	y += note.size() * 12.0
	if info.prize and age >= t:
		ci.draw_texture_rect(info.prize, Rect2(Vector2(x, y - 4), Vector2(32, 32)), false)
		UI.ink(ci, Vector2(x + 38, y + 16), info.prize_text, UiInk.TEXT, 10)
	# the medal stamps down after the tally
	if info.medal > 0 and age >= t:
		var land := clampf((age - t) / 0.18, 0.0, 1.0)
		var scale := lerpf(2.6, 1.0, land * land)
		var at := Vector2(r.end.x - 34, r.position.y + 26)
		ci.draw_set_transform(at, 0.0, Vector2(scale, scale))
		medal(ci, Vector2.ZERO, info.medal, true, (age - t) * 0.7 if land >= 1.0 else 0.0)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if land >= 1.0:
			UI.ink(ci, at + Vector2(0, 18), MEDAL_NAMES[info.medal], (MEDALS[info.medal - 1][1] as Color).darkened(0.2), 10, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
	if age >= t:
		UI.keys(ci, Vector2(r.get_center().x, r.end.y - 10), keys, UiInk.DIM, 10, HORIZONTAL_ALIGNMENT_CENTER)


## Seconds until a results card with [param rows] rows has counted up.
static func tally_time(rows: int) -> float:
	return 0.35 + rows * 0.28 + 0.2
