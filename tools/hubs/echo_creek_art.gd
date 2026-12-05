extends "res://tools/hubs/lyell_art.gd"
## Echo Creek pixel art, in the Tuolumne look, for the Merced Lake trail
## from Sunrise High Sierra Camp down Echo Creek to Echo Valley:
##  - the south end of Matthes Crest, the serrated fin between the Cathedral
##    Fork and the main fork of Echo Creek;
##  - an unnamed granite dome on the north wall of the Merced below Echo
##    Valley (the sprite keeps its old sugarloaf_dome name; the real Sugarloaf
##    Dome is two miles further down, over Little Yosemite Valley's head);
##  - Bunnell Point, the bald granite prow on the south side of the Merced;
##  - the Clark Range across the canyon to the south: Mount Clark's spire,
##    Gray Peak and Red Peak;
##  - the steel signs at Echo Valley and the high-trail fork.
## Written to assets/sprites/echo_creek/ at 16px scale;
## tools/hubs/rebuild_wilderness.sh moves them onto the 32px grid.

const EC_OUT := "res://assets/sprites/echo_creek/"
## Each mass: [width, height, how far its solid base reaches back from the
## sprite's foot, in px].
const EC_PEAKS := {
	"matthes_south": Vector3i(300, 170, 50),
	"sugarloaf_dome": Vector3i(260, 170, 70),
	"bunnell_point": Vector3i(340, 210, 80),
	"clark_range": Vector3i(520, 240, 60),
}


func save_echo_creek() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(EC_OUT))
	_ec_write(matthes_south(), "matthes_south")
	_ec_write(sugarloaf_dome(), "sugarloaf_dome")
	_ec_write(bunnell_point(), "bunnell_point")
	_ec_write(clark_range(), "clark_range")
	_ec_write(echo_valley_sign(), "echo_valley_sign")
	_ec_write(high_trail_sign(), "high_trail_sign")


func _ec_write(im: Image, sprite_name: String) -> void:
	im.save_png(ProjectSettings.globalize_path(EC_OUT + sprite_name + ".png"))


## Matthes Crest's south end: the knife-edge fin dying out in a few last
## serrations, highest at the north (left) end.
func matthes_south() -> Image:
	var size: Vector3i = EC_PEAKS.matthes_south
	var towers := [
		[50.0, 16.0, 48.0, 0.52, 0.34, 0.05, 1.3, 0.03],   # the last high tooth
		[94.0, 44.0, 30.0, 0.42, 0.42, 0.05, 1.2, 0.03],
		[130.0, 30.0, 40.0, 0.42, 0.42, 0.05, 1.3, 0.03],  # a notch, then another
		[188.0, 58.0, 36.0, 0.38, 0.46, 0.06, 1.2, 0.04],
		[236.0, 82.0, 30.0, 0.36, 0.46, 0.08, 1.2, 0.05],  # the fin dying out south
		[96.0, 62.0, 96.0, 0.35, 0.4, 0.3, 1.3, 0.04],    # the fin's wall, over the teeth's feet,
		[206.0, 92.0, 90.0, 0.35, 0.42, 0.3, 1.3, 0.04],  # stepping down south
	]
	return _massif(size.x, size.y, 1951, towers, 0.3, 8, 30)


## A smooth, rounded loaf of granite above the river (sugarloaf_dome.png).
func sugarloaf_dome() -> Image:
	var size: Vector3i = EC_PEAKS.sugarloaf_dome
	var towers := [
		[120.0, 20.0, 120.0, 0.4, 0.45, 0.5, 2.3, 0.35], # the dome
		[205.0, 95.0, 55.0, 0.35, 0.45, 0.5, 1.8, 0.25], # a lower shoulder east
	]
	return _massif(size.x, size.y, 1952, towers, 0.0, 10, 30)


## Bunnell Point: a bald granite prow, its steep face to the north over
## the river, a long smooth back to the south.
func bunnell_point() -> Image:
	var size: Vector3i = EC_PEAKS.bunnell_point
	var towers := [
		[60.0, 100.0, 70.0, 0.3, 0.45, 0.15, 1.5],        # the west buttress
		[260.0, 70.0, 90.0, 0.35, 0.45, 0.2, 1.6, 0.2],   # its back
		[150.0, 14.0, 140.0, 0.55, 0.32, 0.3, 1.3, 0.22], # the prow
	]
	return _massif(size.x, size.y, 1953, towers, 0.0, 8, 34)


## The Clark Range far across the canyon: Mount Clark's sharp spire on the
## west, Gray Peak and Red Peak along the crest east of it.
func clark_range() -> Image:
	var size: Vector3i = EC_PEAKS.clark_range
	var towers := [
		[210.0, 100.0, 130.0, 0.38, 0.42, 0.1, 1.6],        # the saddle
		[60.0, 82.0, 76.0, 0.35, 0.45, 0.1, 1.6],           # Mount Clark's west shoulder
		[380.0, 74.0, 84.0, 0.4, 0.44, 0.08, 1.6],
		[300.0, 40.0, 140.0, 0.42, 0.46, 0.05, 1.8, 0.06],  # Gray Peak
		[442.0, 52.0, 110.0, 0.44, 0.4, 0.05, 1.8, 0.06],   # Red Peak
		[118.0, 8.0, 92.0, 0.56, 0.3, 0.03, 2.1, 0.03],     # Mount Clark, its spire leaning east
	]
	return _massif(size.x, size.y, 1954, towers, 0.55, 0, 24)


## The steel sign at the Echo Valley junction.
func echo_valley_sign() -> Image:
	return _steel([["MERCED LAKE 2.5", 3, 1], ["LTL YOSEMITE 6.5", 11, -1], ["SUNRISE HSC 7.5", 19, -1], ["TUOLUMNE 15.5", 27, -1]])


## The steel sign where the high trail leaves Echo Creek for Sunrise Creek.
func high_trail_sign() -> Image:
	return _steel([["ECHO VALLEY 0.8", 3, 1], ["SUNRISE HSC 6.7", 11, -1], ["JOHN MUIR TRAIL 3", 19, -1], ["LTL YOSEMITE 5", 27, -1]])
