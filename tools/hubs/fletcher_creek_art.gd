extends "res://tools/hubs/lyell_art.gd"
## Fletcher Creek pixel art, in the Tuolumne look: the granite dome Fletcher
## Creek slides past on its way down from Vogelsang, and the steel signs at
## the Emeric Lake and Lewis Creek junctions.
## Written to assets/sprites/fletcher_creek/ at 16px scale;
## tools/hubs/rebuild_wilderness.sh moves them onto the 32px grid.

const FC_OUT := "res://assets/sprites/fletcher_creek/"
## Each mass: [width, height, how far its solid base reaches back from the
## sprite's foot, in px].
const FC_PEAKS := {
	"fletcher_dome": Vector3i(320, 190, 80),
}


func save_fletcher_creek() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FC_OUT))
	_fc_write(fletcher_dome(), "fletcher_dome")
	_fc_write(emeric_sign(), "emeric_sign")
	_fc_write(lewis_sign(), "lewis_sign")


func _fc_write(im: Image, sprite_name: String) -> void:
	im.save_png(ProjectSettings.globalize_path(FC_OUT + sprite_name + ".png"))


## The dome above Fletcher Creek's slides: a smooth, rounded granite dome,
## exfoliating in sheets, a little steeper on its creek side.
func fletcher_dome() -> Image:
	var size: Vector3i = FC_PEAKS.fletcher_dome
	var towers := [
		[150.0, 16.0, 150.0, 0.4, 0.45, 0.5, 2.2, 0.3],  # the dome
		[250.0, 90.0, 70.0, 0.35, 0.45, 0.5, 1.8, 0.25], # a lower shoulder east
	]
	return _massif(size.x, size.y, 1916, towers, 0.1, 8, 30)


## The steel sign where the Emeric Lake spur leaves Fletcher Creek.
func emeric_sign() -> Image:
	return _steel([["VOGELSANG 2.6", 3, 1], ["EMERIC LAKE 1", 11, -1], ["MERCED LAKE 5", 19, -1]])


## The steel sign where the Fletcher Creek and Lewis Creek trails meet.
func lewis_sign() -> Image:
	return _steel([["MERCED LAKE 1.2", 3, -1], ["VOGELSANG 6.4", 11, -1], ["LEWIS CREEK", 19, 1], ["VOGELSANG PASS 5.5", 27, 1]])
