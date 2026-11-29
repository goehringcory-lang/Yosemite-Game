extends "res://tools/hubs/glen_aulin_art.gd"
## White Wolf's buildings and the trail signs of the western Tioga Road
## country, in the Tuolumne art's style (valley_art.gd ramps, upper-left
## light, dark rim), drawn at 16px scale into assets/sprites/white_wolf/;
## tools/hubs/rebuild_white_wolf.sh moves them onto the 32px grid.
##
## Drawn from the lodge's National Register nomination and photographs:
##
## - White Wolf Lodge: the Meyers' 1920s lodge, white board-and-batten with
##   dark green trim and roof, a long front porch with a slat rail looking
##   out over the meadow; the dining room inside, and the little store. Its
##   roof fell in under the snow of 1968-69 and was rebuilt as it was;
## - the four wood cabins with baths (two duplexes), white board with green
##   roofs and a porch each;
## - the canvas tent cabins (24 of them) on their platforms behind the
##   lodge (glen_aulin_art.gd's tent cabin);
## - the routed brown trail signs of the front country, and the rusty steel
##   signs of the wilderness past the trailheads.

const WW_OUT := "res://assets/sprites/white_wolf/"
## Every picture this file writes (rebuild_white_wolf.sh upgrades these).
const WW_FILES := ["lodge", "lodge_glow", "cabin", "cabin_glow", "tent_cabin_0", "tent_cabin_1", "tent_cabin_2",
	"tent_cabin_3", "sign_white_wolf", "sign_harden", "sign_lukens", "sign_ten_lakes", "sign_pass",
	"sign_yosemite_creek", "sign_campground"]

const GREEN_ROOF := ["1c2a22", "2a4030", "3a5640", "4d6e50", "658a64", "84a67c"]


func save_white_wolf() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(WW_OUT))
	var white := _ramp(["6e6a62", "8a867c", "a6a296", "c4c0b2", "dcd8ca", "eeeae0"])
	var base_timber := timber
	timber = white
	_ww_pair("lodge", building("", {"size": Vector2i(104, 50), "wall": "board", "tone": 3, "label": "WHITE WOLF LODGE",
		"seed": 1926, "roof": GREEN_ROOF, "windows": [12, 24, 36, 68, 80, 92], "chimney": 86, "porch": true, "scale": 1.25}))
	_ww_pair("cabin", building("", {"size": Vector2i(56, 38), "wall": "board", "tone": 3, "seed": 1930,
		"roof": GREEN_ROOF, "windows": [10, 46], "chimney": 12, "porch": true, "scale": 1.2}))
	timber = base_timber
	for v in 4:
		_ww_write(tent_cabin(v, false), "tent_cabin_%d" % v)
	_ww_write(steel_sign(["WHITE WOLF"], [0]), "sign_white_wolf")
	_ww_write(steel_sign(["HARDEN LAKE 2.9", "PATE VALLEY 9.5"], [-1, -1]), "sign_harden")
	_ww_write(steel_sign(["LUKENS LAKE 2.3", "TEN LAKES 9.5"], [1, 1]), "sign_lukens")
	_ww_write(steel_sign(["TEN LAKES 6.4", "GRANT LAKES"], [1, 1]), "sign_ten_lakes")
	_ww_write(steel_sign(["TEN LAKES", "GRANT LAKES 1.2"], [1, -1]), "sign_pass")
	_ww_write(steel_sign(["YOSEMITE FALLS 6.8"], [-1]), "sign_yosemite_creek")
	_ww_write(steel_sign(["CAMPGROUND"], [1]), "sign_campground")


func _ww_pair(sprite_name: String, built: Array) -> void:
	_ww_write(built[0], sprite_name)
	_ww_write(built[1], sprite_name + "_glow")


func _ww_write(im: Image, sprite_name: String) -> void:
	im.save_png(ProjectSettings.globalize_path(WW_OUT + sprite_name + ".png"))
