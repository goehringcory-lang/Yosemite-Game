class_name Compass
extends Control
## A small compass across the top of the screen outdoors, the way big
## open-world games steer you: a strip that turns with the way you walk,
## with north and the other points on it, and marks for what's around you:
##
## - the gold pin you track on the park map (or the way out toward it, the
##   same way the gold arm on the signposts points; see Tracker), held at
##   the strip's end with a little arrow when it's behind you;
## - the trail signposts near you (Fingerpost), gold when one of its arms is
##   the tracked way;
## - places nearby you've found, and a "?" toward one you haven't (as the
##   Wayfinding signs do);
## - the great landmarks a long walk off (Half Dome, Clouds Rest...).
##
## Walk toward a mark and its name and distance show under the strip; with
## nothing ahead, the tracked pin's name and how far it is. It stays quiet:
## see-through, no sound, and it steps back while the place name, a region
## card or a quest stamp is up, and under menus and conversations.
##
## The HUD adds one. It follows the Compass setting, which needs Signposts
## (Settings.wayfinding) on. While it shows, the Tracker draws only its pin
## over a spot in view and the Wayfinding signs at the screen's edge stay
## away: the compass carries what they said, so there's one gold to follow.

## Width of the strip and how many degrees it spans, in UI pixels (480x270).
const WIDTH := 150.0
const SPAN := 180.0
const TOP := 4.0
const BAND := 12.0
## Seconds between working out the marks (the strip itself turns every frame).
const REFRESH := 0.2
## How near (pixels in the area) a signpost or a found place gets a mark.
const NEAR_POSTS := 1100.0
const NEAR_PLACES := 900.0
## Nearer than this (pixels) you're standing at it: no mark.
const AT_IT := 40.0
## At most this many signposts and places together.
const MOST_NEAR := 4
## A mark within this many degrees of straight ahead is the one named.
const FOCUS := 9.0
## How quickly the strip turns to a new heading (per second, eased).
const TURN := 7.0
## The widest the line under the strip gets (UI pixels), so it stays clear
## of the clock at the top right.
const CAPTION_MAX := 200.0
## Two marks nearer than this (UI pixels) on the strip: only the nearer one.
const CROWD := 6.0

const CARD := Color(0.165, 0.106, 0.078, 0.86)
const RIM := Color(0.1, 0.06, 0.04, 0.8)
const GOLD := Color("f1cf6a")
const GOLD_SHADE := Color("d8a63b")
const INK := Color("f5eee0")
const DIM := Color(0.96, 0.91, 0.8, 0.72)
const TICK := Color(0.96, 0.91, 0.8, 0.45)
const STONE := Color(0.66, 0.72, 0.8)
const UNKNOWN_INK := Color(1.0, 0.86, 0.47)
const FONT_SIZE := 8

## The points of the compass, as {name, east, south} in meters' directions.
const POINTS := [
	["N", 0.0, -1.0], ["NE", 1.0, -1.0], ["E", 1.0, 0.0], ["SE", 1.0, 1.0],
	["S", 0.0, 1.0], ["SW", -1.0, 1.0], ["W", -1.0, 0.0], ["NW", -1.0, -1.0],
]

## The way you're walking, as a screen angle (Vector2.angle: 0 east on
## screen, PI/2 down), eased toward where you head.
var heading := -PI / 2.0
var _want := -PI / 2.0
## Marks now: {kind (pin, post, place, unknown, landmark), dir (screen,
## unit), text, detail, gold, far (meters)}.
var marks: Array[Dictionary] = []
## North on screen here (Tenaya Lake is drawn with south at the top).
var _north_down := false
var _wait := 0.0
var _alpha := 0.0
var _caption := ""
var _caption_alpha := 0.0
var _drawn_heading := INF
var _hud: Node
var _world: Node
## The HUD's Tracker and Wayfinding, whose marks it shows (set by the HUD).
var tracker: Tracker
var signs: Wayfinding


## Whether the compass is in use (it may still be faded for a moment): the
## Tracker and the edge signs give way to it while it is.
static func active() -> bool:
	return Settings.wayfinding and Settings.compass


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	if not is_instance_valid(_hud):
		_hud = get_tree().get_first_node_in_group("hud")
	if not is_instance_valid(_world):
		_world = get_tree().get_first_node_in_group("world")
	var shown: bool = active() and _world != null and _hud != null and not _hud.is_covered() and Wayfinding._outdoors(_world)
	var quiet: bool = shown and _hud_busy()
	var prev := _alpha
	_alpha = move_toward(_alpha, 1.0 if shown and not quiet else 0.0, delta * 3.0)
	if not shown:
		if _alpha <= 0.0 and not marks.is_empty():
			marks.clear()
			_caption = ""
		if prev != _alpha:
			queue_redraw()
		return
	var player: Node2D = _world.player
	var moving: Vector2 = player.velocity if "velocity" in player else Vector2.ZERO
	if moving.length() > 12.0:
		_want = moving.angle()
	elif _drawn_heading == INF and "facing" in player:
		# just arrived: the way you face
		_want = Vector2(player.facing).angle()
		heading = _want
	heading = lerp_angle(heading, _want, 1.0 - exp(-TURN * delta))
	_wait -= delta
	if _wait <= 0.0:
		_wait = REFRESH
		refresh(_world)
	var caption := caption_text()
	if caption != _caption:
		_caption_alpha = move_toward(_caption_alpha, 0.0, delta * 8.0)
		if _caption_alpha <= 0.0:
			_caption = caption
	else:
		_caption_alpha = move_toward(_caption_alpha, 1.0, delta * 6.0)
	queue_redraw()


## The place name, a region card or a quest stamp is up at the top of the
## screen: the strip makes way.
func _hud_busy() -> bool:
	if _hud.location_panel.modulate.a > 0.05 and _hud.location_panel.visible:
		return true
	if _hud.arrival_title and _hud.arrival_title.visible:
		return true
	if _hud.quest_stamp and _hud.quest_stamp.visible:
		return true
	return false


## Works out the marks for the player in [param world]. Public for tests.
func refresh(world: Node) -> void:
	var region: Region = world.region
	var player: Node2D = world.player
	if region == null or player == null:
		marks.clear()
		return
	_north_down = GeoPins.has_pins(region.region_id) and GeoPins.north_is_down(region.region_id)
	var at := region.to_local(player.global_position)
	var found: Array[Dictionary] = []
	# the tracked pin, or the way out toward it
	var pin := {}
	if tracker and not MapFog.tracked.is_empty():
		var sign := tracker.current()
		if not sign.is_empty() and sign.has("world"):
			var to: Vector2 = (sign.world as Vector2) - player.global_position
			if to.length() > 4.0:
				pin = {"kind": "pin", "dir": to.normalized(), "text": str(sign.text), "detail": str(sign.via), "gold": true, "far": to.length() * Wayfinding.METERS_PER_PIXEL, "spot": sign.world}
				found.append(pin)
	# signposts and found places nearby
	var near: Array[Dictionary] = []
	var seam_region: Region = null
	if world.get("seam") and is_instance_valid(world.seam.neighbor) and world.seam.neighbor.is_inside_tree():
		seam_region = world.seam.neighbor
	for post: Node in get_tree().get_nodes_in_group("fingerposts"):
		var fp := post as Fingerpost
		if fp == null or fp.arms.is_empty() or not (region.is_ancestor_of(fp) or (seam_region and seam_region.is_ancestor_of(fp))):
			continue
		var gap := fp.global_position - player.global_position
		var px := gap.length()
		if px < AT_IT or px > NEAR_POSTS:
			continue
		if not pin.is_empty() and (pin.spot as Vector2).distance_to(fp.global_position) < Fingerposts.MERGE:
			continue
		var gold := false
		for arm: Dictionary in fp.arms:
			if Tracker.next_region != "" and str(arm.get("to", "")) == Tracker.next_region:
				gold = true
		near.append({"kind": "post", "dir": gap / px, "text": post_name(fp), "detail": Tracker.distance_text(px * Wayfinding.METERS_PER_PIXEL), "gold": gold, "far": px * Wayfinding.METERS_PER_PIXEL})
	var places: Array = []
	for place in region.get_places():
		places.append([region, place])
	if seam_region:
		for place in seam_region.get_places():
			places.append([seam_region, place])
	for pair: Array in places:
		var r: Region = pair[0]
		var place: Place = pair[1]
		if place.radius <= 0.0 or place.display_name == r.display_name:
			continue
		if not Discoveries.is_found(Discoveries.key_for(r.region_id, place.display_name)):
			continue
		var gap := place.global_position - player.global_position
		var px := gap.length()
		if px <= place.radius or px > NEAR_PLACES:
			continue
		near.append({"kind": "place", "dir": gap / px, "text": place.display_name, "detail": Tracker.distance_text(px * Wayfinding.METERS_PER_PIXEL), "gold": false, "far": px * Wayfinding.METERS_PER_PIXEL})
	near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.gold if a.gold != b.gold else a.far < b.far)
	found.append_array(near.slice(0, MOST_NEAR))
	# what the edge signs would have pointed to
	if signs:
		for unknown: Dictionary in signs._unknowns(world, region, at, Rect2()):
			var meters: float = float(unknown.far) * Wayfinding.METERS_PER_PIXEL
			found.append({"kind": "unknown", "dir": unknown.dir, "text": "Somewhere new", "detail": Tracker.distance_text(meters), "gold": false, "far": meters})
		for landmark: Dictionary in signs._landmarks(region, at):
			# the tracked pin already stands for it
			if not pin.is_empty() and str(pin.text) == str(landmark.text):
				continue
			found.append({"kind": "landmark", "dir": landmark.dir, "text": str(landmark.text), "detail": Tracker.distance_text(float(landmark.far)), "gold": false, "far": float(landmark.far)})
	marks = found


## A signpost's name on the compass: its one trail, or "Trail junction".
static func post_name(post: Fingerpost) -> String:
	if post.arms.size() == 1:
		var arm: Dictionary = post.arms[0]
		var trail := str(arm.get("trail", ""))
		return trail if trail != "" else "To %s" % str(arm.get("name", ""))
	return "Trail junction"


## Degrees from straight ahead to [param dir] (screen), right positive.
func ahead_of(dir: Vector2) -> float:
	return rad_to_deg(wrapf(dir.angle() - heading, -PI, PI))


## The mark nearest straight ahead within FOCUS degrees (gold first), else
## the tracked pin, else {}.
func focused() -> Dictionary:
	var best := {}
	var best_off := FOCUS
	for mark: Dictionary in marks:
		var off := absf(ahead_of(mark.dir))
		if mark.gold:
			off -= 3.0
		if off < best_off:
			best_off = off
			best = mark
	if best.is_empty():
		for mark: Dictionary in marks:
			if mark.kind == "pin":
				return mark
	return best


## The line under the strip: the mark ahead's name and how far it is.
func caption_text() -> String:
	var mark := focused()
	if mark.is_empty():
		return ""
	return "%s · %s" % [mark.text, mark.detail] if str(mark.detail) != "" else str(mark.text)


## [param text] cut to fit under the strip, clear of the clock: first the
## "via ..." way is left out (the pin's time stays), then the end is cut.
static func fit_caption(text: String, font: Font) -> String:
	if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x <= CAPTION_MAX:
		return text
	var parts := text.split(" · ")
	if parts.size() > 2:
		var short := "%s · %s" % [parts[0], parts[parts.size() - 1]]
		if font.get_string_size(short, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x <= CAPTION_MAX:
			return short
		text = short
	while text.length() > 4 and font.get_string_size(text + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x > CAPTION_MAX:
		text = text.substr(0, text.length() - 1)
	return text.strip_edges() + "…"


## A direction in meters (east, south) as it lies on this area's screen.
func _screen_dir(east: float, south: float) -> Vector2:
	return Vector2(east, -south if _north_down else south).normalized()


## Where on the strip (x, UI pixels) a direction sits.
func _strip_x(dir: Vector2) -> float:
	return UiScale.SCREEN.x / 2.0 + ahead_of(dir) / SPAN * WIDTH


## How strongly to draw at [param x]: 1 in the middle, fading to 0 at the ends.
func _fade_at(x: float) -> float:
	var off := absf(x - UiScale.SCREEN.x / 2.0) / (WIDTH / 2.0)
	return clampf((1.0 - off) / 0.3, 0.0, 1.0)


func _draw() -> void:
	_drawn_heading = heading
	if _alpha <= 0.0:
		return
	var a := _alpha
	var font := get_theme_default_font()
	var mid := UiScale.SCREEN.x / 2.0
	var left := mid - WIDTH / 2.0
	var y := TOP + BAND / 2.0
	# the band: see-through, fading out at both ends
	for i in int(WIDTH / 2.0):
		var x := left + i * 2.0
		var f := _fade_at(x + 1.0)
		if f <= 0.0:
			continue
		draw_rect(Rect2(x, TOP - 1.0, 2.0, BAND + 2.0), Color(RIM, RIM.a * a * f))
		draw_rect(Rect2(x, TOP, 2.0, BAND), Color(CARD, CARD.a * a * f))
		draw_rect(Rect2(x, TOP + BAND - 1.0, 2.0, 1.0), Color(GOLD_SHADE, 0.35 * a * f))
	# marks: far ones under near ones, gold on top
	var order := marks.duplicate()
	order.sort_custom(func(m1: Dictionary, m2: Dictionary) -> bool: return (m1.gold == m2.gold and m1.far > m2.far) or (not m1.gold and m2.gold))
	var placed: Array[float] = []
	for i in range(order.size() - 1, -1, -1):
		var mark: Dictionary = order[i]
		var off := ahead_of(mark.dir)
		var x := _strip_x(mark.dir)
		var behind := absf(off) > SPAN / 2.0 - 6.0
		if behind and mark.kind != "pin":
			continue
		if behind:
			x = mid + signf(off) * (WIDTH / 2.0 - 8.0)
		x = roundf(x)
		var crowded := false
		for other in placed:
			if absf(other - x) < CROWD:
				crowded = true
		if crowded and not mark.gold:
			continue
		placed.append(x)
		mark["_x"] = x
		mark["_behind"] = behind
	# ticks every 15 degrees, letters at the eight points
	for step in 24:
		var bearing := deg_to_rad(step * 15.0)
		var dir := _screen_dir(sin(bearing), -cos(bearing))
		var x := roundf(_strip_x(dir))
		var f := _fade_at(x)
		if f <= 0.0 or absf(x - mid) > WIDTH / 2.0:
			continue
		if step % 3 == 0:
			# a mark sitting on the letter hides it
			var hidden := false
			for other in placed:
				if absf(other - x) < 5.0:
					hidden = true
			if hidden:
				continue
			var point: Array = POINTS[step / 3]
			var text: String = point[0]
			var size := 8 if text.length() == 1 else 7
			var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
			var col := GOLD if text == "N" else (INK if text.length() == 1 else DIM)
			draw_string(font, Vector2(roundf(x - w / 2.0) + 1.0, TOP + 10.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(RIM, a * f))
			draw_string(font, Vector2(roundf(x - w / 2.0), TOP + 9.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(col, col.a * a * f))
		else:
			draw_rect(Rect2(x, TOP + BAND - 4.0, 1.0, 2.0), Color(TICK, TICK.a * a * f))
	# the middle, where you're heading: a notch at the top and bottom edges
	draw_rect(Rect2(mid, TOP - 1.0, 1.0, 3.0), Color(INK, 0.85 * a))
	draw_rect(Rect2(mid, TOP + BAND - 2.0, 1.0, 3.0), Color(INK, 0.85 * a))
	draw_colored_polygon(PackedVector2Array([Vector2(mid + 0.5, TOP + BAND), Vector2(mid - 2.5, TOP + BAND + 3.0), Vector2(mid + 3.5, TOP + BAND + 3.0)]), Color(INK, 0.75 * a))
	for mark: Dictionary in order:
		if not mark.has("_x"):
			continue
		var x: float = mark._x
		var f := 1.0 if mark.kind == "pin" else _fade_at(x)
		_draw_mark(mark, Vector2(x, y), a * f, font, mark._behind, signf(ahead_of(mark.dir)))
		mark.erase("_x")
		mark.erase("_behind")
	# the caption under the strip
	if _caption != "" and _caption_alpha > 0.0:
		var ca := a * _caption_alpha
		var text := fit_caption(_caption, font)
		var size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE)
		var box := Rect2(roundf(mid - size.x / 2.0 - 4.0), TOP + BAND + 4.0, ceilf(size.x) + 8.0, UiText.px(11.0))
		var gold := false
		var mark := focused()
		if not mark.is_empty():
			gold = mark.gold
		draw_rect(box.grow(1.0), Color(RIM, RIM.a * ca * 0.8))
		draw_rect(box, Color(CARD, CARD.a * ca))
		if gold:
			draw_rect(Rect2(box.position, Vector2(box.size.x, 1)), Color(GOLD, 0.8 * ca))
		var ink := GOLD if gold else INK
		draw_string(font, box.position + Vector2(4, UiText.px(9.0)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color(ink, ca))


func _draw_mark(mark: Dictionary, at: Vector2, a: float, font: Font, behind: bool, side: float) -> void:
	match str(mark.kind):
		"pin":
			var tip := at + Vector2(0, 4)
			draw_colored_polygon(PackedVector2Array([tip + Vector2(0, 1), tip + Vector2(-4, -4), tip + Vector2(4, -4)]), Color(RIM, a))
			draw_circle(tip + Vector2(0, -6), 4.0, Color(RIM, a))
			draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-3, -4), tip + Vector2(3, -4)]), Color(GOLD, a))
			draw_circle(tip + Vector2(0, -6), 3.0, Color(GOLD, a))
			draw_rect(Rect2(tip + Vector2(-1, -8), Vector2(1, 1)), Color(INK, a))
			if behind:
				# behind you: a little arrow out past the end, the way to turn
				var x := at.x + side * 7.0
				var d := Vector2(side, 0)
				draw_colored_polygon(PackedVector2Array([Vector2(x, at.y) + d * 3.0, Vector2(x, at.y - 3.0), Vector2(x, at.y + 3.0)]), Color(GOLD, a))
		"post":
			# a tiny rust-steel trail sign on its post
			var col := GOLD if mark.gold else Color(0.86, 0.6, 0.4)
			draw_rect(Rect2(at + Vector2(-3, -3), Vector2(7, 4)), Color(RIM, a))
			draw_rect(Rect2(at + Vector2(-2, -2), Vector2(5, 2)), Color(col, a))
			draw_rect(Rect2(at + Vector2(0, 1), Vector2(1, 3)), Color(RIM, a))
		"place":
			draw_rect(Rect2(at + Vector2(-2, -2), Vector2(4, 4)), Color(RIM, a))
			draw_rect(Rect2(at + Vector2(-1, -1), Vector2(2, 2)), Color(INK, a))
		"unknown":
			var w := font.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
			draw_string(font, Vector2(roundf(at.x - w / 2.0) + 1.0, at.y + 4.0), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color(RIM, a))
			draw_string(font, Vector2(roundf(at.x - w / 2.0), at.y + 3.0), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color(UNKNOWN_INK, a))
		"landmark":
			# a little granite dome with a snowy top
			var base := at + Vector2(0, 3)
			draw_colored_polygon(PackedVector2Array([base + Vector2(-5, 1), base + Vector2(-4, -3), base + Vector2(-1, -6), base + Vector2(2, -6), base + Vector2(5, -2), base + Vector2(6, 1)]), Color(RIM, a))
			draw_colored_polygon(PackedVector2Array([base + Vector2(-4, 0), base + Vector2(-3, -3), base + Vector2(-1, -5), base + Vector2(2, -5), base + Vector2(4, -2), base + Vector2(5, 0)]), Color(STONE, a))
			draw_rect(Rect2(base + Vector2(-1, -5), Vector2(3, 1)), Color(INK, a))
