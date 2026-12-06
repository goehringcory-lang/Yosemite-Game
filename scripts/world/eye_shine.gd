class_name EyeShine
extends Node2D
## Eyeshine: after dark, a wandering animal's eyes catch your headlamp and
## shine back at you, two points of green or gold out in the black (or one,
## side on), long before you can make out the animal. It's real: deer,
## foxes, coyotes, cats and bears have a mirror behind the retina (the
## tapetum lucidum) that throws light back through it a second time, and
## naturalists use the colour to tell who's out there. Owls have none.
##
## A Wanderer adds one to itself (its eye_color). The eyes are found on the
## frame it last drew, by the eye colour every animal painter uses, so it
## needs no list of where each one's eyes are. Drawn added on, bright
## enough to come through the night tint; works on both renderers.

## How far off a headlamp catches eyes, in world pixels.
const RANGE := 300.0
## Over this last stretch of RANGE the shine fades out.
const FADE := 90.0
## Closer than this (pixels) the spill round your feet catches their eyes
## whichever way the beam points.
const NEAR_GLINT := 48.0
## The painters' eye colour (EYE in tools/npcgen), matched loosely.
const EYE_MAX := Color(0.07, 0.06, 0.05)
## How bright it draws; the night tint (DayNight) multiplies it down.
const BOOST := 4.0

## "<texture id>:<cell>" -> the eye pixels of that cell.
static var _eyes := {}
## Texture -> its Image, read once.
static var _images := {}

var _level := 0.0
var _player: Node2D


func _ready() -> void:
	name = "EyeShine"
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = add


## The eye pixels in [param src] of [param sheet], from the cell's top left.
static func eyes_in(sheet: Texture2D, src: Rect2) -> PackedVector2Array:
	var key := "%d:%s" % [sheet.get_rid().get_id(), src]
	if _eyes.has(key):
		return _eyes[key]
	if not _images.has(sheet):
		_images[sheet] = sheet.get_image()
	var image: Image = _images[sheet]
	var found := PackedVector2Array()
	if image:
		var box := Rect2i(src).intersection(Rect2i(Vector2i.ZERO, image.get_size()))
		for y in range(box.position.y, box.end.y):
			for x in range(box.position.x, box.end.x):
				var c := image.get_pixel(x, y)
				if c.a > 0.5 and c.r <= EYE_MAX.r and c.g <= EYE_MAX.g and c.b <= EYE_MAX.b:
					found.append(Vector2(x, y) - src.position)
	_eyes[key] = found
	return found


func _find_player() -> Node2D:
	if _player and is_instance_valid(_player):
		return _player
	var world := get_tree().get_first_node_in_group("world") if is_inside_tree() else null
	_player = world.get("player") if world else null
	return _player


## How strongly the eyes shine now (0 to 1): the headlamp's on, it's in
## range, and the animal is looking your way (face on, or side on with its
## eye on your side).
func strength() -> float:
	var animal := get_parent() as Wanderer
	var player := _find_player()
	if animal == null or player == null or animal.shown_sheet == null or not player.has_method("headlamp_level"):
		return 0.0
	var lamp: float = player.headlamp_level()
	if lamp <= 0.0:
		return 0.0
	var gap := player.global_position - animal.global_position
	var far := gap.length()
	if far > RANGE:
		return 0.0
	# the beam has to be pointing their way (a soft cone; close by, the
	# spill round your feet still catches them)
	var aim := 1.0
	if far > NEAR_GLINT and player.has_method("headlamp_dir"):
		var dot: float = player.headlamp_dir().dot(-gap / far)
		aim = clampf((dot - 0.2) / 0.3, 0.0, 1.0)
		if aim <= 0.0:
			return 0.0
	var eyes := eyes_in(animal.shown_sheet, animal.shown_src)
	if eyes.is_empty():
		return 0.0
	var toward := 1 if gap.x >= 0.0 else -1
	if eyes.size() < 2 and toward != animal.shown_dir and absf(gap.x) > 12.0:
		return 0.0
	return lamp * aim * clampf((RANGE - far) / FADE, 0.0, 1.0)


func _process(delta: float) -> void:
	var want := strength()
	var was := _level
	_level = move_toward(_level, want, delta * 3.0)
	if _level != was or (_level > 0.0 and want > 0.0):
		queue_redraw()


func _draw() -> void:
	if _level <= 0.01:
		return
	var animal := get_parent() as Wanderer
	if animal == null or animal.shown_sheet == null:
		return
	var color := animal.eye_color
	for e in eyes_in(animal.shown_sheet, animal.shown_src):
		var at := animal.shown_origin + Vector2(animal.shown_dir * (animal.shown_corner.x + e.x + 0.5), animal.shown_corner.y + e.y + 0.5)
		at = at.floor()
		# a hard bright point, and a little bloom of the same colour round it
		var c := Color(color.r * BOOST, color.g * BOOST, color.b * BOOST)
		draw_rect(Rect2(at + Vector2(-2, -1), Vector2(5, 3)), Color(c, 0.12 * _level))
		draw_rect(Rect2(at + Vector2(-1, -2), Vector2(3, 5)), Color(c, 0.12 * _level))
		draw_rect(Rect2(at + Vector2(-1, -1), Vector2(3, 3)), Color(c, 0.3 * _level))
		draw_rect(Rect2(at, Vector2(1, 1)), Color(c * 2.0, _level))
