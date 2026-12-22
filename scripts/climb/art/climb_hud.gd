class_name ClimbHud
extends RefCounted
## The climbing screen's interface, in the menus' cream paper and honey oak: the route plate, altimeter, rack toolbar, stamina bar, route
## topo, toasts, pitch banners, the crux meter, and the route and result cards.
## Every function draws onto the CanvasItem it's given.

const UI := preload("res://scripts/climb/art/climb_ui.gd")
const SCREEN := Vector2(480, 270)


# ---------------------------------------------------------------- always on

static func route_plate(ci: CanvasItem, state: ClimbState, feet: int) -> void:
	var r := Rect2(6, 6, 156, 34)
	UI.panel(ci, r)
	UI.ink(ci, Vector2(14, 20), state.route.display_name, UI.INK, 10, 142)
	var sub := "%s  ·  %s" % [state.pitch_name(), Guidebook.yds_label(state.route.grade) if Guidebook.yds(state.route.grade) > 0.0 else state.route.grade.split(",")[0]]
	UI.ink(ci, Vector2(14, 32), sub, UI.INK_SOFT, 10, 142)
	# Altimeter under it.
	var a := Rect2(6, 43, 60, 18)
	UI.panel(ci, a)
	UI.ink(ci, Vector2(12, 56), "%d ft" % feet, UI.INK, 10)
	if state.route.boulder:
		# Tries left this session, beside the altimeter.
		var t := Rect2(70, 43, 92, 18)
		UI.panel(ci, t)
		var left := state.tries_left()
		UI.ink(ci, Vector2(76, 56), "Try %d of %d" % [mini(state.falls + 1, ClimbState.BOULDER_TRIES), ClimbState.BOULDER_TRIES], UI.WARN_DARK if left <= 1 else UI.INK, 10)


static func topo_bar(ci: CanvasItem, state: ClimbState, progress: float) -> void:
	# A strip of the topo down the right edge: the wall from the ground to
	# the summit, a tick at each belay, the line you've climbed in red ink
	# and a pip where you are.
	var bar := Rect2(SCREEN.x - 14, 28, 8, 126)
	UI.strip(ci, bar.grow_individual(0, 6, 0, 4))
	var peak := Vector2(bar.get_center().x, bar.position.y - 13)
	for k in 12:
		var half := (k + 1) * 0.5
		ci.draw_rect(MiniArt.snap(Rect2(peak.x - half - 0.5, peak.y + k * 0.5, half * 2.0 + 1.0, 0.5)), UiInk.OUTLINE)
		if k > 0:
			ci.draw_rect(MiniArt.snap(Rect2(peak.x - half + 0.5, peak.y + k * 0.5, half * 2.0 - 1.0, 0.5)), Color("8f97a3"))
			ci.draw_rect(MiniArt.snap(Rect2(peak.x - half + 0.5, peak.y + k * 0.5, half - 0.5 if k > 5 else half * 2.0 - 1.0, 0.5)), Color.WHITE if k < 6 else Color("c9ced2"))
	ci.draw_rect(Rect2(peak.x - 6.5, peak.y + 6, 13, 0.5), UiInk.OUTLINE)
	var n := state.route.pitches.size()
	var x := bar.get_center().x
	ci.draw_rect(Rect2(x - 0.5, bar.position.y, 1, bar.size.y), Color(UiInk.OUTLINE, 0.35))
	for i in n + 1:
		var y := roundf((bar.end.y - bar.size.y * float(i) / n) * 2.0) * MiniArt.PX
		ci.draw_rect(Rect2(x - 2.5, y - 0.5, 5, 1), Color(UiInk.OUTLINE, 1.0 if i <= state.pitch else 0.5))
	var at := roundf((bar.end.y - bar.size.y * progress) * 2.0) * MiniArt.PX
	ci.draw_rect(Rect2(x - 0.5, at, 1, bar.end.y - at), Color("b3362b"))
	MiniArt.box(ci, Rect2(x - 2, at - 2, 4, 4), Color("b3362b"))
	ci.draw_rect(Rect2(x - 2, at - 2, 4, 0.5), Color("e0705a"))


## The plate that holds the pump and energy gauges, their names over them and
## their numbers under them.
const GAUGES := Rect2(SCREEN.x - 62, SCREEN.y - 112, 56, 106)


static func stamina(ci: CanvasItem, state: ClimbState, flash: float, shake: float) -> void:
	UI.panel(ci, GAUGES)
	var low := state.stamina <= 25
	var frac := clampf(state.stamina / float(ClimbState.MAX_STAMINA), 0.0, 1.0)
	var r := Rect2(GAUGES.end.x - 20 + roundf(shake), GAUGES.position.y + 18, 10, 70)
	UI.energy_bar(ci, r, frac, low, flash)
	# A little lightning bolt over the bar for energy (a letter "E" read as
	# the E key), and the number under it.
	var b := Vector2(r.get_center().x, r.position.y - 7)
	for k in BOLT.size():
		var row: Vector2i = BOLT[k]
		ci.draw_rect(Rect2(b + Vector2(row.x * 0.5 - 0.5, k * 0.5 - 4.5), Vector2((row.y - row.x) * 0.5 + 1.0, 1.0)), UiInk.OUTLINE)
	for k in BOLT.size():
		var row: Vector2i = BOLT[k]
		ci.draw_rect(Rect2(b + Vector2(row.x * 0.5, k * 0.5 - 4.0), Vector2((row.y - row.x) * 0.5, 0.5)), Color("ffe08a") if k < 7 else UI.GOLD)
	UI.ink(ci, Vector2(r.get_center().x, r.end.y + 11), "%d" % maxi(state.stamina, 0), UI.WARN_DARK if low else UI.INK, 10, -1.0, HORIZONTAL_ALIGNMENT_CENTER)


## The lightning bolt, a row at a time: from and to, in screen pixels.
const BOLT := [Vector2i(0, 5), Vector2i(-1, 4), Vector2i(-1, 4), Vector2i(-2, 3), Vector2i(-2, 3), Vector2i(-3, 2), Vector2i(-3, 6),
	Vector2i(-4, 5), Vector2i(-1, 4), Vector2i(-1, 3), Vector2i(-2, 2), Vector2i(-2, 1), Vector2i(-3, 0), Vector2i(-3, -1), Vector2i(-4, -2)]


## The effects of meals from the cooking pot, stacked above the stamina bar:
## "Steady 8" for each, with the moves it has left.
static func boosts(ci: CanvasItem, state: ClimbState) -> void:
	var y := GAUGES.position.y - 6.0
	for effect: String in state.boosts:
		var text := "%s %d" % [Cooking.EFFECTS[effect].name, int(state.boosts[effect])]
		UI.outlined(ci, Vector2(SCREEN.x - 10, y), text, UI.GOLD, 10, -1.0, HORIZONTAL_ALIGNMENT_RIGHT)
		y -= 11


## The pump meter beside the stamina bar: a cell for each point of pump, and
## what it adds to every move under it.
static func pump(ci: CanvasItem, state: ClimbState, time: float) -> void:
	var cells := ClimbState.PUMP_MAX
	var r := Rect2(GAUGES.position.x + 13, GAUGES.position.y + 18, 7, 70)
	MiniArt.trough(ci, r)
	var inner := r.grow(-MiniArt.PX)
	var h := floorf(inner.size.y / cells * 2.0) * MiniArt.PX
	var hot := state.pump >= cells - 1 and fmod(time, 0.5) < 0.25
	for i in cells:
		var y := inner.end.y - (i + 1) * h
		if i < state.pump:
			var col: Color = UI.GOLD if i < 2 else (UI.WARN if i < cells - 1 else Color("c8412c"))
			if hot:
				col = col.lightened(0.4)
			UI.upright_fill(ci, Rect2(inner.position.x, y, inner.size.x, h), col)
		if i < cells - 1:
			ci.draw_rect(Rect2(r.position.x, y - MiniArt.PX, r.size.x, 1), Color(UiInk.OUTLINE, 0.6))
	UI.ink(ci, Vector2(GAUGES.position.x + 5, r.position.y - 5), "pump", UI.INK_SOFT, 8)
	var extra := state.pump_cost()
	UI.ink(ci, Vector2(r.get_center().x, r.end.y + 11), "+%d" % extra if extra > 0 else "0", UI.WARN_DARK if extra >= 3 else UI.INK, 10, -1.0, HORIZONTAL_ALIGNMENT_CENTER)


## The rack as a toolbar. Slots light up when what they do is
## possible right now. Returns the x where the toolbar ends.
static func toolbar(ci: CanvasItem, state: ClimbState, time: float, usable: Dictionary) -> float:
	var slots: Array[Dictionary] = []
	if not state.route.top_rope:
		if state.cams_per_pitch > 0:
			# the slot shows the size that goes in next (CamSizes)
			var placed := state.protection.filter(func(piece: Dictionary) -> bool: return piece.kind == "cam").size()
			slots.append({"id": "cam:%d" % CamSizes.size_of(placed), "n": state.cams_left, "on": usable.get("cam", false)})
		if state.quickdraws_per_pitch > 0 and state.route_has_fixed_pieces():
			slots.append({"id": "quickdraw", "n": state.quickdraws_left, "on": usable.get("clip", false)})
	if state.has_chalk:
		slots.append({"id": "chalk_bag", "n": -1, "dim": state.chalked_this_pitch or state.is_snow(), "on": usable.get("chalk", false)})
	slots.append({"id": "food", "n": FoodDB.carried_energy(), "on": usable.get("eat", false)})
	if state.has_device:
		slots.append({"id": "belay_device", "n": -1})
	if state.has_aiders:
		slots.append({"id": "aiders", "n": -1, "on": usable.get("aid", false)})
	if state.has_ascenders:
		slots.append({"id": "ascenders", "n": -1, "on": usable.get("jug", false)})
	if state.has_axe:
		slots.append({"id": "ice_axe", "n": -1})
	if state.has_crampons:
		slots.append({"id": "crampons", "n": -1})
	var w := slots.size() * 22 + 6
	var origin := Vector2(8, SCREEN.y - 30)
	UI.panel(ci, Rect2(origin - Vector2(3, 3), Vector2(w + 2, 27)))
	for i in slots.size():
		var s := slots[i]
		var pos := origin + Vector2(i * 22 + 1, 0)
		UI.slot(ci, pos, s.id, s.n, s.get("dim", false), s.get("on", false) and fmod(time, 0.8) < 0.5)
	return origin.x + w - 3.0


## Key hints for what you can do right now, along the bottom.
static func hints(ci: CanvasItem, text: String, x: float) -> void:
	if text == "":
		return
	var w := UI.keys_width(text, 10) + 16
	var r := Rect2(x, SCREEN.y - 28, w, 18)
	UI.panel(ci, r)
	UI.keys(ci, Vector2(r.position.x + 8, r.position.y + 13), text, UI.INK, 10)


## What just happened, as a parchment note under the route plate.
static func toast(ci: CanvasItem, text: String, age: float) -> void:
	if text == "":
		return
	var alpha := 1.0 if age < 5.0 else clampf(1.0 - (age - 5.0) / 1.0, 0.0, 1.0)
	if alpha <= 0.0:
		return
	# wrapped to the board inside the frame (174 wide, text 8 in from each side)
	var lines := UI.wrap_lines(text, 158.0, 10)
	var r := Rect2(SCREEN.x - 190, 8, 174, 12 + lines.size() * 11)
	UI.panel(ci, r, UI.PAPER, true, alpha)
	for i in lines.size():
		UI.ink(ci, r.position + Vector2(8, 17 + i * 11), lines[i], UI.INK, 10, -1.0, HORIZONTAL_ALIGNMENT_LEFT, alpha)


## A line of banter from the belayer, in a speech bubble above them.
static func speech(ci: CanvasItem, at: Vector2, text: String, name: String, age: float) -> void:
	if text == "" or age > 4.0 or age < 0.0:
		return
	var alpha := clampf(minf(age * 4.0, (4.0 - age) * 2.0), 0.0, 1.0)
	var lines := UI.wrap_lines(text, 118.0, 10)
	var h := 14 + lines.size() * 11
	var w := 0.0
	for line in lines:
		w = maxf(w, UI.text_width(line, 10))
	w += 14
	var r := Rect2(clampf(at.x - 10, 4, SCREEN.x - w - 4), clampf(at.y - h - 24, 4, SCREEN.y - h - 40), w, h)
	UI.panel(ci, r, UI.PAPER, true, alpha)
	if name != "":
		UI.ink(ci, r.position + Vector2(6, 11), name, UI.WARN_DARK, 10, -1.0, HORIZONTAL_ALIGNMENT_LEFT, alpha)
	for i in lines.size():
		UI.ink(ci, r.position + Vector2(6, 11 + (i + (1 if name != "" else 0)) * 11), lines[i], UI.INK, 10, -1.0, HORIZONTAL_ALIGNMENT_LEFT, alpha)
	# The tail of the bubble, a row at a time.
	var root := r.position.x + 17.0
	for k in 14:
		var t := k / 13.0
		var x := lerpf(root, clampf(at.x, root - 8.0, root + 8.0), t)
		var half := lerpf(5.0, 0.5, t)
		ci.draw_rect(MiniArt.snap(Rect2(x - half - 0.5, r.end.y - 0.5 + k * 0.5, half * 2.0 + 1.0, 0.5)), Color(UiInk.OUTLINE, alpha))
		ci.draw_rect(MiniArt.snap(Rect2(x - half, r.end.y - 2.0 + k * 0.5, half * 2.0, 0.5)), Color(UiInk.PAPER, alpha))


## Pitch title banner, sliding down from the top.
static func pitch_banner(ci: CanvasItem, state: ClimbState, age: float) -> void:
	if age > 3.6:
		return
	var slide := minf(age * 5.0, 1.0)
	var out := clampf((3.6 - age) * 4.0, 0.0, 1.0)
	var beta: String = state.spec.get("beta", "")
	var lines := UI.wrap_lines(beta, 226.0, 10)
	var h := 30 + lines.size() * 11
	var x := lerpf(-260.0, 6.0, 1.0 - pow(1.0 - slide, 3.0)) - (1.0 - out) * 260.0
	var r := Rect2(x, 64, 250, h)
	UI.panel(ci, r)
	var title := "Pitch %d of %d · %s" % [state.pitch + 1, state.route.pitches.size(), state.pitch_name()]
	UI.ink(ci, Vector2(r.position.x + 125, r.position.y + 17), title, UI.INK, 10, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
	ci.draw_rect(Rect2(r.position.x + 14, r.position.y + 21, 222, 1), UiInk.RULE)
	for i in lines.size():
		UI.ink(ci, Vector2(r.position.x + 125, r.position.y + 33 + i * 11), lines[i], UI.INK_SOFT, 10, -1.0, HORIZONTAL_ALIGNMENT_CENTER)


# ---------------------------------------------------------------- crux meter

## The skill check at a crux. [param kind] is "timing", "rhythm", "mash" or
## "dyno", or "pumped" after a miss, when you have to eat before the next try.
## The longer checks ("swing", "layback", "nail", "haul") carry their rules
## in data.check, and ClimbCheckHud draws them.
static func crux(ci: CanvasItem, kind: String, name: String, data: Dictionary, time: float) -> void:
	if data.has("check"):
		ClimbCheckHud.draw(ci, kind, name, data.check)
		return
	var r := Rect2(SCREEN.x * 0.5 - 110, 60, 220, 66)
	UI.panel(ci, r)
	UI.ink(ci, Vector2(r.position.x + 110, r.position.y + 17), ("SPENT: " if kind == "pumped" else "CRUX: ") + name.to_upper(), UI.WARN_DARK, 10, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
	var bar := Rect2(r.position.x + 16, r.position.y + 28, 188, 12)
	match kind:
		"pumped":
			UI.ink(ci, Vector2(r.position.x + 110, r.position.y + 37), "You missed the green. Your arms are done.", UI.INK, 10, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
			UI.keys(ci, Vector2(r.position.x + 110, r.position.y + 54), "[%s] Eat %s (+%d), then try again" % [UI.button(ci, "E", "A"), data.food, data.energy], UI.GOOD_INK, 10, HORIZONTAL_ALIGNMENT_CENTER)
		"timing":
			ci.draw_rect(bar.grow(1), UI.WOOD_DARK)
			ci.draw_rect(bar, Color("5e4a38"))
			var win: float = data.window
			var center: float = data.center
			# The green is the move; its bright middle is a perfect one.
			var good := Rect2(bar.position.x + bar.size.x * (center - win / 2.0), bar.position.y, bar.size.x * win, bar.size.y)
			ci.draw_rect(good, UI.GOOD_DARK)
			UI.zone_ends(ci, good)
			var perfect_w := win * 0.38
			var perf := Rect2(bar.position.x + bar.size.x * (center - perfect_w / 2.0), bar.position.y, bar.size.x * perfect_w, bar.size.y)
			ci.draw_rect(perf, UI.GOOD)
			ci.draw_rect(Rect2(perf.position.x, perf.position.y, perf.size.x, 2), UI.GOOD.lightened(0.4))
			var mx: float = bar.position.x + bar.size.x * float(data.pos)
			ci.draw_rect(Rect2(mx - 1, bar.position.y - 4, 3, bar.size.y + 8), UI.WOOD_DARK)
			ci.draw_rect(Rect2(mx, bar.position.y - 3, 1, bar.size.y + 6), UI.CREAM)
			UI.keys(ci, Vector2(r.position.x + 110, r.position.y + 58), "[%s] Stop in the green" % UI.button(ci, "Space", "X"), UI.INK_SOFT, 10, HORIZONTAL_ALIGNMENT_CENTER)
		"dyno":
			ci.draw_rect(bar.grow(1), UI.WOOD_DARK)
			ci.draw_rect(bar, Color("5e4a38"))
			var win: float = data.window
			var center: float = data.center
			var good := Rect2(bar.position.x + bar.size.x * (center - win / 2.0), bar.position.y, bar.size.x * win, bar.size.y)
			ci.draw_rect(good, UI.GOOD_DARK)
			UI.zone_ends(ci, good)
			var perfect_w := win * 0.38
			var perf := Rect2(bar.position.x + bar.size.x * (center - perfect_w / 2.0), bar.position.y, bar.size.x * perfect_w, bar.size.y)
			ci.draw_rect(perf, UI.GOOD)
			# The load: a fill that only rises while you hold.
			var charge: float = data.charge
			var fill := Rect2(bar.position.x, bar.position.y + 3, bar.size.x * charge, bar.size.y - 6)
			ci.draw_rect(fill, Color(UI.GOLD, 0.85))
			var mx: float = bar.position.x + bar.size.x * charge
			ci.draw_rect(Rect2(mx - 1, bar.position.y - 4, 3, bar.size.y + 8), UI.WOOD_DARK)
			ci.draw_rect(Rect2(mx, bar.position.y - 3, 1, bar.size.y + 6), UI.CREAM)
			if not data.holding:
				var tleft: float = data.time_left
				ci.draw_rect(Rect2(bar.position.x, bar.end.y + 4, bar.size.x * clampf(tleft / float(data.time_total), 0.0, 1.0), 2), UI.GOLD)
			var prompt := "Let go in the green!" if data.holding else "Hold [%s] to sink onto the wing" % UI.button(ci, "Space", "X")
			UI.keys(ci, Vector2(r.position.x + 110, r.position.y + 58), prompt, UI.INK_SOFT, 10, HORIZONTAL_ALIGNMENT_CENTER)
		"rhythm", "mash":
			var need: int = data.need
			var done: int = data.done
			var left_next: bool = data.get("left_next", true)
			for i in need:
				var x := bar.position.x + 2 + i * (bar.size.x - 4) / need
				var filled := i < done
				var cell := Rect2(x, bar.position.y, (bar.size.x - 4) / need - 2, bar.size.y)
				ci.draw_rect(cell.grow(1), UI.WOOD_DARK)
				ci.draw_rect(cell, UI.GOOD if filled else Color("5e4a38"))
			var tleft: float = data.time_left
			ci.draw_rect(Rect2(bar.position.x, bar.end.y + 4, bar.size.x * clampf(tleft / float(data.time_total), 0.0, 1.0), 2), UI.GOLD)
			var prompt := "Tap Up quickly!" if kind == "mash" else ("Left!" if left_next else "Right!")
			if Settings.hold_taps:
				# the Hold to tap assist: one long press does it
				prompt = "Hold Up!" if kind == "mash" else "Hold Left or Right!"
				UI.ink(ci, Vector2(r.position.x + 110, r.position.y + 58), prompt, UI.INK_SOFT, 10, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
			elif kind == "rhythm":
				var arrow := "<" if left_next else ">"
				UI.ink(ci, Vector2(r.position.x + 110, r.position.y + 58), "%s %s %s  (alternate Left and Right)" % [arrow, prompt, arrow], UI.INK_SOFT, 10, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
			else:
				UI.ink(ci, Vector2(r.position.x + 110, r.position.y + 58), prompt, UI.INK_SOFT, 10, -1.0, HORIZONTAL_ALIGNMENT_CENTER)


## What the banner says after a check: a crux's "perfect", "good" or "slip"
## (or "slip_" and why, after a ClimbCheck), and "nail_" or "haul_" and the
## result for a piton or a haul.
const RESULT_TEXT := {
	"perfect": "PERFECT!", "good": "Good", "slip": "Missed!",
	"slip_short": "Short!", "slip_past": "Swung past!", "slip_slam": "Slammed the corner!",
	"slip_time": "Too slow!", "slip_barn_door": "Barn door!", "slip_pumped": "Pumped off!",
	"nail_perfect": "PERFECT PIN!", "nail_good": "Seated", "nail_over": "Over-driven", "nail_slip": "Popped!",
	"haul_perfect": "Clean haul!", "haul_good": "Hauled", "haul_slip": "Slow haul",
	"place_solid": "BOMBER!", "slip_tipped": "Tipped out!", "slip_rip": "It ripped!", "booty": "BOOTY!",
}


## The stamp rises from over the climber ([param at], the torso): it pops in
## big and settles; a miss shakes. [param flow] perfect cruxes in a row add
## "Flow x3" under a perfect.
## The reach on the climbing screen (ClimbReach): a ring closes on the hold
## at [param at] as the hand goes, through a pale band (the good grab) with a
## bright line in it (the sweet spot). Pump shakes it. After a grab, a word
## for how it landed floats off the hold at [param grab_at].
static func reach(ci: CanvasItem, r: ClimbReach, at: Vector2, time: float, last: String, grab_at: Vector2, grab_age: float) -> void:
	if r:
		var shake := r.tremble() * Vector2(sin(time * 53.0), cos(time * 47.0)) * 1.2
		var p := at + shake
		var good := r.good_band()
		var sweet := r.perfect_band()
		var tint: Color = REACH_TINT.get(r.technique, UI.CREAM)
		# The band, then the sweet spot, as rings at the radius the closing
		# ring has at that point of the reach.
		var r_lo := _reach_radius(minf(good.y, 1.6))
		var r_hi := _reach_radius(good.x)
		ci.draw_arc(p, (r_lo + r_hi) * 0.5, 0, TAU, 28, Color(tint, 0.2), maxf(r_hi - r_lo, 1.0))
		ci.draw_arc(p, _reach_radius(r.center), 0, TAU, 28, Color(UI.GOOD, 0.85), maxf(_reach_radius(sweet.x) - _reach_radius(sweet.y), 1.5))
		ci.draw_arc(p, 4.0, 0, TAU, 12, Color(tint, 0.9), 1.0)
		var ring := _reach_radius(r.progress())
		var hot := absf(r.progress() - r.center) <= r.perfect
		ci.draw_arc(p, ring, 0, TAU, 28, Color(0.08, 0.07, 0.1, 0.8), 2.5)
		ci.draw_arc(p, ring, 0, TAU, 28, UI.GOOD if hot else UI.CREAM, 1.0)
		var name: String = REACH_NAMES.get(r.technique, r.technique)
		if r.sequence == "bump":
			name += " (same hand)"
		UI.tag(ci, at + Vector2(0, -26), name, tint, 10, HORIZONTAL_ALIGNMENT_CENTER)
	if last != "" and grab_age < 0.7:
		var word: String = {"perfect": "Precise", "good": "", "sloppy": "Sloppy"}.get(last, "")
		if word != "":
			var a := clampf(1.0 - grab_age / 0.7, 0.0, 1.0)
			var color: Color = UI.GOOD if last == "perfect" else UI.WARN
			UI.outlined(ci, grab_at + Vector2(0, -14 - grab_age * 16.0), word, Color(color, a), 10, -1.0, HORIZONTAL_ALIGNMENT_CENTER)


const REACH_NAMES := {"jug": "Jug", "edge": "Edge", "crimp": "Crimp", "jam": "Hand jam", "sloper": "Sloper"}
const REACH_TINT := {"jug": Color("9fd36a"), "edge": Color("f2e6c8"), "crimp": Color("f0a050"), "jam": Color("8fc8e8"), "sloper": Color("d8b0e0")}


## The closing ring's radius at [param p] of the reach: wide as the hand
## leaves, the hold's own ring (7) when it lands, and inside it past that.
static func _reach_radius(p: float) -> float:
	return maxf(7.0 + 15.0 * (1.0 - p), 2.0)


static func crux_result(ci: CanvasItem, result: String, age: float, at := Vector2(SCREEN.x * 0.5, 130.0), flow := 0) -> void:
	if age > 1.4:
		return
	var text: String = RESULT_TEXT.get(result, "")
	var col: Color = UI.CREAM
	var miss := result.begins_with("slip") or result in ["nail_over", "nail_slip", "haul_slip"]
	if miss:
		col = UI.WARN
	elif result in ["perfect", "nail_perfect", "haul_perfect", "place_solid", "booty"]:
		col = UI.GOLD
	var alpha := clampf(1.4 - age, 0.0, 1.0)
	# Over the climber, kept clear of the screen's edges and the plates at the top.
	var pos := Vector2(clampf(at.x, 80.0, SCREEN.x - 120.0), clampf(at.y - 36.0 - age * 24.0, 52.0, SCREEN.y - 60.0))
	if miss and age < 0.3:
		pos.x += roundf(sin(age * 70.0) * 3.0 * (1.0 - age / 0.3))
	# Pop: 1.6x at once, down to 1x over the first 0.15 s (an ease-out).
	var pop := 1.0 + 0.6 * pow(clampf(1.0 - age / 0.15, 0.0, 1.0), 2.0)
	ci.draw_set_transform(pos.round(), 0.0, Vector2(pop, pop))
	UI.outlined(ci, Vector2.ZERO, text, col, 16, -1.0, HORIZONTAL_ALIGNMENT_CENTER, alpha)
	ci.draw_set_transform(Vector2.ZERO)
	if flow >= 2 and result == "perfect":
		UI.outlined(ci, pos.round() + Vector2(0, 13), "Flow x%d" % flow, UI.CREAM, 10, -1.0, HORIZONTAL_ALIGNMENT_CENTER, alpha)


## A medal: a little disc with a ribbon, [param medal] from Achievements.MEDALS.
static func medal(ci: CanvasItem, center: Vector2, medal_id: int) -> void:
	if medal_id <= 0:
		return
	var c := center.round()
	var col: Color = Achievements.MEDAL_COLORS[medal_id]
	ci.draw_rect(Rect2(c + Vector2(-3, -8), Vector2(2, 4)), Color("3a6fa8"))
	ci.draw_rect(Rect2(c + Vector2(1, -8), Vector2(2, 4)), Color("b3362b"))
	ci.draw_circle(c, 4.5, col.darkened(0.45))
	ci.draw_circle(c, 3.5, col)
	ci.draw_rect(Rect2(c + Vector2(-1, -2), Vector2(2, 1)), col.lightened(0.5))


# ---------------------------------------------------------------- cards

## The card shown before the climb: a postcard of the view, where and who's on
## belay, the pitches, the gear you'll need and carry, and what to eat. The
## text runs the full width under the postcard, the facts and the topo, so
## nothing is cut off however long a route's blurb is.
static func route_card(ci: CanvasItem, state: ClimbState, profile: Dictionary, belayer: Dictionary, recommended_food: int, age: float, view := {}) -> void:
	ci.draw_rect(Rect2(Vector2.ZERO, SCREEN), Color(0.03, 0.03, 0.06, 0.55 * minf(age * 4.0, 1.0)))
	var route := state.route
	var too_late := ClimbState.starts_too_late(route, state.start_minutes, ClimbState.estimate_minutes(route))
	# Work out what goes where first, so the card is only as tall as it needs
	# to be. Facts beside the postcard: [text, color].
	var fact_w := 168.0
	var facts: Array = []
	var pitch_text := route.pitch_text()
	if UI.text_width(pitch_text, 10) > fact_w:
		var parts := pitch_text.split(", ", true, 1)
		if parts.size() >= 2:
			facts.append([parts[0] + ",", UI.INK])
			facts.append([parts[1], UI.INK])
		else:
			for line: String in UI.wrap_lines(pitch_text, fact_w, 10):
				facts.append([line, UI.INK])
	else:
		facts.append([pitch_text, UI.INK])
	facts.append(["%s ft" % str(route.total_height_ft()), UI.INK])
	if route.nights > 0:
		facts.append(["%d nights out" % route.nights, UI.INK])
		var meals := state.meals_in_pack()
		facts.append(["Night meals: %d of %d" % [meals, route.nights], UI.GOOD_INK if meals >= route.nights else UI.WARN_DARK])
	if route.boulder:
		facts.append(["no rope: pad and spotter", UI.INK])
		facts.append(["%d tries a session" % ClimbState.BOULDER_TRIES, UI.WARN_DARK])
	elif route.top_rope:
		facts.append(["top rope", UI.INK])
	elif state.is_bolted() or route.protection == "bolts":
		facts.append(["bolted", UI.INK])
	else:
		facts.append(["cams in cracks", UI.INK])
	if belayer.get("name", "") != "":
		facts.append(["%s: %s" % ["spot" if route.boulder else "belay", belayer.name.split(" ")[0]], UI.INK])
	# Today's weather on the wall: what the day will do to the climb.
	if profile.get("weather", "") == "alpine" and float(state.conditions.get("storm_hour", -1.0)) >= 0.0:
		facts.append(["Start before %d AM" % ClimbState.ALPINE_START_BEFORE, UI.WARN_DARK])
	for line: Array in WallWeather.forecast(route, state.conditions):
		facts.append([line[0], UI.WARN_DARK if line[1] else UI.GOOD_INK])
	if too_late:
		facts.append(["You'd still be on the wall at 2 AM.", UI.WARN_DARK])
		facts.append(["Start in the morning.", UI.WARN_DARK])
	var specs: Array = profile.get("pitches", [])
	var n := route.pitches.size()
	var row_h := minf(11.0, 84.0 / n)
	var text_w := 452.0 - 32.0
	var lines := UI.wrap_lines(route.description, text_w, 10)
	var tip := UI.wrap_lines("Tip: " + route.guide_tip, text_w, 10) if route.guide_tip != "" else PackedStringArray()
	# Your record here: the medal, your best, and what the next medal asks.
	var record: Dictionary = view.get("record", {})
	var medal_have := int(record.get("medal", 1)) if not record.is_empty() else 0
	var record_text := ""
	if not record.is_empty():
		record_text = "Your record: %s, sent %s" % [Achievements.MEDALS[medal_have], "once" if int(record.count) == 1 else "%d times" % int(record.count)]
		var fastest := int(record.get("minutes", 0))
		if fastest > 0:
			record_text += ", best %dh %02dm" % [fastest / 60, fastest % 60]
		record_text += "."
	var goal := Achievements.next_medal_text(route, medal_have)
	if goal != "" and record_text != "":
		record_text += " Next: " + goal
	# A route you haven't sent has no record yet (the result card brings the
	# medals up), which keeps the tallest cards, like the Nose's, on screen.
	var record_h := 15.0 if record_text != "" else 0.0
	var band_at := 49.0 # from the top of the card
	var bottom := maxf(band_at + 61.0, maxf(band_at + 3 + facts.size() * 11, band_at + 19 + (n - 1) * row_h + 3.0))
	var text_at := bottom + 12.0
	var last_line := text_at + (lines.size() - 1) * 11 + (4 + tip.size() * 11 if not tip.is_empty() else 0)
	var gear_at := last_line + 17.0 + record_h
	var height := gear_at + 28.0
	var slide := minf(age * 4.0, 1.0)
	var r := Rect2(14, lerpf(280.0, (SCREEN.y - height) * 0.5, 1.0 - pow(1.0 - slide, 3.0)), 452, height)
	UI.panel(ci, r)
	var x := r.position.x + 16
	var y := r.position.y + 22
	UI.ink(ci, Vector2(x, y), route.display_name, UI.INK, 16)
	UI.ink(ci, Vector2(r.end.x - 16, y), route.grade, UI.WARN_DARK, 10, 220.0, HORIZONTAL_ALIGNMENT_RIGHT)
	UI.ink(ci, Vector2(x, y + 14), profile.get("place", ""), UI.INK_SOFT, 10)
	ci.draw_rect(Rect2(x, y + 19, r.size.x - 32, 1), UiInk.RULE)
	# The postcard: the view from the wall, in a wooden frame.
	var band := y + 27.0
	var card := Rect2(x, band, 108, 61)
	ci.draw_rect(card.grow(2), UI.WOOD_DARK)
	ci.draw_rect(card.grow(1), UI.WOOD_LIGHT)
	if view.get("postcard") != null:
		ci.draw_texture(view.postcard, card.position)
	else:
		ci.draw_rect(card, Color("3a86a8"))
	ci.draw_rect(Rect2(card.position, Vector2(card.size.x, 1)), Color(0.961, 0.933, 0.878, 0.3))
	var sx := x + 124
	for i in facts.size():
		UI.ink(ci, Vector2(sx, band + 11 + i * 11), facts[i][0], facts[i][1], 10, fact_w + 8)
	# The topo: the pitches, bottom to top.
	var tx := r.position.x + 306
	UI.ink(ci, Vector2(tx, band + 7), "THE LINE", UI.WARN_DARK, 10)
	UI.ink(ci, Vector2(r.end.x - 16, band + 7), "* crux", UI.INK_SOFT, 10, 60.0, HORIZONTAL_ALIGNMENT_RIGHT)
	# A topo's spine: the line runs up through every pitch's belay.
	if n > 1:
		var spine_x := tx + 3.0
		var y_low := band + 19 - 3.0
		var y_high := band + 19 + (n - 1) * row_h - 3.0
		ci.draw_line(Vector2(spine_x, y_low), Vector2(spine_x, y_high), UI.WOOD_DARK, 1.0)
	for i in n:
		var yy := band + 19 + (n - 1 - i) * row_h
		var diff := route.pitches[i]
		# how hard the pitch is: the colour, and how full the square is
		# (so it reads without telling green from red)
		var level := clampi(diff - 1, 0, 4)
		var grade: Color = [Color("84b04a"), Color("aecb62"), Color("d8a63b"), Color("d9772a"), Color("b3362b")][level]
		ci.draw_rect(Rect2(tx, yy - 6, 6, 6), Color(grade, 0.35))
		ci.draw_rect(Rect2(tx, yy - 2 - level, 6, 2 + level), grade)
		var nm: String = specs[i].get("name", "Pitch %d" % (i + 1)) if i < specs.size() else "Pitch %d" % (i + 1)
		# One star for each crux point on the pitch.
		var mark := ""
		var cruxes: int = ClimbProfiles.pitch_spec(route, i).cruxes.size()
		if cruxes > 0:
			mark = " " + "*".repeat(cruxes)
		UI.ink(ci, Vector2(tx + 10, yy), nm + mark, UI.INK, 10, 130.0)
	# The blurb and the tip, across the card.
	var ty := r.position.y + text_at
	for i in lines.size():
		UI.ink(ci, Vector2(x, ty + i * 11), lines[i], UI.INK, 10)
	for i in tip.size():
		UI.ink(ci, Vector2(x, ty + lines.size() * 11 + 4 + i * 11), tip[i], UI.WARN_DARK, 10)
	# The record line, with its medal.
	var ry := r.position.y + gear_at - record_h - 2.0
	var rx := x + (12.0 if medal_have > 0 else 0.0)
	if medal_have > 0:
		medal(ci, Vector2(x + 4, ry - 3), medal_have)
	UI.ink(ci, Vector2(rx, ry), record_text, UI.GOOD_INK if medal_have == Achievements.GOLD else UI.INK_SOFT, 10, text_w - 12.0)
	# Gear you need, with what you have.
	var gy := r.position.y + gear_at
	UI.ink(ci, Vector2(x, gy), "GEAR", UI.WARN_DARK, 10)
	var gx := x + 34
	for id: String in route.required_gear:
		var need := int(route.required_gear[id])
		var have := Gear.have(id, true)
		UI.slot(ci, Vector2(gx, gy - 11), id, need, have < need)
		gx += 22
	if route.top_rope:
		UI.ink(ci, Vector2(gx, gy), "A top rope: nothing to carry.", UI.INK_SOFT, 10)
	var carrying := FoodDB.carried_energy()
	var fy := gy + 20
	UI.icon(ci, "food", Vector2(x - 2, fy - 12))
	var ok := state.food_ready(recommended_food)
	UI.ink(ci, Vector2(x + 16, fy), "Food: %d energy" % carrying + ("" if recommended_food <= 0 else "  (bring about %d)" % recommended_food), UI.GOOD_INK if ok else UI.WARN_DARK, 10)
	UI.keys(ci, Vector2(r.end.x - 16, fy), ("[%s] Not yet" % UI.button(ci, "Esc", "B")) if too_late else "[%s] Start climbing    [%s] Not yet" % [UI.button(ci, "E", "A"), UI.button(ci, "Esc", "B")], UI.INK_SOFT, 10, HORIZONTAL_ALIGNMENT_RIGHT)


static func result_card(ci: CanvasItem, state: ClimbState, profile: Dictionary, belayer_line: String, age: float, won: bool, extra := {}) -> void:
	ci.draw_rect(Rect2(Vector2.ZERO, SCREEN), Color(0.03, 0.03, 0.06, 0.6 * minf(age * 3.0, 1.0)))
	var width := 340.0
	var inner := width - 36.0
	# What goes on the card, so the card is only as tall as it needs to be.
	var minutes := state.minutes
	var time_text := "Time: %dh %02dm" % [minutes / 60, minutes % 60]
	if minutes >= 24 * 60:
		time_text = "Time: %dd %dh %02dm" % [minutes / (24 * 60), minutes / 60 % 24, minutes % 60]
	var rows: Array[String] = [time_text, "Falls: %d" % state.falls]
	if won:
		rows.append("Style: %s" % state.style_rating())
		if state.perfect_cruxes + state.slipped_cruxes > 0:
			rows.append("Cruxes: %d perfect, %d missed" % [state.perfect_cruxes, state.slipped_cruxes])
		if state.aid_moves > 0:
			rows.append("Aid moves: %d" % state.aid_moves)
		elif state.route.nights > 0 or state.route.id == "the_nose":
			rows.append("A free ascent! No pulling on gear.")
		if state.jug_moves > 0:
			rows.append("Jugged %d fixed-rope moves" % state.jug_moves)
		if state.precise_moves + state.sloppy_moves > 0:
			var moves := "Moves: %d precise, %d sloppy of %d" % [state.precise_moves, state.sloppy_moves, state.free_moves]
			if int(extra.get("best_move_flow", 0)) >= ClimbMinigame.FLOW_EASE:
				moves += ", %d clean in a row" % int(extra.best_move_flow)
			rows.append(moves)
			if state.free_moves >= 10 and state.precise_moves * 10 >= state.free_moves * 7:
				rows.append("Smooth climbing: %d%% of moves precise" % (state.precise_moves * 100 / state.free_moves))
		if int(extra.get("best_flow", 0)) >= 2:
			rows.append("Best flow: %d perfect cruxes in a row" % int(extra.best_flow))
	# The medal, and what's new against your record on this route.
	var record: Dictionary = extra.get("record", {})
	var earned := Achievements.medal_for(state) if won else 0
	var had := int(record.get("medal", 1)) if not record.is_empty() else 0
	var news := PackedStringArray()
	if won:
		if record.is_empty():
			news.append("First send!")
		else:
			if earned > had:
				news.append("New medal!")
			if state.minutes > 0 and int(record.get("minutes", 0)) > 0 and state.minutes < int(record.minutes):
				news.append("New best time!")
			if int(record.get("falls", -1)) > 0 and state.falls < int(record.falls):
				news.append("Fewest falls yet!")
		var medal_row := "Medal: %s" % Achievements.MEDALS[earned]
		if had > earned:
			medal_row += " (best: %s)" % Achievements.MEDALS[had]
		var next := Achievements.next_medal_text(state.route, maxi(earned, had))
		if next != "":
			medal_row += "  (%s)" % next
		rows.append(medal_row)
	var quote := PackedStringArray()
	if belayer_line != "":
		quote = UI.wrap_lines("\"%s\"" % belayer_line, inner, 10)
	var fact_lines := PackedStringArray()
	var facts: Array = profile.get("facts", [])
	if not facts.is_empty() and won:
		fact_lines = UI.wrap_lines(facts[(state.route.id.hash() + state.minutes) % facts.size()], inner, 10)
	var height := 46.0 + rows.size() * 12.0 + 6.0
	if not quote.is_empty():
		height += 6.0 + quote.size() * 11.0
	if not fact_lines.is_empty():
		height += 6.0 + fact_lines.size() * 11.0
	height += 24.0
	var slide := minf(age * 3.0, 1.0)
	var r := Rect2(70, lerpf(280.0, (SCREEN.y - height) * 0.5, 1.0 - pow(1.0 - slide, 3.0)), width, height)
	UI.panel(ci, r)
	var x := r.position.x + 18
	var y := r.position.y + 26
	var title := ("Sent!" if state.route.boulder else "Topped out!") if won else "Back on the ground"
	UI.ink(ci, Vector2(r.position.x + r.size.x * 0.5, y), title, UI.GOOD_INK if won else UI.WARN_DARK, 16, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
	UI.ink(ci, Vector2(r.position.x + r.size.x * 0.5, y + 14), "%s  ·  %s" % [state.route.display_name, state.route.grade.split(",")[0]], UI.INK_SOFT, 10, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
	ci.draw_rect(Rect2(x, y + 20, r.size.x - 36, 1), UiInk.RULE)
	for i in rows.size():
		UI.ink(ci, Vector2(x, y + 36 + i * 12), rows[i], UI.INK, 10)
	if won:
		medal(ci, Vector2(x + UI.text_width(rows[rows.size() - 1], 10) + 9, y + 36 + (rows.size() - 1) * 12 - 3), earned)
	if not news.is_empty():
		var pulse := 0.75 + 0.25 * sin(age * 6.0)
		UI.outlined(ci, Vector2(r.position.x + r.size.x * 0.5, r.position.y - 6), "  ".join(news), Color(UI.GOLD, pulse), 16, -1.0, HORIZONTAL_ALIGNMENT_CENTER, minf(age * 2.0, 1.0))
	# Stars: a rating for the style.
	if won:
		var stars := 3
		if state.aid_moves > 0:
			stars = 1
		elif state.falls > 1:
			stars = 2
		for i in 3:
			UI.icon(ci, "star", Vector2(r.end.x - 66 + i * 16, y + 24), Color.WHITE if i < stars else Color(1, 1, 1, 0.25))
	var ly := y + 36 + rows.size() * 12 + 2.0
	for i in quote.size():
		UI.ink(ci, Vector2(x, ly + 6 + i * 11), quote[i], UI.WARN_DARK, 10)
	if not quote.is_empty():
		ly += 6.0 + quote.size() * 11.0
	for i in fact_lines.size():
		UI.ink(ci, Vector2(x, ly + 6 + i * 11), fact_lines[i], UI.INK_SOFT, 10)
	UI.keys(ci, Vector2(r.end.x - 16, r.end.y - 10), "[%s] Continue" % UI.button(ci, "E", "A"), UI.INK_SOFT, 10, HORIZONTAL_ALIGNMENT_RIGHT)


static func pause_card(ci: CanvasItem, state: ClimbState) -> void:
	ci.draw_rect(Rect2(Vector2.ZERO, SCREEN), Color(0.082, 0.078, 0.11, 0.5))
	var r := Rect2(SCREEN.x * 0.5 - 100, 90, 200, 74)
	UI.panel(ci, r)
	var verb := "Rappel down?" if state.has_device and state.pitch > 0 else "Lower off?"
	var note := "Your gear comes with you. The tick doesn't."
	if state.route.boulder:
		verb = "Call it a session?"
		note = "The problem will still be here tomorrow."
	UI.ink(ci, Vector2(r.position.x + 100, r.position.y + 22), verb, UI.INK, 16, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
	UI.ink(ci, Vector2(r.position.x + 100, r.position.y + 38), note, UI.INK_SOFT, 10, 190.0, HORIZONTAL_ALIGNMENT_CENTER)
	UI.keys(ci, Vector2(r.position.x + 100, r.position.y + 62), "[%s] Yes, retreat    [%s] Keep climbing" % [UI.button(ci, "E", "A"), UI.button(ci, "Esc", "B")], UI.WARN_DARK, 10, HORIZONTAL_ALIGNMENT_CENTER)
