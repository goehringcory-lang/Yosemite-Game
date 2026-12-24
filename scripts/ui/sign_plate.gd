class_name SignPlate
extends Control
## The plate of the trail sign you're standing by (Fingerpost): a small
## rust-steel card over the sign listing each way, with an arrow, where it goes and how
## far. Nothing to press: it shows while you're near and fades as you walk
## on. The way your tracked trip takes next (Tracker.next_region) is gold.
##
## It also has Fingerposts put the posts down in the area you're in and the
## one across the seam. The HUD adds one; it hides under menus and talk.

## How near (pixels) the player must stand to the post.
const REACH := 64.0
const REFRESH := 0.2
const FONT_SIZE := 8
const ROW := 10
## The rust steel of the park's trail signs (TrailSignArt).
const CARD := Color(0.373, 0.188, 0.122, 0.94)
const RIM := Color(0.18, 0.09, 0.06, 0.95)
const EDGE := Color("9a5a33")
const TEXT := Color("eadfc4")
const DIM := Color(0.92, 0.87, 0.77, 0.7)
const GOLD := Color("f1cf6a")
const CLOSED := Color("e08a7a")

## Where the plate is on screen (UI pixels) while it shows, else empty, so
## the Tracker's card can keep off it.
static var rect := Rect2()

var _post: Fingerpost
var _shown: Fingerpost
var _alpha := 0.0
var _wait := 0.0
var _hud: Node
var _world: Node


func _ready() -> void:
	TravelNet.warm()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _exit_tree() -> void:
	TravelNet.settle(true)


func _process(delta: float) -> void:
	TravelNet.settle()
	if not is_instance_valid(_hud):
		_hud = get_tree().get_first_node_in_group("hud")
	if not is_instance_valid(_world):
		_world = get_tree().get_first_node_in_group("world")
	_wait -= delta
	if _wait <= 0.0:
		_wait = REFRESH
		_post = _nearest()
		if _post:
			if _post != _shown:
				_read(_post)
			_shown = _post
	var want: bool = _post != null and Settings.wayfinding and _hud != null and not _hud.is_covered()
	var before := _alpha
	_alpha = move_toward(_alpha, 1.0 if want else 0.0, delta * 5.0)
	if _alpha <= 0.0:
		_shown = null
		rect = Rect2()
	if before != _alpha or (_shown and _alpha > 0.0):
		queue_redraw()


## Reading a post puts the places it names on the park map (MapFog.hear_of),
## and says so once for the new ones.
func _read(post: Fingerpost) -> void:
	var ids: Array = []
	for arm: Dictionary in post.arms:
		ids.append(str(arm.get("to", "")))
	var fresh := MapFog.hear_of(ids)
	if fresh.is_empty() or _hud == null:
		return
	var names: Array = fresh.map(func(id: String) -> String: return MapFog.region_name(id))
	if names.size() > 3:
		names = names.slice(0, 2) + ["%d more" % (names.size() - 2)]
	_hud.show_message("Added to your map: %s." % ", ".join(names))


## The post the player stands by, or null; puts down the posts first.
func _nearest() -> Fingerpost:
	if _world == null or not ("region" in _world) or _world.region == null or _world.player == null:
		return null
	# the posts need the travel graph, read on a worker thread at first
	if TravelNet.is_ready():
		# one area's posts a tick, so a crossing never lays two areas' worth
		var seam: Variant = _world.get("seam")
		if not _world.region.has_meta("fingerposts"):
			Fingerposts.place(_world.region)
		elif seam and seam.get("neighbor") and not SpareTime.busy():
			Fingerposts.place(seam.neighbor)
	var at: Vector2 = (_world.player as Node2D).global_position
	var best: Fingerpost = null
	var best_d := REACH
	for node in get_tree().get_nodes_in_group("fingerposts"):
		var post := node as Fingerpost
		if post == null or not post.is_visible_in_tree() or post.arms.is_empty() or Region.staged(post):
			continue
		# a post across the seam lists this one's ways too: show that one
		if post.borrowed and post.lender is Fingerpost and is_instance_valid(post.lender):
			continue
		var d := post.global_position.distance_to(at)
		if d < best_d:
			best_d = d
			best = post
	return best


## The plate's lines: [{arrow (Vector2), name, note, gold, closed}].
func lines(post: Fingerpost) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for arm: Dictionary in post.arms:
		var note := ""
		if bool(arm.closed):
			note = "closed"
		elif float(arm.miles) > 0.0:
			note = "%s mi" % _miles(float(arm.miles))
		var name := str(arm.name)
		if str(arm.trail) != "":
			name = "%s · %s" % [arm.trail, arm.name]
		out.append({"arrow": arm.dir, "name": name, "note": note, "gold": Tracker.next_region != "" and arm.to == Tracker.next_region, "closed": bool(arm.closed)})
	return out


static func _miles(miles: float) -> String:
	if miles >= 10.0:
		return "%d" % roundi(miles)
	return ("%.1f" % miles).trim_suffix(".0")


func _draw() -> void:
	if _shown == null or not is_instance_valid(_shown) or _alpha <= 0.0:
		return
	var camera := (_world.player as Node).get_node_or_null("Camera") as Camera2D if _world and _world.player else null
	if camera == null:
		return
	var font := get_theme_default_font()
	var rows := lines(_shown)
	var width := 0.0
	for row: Dictionary in rows:
		var w := font.get_string_size(row.name, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
		w += font.get_string_size(row.note, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE - 1).x + 8.0 if row.note != "" else 0.0
		width = maxf(width, w)
	var row_tall := UiText.px(ROW)
	var size := Vector2(ceilf(width) + 18.0, rows.size() * row_tall + 5.0)
	var view_size := get_viewport_rect().size / camera.zoom
	var view := Rect2(camera.get_screen_center_position() - view_size / 2.0, view_size)
	var post_ui := (_shown.global_position - view.position) / view.size * UiScale.SCREEN
	var lift := float(_shown.sign_height()) * UiScale.SCREEN.y / view.size.y + 6.0
	var box := Rect2(post_ui + Vector2(-size.x / 2.0, -size.y - lift), size)
	box.position = box.position.clamp(Vector2(4, 34), UiScale.SCREEN - size - Vector2(4, 30)).round()
	rect = box.grow(3.0)
	var a := _alpha
	draw_rect(Rect2(box.position + Vector2(1, 1), box.size), Color(0.05, 0.03, 0.02, 0.35 * a))
	draw_rect(box.grow(1.0), Color(RIM, RIM.a * a))
	draw_rect(box, Color(CARD, CARD.a * a))
	draw_rect(Rect2(box.position, Vector2(box.size.x, 1)), Color(EDGE, a))
	draw_rect(Rect2(box.position + Vector2(0, box.size.y - 1), Vector2(box.size.x, 1)), Color(EDGE, a * 0.6))
	for i in rows.size():
		var row: Dictionary = rows[i]
		var y := box.position.y + 3.0 + i * row_tall
		var color: Color = GOLD if row.gold else (DIM if row.closed else TEXT)
		_arrow(Vector2(box.position.x + 7, y + row_tall / 2.0 - 0.5), row.arrow, Color(color, a))
		draw_string(font, Vector2(box.position.x + 14, y + UiText.px(8.0)), row.name, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color(color, a))
		if row.note != "":
			var note_color: Color = CLOSED if row.closed else (GOLD if row.gold else DIM)
			var note_w := font.get_string_size(row.note, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE - 1).x
			draw_string(font, Vector2(box.end.x - 5 - note_w, y + UiText.px(8.0)), row.note, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE - 1, Color(note_color, note_color.a * a))


## A small arrow toward [param dir] around [param c].
func _arrow(c: Vector2, dir: Vector2, color: Color) -> void:
	var d := dir.normalized() if dir != Vector2.ZERO else Vector2.UP
	var side := Vector2(-d.y, d.x)
	var tip := c + d * 3.5
	var back := c - d * 2.5
	draw_colored_polygon(PackedVector2Array([tip, back + side * 3.0, back - side * 3.0]), color)
