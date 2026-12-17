class_name RestorationPatch
extends Node2D
## A restoration site as it looks today (see Restoration): drawn on the
## ground over the region's own map, under its plants and people, so the
## generated maps never need a rebuild. Restoration.dress() adds one to the
## site's region on the first visit, plus a PhotoPoint to read.
##
## Looks ("look" in Restoration.SITES):
##   "meadow": a high meadow the sheep left. Bare dust and pebbles in blotches
##     and a gully cut down through it (DAMAGED, WORKED); water backed up in
##     the gully and dark wet ground beside it (WETTING); sedge closing over
##     the bare ground and the gully a green swale (SEDGES); flowers through
##     the sedge (FLOWERS); and then thick, wet, flowering turf to the edges,
##     denser than any meadow that was never hurt, with bees and butterflies
##     over it (THRIVING). Under snow it fades out with the snow.
## A new look is a new _draw_<look>() and, if it moves, a new _life_<look>().

const DUST := Color("b8a27a")
const DUST_DARK := Color("8f7a56")
const PEBBLE := Color("cfc8b8")
const GULLY_BANK := Color("6a5238")
const GULLY_BED := Color("4a3a28")
const GRAVEL := Color("a49882")
const WET := Color("4d5a3a")
const WATER := Color("4f8fa8")
const WATER_HI := Color("9cd0df")
const SEDGE := Color("5f8a3a")
const SEDGE_HI := Color("86b055")
const SEDGE_DARK := Color("3f6328")
const LUSH := Color("4f8a34")
const FLOWERS := [Color("e4579c"), Color("c84fae"), Color("9a7ad8"), Color("e8473a"), Color("f2d04a"), Color("f5f0e0")]

var site_id := ""
var site: Dictionary = {}
var _drawn_stage := -1
var _drawn_snow := -1.0
var _rng := RandomNumberGenerator.new()
var _life: Node2D
var _check := 0.0


static func node_name(id: String) -> String:
	return "Restoration_" + id


static func make(id: String) -> RestorationPatch:
	var patch := RestorationPatch.new()
	patch.site_id = id
	patch.site = Restoration.get_site(id)
	patch.name = node_name(id)
	return patch


static func make_photo_point(id: String) -> PhotoPoint:
	var post := PhotoPoint.new()
	post.site_id = id
	post.name = "PhotoPoint_" + id
	post.position = Restoration.get_site(id).layout.photo_point
	return post


func _ready() -> void:
	_life = Node2D.new()
	_life.name = "Life"
	_life.draw.connect(_draw_life)
	add_child(_life)
	Restoration.changed.connect(queue_redraw)
	Stewardship.changed.connect(queue_redraw)
	GameClock.day_started.connect(queue_redraw.unbind(3))


func stage() -> int:
	return Restoration.stage(site_id)


func snow() -> float:
	var region := get_parent() as Region
	if region == null:
		return 0.0
	return Seasons.snow_now(-1.0, region.region_id, region.hub_id)


func _process(delta: float) -> void:
	var cover := snow()
	if stage() != _drawn_stage or absf(cover - _drawn_snow) > 0.05:
		queue_redraw()
	if stage() >= Restoration.Stage.THRIVING and cover < 0.5:
		_life.queue_redraw()
	# the first time the player stands in the site at a new stage, say so
	_check -= delta
	if _check <= 0.0:
		_check = 0.5
		_tell_news()


func _tell_news() -> void:
	var world := get_tree().get_first_node_in_group("world") if is_inside_tree() else null
	if world == null or not "player" in world or world.player == null:
		return
	var at: Vector2 = to_local(world.player.global_position)
	if not site.rect.grow(40).has_point(at):
		return
	var text := Restoration.news_for(site_id)
	if text != "":
		get_tree().call_group("hud", "show_message", text)


func _draw() -> void:
	_drawn_stage = stage()
	_drawn_snow = snow()
	var fade := clampf(1.0 - _drawn_snow * 1.2, 0.0, 1.0)
	if fade <= 0.0:
		return
	modulate.a = fade
	match site.get("look", ""):
		"meadow":
			_draw_meadow(_drawn_stage)


func _oval(center: Vector2, size: Vector2, color: Color, on: CanvasItem = self) -> void:
	on.draw_set_transform(center, 0.0, Vector2(1.0, size.y / size.x))
	on.draw_circle(Vector2.ZERO, size.x / 2.0, color)
	on.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Points spread over the site, the same every time for one [param salt].
func _scatter(salt: String, count: int) -> Array[Vector2]:
	_rng.seed = hash(site_id + salt)
	var rect: Rect2 = site.rect
	var out: Array[Vector2] = []
	for i in count:
		out.append(rect.position + Vector2(_rng.randf() * rect.size.x, _rng.randf() * rect.size.y))
	return out


## Distance from [param at] to the gully's line.
func _from_line(at: Vector2, line: Array) -> float:
	var best := INF
	for i in line.size() - 1:
		var p := Geometry2D.get_closest_point_to_segment(at, line[i], line[i + 1])
		best = minf(best, at.distance_to(p))
	return best


## Inside the meadow's rough oval, not out at the rectangle's corners.
func _in_meadow(at: Vector2) -> bool:
	var rect: Rect2 = site.rect
	var c := rect.get_center()
	var d := (at - c) / (rect.size / 2.0)
	return d.length() <= 1.0


func _draw_meadow(now: int) -> void:
	var gully: Array = site.layout.gully
	var rut: Array = site.layout.rut
	var bare := now <= Restoration.Stage.WETTING
	# The ground: bare dust and pebbles where the sod was eaten and trampled
	# away; dark and wet once the water's held; then sedge, then lush turf.
	for at in _scatter("ground", 70):
		if not _in_meadow(at):
			continue
		var size := Vector2(28 + _rng.randf() * 46, 12 + _rng.randf() * 16)
		match now:
			Restoration.Stage.DAMAGED, Restoration.Stage.WORKED:
				_oval(at, size + Vector2(4, 2), Color(DUST_DARK, 0.55))
				_oval(at, size, Color(DUST, 0.85))
			Restoration.Stage.WETTING:
				var wet := _from_line(at, gully) < 90.0 or _from_line(at, rut) < 60.0
				_oval(at, size, Color(WET if wet else DUST_DARK, 0.75))
			Restoration.Stage.SEDGES:
				_oval(at, size, Color(SEDGE, 0.7))
			_:
				_oval(at, size + Vector2(10, 4), Color(LUSH, 0.75))
	if bare:
		for at in _scatter("pebbles", 160):
			if _in_meadow(at):
				draw_rect(Rect2(at, Vector2(2, 1)), Color(PEBBLE, 0.8))
		# what grows on beaten-down ground: thin dry tufts, nothing in flower
		for at in _scatter("tufts", 40):
			if _in_meadow(at):
				for k in 3:
					draw_line(at + Vector2(k * 2 - 2, 0), at + Vector2(k * 3 - 3, -4), Color("9a8f5a"), 1.0)
	# the gully and the old rut
	_draw_channel(gully, now, 1.0)
	_draw_channel(rut, now, 0.6)
	if now >= Restoration.Stage.SEDGES:
		_draw_sedge_tufts(140 if now >= Restoration.Stage.THRIVING else 90)
	if now >= Restoration.Stage.FLOWERS:
		_draw_flowers(320 if now >= Restoration.Stage.THRIVING else 140)
	if now >= Restoration.Stage.THRIVING:
		# the tall summer grass and seed heads of a meadow that's had a rest
		for at in _scatter("seedheads", 70):
			if _in_meadow(at):
				draw_line(at, at + Vector2(1, -9), SEDGE_DARK, 1.0)
				draw_rect(Rect2(at + Vector2(0, -11), Vector2(2, 3)), Color("c8b46a"))


## The gully, cut down through the meadow: a raw trench with steep banks and
## a dry gravel bed. Plugged, the water backs up behind each plug in pools;
## then sedge grows down its sides till it's a shallow green swale.
func _draw_channel(line: Array, now: int, scale_by: float) -> void:
	var wide := 16.0 * scale_by
	for i in line.size() - 1:
		var a: Vector2 = line[i]
		var b: Vector2 = line[i + 1]
		match now:
			Restoration.Stage.DAMAGED, Restoration.Stage.WORKED:
				draw_line(a, b, GULLY_BANK, wide + 6)
				draw_line(a, b, GULLY_BED, wide)
				draw_line(a + Vector2(0, 2), b + Vector2(0, 2), Color(GRAVEL, 0.7), wide * 0.35)
				draw_circle(a, (wide + 6) / 2.0, GULLY_BANK)
			Restoration.Stage.WETTING:
				draw_line(a, b, Color(WET, 0.9), wide + 10)
				draw_line(a, b, GULLY_BANK, wide + 2)
				draw_line(a, b, WATER, wide - 2)
				draw_line(a + Vector2(-2, -1), b + Vector2(-2, -1), Color(WATER_HI, 0.6), 2.0)
			Restoration.Stage.SEDGES:
				draw_line(a, b, SEDGE_DARK, wide + 4)
				draw_line(a, b, Color(WATER, 0.8), wide * 0.5)
			_:
				draw_line(a, b, LUSH, wide + 6)
				draw_line(a, b, Color(SEDGE_DARK, 0.9), wide * 0.5)
				draw_line(a, b, Color(WATER, 0.55), wide * 0.25)


func _draw_sedge_tufts(count: int) -> void:
	for at in _scatter("sedge", count):
		if not _in_meadow(at):
			continue
		for k in 4:
			var lean := (k - 1.5) * 1.6
			draw_line(at + Vector2(k - 2, 0), at + Vector2(k - 2 + lean, -6 - (k % 2) * 2), SEDGE_DARK if k % 2 == 0 else SEDGE_HI, 1.0)


func _draw_flowers(count: int) -> void:
	for at in _scatter("flowers", count):
		if not _in_meadow(at):
			continue
		var color: Color = FLOWERS[_rng.randi_range(0, FLOWERS.size() - 1)]
		draw_line(at, at + Vector2(0, -4), SEDGE_DARK, 1.0)
		draw_rect(Rect2(at + Vector2(-1, -6), Vector2(2, 2)), color)
		if _rng.randf() < 0.3:
			draw_rect(Rect2(at + Vector2(-1, -8), Vector2(2, 2)), color.lightened(0.2))


## Bees and butterflies over a thriving meadow, by day in summer and fall.
func _draw_life() -> void:
	if stage() < Restoration.Stage.THRIVING or snow() >= 0.5:
		return
	if GameClock.season == GameClock.Season.WINTER or GameClock.hour < 8 or GameClock.hour >= 19:
		return
	var t := Time.get_ticks_msec() / 1000.0
	var rect: Rect2 = site.rect
	var colors := [Color("f2a83a"), Color("f5f0e0"), Color("8fb4e8"), Color("e8d24a")]
	for i in 9:
		var home := rect.position + Vector2(fmod(i * 173.0, rect.size.x), fmod(i * 97.0, rect.size.y))
		var at := home + Vector2(sin(t * 0.7 + i) * 40.0, cos(t * 0.9 + i * 2.0) * 18.0 - 14.0)
		var flap := absf(sin(t * 12.0 + i))
		var color: Color = colors[i % colors.size()]
		_life.draw_rect(Rect2(at + Vector2(-2.0 * flap - 1, 0), Vector2(2.0 * flap + 1, 2)), color)
		_life.draw_rect(Rect2(at + Vector2(1, 0), Vector2(2.0 * flap + 1, 2)), color)
	for i in 14:
		var home := rect.position + Vector2(fmod(i * 211.0 + 40.0, rect.size.x), fmod(i * 131.0 + 30.0, rect.size.y))
		var at := home + Vector2(sin(t * 3.0 + i * 1.7) * 6.0, cos(t * 2.3 + i) * 4.0 - 6.0)
		_life.draw_rect(Rect2(at, Vector2(2, 1)), Color("2a2418"))
		_life.draw_rect(Rect2(at + Vector2(0, -1), Vector2(1, 1)), Color("f2d04a"))
