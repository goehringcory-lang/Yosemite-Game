extends "res://tools/hubs/lyell_art.gd"
## Merced River pixel art, in the Tuolumne look, for the Merced River trail
## from Little Yosemite Valley up past Lost Valley and Bunnell Cascade to
## Echo Valley:
##  - Moraine Dome, the rounded dome on the north side of the river at the
##    head of Little Yosemite Valley;
##  - the canyon's north wall, the granite buttresses running down from
##    Clouds Rest's south side.
## Written to assets/sprites/merced_river/ at 16px scale;
## tools/hubs/rebuild_wilderness.sh moves them onto the 32px grid.

const MR_OUT := "res://assets/sprites/merced_river/"
## Each mass: [width, height, how far its solid base reaches back from the
## sprite's foot, in px].
const MR_PEAKS := {
	"moraine_dome": Vector3i(300, 160, 70),
	"canyon_wall": Vector3i(480, 200, 70),
}


func save_merced_river() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MR_OUT))
	_mr_write(moraine_dome(), "moraine_dome")
	_mr_write(canyon_wall(), "canyon_wall")
	_mr_write(lost_valley_sign(), "lost_valley_sign")


func _mr_write(im: Image, sprite_name: String) -> void:
	im.save_png(ProjectSettings.globalize_path(MR_OUT + sprite_name + ".png"))


## Moraine Dome: a broad rounded dome, glacier-polished, with a lower
## shoulder to the west.
func moraine_dome() -> Image:
	var size: Vector3i = MR_PEAKS.moraine_dome
	var towers := [
		[80.0, 70.0, 70.0, 0.35, 0.45, 0.0, 0.7, 0.2],    # the west shoulder
		[175.0, 14.0, 125.0, 0.4, 0.44, 0.0, 0.65, 0.3], # the dome
	]
	return _massif(size.x, size.y, 1971, towers, 0.0, 10, 30)


## The canyon's north wall: granite buttresses and slabs stepping up toward
## Clouds Rest, out of sight above.
func canyon_wall() -> Image:
	var size: Vector3i = MR_PEAKS.canyon_wall
	var towers := [
		[70.0, 70.0, 90.0, 0.35, 0.45, 0.1, 1.6],
		[200.0, 30.0, 120.0, 0.42, 0.42, 0.08, 1.7, 0.06],
		[330.0, 50.0, 110.0, 0.4, 0.44, 0.1, 1.6, 0.05],
		[420.0, 80.0, 80.0, 0.38, 0.45, 0.1, 1.5],
		[240.0, 90.0, 230.0, 0.35, 0.42, 0.35, 1.3, 0.04], # the wall's foot
	]
	return _massif(size.x, size.y, 1972, towers, 0.35, 6, 32)


## The steel sign by Bunnell Cascade.
func lost_valley_sign() -> Image:
	return _steel([["ECHO VALLEY 3.4", 3, 1], ["MERCED LAKE 5.9", 11, 1], ["LTL YOSEMITE 3.1", 19, -1], ["HAPPY ISLES 7.0", 27, -1]])
