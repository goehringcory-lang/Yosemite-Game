class_name Rustle
extends Node
## Ferns, bracken, shrubs and flowers sway when you brush past them, like the
## grass in Stardew Valley, with a soft rustle of leaves. The plants are the
## "Plant..." props the hub builders scatter (a body with a "Sprite" child
## whose origin is its base), so a skew bends the top and keeps the roots.
## World adds one.

## How near the player's feet must come (world pixels, across and up or down).
const REACH := Vector2(18, 12)
## Seconds a sway lasts, how far it leans (radians), and how fast it rocks.
const SWAY_TIME := 0.7
const LEAN := 0.32
const ROCKS := 3.0
## At most one rustle sound this often.
const SOUND_GAP := 0.12

## Grid cell size for spatial lookup of brushable plants (world pixels).
const GRID_CELL := 64.0

## Plant sprite -> seconds left in its sway (and which way it leans).
var _swaying: Dictionary = {}
var _debris: Node2D
var _plants: Array[Sprite2D] = []
## Vector2i cell -> Array of [Sprite2D, Vector2 local_pos] in region space.
var _plant_grid: Dictionary = {}
var _region: Node
var _sound_wait := 0.0
var _last_feet := Vector2.INF
## How often to look at everyone else's feet (seconds), and how far from the
## player they still count (world pixels).
const OTHERS_EVERY := 0.15
const OTHERS_REACH := 420.0
var _others_wait := 0.0
## Walker id -> where their feet were last look.
var _others := {}


func _ready() -> void:
	_debris = Node2D.new()
	_debris.z_index = 3
	_debris.draw.connect(_draw_debris)
	add_child(_debris)


## Two flecks shed from a disturbed crown. Local trajectories use the
## plant's current position, so they move with the world across seams.
func _draw_debris() -> void:
	if _swaying.is_empty() or not LitSprites.active():
		return
	var color := Color("94b04b")
	if GameClock.season == GameClock.Season.FALL:
		color = Color("d99438")
	elif GameClock.season == GameClock.Season.WINTER:
		color = Color("deecf4")
	for sprite: Sprite2D in _swaying:
		if not is_instance_valid(sprite) or not sprite.is_visible_in_tree():
			continue
		var sway: Dictionary = _swaying[sprite]
		var t: float = 1.0 - sway.time / SWAY_TIME
		var height := clampf(-sprite.get_rect().position.y, 6.0, 34.0)
		var base := _debris.to_local(sprite.global_position)
		for i in 2:
			var x: float = sway.dir * (5.0 + t * (9.0 + 5.0 * i)) + sin(t * 9.0 + i) * 3.0
			var y := -height * (1.0 - t * t) - (4.0 + i * 4.0) * sin(t * PI)
			var at := (base + Vector2(x, y)).round()
			var fleck: PackedStringArray = [" W#", "#= "] if sin(t * 13.0 + i) > 0.0 else ["W ", "#=", " ="]
			PixelStamp.draw(_debris, fleck, at, Color(color.r * PixelStamp.LIFT, color.g * PixelStamp.LIFT, color.b * PixelStamp.LIFT, 1.0 - smoothstep(0.6, 1.0, t)))


## The plants in the current region (for tests).
func plant_count() -> int:
	return _plants.size()


func _process(delta: float) -> void:
	var world := get_parent()
	if world == null or not "region" in world or world.player == null:
		return
	if world.region != _region:
		_region = world.region
		_collect()
	if _sound_wait > 0.0:
		_sound_wait -= delta
	if not _plant_grid.is_empty():
		var feet: Vector2 = world.player.global_position
		if feet.distance_squared_to(_last_feet) > 1.0:
			var moving_right := feet.x >= _last_feet.x if _last_feet != Vector2.INF else true
			_last_feet = feet
			_brush_near(feet, 1.0 if moving_right else -1.0, true)
		# people and animals walking by brush the plants too (quietly)
		_others_wait -= delta
		if _others_wait <= 0.0:
			_others_wait = OTHERS_EVERY
			_brush_others(feet)
	if not _swaying.is_empty():
		_debris.queue_redraw()
		for sprite: Sprite2D in _swaying.keys():
			if not is_instance_valid(sprite):
				_swaying.erase(sprite)
				continue
			var sway: Dictionary = _swaying[sprite]
			sway.time -= delta
			if sway.time <= 0.0:
				sprite.skew = 0.0
				_swaying.erase(sprite)
				continue
			var t: float = 1.0 - sway.time / SWAY_TIME
			sprite.skew = sway.dir * LEAN * sin(t * TAU * ROCKS / 2.0) * (1.0 - t) * (1.0 - t)


## Sways the plants within reach of [param feet] (world position) that
## aren't swaying already, leaning toward [param dir].
func _brush_near(feet: Vector2, dir: float, loud: bool) -> void:
	var local_feet := (_region as Node2D).to_local(feet) if _region is Node2D else feet
	var cx0 := floori((local_feet.x - REACH.x) / GRID_CELL)
	var cx1 := floori((local_feet.x + REACH.x) / GRID_CELL)
	var cy0 := floori((local_feet.y - REACH.y) / GRID_CELL)
	var cy1 := floori((local_feet.y + REACH.y) / GRID_CELL)
	for cy in range(cy0, cy1 + 1):
		for cx in range(cx0, cx1 + 1):
			var bucket: Variant = _plant_grid.get(Vector2i(cx, cy))
			if bucket == null:
				continue
			for entry: Array in bucket:
				var sprite: Sprite2D = entry[0]
				if not is_instance_valid(sprite):
					continue
				var base: Vector2 = entry[1]
				if absf(base.x - local_feet.x) <= REACH.x and absf(base.y - local_feet.y) <= REACH.y and not _swaying.has(sprite):
					# Part around the walker, even when travelling vertically.
					var dx := base.x - local_feet.x
					brush(sprite, signf(dx) if absf(dx) > 3.0 else dir, loud)


## Everyone else walking about near the player (the Footprints group: the
## people, deer and bears) brushes past plants as they go.
func _brush_others(centre: Vector2) -> void:
	var seen := {}
	for walker: Node in get_tree().get_nodes_in_group(Footprints.GROUP):
		var body := walker as Node2D
		if body == null or not body.is_visible_in_tree() or Region.staged(body):
			continue
		var at := body.global_position
		if at.distance_squared_to(centre) > OTHERS_REACH * OTHERS_REACH:
			continue
		var id := body.get_instance_id()
		seen[id] = true
		var last: Vector2 = _others.get(id, at)
		_others[id] = at
		if at.distance_squared_to(last) > 1.0 and at.distance_squared_to(last) < 900.0:
			_brush_near(at, 1.0 if at.x >= last.x else -1.0, false)
	for id: int in _others.keys():
		if not seen.has(id):
			_others.erase(id)


## Sets [param sprite] swaying, leaning toward [param direction] (+1 right),
## with a rustle if [param loud].
func brush(sprite: Sprite2D, direction := 1.0, loud := true) -> void:
	_swaying[sprite] = {"time": SWAY_TIME, "dir": direction}
	if loud and _sound_wait <= 0.0:
		_sound_wait = SOUND_GAP
		Sound.play("rustle", -6.0, 0.15)


## True while [param sprite] is swaying (for tests).
func is_swaying(sprite: Sprite2D) -> bool:
	return _swaying.has(sprite)


func _collect() -> void:
	_plants.clear()
	_plant_grid.clear()
	_last_feet = Vector2.INF
	_others.clear()
	# Stand anything still swaying up straight, or it stays leaning where you
	# left it (beside you across a seam, or when you come back).
	for sprite in _swaying:
		if is_instance_valid(sprite):
			sprite.skew = 0.0
	_swaying.clear()
	_debris.queue_redraw()
	if _region == null or not "entities" in _region or _region.entities == null:
		return
	var reg_2d := _region as Node2D
	for child in _region.entities.get_children():
		if child.name.begins_with("Plant"):
			var sprite := child.get_node_or_null("Sprite") as Sprite2D
			if sprite:
				_plants.append(sprite)
				var lp := reg_2d.to_local(sprite.global_position) if reg_2d else sprite.global_position
				var key := Vector2i(floori(lp.x / GRID_CELL), floori(lp.y / GRID_CELL))
				var bucket: Variant = _plant_grid.get(key)
				if bucket == null:
					_plant_grid[key] = [[sprite, lp]]
				else:
					(bucket as Array).append([sprite, lp])
