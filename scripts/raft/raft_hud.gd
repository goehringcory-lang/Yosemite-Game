class_name RaftHud
extends Control
## What the HUD adds while you're on the river: what your raftmate says, in a
## bubble over their head, and a strip along the bottom with the river from
## Curry Village to Sentinel Beach, its bridges and beaches, and you on it.

const STRIP := Rect2(142, 246, 196, 18)
const WIDEST := 172.0
const SIZE := 8
const LINE := 10.0
const WATER := Color("3a8a94")
const WATER_LIT := Color("7cc4c4")
const SAND := Color("d8b878")
const YOU := Color("c8502a")
const PX := 0.5
## A line that's waited its turn this long isn't about what's in sight anymore.
const STALE := 4.0

## Where on the strip things are: [x in the Valley's one frame, "bridge",
## "beach" or "sight", id].
var marks: Array = []
## Where you are, in the same frame.
var at_x := 0.0
## The river strip shows while you're on it, not ashore.
var strip := true

## Lines waiting, each [text, the speaker's place on screen (a Callable),
## seconds, how long it's waited, whether it hangs under them]. The first is up.
var _lines: Array = []
var _left := 0.0
var _age := 0.0
## The talk's holding its breath (see _process).
var _held := false
var _wrapped := PackedStringArray()
var _from := 0.0
var _to := 1.0
## Other cards on the HUD just now, to keep off.
var _cards: Array[Rect2] = []
var _prompt: Control
var _look_again := 0.0


func _init() -> void:
	name = "RaftHud"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiScale.fit(self)
	_from = Rafting.LAUNCH.x
	_to = RaftLanding.RAFT_AT.x
	for bridge: Dictionary in River.bridges():
		marks.append([float(bridge.deck[0]) + float(bridge.deck[2]) * 0.5, "bridge", bridge.id])
	for beach: Dictionary in River.beaches():
		if beach.id != "curry" and beach.id != "sentinel_beach":
			marks.append([(float(beach.x[0]) + float(beach.x[1])) * 0.5, "beach", beach.id])
	for sight: Dictionary in River.sights():
		marks.append([(float(sight.x[0]) + float(sight.x[1])) * 0.5, "sight", sight.id])


## [param text] in a bubble at [param where] (returns a point on the 960x540
## view). [param now] cuts in ahead of what's waiting. [param under] hangs it
## below them.
func say(text: String, where: Callable, now := false, under := false) -> void:
	if text == "":
		return
	var line := [text, where, 1.6 + text.length() * 0.045, 0.0, under]
	if now:
		_lines = [line]
		_left = 0.0
	else:
		_lines.append(line)
	if _left <= 0.0:
		_next()


func talking() -> bool:
	return _left > 0.0 or not _lines.is_empty()


## An area's name is across the screen, and everything else waits or moves over.
func held() -> bool:
	return _held


func hush() -> void:
	_lines.clear()
	_left = 0.0
	queue_redraw()


func _next() -> void:
	if _lines.is_empty():
		return
	_left = _lines[0][2]
	_age = 0.0
	_wrapped = _wrap(_lines[0][0])


static func _wrap(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	var line := ""
	for word in text.split(" "):
		var longer := word if line == "" else line + " " + word
		if line != "" and ClimbUI.text_width(longer, SIZE) > WIDEST:
			out.append(line)
			line = word
		else:
			line = longer
	out.append(line)
	return out


func _process(delta: float) -> void:
	_look_again -= delta
	# a place's name across the screen comes first (HUD.show_arrival)
	var hud := get_tree().get_first_node_in_group("hud") as HUD
	_held = hud != null and hud.arrival_title != null and hud.arrival_title.is_showing()
	if _left > 0.0 and not _held:
		_age += delta
		_left -= delta
		for i in range(1, _lines.size()):
			_lines[i][3] += delta
		if _left <= 0.0:
			_lines.pop_front()
			_lines = _lines.filter(func(line: Array) -> bool: return line[3] < STALE)
			_next()
	queue_redraw()


func _draw() -> void:
	if strip:
		_draw_strip()
	if _left > 0.0 and not _held and not _lines.is_empty():
		_draw_bubble()


func _draw_bubble() -> void:
	var where: Callable = _lines[0][1]
	if not where.is_valid():
		return
	var at := UiScale.from_view(where.call())
	var under: bool = _lines[0][4]
	var wide := 0.0
	for line in _wrapped:
		wide = maxf(wide, ClimbUI.text_width(line, SIZE))
	var size := Vector2(wide + 14.0, _wrapped.size() * LINE + 8.0)
	var pop := minf(_age / 0.12, 1.0)
	var r := Rect2(clampf(at.x - size.x / 2.0, 4.0, UiScale.SCREEN.x - size.x - 4.0),
			clampf(at.y + 6.0 if under else at.y - size.y - 6.0, 4.0, STRIP.position.y - size.y - 8.0), size.x, size.y)
	r = _clear_of_cards(r)
	r.position.y += (1.0 - pop) * (-3.0 if under else 3.0)
	r = MiniArt.snap(r)
	MiniArt.panel(self, r)
	var tip := clampf(at.x, r.position.x + 8.0, r.end.x - 8.0)
	for k in 8:
		var half := 4.0 - k * 0.5
		var edge := r.position.y - k * PX if under else r.end.y - 0.5 + k * PX
		draw_rect(MiniArt.snap(Rect2(tip - half - PX, edge, half * 2 + 2 * PX, PX)), UiInk.OUTLINE)
		draw_rect(MiniArt.snap(Rect2(tip - half, edge + (PX if under else -PX), half * 2, PX)), UiInk.PAPER)
	for i in _wrapped.size():
		ClimbUI.ink(self, Vector2(r.get_center().x, r.position.y + 10.0 + i * LINE), _wrapped[i], UiInk.TEXT, SIZE, -1.0, HORIZONTAL_ALIGNMENT_CENTER)


## [param r] moved off whatever else the HUD is showing: up over what Use does,
## and aside of a card in the corner.
func _clear_of_cards(r: Rect2) -> Rect2:
	if _look_again <= 0.0:
		_look_again = 0.2
		_cards.clear()
		var hud := get_tree().get_first_node_in_group("hud") as HUD
		_prompt = hud.prompt_panel if hud else null
		if hud:
			var panels := hud.find_children("*", "PanelContainer", true, false) + Lessons.find_children("*", "PanelContainer", true, false)
			for panel: Control in panels:
				if panel != _prompt and panel.is_visible_in_tree() and panel.modulate.a > 0.05:
					_cards.append(panel.get_global_rect())
	for card in _cards:
		if card.position.x > UiScale.SCREEN.x * 0.5 and card.intersects(r):
			r.position.x = maxf(card.position.x - r.size.x - 3.0, 4.0)
	if is_instance_valid(_prompt) and _prompt.visible and _prompt.get_global_rect().grow(2.0).intersects(r):
		r.position.y = _prompt.get_global_rect().position.y - r.size.y - 5.0
	return r


## The way down, right to left as it runs on the map.
func _strip_x(x: float) -> float:
	return STRIP.end.x - 12.0 - clampf(inverse_lerp(_from, _to, x), 0.0, 1.0) * (STRIP.size.x - 24.0)


func _draw_strip() -> void:
	MiniArt.panel(self, STRIP)
	var y := STRIP.get_center().y
	var x := STRIP.position.x + 10.0
	while x < STRIP.end.x - 10.0:
		var dip := roundf(sin(x * 0.21) * 1.4 + sin(x * 0.083) * 1.2) * PX * 2.0
		draw_rect(MiniArt.snap(Rect2(x, y - 2.0 + dip, 1.0, 4.0)), WATER)
		draw_rect(MiniArt.snap(Rect2(x, y - 2.0 + dip, 1.0, PX)), WATER_LIT)
		x += 1.0
	# sights looked up at and beaches landed on this float are filled in
	var done: Array = Rafting.trip.get("looked", []) + Rafting.trip.get("stops", [])
	for mark: Array in marks:
		var at := roundf(_strip_x(mark[0]))
		var full: bool = mark[2] in done
		match mark[1]:
			"bridge":
				draw_rect(Rect2(at - 1.0, y - 5.0, 2.0, 10.0), UiInk.OAK_SHADE)
				draw_rect(Rect2(at - 1.0, y - 5.0, PX, 10.0), UiInk.OAK_LIT)
			"beach":
				draw_rect(Rect2(at - 1.5, y + 4.0, 3.0, 2.0), UiInk.OUTLINE)
				draw_rect(Rect2(at - 1.0, y + 4.5, 2.0, 1.0), UiInk.TAB if full else SAND)
			"sight":
				_draw_peak(Vector2(at, y - 4.0), full)
	# the take-out's flag
	var end := _strip_x(_to)
	draw_rect(Rect2(end, y - 6.0, PX, 8.0), UiInk.OUTLINE)
	draw_rect(Rect2(end + PX, y - 6.0, 4.0, 2.5), UiInk.GOOD)
	# you
	var here := roundf(_strip_x(at_x) * 2.0) / 2.0
	draw_rect(Rect2(here - 3.0, y - 1.5, 6.0, 3.0), UiInk.OUTLINE)
	draw_rect(Rect2(here - 2.5, y - 1.0, 5.0, 2.0), YOU)
	draw_rect(Rect2(here - 2.5, y - 1.0, 5.0, PX), YOU.lightened(0.35))


func _draw_peak(foot: Vector2, full: bool) -> void:
	for k in 6:
		var half := 0.5 + k * 0.5
		draw_rect(MiniArt.snap(Rect2(foot.x - half, foot.y - 3.0 + k * PX, half * 2.0, PX)), UiInk.TAB if full else UiInk.DIM)
