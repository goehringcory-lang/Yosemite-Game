extends "res://tools/hubs/lyell_art.gd"
## McGee Lake pixel art, in the Tuolumne look, for the High Sierra Camp
## loop's trail from Glen Aulin over the divide past McGee Lake, across
## Cathedral Creek and up through the red fir to May Lake:
##  - the low granite dome on McGee Lake's south shore;
##  - Tuolumne Peak (10,845 ft) on the west, a broad summit of broken granite;
##  - Mount Hoffmann (10,850 ft) at the south-west, its pale north-east cliffs
##    over May Lake;
##  - Polly Dome on the south-east, the long smooth dome over Polly Dome Lakes;
##  - the steel signs at the Murphy Creek and Ten Lakes junctions.
## Written to assets/sprites/mcgee_lake/ at 16px scale;
## tools/hubs/rebuild_wilderness.sh moves them onto the 32px grid.

const MG_OUT := "res://assets/sprites/mcgee_lake/"
## Each mass: [width, height, how far its solid base reaches back from the
## sprite's foot, in px].
const MG_PEAKS := {
	"mcgee_dome": Vector3i(200, 110, 60),
	"tuolumne_peak": Vector3i(360, 230, 80),
	"mount_hoffmann": Vector3i(420, 260, 90),
	"polly_dome": Vector3i(340, 190, 80),
}


func save_mcgee_lake() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MG_OUT))
	_mg_write(mcgee_dome(), "mcgee_dome")
	_mg_write(tuolumne_peak(), "tuolumne_peak")
	_mg_write(mount_hoffmann(), "mount_hoffmann")
	_mg_write(polly_dome(), "polly_dome")
	_mg_write(murphy_sign(), "murphy_sign")
	_mg_write(ten_lakes_sign(), "ten_lakes_sign")


func _mg_write(im: Image, sprite_name: String) -> void:
	im.save_png(ProjectSettings.globalize_path(MG_OUT + sprite_name + ".png"))


## The low dome on McGee Lake's south shore: a rounded hump of granite.
func mcgee_dome() -> Image:
	var size: Vector3i = MG_PEAKS.mcgee_dome
	var towers := [
		[140.0, 40.0, 50.0, 0.35, 0.45, 0.0, 0.7, 0.2],  # a lower shoulder east
		[90.0, 14.0, 80.0, 0.42, 0.42, 0.0, 0.6, 0.3],   # the dome
	]
	return _massif(size.x, size.y, 1961, towers, 0.0, 6, 24)


## Tuolumne Peak: a broad summit of broken granite blocks over long slopes,
## a shoulder north toward the Ten Lakes trail.
func tuolumne_peak() -> Image:
	var size: Vector3i = MG_PEAKS.tuolumne_peak
	var towers := [
		[270.0, 90.0, 100.0, 0.35, 0.45, 0.1, 1.6],          # the north shoulder
		[90.0, 70.0, 90.0, 0.35, 0.45, 0.1, 1.6],            # the south ridge
		[185.0, 14.0, 160.0, 0.45, 0.4, 0.12, 1.5, 0.12],    # the broad summit
	]
	return _massif(size.x, size.y, 1962, towers, 0.35, 6, 34)


## Mount Hoffmann: pale granite cliffs on its north-east face, a broad
## summit plateau, a lower east summit.
func mount_hoffmann() -> Image:
	var size: Vector3i = MG_PEAKS.mount_hoffmann
	var towers := [
		[90.0, 60.0, 100.0, 0.35, 0.45, 0.1, 1.6],          # the west ridge
		[310.0, 54.0, 110.0, 0.45, 0.4, 0.08, 1.7, 0.06],   # the east summit
		[200.0, 12.0, 170.0, 0.5, 0.36, 0.1, 1.6, 0.08],    # the main summit and its cliffs
	]
	return _massif(size.x, size.y, 1963, towers, 0.45, 4, 36)


## Polly Dome: a long, smooth granite dome, steeper on its north side.
func polly_dome() -> Image:
	var size: Vector3i = MG_PEAKS.polly_dome
	var towers := [
		[90.0, 70.0, 90.0, 0.35, 0.45, 0.0, 0.7, 0.2],     # its west shoulder
		[190.0, 16.0, 150.0, 0.4, 0.44, 0.0, 0.6, 0.3],    # the dome
	]
	return _massif(size.x, size.y, 1964, towers, 0.0, 10, 30)


## The steel sign at the Murphy Creek junction.
func murphy_sign() -> Image:
	return _steel([["GLEN AULIN 4.3", 3, 1], ["TENAYA LAKE 3.0", 11, 1], ["MAY LAKE 4.3", 19, -1], ["TEN LAKES 9.9", 27, -1]])


## The steel sign at the Ten Lakes junction.
func ten_lakes_sign() -> Image:
	return _steel([["TEN LAKES 9.2", 3, -1], ["MAY LAKE 3.6", 11, -1], ["GLEN AULIN 5.0", 19, 1], ["TENAYA LAKE 3.7", 27, 1]])
