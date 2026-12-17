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
const RAW_BANK := Color("c4a77a")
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
	var fade := clampf(1.0 - _drawn_snow * 1.5, 0.0, 1.0)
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


## On the meadow's own ground (the map's meadow and wet-meadow cells) and
## inside the site: what's drawn keeps off the trail, the creek and the
## granite around it.
func _in_meadow(at: Vector2) -> bool:
	if not site.rect.has_point(at):
		return false
	var region := get_parent() as Region
	var ground: TileMapLayer = region.get_ground() if region else null
	if ground == null:
		return true
	var cell := ground.local_to_map(ground.to_local(to_global(at)))
	if ground.get_cell_source_id(cell) != Critters.SOURCE_TERRAIN:
		return false
	return ground.get_cell_atlas_coords(cell).y in MEADOW_GROUND


const MEADOW_GROUND := [1, 2] # Terrain.MEADOW, Terrain.WET_MEADOW


func _draw_meadow(now: int) -> void:
	var gully: Array = site.layout.gully
	var rut: Array = site.layout.rut
	var bare := now <= Restoration.Stage.WETTING
	# The ground: bare dust and pebbles where the sod was eaten and trampled
	# away, pocked with old hoof prints; dark and wet once the water's held;
	# then sedge, then lush turf.
	for at in _scatter("ground", 420):
		if not _in_meadow(at):
			continue
		var size := Vector2(16 + _rng.randf() * 22, 7 + _rng.randf() * 8)
		match now:
			Restoration.Stage.DAMAGED, Restoration.Stage.WORKED:
				_oval(at + Vector2(0, 1), size + Vector2(2, 1), Color(DUST_DARK, 0.6))
				_oval(at, size, DUST)
			Restoration.Stage.WETTING:
				var wet := _from_line(at, gully) < 110.0 or _from_line(at, rut) < 70.0
				_oval(at, size, WET if wet else DUST)
			Restoration.Stage.SEDGES:
				_oval(at, size, Color(SEDGE, 0.75))
			_:
				_oval(at, size + Vector2(4, 2), Color(LUSH, 0.85))
	if bare:
		for at in _scatter("pebbles", 420):
			if _in_meadow(at):
				draw_rect(Rect2(at, Vector2(2, 1)), PEBBLE)
				draw_rect(Rect2(at + Vector2(0, 1), Vector2(2, 1)), DUST_DARK)
		for at in _scatter("hooves", 160):
			if _in_meadow(at):
				draw_rect(Rect2(at, Vector2(1, 2)), GULLY_BED)
				draw_rect(Rect2(at + Vector2(2, 0), Vector2(1, 2)), GULLY_BED)
		# what grows on beaten-down ground: thin dry tufts, nothing in flower
		for at in _scatter("tufts", 70):
			if _in_meadow(at):
				for k in 3:
					draw_line(at + Vector2(k * 2 - 2, 0), at + Vector2(k * 3 - 3, -5), Color("a89a5a"), 1.0)
	# the gully and the old rut
	_draw_channel(gully, now, 1.0)
	_draw_channel(rut, now, 0.6)
	if now >= Restoration.Stage.SEDGES:
		_draw_sedge_tufts(900 if now >= Restoration.Stage.THRIVING else 600)
	if now >= Restoration.Stage.FLOWERS:
		_draw_flowers(900 if now >= Restoration.Stage.THRIVING else 380)
	if now >= Restoration.Stage.THRIVING:
		# drifts of one flower at a time, the way a rich meadow flowers:
		# shooting stars, elephant's heads, asters, paintbrush
		for at in _scatter("drifts", 46):
			if not _in_meadow(at):
				continue
			var color: Color = FLOWERS[_rng.randi_range(0, 3)]
			for k in 9:
				var p := at + Vector2((_rng.randf() - 0.5) * 22.0, (_rng.randf() - 0.5) * 10.0)
				draw_line(p, p + Vector2(0, -5), SEDGE_DARK, 1.0)
				draw_rect(Rect2(p + Vector2(-1, -8), Vector2(3, 3)), color)
				draw_rect(Rect2(p + Vector2(0, -9), Vector2(1, 1)), color.lightened(0.3))
		# the tall grass and seed heads of a meadow that's had a rest
		for at in _scatter("seedheads", 160):
			if _in_meadow(at):
				draw_line(at, at + Vector2(1, -10), SEDGE_DARK, 1.0)
				draw_rect(Rect2(at + Vector2(0, -12), Vector2(2, 3)), Color("c8b46a"))


## The gully, cut down through the meadow: a raw trench with steep banks and
## a dry gravel bed. Plugged, the water backs up behind each plug in pools;
## then sedge grows down its sides till it's a shallow green swale.
func _draw_channel(line: Array, now: int, scale_by: float) -> void:
	var wide := 22.0 * scale_by
	var pts := PackedVector2Array(line)
	match now:
		Restoration.Stage.DAMAGED, Restoration.Stage.WORKED:
			# raw cut banks of pale soil, a deep shadowed trench, gravel
			draw_polyline(pts, RAW_BANK, wide + 10, true)
			draw_polyline(pts, GULLY_BANK, wide + 4, true)
			draw_polyline(pts, GULLY_BED, wide, true)
			draw_polyline(_shifted(pts, Vector2(2, 2)), Color(GRAVEL, 0.8), wide * 0.3, true)
			# slumped bits of bank along the edges
			for i in pts.size() - 1:
				for t in [0.3, 0.75]:
					var at: Vector2 = pts[i].lerp(pts[i + 1], t)
					var side := (pts[i + 1] - pts[i]).orthogonal().normalized() * (wide / 2.0 + 4.0)
					draw_rect(Rect2(at + side, Vector2(3, 2)), DUST_DARK)
					draw_rect(Rect2(at - side, Vector2(4, 2)), DUST_DARK)
		Restoration.Stage.WETTING:
			draw_polyline(pts, Color(WET, 0.95), wide + 14, true)
			draw_polyline(pts, GULLY_BANK, wide + 2, true)
			draw_polyline(pts, WATER, wide - 2, true)
			draw_polyline(_shifted(pts, Vector2(-2, -1)), Color(WATER_HI, 0.7), 2.0, true)
		Restoration.Stage.SEDGES:
			draw_polyline(pts, SEDGE_DARK, wide + 6, true)
			draw_polyline(pts, Color(WATER, 0.85), wide * 0.5, true)
		_:
			draw_polyline(pts, LUSH, wide + 8, true)
			draw_polyline(pts, Color(SEDGE_DARK, 0.9), wide * 0.55, true)
			draw_polyline(pts, Color(WATER, 0.6), wide * 0.3, true)


func _shifted(pts: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(p + by)
	return out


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
		var tall := 4 + _rng.randi_range(0, 4)
		draw_line(at, at + Vector2(0, -tall), SEDGE_DARK, 1.0)
		draw_rect(Rect2(at + Vector2(-1, -tall - 2), Vector2(3, 2)), color)
		draw_rect(Rect2(at + Vector2(0, -tall - 3), Vector2(1, 1)), color.lightened(0.25))
		if _rng.randf() < 0.35:
			draw_rect(Rect2(at + Vector2(-1, -tall - 5), Vector2(2, 2)), color.darkened(0.1))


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
