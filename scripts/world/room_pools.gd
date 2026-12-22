class_name RoomPools
extends Node2D
## The pools of light a room's lamps, stoves and hearths throw on the floor
## after dark: a few clean rings of warm light round each one's foot, and
## round each wall lamp on the wall behind it, so a lamplit room reads as
## islands of light in a dim room. The lamps' own lights (NightLight) shape
## the furniture near them and AirGlow blooms the flame; this is the floor.
##
## Drawn once, over the room's picture and under its furniture, and faded up
## and down with the evening (RoomLight.level), so it is off by day, outdoors
## and on Low graphics.

const WARM := Color(1.0, 0.6, 0.27)
## Added light in each ring, and how far out each reaches.
const RING := 0.085
const RINGS := [1.0, 0.76, 0.52, 0.3]
## A pool's reach against its lamp's, and how flat it lies on the floor.
const REACH := 1.15
const FLAT := 0.55
## Lights smaller than this are sparks and pilot lights, not lamps.
const MIN_RADIUS := 40.0

var region: Region
## Each pool: [center x, center y, reach], in region space, x flat on the
## floor when [member _on_wall] says so at the same index.
var _pools: Array[Vector3] = []
var _on_wall: Array[bool] = []
var _dirty := true


## Gives an indoor [param to] its lamplight, drawn just under its Entities.
static func attach(to: Region) -> void:
	if not to.indoors or to.has_node("RoomPools") or to.entities == null:
		return
	var pools := RoomPools.new()
	pools.region = to
	to.add_child(pools)
	to.move_child(pools, to.entities.get_index())


func _init() -> void:
	name = "RoomPools"
	visible = false
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = add


func _ready() -> void:
	Camp.changed.connect(_changed)
	if region and region.entities:
		region.entities.child_entered_tree.connect(_changed.unbind(1))
		region.entities.child_exiting_tree.connect(_changed.unbind(1))


func _changed() -> void:
	_dirty = true


func _process(_delta: float) -> void:
	visible = RoomLight.level > 0.01
	if not visible:
		return
	var level := RoomLight.level
	modulate = Color(level, level, level)
	if _dirty:
		_dirty = false
		_scan()
		queue_redraw()


## The pools in the room (for tests).
func pools() -> Array[Vector3]:
	if _dirty:
		_dirty = false
		_scan()
		queue_redraw()
	return _pools


func _scan() -> void:
	_pools.clear()
	_on_wall.clear()
	if region == null:
		return
	for node in region.find_children("*", "PointLight2D", true, false):
		var light := node as NightLight
		if light == null or light.is_queued_for_deletion() or light.radius < MIN_RADIUS or not RoomLight._counts(light, region):
			continue
		var at := region.to_local(light.global_position)
		var wall := light.get_parent() is RoomWindows
		if not wall:
			# at the foot of whatever holds the lamp
			var holder := light.get_parent()
			while holder != null and holder.get_parent() != region.entities and holder != region:
				holder = holder.get_parent()
			if holder is Node2D and holder != region:
				at.y = maxf(at.y, (holder as Node2D).position.y)
		_pools.append(Vector3(roundf(at.x), roundf(at.y), light.radius * REACH * (0.7 if wall else 1.0)))
		_on_wall.append(wall)


func _draw() -> void:
	for i in _pools.size():
		var pool := _pools[i]
		var squash := 1.0 if _on_wall[i] else FLAT
		for ring: float in RINGS:
			_ellipse(Vector2(pool.x, pool.y), pool.z * ring, squash)


## One flat ring, in whole-pixel rows so its edge keeps the pixel look.
func _ellipse(at: Vector2, reach: float, squash: float) -> void:
	var tall := roundi(reach * squash)
	var color := Color(WARM.r * RING, WARM.g * RING, WARM.b * RING, 1.0)
	var y := -tall
	while y < tall:
		var half := roundf(reach * sqrt(maxf(0.0, 1.0 - pow((y + 1.0) / tall, 2.0))) / 2.0) * 2.0
		if half > 0.0:
			draw_rect(Rect2(at.x - half, at.y + y, half * 2.0, 2.0), color)
		y += 2
