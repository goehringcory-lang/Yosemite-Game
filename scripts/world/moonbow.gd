class_name Moonbow
extends Node2D
## A moonbow in the spray at the foot of Lower Yosemite Fall. On a spring night
## when the moon is full, the mist catches its light and a faint white arc
## forms. Moonbows are real here and well known, but dim: the eye sees mostly
## white, not color.
##
## Place it where the fall lands (the centre of the arc). It draws a pale arc in 2px cells (the art is drawn at 2x),
## additively, and shows only while
## [method GameClock.is_moonbow_time] is true.

## Seconds the arc takes to form and to fade.
const FADE_TIME := 4.0

## Radius of the arc in world pixels.
@export var radius := 60.0

## 0 when invisible, 1 at full strength.
var level := 0.0

var _time := 0.0
var _tint: CanvasModulate
## The arc painted once, a pixel a cell (see _lay_out_arc), and the radius
## it was for.
var _arc: ImageTexture
var _cells_for := -1.0


func _ready() -> void:
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = add
	z_index = 3
	visible = false
	add_to_group("photo_subjects")


## What a camera pointed this way sees (Photos): the arc, while it shows.
func photo_subjects() -> Array:
	if level < 0.3:
		return []
	return [{"kind": "event", "id": "moonbow", "name": "The Moonbow", "at": global_position}]


func _process(delta: float) -> void:
	var active := GameClock.is_moonbow_time()
	level = move_toward(level, 1.0 if active else 0.0, delta / FADE_TIME)
	if active and level >= 0.3:
		QuestLog.mark_event("saw_moonbow", "A pale silver moonbow arches through the spray of Lower Yosemite Fall.")
	visible = active or level > 0.0
	if not visible:
		return
	_time += delta
	modulate = Color.WHITE.lerp(Color(2.4, 2.4, 2.6), _darkness())
	queue_redraw()


## Paints the arc once for [member radius], a pixel at a time. Every frame
## only its strength changes, so it is one picture drawn with a fading alpha.
func _lay_out_arc() -> void:
	_cells_for = radius
	var r := radius
	var reach := int(r) + 10
	var image := Image.create_empty(reach * 2 + 1, reach + 7, false, Image.FORMAT_RGBA8)
	for px in range(-reach, reach + 1):
		for py in range(-reach, 7):
			var dist := Vector2(px, py).length()
			var off := absf(dist - r) / 2.0
			if off > 3.5:
				continue
			var color := Color(0.96, 0.98, 1.0)
			var alpha := 0.0
			if off <= 1.0:
				alpha = 0.45
			elif off <= 2.2:
				if posmod(px + py, 2) == 0:
					continue # dithered, so the edge stays pixel art and never blurs
				alpha = 0.16
				color = Color(0.88, 0.88, 1.0) if dist < r else Color(1.0, 0.96, 0.9)
			else:
				if posmod(px + py, 4) != 0:
					continue
				alpha = 0.1
			# Brightest at the top of the arc, fading toward its feet.
			alpha *= 0.3 + 0.7 * smoothstep(4.0, -r * 0.45, float(py))
			image.set_pixel(px + reach, py + reach, Color(color, alpha))
	_arc = ImageTexture.create_from_image(image)


func _draw() -> void:
	if _cells_for != radius:
		_lay_out_arc()
	var reach := int(radius) + 10
	draw_texture(_arc, Vector2(-reach, -reach), Color(1, 1, 1, (0.82 + 0.18 * sin(_time * 1.1)) * level))
	# A pale haze where the spray hangs.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
	for i in 3:
		draw_circle(Vector2.ZERO, radius * 0.9 - i * 12.0, Color(0.9, 0.95, 1.0, 0.025 * level))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _darkness() -> float:
	if _tint == null:
		_tint = NightLight.world_tint(get_tree())
		if _tint == null:
			return 1.0
	if not _tint.visible:
		return 0.0
	var lum := (_tint.color.r + _tint.color.g + _tint.color.b) / 3.0
	return clampf((0.95 - lum) / 0.45, 0.0, 1.0)
