class_name SwimSheet
extends RefCounted
## You in the river, painted from your own look (FigurePainter32) with your hat,
## boots and pack left on the sand. SwimRide draws the part of it that's out of
## the water, and the rest through it.
##
## A column for each Pose, a row for each way you can face
## (FigurePainter32.Facing's order). UNDER is seen from above, going up the
## picture: it's turned the way you're going.

enum Pose { REACH, SWEEP, TUCK, TREAD_A, TREAD_B, UNDER_A, UNDER_B }

const POSES := [["swim_reach", 0], ["swim_sweep", 0], ["swim_tuck", 0], ["tread_a", 0], ["tread_b", 0], ["walk", 1], ["walk", 2]]
const FRAME := Vector2i(FigurePainter32.FW, FigurePainter32.FH)
## Rows of a frame above the water.
const DRY := 31

## The shoulders the painter draws arms from: facing you, and from the side.
const S := Vector2(8.6, 24.6)
const SS := Vector2(16.8, 25)
## Each pose's arms: "front" is one of a pair, the other its mirror image, and
## "side" is facing left, [the near one, the far one].
const ARMS := {
	"swim_reach": {"front": [S, Vector2(9.6, 28), Vector2(13.4, 30)], "side": [[SS, Vector2(11, 28), Vector2(4.6, 29)], [SS, Vector2(10.6, 26.4), Vector2(3.4, 27.4)]]},
	"swim_sweep": {"front": [S, Vector2(4.4, 26.4), Vector2(1.8, 29)], "side": [[SS, Vector2(16.4, 29), Vector2(20.6, 30.4)], [SS, Vector2(12.4, 27.6), Vector2(8, 29.6)]]},
	"swim_tuck": {"front": [S, Vector2(6.4, 28.6), Vector2(10.6, 31)], "side": [[SS, Vector2(18.4, 28.8), Vector2(13, 30.6)], [SS, Vector2(15, 28.6), Vector2(10, 30)]]},
	"tread_a": {"front": [S, Vector2(5, 27), Vector2(2.4, 29.6)], "side": [[SS, Vector2(14.6, 28.6), Vector2(9.4, 30)], [SS, Vector2(19, 28), Vector2(22.6, 30)]]},
	"tread_b": {"front": [S, Vector2(5.6, 28), Vector2(4.6, 31)], "side": [[SS, Vector2(15.6, 29), Vector2(12, 31)], [SS, Vector2(18, 28.6), Vector2(20, 31)]]},
	# (UNDER: arms straight out ahead of the head)
	"walk": {"front": [Vector2(9.4, 24), Vector2(10.4, 14), Vector2(13.6, 5)], "side": [[SS, Vector2(12, 14), Vector2(12, 5)], [SS, Vector2(15, 14), Vector2(15, 5)]]},
}


static func paint(look: Dictionary) -> Image:
	var wet := look.duplicate()
	for on_the_sand: String in ["hat", "pack", "carry", "apron", "belt", "gloves", "sleeve"]:
		wet.erase(on_the_sand)
	wet["top_style"] = "shirt" # its sleeves are rolled
	wet["bottom_style"] = "knickers"
	wet["socks"] = look.get("skin", "e0ac7e")
	wet["shoes"] = look.get("skin", "e0ac7e")
	var arms := {}
	for pose: String in ARMS:
		var one: Array = ARMS[pose].front
		var side: Array = ARMS[pose].side
		arms[pose] = [[one, one.map(func(p: Vector2) -> Vector2: return Vector2(FigurePainter32.LAST - p.x, p.y))], side, side]
	wet["arms"] = arms
	return FigurePainter32.paint_poses(wet, POSES)


static func region(pose: Pose, facing: int) -> Rect2:
	return Rect2(Vector2(pose, facing) * Vector2(FRAME), FRAME)
