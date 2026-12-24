class_name SwimSheet
extends RefCounted
## You in the river, painted from your own look (FigurePainter32) with your hat,
## boots and pack left on the sand. The poses are baked by
## tools/blender/raft/crew.py. SwimRide draws the part of it that's out of the
## water, and the rest through it.
##
## A column for each Pose, a row for each way you can face
## (FigurePainter32.Facing's order). UNDER is seen from above, going up the
## picture: it's turned the way you're going.

enum Pose { REACH, SWEEP, TUCK, TREAD_A, TREAD_B, UNDER_A, UNDER_B }

const KIT := "res://assets/sprites/raft/swim_kit/"
const FRAME := Vector2i(FigurePainter32.FW, FigurePainter32.FH)
## Rows of a frame above the water.
const DRY := 31


static func paint(look: Dictionary) -> Image:
	var wet := look.duplicate()
	for on_the_sand: String in ["hat", "pack", "carry", "apron", "belt", "gloves", "sleeve"]:
		wet.erase(on_the_sand)
	wet["top_style"] = "shirt" # its sleeves are rolled
	wet["bottom_style"] = "knickers"
	wet["socks"] = look.get("skin", "e0ac7e")
	wet["shoes"] = look.get("skin", "e0ac7e")
	# under water, the body is a little down the frame to leave room ahead
	return FigurePainter32.paint_posed(wet, KIT, range(Pose.size()).map(func(pose: int) -> Array:
		var by := Vector2i(0, 2 if pose >= Pose.UNDER_A else 0)
		return [pose, pose, by, by]))


static func region(pose: Pose, facing: int) -> Rect2:
	return Rect2(Vector2(pose, facing) * Vector2(FRAME), FRAME)
