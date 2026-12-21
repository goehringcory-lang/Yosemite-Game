class_name Wanderer
extends Node2D
## One big animal out wandering (Wanderers looks after them, Bear and
## MuleDeer draw them): it ambles along, stops to nose at the ground or
## graze, looks up when you come close and then goes on its way, away from
## you. Its young, or the rest of its little herd, keep behind the leader. It
## stands in the region's Entities, so it goes behind trees and people like
## anyone else.

## "wander", "forage" (head down), "watch" (looking at you), "leave".
var state := "wander"
## What it's doing while "forage": "feed", "drink" (at the water's edge) or
## "rest" (lying down).
var act := "feed"
## Its row on the sprite sheet.
var coat := 0
## A cub or a fawn.
var young := false
## The one it follows (a mother, or the head of a little herd).
var leader: Wanderer
## Its place behind the leader: 0 nearest, then 1, and so on.
var place := 0
var heading := Vector2.RIGHT
## Where it's walking to while it wanders: the far side of the view.
var target := Vector2.ZERO
var speed := 0.0
## How fast it is really going: eases up to and down from [member speed], so
## it never starts, stops or bolts at once.
var pace := 0.0
## The way it is really going: turns toward [member heading] at a rate.
var move_dir := Vector2.RIGHT
## Set when its wander is up: it slows to a stop before it puts its head down.
var halting := false
var facing := 1
## Seconds left in this state.
var timer := 0.0
## Seconds it has been about, and seconds of walking (for the steps).
var age := 0.0
var steps := 0.0
## Pixels it has walked or run (stride_frame).
var travelled := 0.0
## Set once it has seen you, so it only stops to look the once.
var noticed := false
## The colour its eyes throw back a headlamp's beam after dark (EyeShine):
## the mirror behind the retina most night hunters and grazers have. Clear
## (alpha 0) for none.
var eye_color := Color(0.9, 1.0, 0.75)
## What it drew last (for EyeShine to find its eyes): the sheet, the cell,
## where it was drawn from, where the cell's top left corner was before it
## was mirrored, and which way it faced.
var shown_sheet: Texture2D
var shown_src := Rect2()
var shown_origin := Vector2.ZERO
var shown_corner := Vector2.ZERO
var shown_dir := 1


func _init() -> void:
	add_to_group(Footprints.GROUP)


func _ready() -> void:
	if eye_color.a > 0.0:
		add_child(EyeShine.new())


## Which of [param frames] a walk, trot or gallop cycle is on, for a gait
## that covers [param stride] pixels a cycle: it goes by the ground covered,
## not by the clock, so a planted foot stays where it was put.
func stride_frame(stride: float, frames: int) -> int:
	return int(travelled / stride * frames) % frames


## True while it's lying down.
func resting() -> bool:
	return state == "forage" and act == "rest"


## True while its head is down at the water.
func drinking() -> bool:
	return state == "forage" and act == "drink"


## The WildlifeSheet frame for lying down or drinking; -1 if it's doing
## neither.
func idle_frame() -> int:
	if resting():
		return WildlifeSheet.REST
	if drinking():
		return WildlifeSheet.DRINK
	return -1


## A soft oval shadow on the ground under it, [param w] wide.
func draw_shadow(w: float) -> void:
	GroundShadow.oval(self, Vector2.ZERO, w)


## Draws [param src] from [param sheet] with its feet on its position (or
## [param lift] above it), mirrored when facing left.
func draw_frame(sheet: Texture2D, src: Rect2, lift := 0.0) -> void:
	draw_set_transform(Vector2(0, -lift).round(), 0.0, Vector2(facing, 1))
	draw_texture_rect_region(sheet, Rect2(-src.size.x / 2.0, -src.size.y + 1, src.size.x, src.size.y), src)
	draw_set_transform(Vector2.ZERO)
	_remember(sheet, src, Vector2(0, -lift).round(), Vector2(-src.size.x / 2.0, -src.size.y + 1), facing)


## Draws frame [param frame] of [param id] off WildlifeSheet with its feet
## on its position ([param lift] above it, [param dx] to the side), facing
## the way it faces, or away when [param turned].
func draw_sheet_frame(id: String, frame: int, lift := 0.0, dx := 0.0, turned := false) -> void:
	var dir := -facing if turned else facing
	var at := Vector2(dx, -lift).round()
	WildlifeSheet.draw(self, id, frame, at, dir)
	_remember(WildlifeSheet.sheet(), WildlifeSheet.region(id, frame), at,
		Vector2(-WildlifeSheet.CELL.x / 2.0, -WildlifeSheet.CELL.y + WildlifeSheet.FEET + 1.0), dir)


## The frame for getting about, off WildlifeSheet: its walk or trot, or its
## gallop once it's going faster than [param gallop_speed].
func travel_frame(stride: float, gallop_stride: float, gallop_speed: float) -> int:
	if pace > gallop_speed:
		return WildlifeSheet.GALLOP + stride_frame(gallop_stride, WildlifeSheet.GALLOP_FRAMES)
	return WildlifeSheet.CYCLE + stride_frame(stride, WildlifeSheet.WALK_FRAMES)


func _remember(sheet: Texture2D, src: Rect2, origin: Vector2, corner: Vector2, dir: int) -> void:
	if sheet != shown_sheet and not has_meta("lit"):
		# shaded by the sun like the scenery round it (lit_drawn.gdshader)
		set_meta("lit", true)
		var lit := LitSprites.drawn_material(sheet.resource_path)
		if lit:
			material = lit
			light_mask |= LitSprites.LIT_LAYER
	if shown_src != src or shown_origin != origin or shown_dir != dir:
		shown_sheet = sheet
		shown_src = src
		shown_origin = origin
		shown_corner = corner
		shown_dir = dir
		var shine := get_node_or_null("EyeShine")
		if shine:
			shine.queue_redraw()
