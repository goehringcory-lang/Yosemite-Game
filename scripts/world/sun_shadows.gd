class_name SunShadows
extends Node2D
## The shadows things cast on the ground: trees, boulders, buildings, signs,
## people. Each one's sprite is laid flat along the ground, away from the sun
## (see Sun), so the shadows swing west to east through the day, stretch long
## in the morning and evening and shrink at midday, and they're longer in
## winter, when the sun stays low. On full-moon nights the moon casts faint
## ones of its own. Clouds and rain wash them out.
##
## World adds one to each outdoor region, drawn over the ground and under the
## Entities. Where two shadows overlap the ground is no darker than under
## one. Nothing is added to the region's scene: the casters
## are found by looking for upright sprites (their feet on the node's origin)
## under Entities, again every couple of seconds for anyone who walks in.
##
## Most casters never move (trees, rocks, buildings), so their shadows are
## painted once and only painted again when the sun has swung far enough to
## shift a shadow's tip, the view nears the edge of what was painted, or one
## of them changes (hidden, freed, new art). Only the people walking about
## (and anything else seen to move) are painted every frame.
##
## The sun swings that far about twice a second, for each area laid out, and
## painting a hub's few hundred still shadows takes 3 to 5 ms: a hitch as
## regular as a clock. So they're painted a slice a frame, out of sight, and
## take the place of the last ones when they're done (see _work_bake). At once
## only where the old ones won't do: on arriving, or when the clock or the
## view jumps.
##
## The still shadows are baked into a picture (a SubViewport at the window's
## own resolution, rendered only when they're painted again) and laid on the
## ground as one sprite, so a frame draws one picture, not every tree's
## shadow again. The moving ones are drawn in a small CanvasGroup on top,
## left out wherever a still shadow already lies, so a person walking under a
## tree's shadow doesn't darken it twice. (One CanvasGroup over all the
## shadows cost a full-screen pass every frame.)

## Colour and strength of a midday shadow (a cool, blue-grey shade).
const SHADE := Color(0.1, 0.11, 0.22)
const STRENGTH := 0.4
## Longest a shadow gets, as a multiple of the caster's height.
const MAX_LENGTH := 1.7
## Ground is seen at a slant, so a shadow lying north-south looks shorter.
const SLANT := 0.62
## How often to look for new casters (seconds).
const RESCAN := 2.0
## Upright sprites at least this tall cast a shadow.
const MIN_HEIGHT := 20.0
## How far the still shadows are painted past the view, in world pixels, so
## walking about doesn't paint them again every step.
const MARGIN := 192.0
## Within this of the edge of what was painted, they're painted again further
## on: time for a run to the edge while that's worked on.
const AHEAD := 64.0
## The time for painting them a frame (usec), as much of it as there is (see
## SpareTime); twice that when one of them has changed.
const BAKE_SLICE_USEC := 1500
## How much the lean may change before the still shadows are painted again:
## the tip of a 200 pixel tall tree's shadow moves half a pixel.
const LEAN_STEP := 0.0025
## A lean this far from the one they're painted for shows: the clock was put on.
const LEAN_JUMP := 0.02
## Widest the baked still shadows get, in pixels (a texture any graphics card
## takes).
const MAX_BAKE := 4096

var region: Region
var _casters: Array[CanvasItem] = []
## The casters that move (people, and anything seen moving since the last
## scan), painted every frame; the rest are painted by _still_painter.
var _movers: Array[CanvasItem] = []
var _still: Array[CanvasItem] = []
## Movers that have come to rest: painted with the rest of those until the
## still ones that show have been painted with them.
var _resting: Array[CanvasItem] = []
## Where each caster stood in the region at the last scan (instance id ->
## Transform2D), to notice still ones that moved.
var _placed := {}
var _scan_in := 0.0
var _painter: Node2D
var _still_painter: Node2D
## The baked still shadows (white where a shadow lies), its picture on the
## ground, and the group the movers' shadows are drawn in.
var _bake: SubViewport
## The canvas items the still shadows are painted in: what they cast, in the
## bake, and the shade at their feet, on the ground here (see _shade_foot).
var _cast_item := RID()
var _foot_item := RID()
## The still shadows being painted again, a slice a frame: what for, the two
## new items, and how far it has got. {} when they aren't.
var _bake_job := {}
var _still_sprite: Sprite2D
var _still_mat: ShaderMaterial
var _movers_group: CanvasGroup
var _mover_mat: ShaderMaterial
## Window pixels per world pixel the bake was made at.
var _bake_scale := 0.0
## Which casters were still at the last scan: only a change there paints the
## still shadows again.
var _still_ids := PackedInt64Array()
## The still shadows need painting again.
var _dirty := true
## What the still shadows were last painted for.
var _painted_lean := Vector2.INF
var _painted_view := Rect2()
var _painted_at := Vector2.INF
## Ground offset of a shadow per pixel of height (x east, y south).
var _lean := Vector2.ZERO
## Where a pixel of width lands, for round casters (trees, people). Flat-faced
## ones (buildings, wide rocks) keep their width east-west.
var _across := Vector2.RIGHT
var _view := Rect2()
## Cached upright test per Sprite2D instance id (invalidated if texture changes).
var _upright_tex := {}
var _upright_ok := {}
## Cached _moves() result per caster instance id.
var _moves_cache := {}
## Last pushed shader/modulate state to avoid redundant uniform uploads.
var _last_hq := -1
var _last_penumbra := -1.0
var _last_shade := Color(-1, -1, -1, -1)
var _last_strength := -1.0
var _had_movers := true
## Set when region.entities adds/removes a child so _scan() only walks the tree
## when something changed (plus a slow fallback for deep subtree edits).
var _entities_dirty := true
var _force_scan_in := 12.0


const STILL_SHADER := preload("res://assets/shaders/shadow_still.gdshader")
const MOVER_SHADER := preload("res://assets/shaders/shadow_mover.gdshader")


func _ready() -> void:
	name = "SunShadows"
	if region and region.entities:
		region.entities.child_entered_tree.connect(_on_entities_changed)
		region.entities.child_exiting_tree.connect(_on_entities_changed)
	_bake = SubViewport.new()
	_bake.transparent_bg = true
	_bake.disable_3d = true
	_bake.snap_2d_transforms_to_pixel = true
	_bake.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_bake.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_bake.size = Vector2i(2, 2)
	add_child(_bake)
	_still_painter = Node2D.new()
	_bake.add_child(_still_painter)
	_still_sprite = Sprite2D.new()
	_still_sprite.centered = false
	_still_sprite.texture = _bake.get_texture()
	_still_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_still_mat = ShaderMaterial.new()
	_still_mat.shader = STILL_SHADER
	_still_mat.set_shader_parameter("shade", SHADE)
	_last_shade = SHADE
	_still_sprite.material = _still_mat
	add_child(_still_sprite)
	_movers_group = CanvasGroup.new()
	_movers_group.fit_margin = 0.0
	_movers_group.clear_margin = 0.0
	add_child(_movers_group)
	_painter = Node2D.new()
	_painter.draw.connect(_paint)
	_mover_mat = ShaderMaterial.new()
	_mover_mat.shader = MOVER_SHADER
	_mover_mat.set_shader_parameter("still", _bake.get_texture())
	_painter.material = _mover_mat
	_movers_group.add_child(_painter)


func _on_entities_changed(_node: Node) -> void:
	_entities_dirty = true
	_scan_in = 0.0


func _process(delta: float) -> void:
	if region == null:
		return
	var strength := _strength()
	var was_visible := visible
	visible = strength > 0.01
	if not visible:
		return
	if not was_visible:
		_drop_bake()
		_dirty = true
	var hq := LitSprites.active()
	var hq_int := 1 if hq else 0
	if hq_int != _last_hq:
		_last_hq = hq_int
		_still_mat.set_shader_parameter("high_quality", hq)
		_dirty = true
	if hq:
		# Soften penumbra as the sun drops low; cool-cobalt shade at golden hour.
		var low := 1.0 - clampf((Sun.height() - 6.0) / 36.0, 0.0, 1.0)
		var penumbra := lerpf(1.35, 3.2, low) * maxf(_bake_scale * 0.5, 0.75)
		if absf(penumbra - _last_penumbra) > 0.005:
			_last_penumbra = penumbra
			_still_mat.set_shader_parameter("penumbra", penumbra)
		var golden_shade := Color(0.11, 0.12, 0.28)
		var night_shade := Color(0.06, 0.09, 0.18)
		var tint := SHADE.lerp(golden_shade, Sun.golden() * 0.7).lerp(night_shade, Sun.night())
		if tint != _last_shade:
			_last_shade = tint
			_still_mat.set_shader_parameter("shade", tint)
	elif _last_shade != SHADE:
		_last_shade = SHADE
		_still_mat.set_shader_parameter("shade", SHADE)
	if absf(strength - _last_strength) > 0.0005:
		_last_strength = strength
		var mod := Color(1, 1, 1, strength)
		_still_sprite.self_modulate = mod
		_movers_group.self_modulate = mod
	_scan_in -= delta
	_force_scan_in -= delta
	if _scan_in <= 0.0:
		_scan_in = RESCAN
		if _entities_dirty or _force_scan_in <= 0.0:
			_entities_dirty = false
			_force_scan_in = 12.0
			_start_scan()
	if not _scan_job.is_empty():
		_scan_step(_scan_job_until())
	var vp := get_viewport()
	var camera := vp.get_camera_2d()
	_view = _view_rect_for(vp, camera)
	var reg_bounds := region.get_bounds()
	reg_bounds.position += region.global_position
	if not reg_bounds.grow(400.0).intersects(_view):
		return
	var scale_now := _window_scale_for(vp, camera)
	if global_position != _painted_at and _painted_view.has_area():
		# Crossing a seam, World shifts everything: the baked shadows shift
		# with their region, painted as they were (painting them again
		# stalled the crossing frame, both regions' at once).
		_move_bake(global_position - _painted_at)
	if not _bake_job.is_empty() and _bake_job.at != global_position:
		_drop_bake()
		_dirty = true
	if reg_bounds.intersects(_view) and not _will_do(_painted_view, _painted_lean, _bake_scale, scale_now):
		# on screen, and the ones painted won't do
		if _bake_job.is_empty() or not _will_do(_bake_job.view, _bake_job.lean, _bake_job.scale, scale_now):
			_start_bake(scale_now)
		_work_bake(1 << 62)
	else:
		if _bake_job.is_empty() and (_dirty or (_lean - _painted_lean).length() > LEAN_STEP \
				or not _painted_view.encloses(_view.grow(AHEAD)) or global_position != _painted_at or scale_now != _bake_scale):
			_start_bake(scale_now)
		if not _bake_job.is_empty():
			_work_bake(SpareTime.until(BAKE_SLICE_USEC * (2 if _bake_job.changed else 1)))
	if not (_movers.is_empty() and _resting.is_empty()):
		_had_movers = true
		_painter.queue_redraw()
	elif _had_movers:
		_had_movers = false
		_painter.queue_redraw()


## Window pixels per world pixel: 2 for a 1920x1080 window over the 960x540
## view (the canvas is drawn at the window's size), 1 on Low (drawn at
## 960x540 and scaled up), more when the camera zooms in.
func _window_scale() -> float:
	var vp := get_viewport()
	return _window_scale_for(vp, vp.get_camera_2d())


func _window_scale_for(vp: Viewport, camera: Camera2D) -> float:
	var k := vp.get_final_transform().get_scale().x
	if camera:
		k *= camera.zoom.x
	return clampf(k, 0.25, 8.0)


## Whether still shadows painted over [param view] for the sun leaning them
## [param lean], at [param at_scale], will do for now.
func _will_do(view: Rect2, lean: Vector2, at_scale: float, scale_now: float) -> bool:
	return view.encloses(_view) and (_lean - lean).length() <= LEAN_JUMP and at_scale == scale_now


## Starts painting the still shadows again, for the view and the sun as they
## are now, in items of their own that don't show yet.
func _start_bake(scale_now: float) -> void:
	_drop_bake()
	# whole world pixels, so the baked picture lies on the art's grid
	var grown := _view.grow(MARGIN)
	var view := Rect2(grown.position.floor(), grown.size.ceil())
	_bake_job = {"view": view, "lean": _lean, "across": _across, "at": global_position, "scale": scale_now, "changed": _dirty,
			"cells": _still_near(view), "cell": 0, "n": 0, "rested": _resting.duplicate(), "cast": _new_item(_still_painter), "foot": RID()}
	if LitSprites.active():
		_bake_job.foot = _new_item(self)
	_dirty = false


## Paints on until all of them are, and show, or the clock passes
## [param until] (usec, Time.get_ticks_usec).
func _work_bake(until: int) -> void:
	var job := _bake_job
	var cells: Array = job.cells
	var view: Rect2 = job.view
	var lean: Vector2 = job.lean
	var across: Vector2 = job.across
	var cast: RID = job.cast
	var foot: RID = job.foot
	var feet := foot.is_valid()
	var inverse := global_transform.affine_inverse()
	var near := view.grow(FOOT_MOST)
	var n: int = job.n
	while job.cell < cells.size():
		var casters: Array = cells[job.cell]
		while n < casters.size():
			# A caster freed since the last scan (forage picked up, a visitor
			# gone) is passed over.
			var caster: Variant = casters[n]
			n += 1
			if is_instance_valid(caster) and (caster as CanvasItem).is_visible_in_tree():
				_cast(cast, caster, Transform2D.IDENTITY, view, lean, across)
				if feet:
					_shade_foot(foot, caster, inverse, near)
			if n % 8 == 0 and Time.get_ticks_usec() >= until:
				job.n = n
				return
		job.cell += 1
		n = 0
	_show_bake()


## Puts the still shadows just painted in the place of the last ones: into the
## bake, laid where they lie.
func _show_bake() -> void:
	var job := _bake_job
	_bake_job = {}
	_free_items([_cast_item, _foot_item])
	_cast_item = job.cast
	_foot_item = job.foot
	for item: RID in [_cast_item, _foot_item]:
		if item.is_valid():
			RenderingServer.canvas_item_set_visible(item, true)
	# (one of them may have gone meanwhile: a typed list isn't asked for it)
	var rested: Array = job.rested
	var resting: Array[CanvasItem] = []
	for caster: Variant in _resting:
		if is_instance_valid(caster) and not rested.has(caster):
			resting.append(caster)
	_resting = resting
	_painted_lean = job.lean
	_painted_view = job.view
	_painted_at = job.at
	_bake_scale = job.scale
	var k := _bake_scale
	var size := Vector2i((_painted_view.size * k).ceil())
	if size.x > MAX_BAKE or size.y > MAX_BAKE:
		k = minf(k * MAX_BAKE / float(size.x), k * MAX_BAKE / float(size.y))
		size = Vector2i((_painted_view.size * k).ceil())
	_bake.size = size.max(Vector2i(2, 2))
	# bake pixels from the canvas's (world) coordinates
	_bake.canvas_transform = Transform2D(0.0, Vector2(k, k), 0.0, -_painted_view.position * k)
	_still_sprite.global_transform = Transform2D(0.0, Vector2(1.0 / k, 1.0 / k), 0.0, _painted_view.position)
	var world_size := Vector2(_bake.size) / k
	_still_mat.set_shader_parameter("bake_origin", _painted_view.position - region.global_position)
	_still_mat.set_shader_parameter("bake_size", world_size)
	_mover_mat.set_shader_parameter("still_origin", _painted_view.position)
	_mover_mat.set_shader_parameter("still_size", world_size)
	_bake.render_target_update_mode = SubViewport.UPDATE_ONCE


## Gives up painting them again: the last ones stay.
func _drop_bake() -> void:
	if not _bake_job.is_empty():
		_free_items([_bake_job.cast, _bake_job.foot])
		_bake_job = {}


## A canvas item to paint in, under what [param in_node] draws itself, that
## doesn't show yet.
func _new_item(in_node: CanvasItem) -> RID:
	var item := RenderingServer.canvas_item_create()
	RenderingServer.canvas_item_set_parent(item, in_node.get_canvas_item())
	RenderingServer.canvas_item_set_draw_index(item, -1)
	RenderingServer.canvas_item_set_visible(item, false)
	return item


static func _free_items(items: Array[RID]) -> void:
	for item in items:
		if item.is_valid():
			RenderingServer.free_rid(item)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_drop_bake()
		_free_items([_cast_item, _foot_item])


## Out of the tree (its region left, or laid beside one and dropped), a
## bake may never have been drawn: paint it again when it comes back, and
## only slide it along while it stays in (a seam crossing).
func _exit_tree() -> void:
	_drop_bake()
	_painted_view = Rect2()


## Moves the baked picture by [param by] (world pixels) without painting
## it again.
func _move_bake(by: Vector2) -> void:
	_painted_view.position += by
	_painted_at = global_position
	_bake.canvas_transform = Transform2D(0.0, _bake.canvas_transform.get_scale(), 0.0, _bake.canvas_transform.origin - by * _bake.canvas_transform.get_scale())
	_still_sprite.global_transform = Transform2D(0.0, _still_sprite.global_transform.get_scale(), 0.0, _painted_view.position)
	_still_mat.set_shader_parameter("bake_origin", _painted_view.position - region.global_position)
	_mover_mat.set_shader_parameter("still_origin", _painted_view.position)


## How dark the shadows are now: full in clear sunshine, faint under thin
## cloud, none when it's overcast or the sun is down (unless the moon's up).
func _strength() -> float:
	var clear := 1.0 - smoothstep(0.55, 0.95, Weather.clouds_now())
	var sun := Sun.daylight()
	if sun > 0.0:
		var height := Sun.height()
		_lean = _lean_toward(Sun.direction(), height)
		# Low sun gives long, paler shadows.
		return STRENGTH * sun * clear * lerpf(0.75, 1.0, smoothstep(4.0, 20.0, height))
	var moon := Sun.night() * Sun.moon() * clear
	if moon > 0.3:
		var mdir := Sun.moon_direction()
		_lean = _lean_toward(mdir, 40.0 * mdir.y + 8.0)
		return STRENGTH * 0.5 * smoothstep(0.3, 0.9, moon)
	return 0.0


## The shadow of a point one pixel up, for light from [param toward] at
## [param degrees] above the horizon. Also sets [member _across], the way a
## round caster's width lies on the ground (square to the shadow).
func _lean_toward(toward: Vector2, degrees: float) -> Vector2:
	var length := minf(1.0 / tan(deg_to_rad(maxf(degrees, 4.0))), MAX_LENGTH)
	var away := -toward
	var across := Vector2(-away.y, away.x)
	if across.x < 0.0:
		across = -across
	_across = Vector2(across.x, across.y * SLANT)
	return Vector2(away.x, away.y * SLANT) * length


func _scan() -> void:
	_start_scan()
	_scan_step(1 << 62)


## Where the work of a scan stands while it is spread over frames: the trees
## still to look through, and the casters still to place. A big area's scan
## was one 10-20 ms frame (more the first time, hooking up each still caster).
var _scan_job := {}
const SCAN_SLICE_USEC := 2500


func _start_scan() -> void:
	_scan_job = {"stack": [region.entities] if region.entities else [], "found": [] as Array[CanvasItem], "at": 0, "placed": {}, "phase": 0}
	_scan_job["movers"] = [] as Array[CanvasItem]
	_scan_job["still"] = [] as Array[CanvasItem]
	_scan_job["ids"] = PackedInt64Array()


## The clock a scan step may run to: slow while the player is walking about
## the area it's for or beside it, all at once the first time for the area
## the player stands in (its shadows are wanted at once).
func _scan_job_until() -> int:
	if _placed.is_empty():
		var world := get_tree().get_first_node_in_group("world")
		if world and world.get("region") == region:
			return 1 << 62
	return SpareTime.until(SCAN_SLICE_USEC)


## Works the scan until the clock passes [param until] (usec).
func _scan_step(until: int) -> void:
	var job := _scan_job
	if job.is_empty() or region == null:
		_scan_job = {}
		return
	if job.phase == 0:
		var stack: Array = job.stack
		var found: Array[CanvasItem] = job.found
		while not stack.is_empty():
			# (one freed since it was put there is passed over)
			var node: Variant = stack.pop_back()
			if not is_instance_valid(node):
				continue
			_collect_into(node, found, stack)
			if Time.get_ticks_usec() >= until and not stack.is_empty():
				return
		job.phase = 1
		_casters = found
	if job.phase == 2:
		_sort_still(job, until)
		return
	var reg_xform := region.get_global_transform()
	var reg_identity := reg_xform == Transform2D.IDENTITY
	var to_region := Transform2D.IDENTITY if reg_identity else reg_xform.affine_inverse()
	var placed: Dictionary = job.placed
	var movers: Array[CanvasItem] = job.movers
	var still: Array[CanvasItem] = job.still
	var ids: PackedInt64Array = job.ids
	var n: int = job.at
	while n < _casters.size():
		var caster := _casters[n]
		n += 1
		if not is_instance_valid(caster):
			continue
		var id := caster.get_instance_id()
		var at := caster.get_global_transform() if reg_identity else to_region * caster.get_global_transform()
		placed[id] = at
		var is_mover: bool
		if _moves_cache.has(id):
			is_mover = _moves_cache[id]
		else:
			is_mover = _moves(caster)
			_moves_cache[id] = is_mover
		if is_mover or caster.has_meta("shadow_moves") or (_placed.has(id) and _placed[id] != at):
			movers.append(caster)
		else:
			still.append(caster)
			ids.append(id)
			if not _placed.has(id):
				# a still caster for the first time: paint again when it changes
				if not caster.is_connected("visibility_changed", _changed):
					caster.connect("visibility_changed", _changed)
				if not caster.is_connected("tree_exiting", _changed):
					caster.connect("tree_exiting", _changed)
				_watch_picture(caster)
		if n % 32 == 0 and Time.get_ticks_usec() >= until:
			job.at = n
			job.ids = ids
			return
	_placed = placed
	if _upright_tex.size() > _casters.size() * 3 + 512:
		_upright_tex.clear()
		_upright_ok.clear()
		_moves_cache.clear()
	if ids == _still_ids:
		_movers = movers
		_still = still
		_scan_job = {}
		return
	# Paint the still ones again only when they've changed: one came or
	# went, or one moved (and so is a mover now). A change nothing
	# announced (a flip) shows the next time they're painted.
	job.ids = ids
	job.phase = 2
	job.at = 0
	job["grid"] = {}
	job["reach"] = 128.0
	_sort_still(job, until)


## Sorts the still casters of a scan by where they stand, until the clock passes
## [param until] (usec); then they are the ones painted.
func _sort_still(job: Dictionary, until: int) -> void:
	var still: Array[CanvasItem] = job.still
	var grid: Dictionary = job.grid
	var reach: float = job.reach
	var to_region := region.get_global_transform().affine_inverse()
	var n: int = job.at
	while n < still.size():
		var caster: Variant = still[n]
		n += 1
		if is_instance_valid(caster):
			var rect := _rect_of(caster)
			reach = maxf(reach, rect.size.y * MAX_LENGTH + rect.size.x)
			var key := _still_cell(to_region * (caster as CanvasItem).get_global_transform().origin)
			var bucket: Variant = grid.get(key)
			if bucket == null:
				grid[key] = [caster]
			else:
				(bucket as Array).append(caster)
		if n % 32 == 0 and Time.get_ticks_usec() >= until:
			job.at = n
			job.reach = reach
			return
	_scan_job = {}
	var movers: Array[CanvasItem] = job.movers
	for caster: Variant in _movers:
		if is_instance_valid(caster) and not movers.has(caster):
			_resting.append(caster)
	_movers = movers
	_still = still
	_still_ids = job.ids
	_still_grid = grid
	_still_max_reach = reach
	_dirty = true


## Tells _animated when still [param caster]'s picture next changes.
func _watch_picture(caster: CanvasItem) -> void:
	for change: StringName in [&"texture_changed", &"frame_changed"]:
		if caster.has_signal(change):
			var tell := _animated.bind(caster)
			if not caster.is_connected(change, tell):
				caster.connect(change, tell, CONNECT_ONE_SHOT)


func _changed() -> void:
	_dirty = true


## A still caster changed its picture. One that does so over and over (a flag
## waving, a sign turning) is painted every frame with the people from now on.
## A tree turning with the season, or the snow settling on it, does it once: it
## stands as still as ever, and only needs painting again. (They all counted as
## moving after that: a year on, most of a hub's trees were painted every
## frame.)
const WAVING_MSEC := 1500
const WAVES := 3
func _animated(caster: CanvasItem) -> void:
	_dirty = true
	var now := Time.get_ticks_msec()
	var last: Vector2i = caster.get_meta("shadow_waved", Vector2i(-WAVING_MSEC, 0))
	var waves := last.y + 1 if now - last.x < WAVING_MSEC else 1
	if waves < WAVES:
		caster.set_meta("shadow_waved", Vector2i(now, waves))
		# (the picture before may have had one of the two signals left)
		_watch_picture(caster)
		return
	caster.set_meta("shadow_moves", true)
	var i := _still.find(caster)
	if i >= 0:
		_still.remove_at(i)
		_movers.append(caster)
		for bucket: Array in _still_grid.values():
			bucket.erase(caster)


## People walk about (and anything animated changes shape), so their shadows
## are painted every frame.
func _moves(caster: CanvasItem) -> bool:
	if caster is AnimatedSprite2D:
		return true
	var node: Node = caster
	while node != null and node != region.entities:
		if node is CharacterBody2D or node is RigidBody2D or node is AnimatableBody2D:
			return true
		node = node.get_parent()
	return false


## One node of the walk for [method _scan_step]: the entities' children in
## order, a plain canvas item's children where it stands (as [method _collect]
## goes), a caster into [param found].
func _collect_into(node: Node, found: Array[CanvasItem], stack: Array) -> void:
	var expand := node == region.entities
	if not expand:
		if node is Sprite2D:
			var sprite := node as Sprite2D
			var tex := sprite.texture
			if tex == null:
				return
			var id := sprite.get_instance_id()
			if _upright_tex.get(id) == tex:
				if _upright_ok[id]:
					found.append(sprite)
			else:
				var ok := _is_upright(sprite)
				_upright_tex[id] = tex
				_upright_ok[id] = ok
				if ok:
					found.append(sprite)
			return
		if node is AnimatedSprite2D:
			if _is_upright(node as CanvasItem):
				found.append(node as CanvasItem)
			return
		expand = node is CanvasItem and node.get_child_count() > 0
	if expand:
		for i in range(node.get_child_count() - 1, -1, -1):
			stack.append(node.get_child(i))


## A sprite standing on its node's origin: its art sits above the origin,
## like a tree's trunk on the ground, not centred on it like a rug or puddle.
static func _is_upright(sprite: CanvasItem) -> bool:
	if sprite.material is CanvasItemMaterial and (sprite.material as CanvasItemMaterial).blend_mode == CanvasItemMaterial.BLEND_MODE_ADD:
		return false
	var rect := _rect_of(sprite)
	return rect.size.y >= MIN_HEIGHT and rect.end.y > -10.0 and rect.end.y <= 7.0


static func _rect_of(sprite: CanvasItem) -> Rect2:
	if sprite is Sprite2D:
		return (sprite as Sprite2D).get_rect()
	var anim := sprite as AnimatedSprite2D
	var tex := _frame_texture(anim)
	if tex == null:
		return Rect2()
	var size := tex.get_size()
	var pos := anim.offset - (size / 2.0 if anim.centered else Vector2.ZERO)
	return Rect2(pos, size)


static func _frame_texture(anim: AnimatedSprite2D) -> Texture2D:
	if anim.sprite_frames == null or not anim.sprite_frames.has_animation(anim.animation):
		return null
	if anim.frame >= anim.sprite_frames.get_frame_count(anim.animation):
		return null
	return anim.sprite_frames.get_frame_texture(anim.animation, anim.frame)


func _view_rect() -> Rect2:
	var vp := get_viewport()
	return _view_rect_for(vp, vp.get_camera_2d())


func _view_rect_for(vp: Viewport, camera: Camera2D) -> Rect2:
	var size := vp.get_visible_rect().size
	var center := size / 2.0
	if camera:
		size /= camera.zoom
		center = camera.get_screen_center_position()
	return Rect2(center - size / 2.0, size)


## Coarse 256px spatial grid for still casters: Vector2i -> Array[CanvasItem].
const STILL_CELL := 256.0
var _still_grid := {}
var _still_max_reach := 256.0


static func _still_cell(foot: Vector2) -> Vector2i:
	return Vector2i(floori(foot.x / STILL_CELL), floori(foot.y / STILL_CELL))


## The still casters whose shadows could reach [param view] (in the world), as
## the grid's lists of them.
func _still_near(view: Rect2) -> Array:
	if _still_grid.is_empty():
		return [_still]
	var local_view := Rect2(view.position - region.global_position, view.size).grow(_still_max_reach)
	var from := _still_cell(local_view.position)
	var to := _still_cell(local_view.end)
	var cells := []
	for cy in range(from.y, to.y + 1):
		for cx in range(from.x, to.x + 1):
			var bucket: Variant = _still_grid.get(Vector2i(cx, cy))
			if bucket != null:
				cells.append(bucket)
	return cells


## The moving casters' shadows, every frame.
func _paint() -> void:
	var item := _painter.get_canvas_item()
	var to_item := _painter.get_global_transform().affine_inverse()
	for casters: Array[CanvasItem] in [_movers, _resting]:
		for caster: Variant in casters:
			if is_instance_valid(caster) and (caster as CanvasItem).is_visible_in_tree():
				_cast(item, caster, to_item, _view, _lean, _across, true)


## The shade at a still caster's foot reaches this far to the side at most.
const FOOT_MOST := 112.0


## Contact occlusion stays at the base even as the projected shadow turns.
## Draw commands persist between bakes and move with this region at seams.
## Keep this separate from the coverage mask used by moving shadows.
## [param to_item] takes the world's coordinates to those of [param item], and
## [param near] is where it's wanted.
static func _shade_foot(item: RID, caster: CanvasItem, to_item: Transform2D, near: Rect2) -> void:
	var rect := _rect_of(caster)
	if rect.size.x < 20.0 or rect.size.y < 22.0:
		return
	var pose := caster.get_global_transform()
	if not near.has_point(pose.origin):
		return
	var xf := to_item * pose
	var center := xf * Vector2(rect.get_center().x, minf(rect.end.y, 1.0))
	var width := rect.size.x * xf.x.length()
	# The base of a tall tree occupies little of its crown width.
	var broad := smoothstep(0.52, 1.12, rect.size.x / rect.size.y)
	var radius := clampf(width * lerpf(0.24, 0.58, broad), 7.0, FOOT_MOST)
	var extent := Vector2(radius, clampf(radius * 0.42, 4.0, 14.0))
	HeadlampBeam.round_texture().draw_rect(item, Rect2(center - extent, extent * 2.0), false, Color(0.04, 0.04, 0.09, 0.38))


## Lays [param caster]'s shadow on the ground in canvas item [param item], for
## a sun leaning it [param lean] (and [param across], see _across), if any of
## it reaches [param view]. [param to_item] takes the world's coordinates to the
## item's. Still shadow coverage goes into the bake's alpha. The green channel
## marks tree crowns for filtered sunlight, leaving roofs and cars solid.
static func _cast(item: RID, caster: CanvasItem, to_item: Transform2D, view: Rect2, lean: Vector2, across: Vector2, moving := false) -> void:
	var tex: Texture2D
	var src := Rect2()
	var flip := false
	if caster is Sprite2D:
		var sprite := caster as Sprite2D
		tex = sprite.texture
		if tex == null:
			return
		var base := sprite.region_rect if sprite.region_enabled else Rect2(Vector2.ZERO, tex.get_size())
		var cell := base.size / Vector2(sprite.hframes, sprite.vframes)
		src = Rect2(base.position + cell * Vector2(sprite.frame_coords), cell)
		flip = sprite.flip_h
	else:
		var anim := caster as AnimatedSprite2D
		tex = _frame_texture(anim)
		if tex == null:
			return
		src = Rect2(Vector2.ZERO, tex.get_size())
		flip = anim.flip_h
	var rect := _rect_of(caster)
	var xform := caster.get_global_transform()
	# Skip shadows that can't reach the view.
	var reach := rect.size.y * (absf(lean.x) + absf(lean.y)) + rect.size.x
	if not view.grow(reach).has_point(xform.origin):
		return
	# Lay the sprite on the ground: a point h pixels above the feet lands
	# h * lean from them; its width runs square to the shadow if it's
	# round, east-west if it's a wide, flat-faced thing like a building.
	var feet := minf(rect.end.y - 2.0, 2.0)
	var mid := rect.get_center().x
	if rect.size.x > rect.size.y * 0.9:
		across = Vector2.RIGHT
	var lay := Transform2D(across, -lean, Vector2(mid, feet) - across * mid + lean * feet)
	if flip:
		lay = lay * Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2(2.0 * mid, 0))
	RenderingServer.canvas_item_add_set_transform(item, to_item * xform * lay)
	var ink := SHADE
	if not moving:
		ink = Color.GREEN if Wind.has_canopy(tex.resource_path) else Color.RED
	if caster is Sprite2D:
		tex.draw_rect_region(item, rect, src, ink)
	else:
		tex.draw_rect(item, rect, false, ink)


## Gives [param to] its shadows, drawn just under its Entities. Indoors there
## is no sun.
static func attach(to: Region) -> void:
	if to.indoors or to.has_node("SunShadows") or to.entities == null:
		return
	var shadows := SunShadows.new()
	shadows.region = to
	to.add_child(shadows)
	to.move_child(shadows, to.entities.get_index())
