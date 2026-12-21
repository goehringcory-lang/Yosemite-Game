class_name RockOverlay
extends Control
## What makes this pitch itself, shown on the wall: names a famous spot as you
## reach it (a "moment" zone), and paints the rock's own rules (RockFeel)
## behind the climber: fracture lines round loose holds and the scar where one
## snapped off, and a snow bridge that cracks as it carries you.

const SHOW_SECONDS := 6.5
## Up in the corner over the sky, clear of the holds above you.
const TOP := 11.0
const RIGHT := 12.0
const MAX_W := 250.0

var session: ClimbSession
var _marks: RockMarks
var _title := ""
var _say := ""
var _left := 0.0
var _seen := {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if session == null:
		return
	var bus := session.bus
	bus.pitch_started.connect(func(_i: int) -> void:
		_seen.clear()
		_left = 0.0)
	bus.move_committed.connect(_on_moved)
	bus.special_started.connect(func(_k: StringName) -> void: _left = 0.0)
	var n := get_parent()
	while n and not ("world" in n):
		n = n.get_parent()
	if n:
		_marks = RockMarks.new()
		_marks.name = "RockMarks"
		_marks.session = session
		var world: Node2D = n.world
		world.add_child(_marks)
		# Over the wall, behind the climber.
		var climber := world.get_node_or_null("Climber")
		if climber:
			world.move_child(_marks, climber.get_index())
		for event: Signal in [bus.pitch_started, bus.move_committed, bus.fall_caught, bus.rested]:
			event.connect(func(_a: Variant) -> void: _marks.queue_redraw())


## The spot named now ("" when none is showing); for tests.
func showing() -> String:
	return _title if _left > 0.0 else ""


func _on_moved(_m: V2Move) -> void:
	if session.wall == null:
		return
	for z in session.wall.zones_at(session.pose.hip, &"moment"):
		if not _seen.has(z.id):
			_seen[z.id] = true
			_title = str(z.data.get("name", ""))
			_say = str(z.data.get("say", ""))
			_left = SHOW_SECONDS
			queue_redraw()


func _process(delta: float) -> void:
	if _left > 0.0:
		_left -= delta
		modulate.a = clampf(_left, 0.0, 1.0)
		if _left <= 0.0:
			queue_redraw()


func _draw() -> void:
	if _left <= 0.0 or _title == "":
		return
	var font := get_theme_default_font()
	var vp := size if size.x > 0.0 else Vector2(960, 540)
	var small := ClimbInk.BODY
	var most := UiText.px(MAX_W)
	var lines := PackedStringArray()
	var line := ""
	for word in _say.split(" ", false):
		var next := word if line == "" else line + " " + word
		if font.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x > most:
			lines.append(line)
			next = word
		line = next
	if line != "":
		lines.append(line)
	var w := font.get_string_size(_title, HORIZONTAL_ALIGNMENT_LEFT, -1, ClimbInk.LEAD).x
	for l in lines:
		w = maxf(w, font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x)
	var head := font.get_height(ClimbInk.LEAD) + 2.0
	var row := font.get_height(small)
	var box := Rect2(roundf(vp.x - RIGHT - w - 24.0), TOP, roundf(w + 24.0), roundf(head + row * lines.size() + 14.0))
	ClimbInk.draw_card(self, box)
	var at := box.position + Vector2(12.0, 7.0)
	draw_string(font, at + Vector2(0, font.get_ascent(ClimbInk.LEAD)), _title, HORIZONTAL_ALIGNMENT_LEFT, -1, ClimbInk.LEAD, ClimbInk.HEADING)
	for i in lines.size():
		draw_string(font, at + Vector2(0, head + row * i + font.get_ascent(small)), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, small, ClimbInk.TEXT)


## The marks on the rock itself, in the world behind the climber.
class RockMarks extends Node2D:
	const CRACK := Color(0.08, 0.07, 0.07, 0.8)
	const DUST := Color(0.93, 0.84, 0.7, 0.55)
	const SCAR := Color(0.95, 0.9, 0.82, 0.8)
	## Blue ice from the lip down into the dark, and how far down each starts.
	const ICE := [Color("7fb4dc"), Color("4583b8"), Color("26557f"), Color("163552"), Color("0c1f33")]
	const BANDS := [0.0, 0.14, 0.32, 0.52, 0.74]
	const BLOCK := 4
	const DOT := 2.0
	const PAST_LEFT := 6.0
	const LIP := Color("e9f3fb")
	const SHADE := Color("a9c6de")

	var session: ClimbSession

	func _draw() -> void:
		var w := session.wall if session else null
		if w == null:
			return
		for z in w.zones:
			if z.kind == &"bridge":
				_bridge(w, z)
		for h in w.holds:
			if h.has_tag("broken"):
				_scar(h)
			elif h.has_tag("loose"):
				_loose(h)

	func _rng(id: String) -> RandomNumberGenerator:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(id)
		return rng

	## A block with a gap all round it, grit spilling out underneath.
	func _loose(h: V2Hold) -> void:
		var rng := _rng(h.id)
		var p := ClimberView.px(h.pos)
		var pts := PackedVector2Array()
		for i in 8:
			var a := TAU * i / 7.0 if i < 7 else 0.0
			pts.append(pts[0] if i == 7 else p + Vector2(cos(a) * 17.0, sin(a) * 11.0) * rng.randf_range(0.8, 1.15))
		_line(pts, CRACK)
		for k in 2:
			var from := pts[rng.randi() % 7]
			var mid := from + (from - p).normalized() * rng.randf_range(6.0, 10.0)
			_line(PackedVector2Array([from, mid, mid + Vector2(rng.randf_range(-7, 7), rng.randf_range(4, 9))]), CRACK)
		for k in 7:
			draw_rect(Rect2((p + Vector2(rng.randf_range(-13, 13), rng.randf_range(12, 28))).round(), Vector2(2, 2)), DUST)

	func _scar(h: V2Hold) -> void:
		var rng := _rng(h.id)
		var p := ClimberView.px(h.pos)
		var pts := PackedVector2Array()
		for i in 7:
			var a := TAU * i / 7.0
			pts.append(p + Vector2(cos(a) * 17.0, sin(a) * 12.0) * rng.randf_range(0.8, 1.15))
		draw_colored_polygon(pts, SCAR)
		pts.append(pts[0])
		_line(pts, CRACK)

	## A crevasse across the slope with the bridge over it where the line goes,
	## in blocks of [constant BLOCK] px like the rest of the wall: a snow lip,
	## blue ice going down in bands, and dark at the bottom.
	func _bridge(w: V2Wall, z: V2Zone) -> void:
		var rng := _rng(z.id)
		var used := RockFeel.crossed(session, z)
		var top := roundi(-ClimberView.px(Vector2(0, z.rect.end.y)).y)
		var low := roundi(-ClimberView.px(Vector2(0, z.rect.position.y)).y)
		var x0 := roundi(ClimberView.px(Vector2(float(z.data.get("bx0", z.rect.get_center().x - 1.2)), 0)).x)
		var x1 := roundi(ClimberView.px(Vector2(float(z.data.get("bx1", z.rect.get_center().x + 1.2)), 0)).x)
		var end := roundi(ClimberView.px(Vector2(w.size.x - 0.2, 0)).x)
		var lip := 0.0
		var foot := 0.0
		var x := roundi(ClimberView.px(Vector2(-PAST_LEFT, 0)).x)
		while x < end:
			lip = clampf(lip + rng.randf_range(-3.0, 3.0), -16.0, 16.0)
			foot = clampf(foot + rng.randf_range(-3.0, 3.0), -16.0, 16.0)
			# Pinched to a point at the right end; the bridge spans the middle.
			var open := clampf(float(end - x) / 130.0, 0.12, 1.0)
			var mid := (top + low) * 0.5
			var u := _snap(mid + (top - mid + lip) * open)
			var d := _snap(mid + (low - mid + foot) * open)
			var arch := -1.0
			if x >= x0 and x < x1:
				# The bridge sags in the middle and hangs thicker at its ends.
				arch = absf(float(x - x0) / float(x1 - x0) * 2.0 - 1.0)
			if arch < 0.0:
				var deep := u - d
				for band in ICE.size():
					var from := _snap(u - deep * BANDS[band] - rng.randi_range(0, 2) * BLOCK)
					if from > d:
						_block(x, from, d, ICE[band])
				_block(x, u + BLOCK * 2, u, LIP)
				_block(x, d + BLOCK, d, LIP)
			else:
				var under := _snap(d + (u - d) * (0.3 - 0.26 * arch * arch))
				_block(x, under, d, ICE[2])
				_block(x, under + BLOCK * 2, under, SHADE)
			x += BLOCK
		# More cracks across the bridge the more it has carried.
		for k in used * 2:
			var y := _snap(rng.randf_range(lerpf(low, top, 0.38), lerpf(low, top, 0.92)))
			var cx := x0 + rng.randi_range(0, 6) * BLOCK
			while cx < x1 - BLOCK * 2:
				_block(cx, y, y - BLOCK, Color(ICE[1], 0.85))
				if rng.randf() < 0.4:
					y += BLOCK * (1 if rng.randf() < 0.5 else -1)
				cx += BLOCK

	## A line in small square dots, so it sits with the pixels round it.
	func _line(pts: PackedVector2Array, color: Color) -> void:
		var done := {}
		for i in pts.size() - 1:
			var n := maxi(1, ceili(pts[i].distance_to(pts[i + 1]) / DOT))
			for k in n + 1:
				var at := Vector2i((pts[i].lerp(pts[i + 1], float(k) / n) / DOT).round())
				if not done.has(at):
					done[at] = true
					draw_rect(Rect2(Vector2(at) * DOT, Vector2(DOT, DOT)), color)

	func _snap(y: float) -> int:
		return roundi(y / BLOCK) * BLOCK

	## One column of blocks at [param x] from [param up] down to [param down] (px above the ground).
	func _block(x: int, up: int, down: int, color: Color) -> void:
		draw_rect(Rect2(x, -up, BLOCK, up - down), color)
