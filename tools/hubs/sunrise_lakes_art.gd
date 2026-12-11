extends "res://tools/hubs/lyell_art.gd"
## Sunrise Lakes pixel art, in the Tuolumne look (the granite massifs of
## vogelsang_art.gd, the steel signs of lyell_art.gd), for the Sunrise Lakes
## Trail from the Clouds Rest junction to Sunrise High Sierra Camp:
##  - Sunrise Mountain (about 9,970 ft), the broad granite summit over the
##    lakes' north slopes;
##  - the granite cliffs south-east of the first lake;
##  - the steel trail sign on the saddle above the junction.
## Written to assets/sprites/sunrise_lakes/ at 16px scale;
## tools/hubs/rebuild_wilderness.sh moves them onto the 32px grid.

const SL_OUT := "res://assets/sprites/sunrise_lakes/"
## Each mass: [width, height, how far its solid base reaches back from the
## sprite's foot, in px] (the builder lays CLIFF under them).
const SL_PEAKS := {
	"sunrise_mountain": Vector3i(520, 210, 80),
	"lake_cliffs": Vector3i(260, 120, 50),
}


func save_sunrise_lakes() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SL_OUT))
	_sl_write(sunrise_mountain(), "sunrise_mountain")
	_sl_write(lake_cliffs(), "lake_cliffs")
	_sl_write(saddle_sign(), "saddle_sign")


func _sl_write(im: Image, sprite_name: String) -> void:
	im.save_png(ProjectSettings.globalize_path(SL_OUT + sprite_name + ".png"))


## Sunrise Mountain: a broad, rounded granite summit with long, gentle
## shoulders, more a big dome than a peak, a lower knob to the west.
func sunrise_mountain() -> Image:
	var size: Vector3i = SL_PEAKS.sunrise_mountain
	var towers := [
		[120.0, 80.0, 110.0, 0.35, 0.45, 0.05, 1.8, 0.2],   # the west knob
		[290.0, 16.0, 190.0, 0.4, 0.44, 0.05, 1.7, 0.28],  # the summit dome
		[430.0, 70.0, 100.0, 0.35, 0.45, 0.05, 1.8, 0.2],  # the east shoulder
		[270.0, 100.0, 250.0, 0.35, 0.42, 0.4, 1.3, 0.04], # the foot, over the others' feet
	]
	return _massif(size.x, size.y, 1981, towers, 0.15, 8, 34)


## The granite cliffs over the first lake: a short, steep step of rock.
func lake_cliffs() -> Image:
	var size: Vector3i = SL_PEAKS.lake_cliffs
	var towers := [
		[80.0, 30.0, 70.0, 0.4, 0.42, 0.06, 1.6, 0.08],
		[170.0, 18.0, 80.0, 0.42, 0.42, 0.06, 1.7, 0.08],
		[130.0, 60.0, 125.0, 0.35, 0.42, 0.45, 1.2, 0.04],
	]
	return _massif(size.x, size.y, 1982, towers, 0.0, 4, 28)


## The steel sign on the saddle above the Clouds Rest junction.
func saddle_sign() -> Image:
	return _steel([["SUNRISE LAKES TR", 3, 1], ["SUNRISE HSC 2.5", 11, 1], ["CLOUDS REST 2.4", 19, -1], ["TENAYA LAKE 2.6", 27, -1]])
