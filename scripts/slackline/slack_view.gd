class_name SlackView
extends RefCounted
## Where things on and around a slackline land on the screen. You watch the
## walk from behind the walker, a little to their right at first, looking down
## the line at the far tree, so tipping left or right is tipping left or right
## on the screen and the tree grows as you get there.
##
## Everything is in metres: [code]x[/code] to the right of the line, [code]h
## [/code] above the line at rest where the walker stands, and [code]z[/code]
## ahead of the camera. [method at] gives menu units (480 x 270), and one metre
## at the walker is [method walker_scale] of them.

## Menu units a metre covers one metre from the camera.
const F := 175.0
## The row of the horizon.
const HORIZON := 152.0
const MIDDLE := 240.0
## The camera: metres behind the walker, above the line, and to the right of
## it at the start and at the end.
const BACK := 4.5
const EYE := 1.33
const SIDE_FROM := 1.25
const SIDE_TO := 0.35
## The walk stops this far short of the far tree's bark.
const TREE_GAP := 0.5
## Nothing nearer the camera than this is drawn.
const NEAR := 0.7
## Figure pixels (SlackPose) to a metre: a standing person is 40 tall.
const BODY := 23.5

var meters := 20.0
## The line's height off the ground at the trees, and its dip in the middle.
var up := 1.0
var sag := 0.25
var progress := 0.0
## 1, or more when the camera leans in.
var zoom := 1.0


func set_line(line: Dictionary) -> void:
	meters = float(line.meters)
	up = float(line.up)
	sag = float(line.sag)


## Metres from the camera to the walker.
func walker_z() -> float:
	return BACK / zoom


func side() -> float:
	return lerpf(SIDE_FROM, SIDE_TO, smoothstep(0.0, 1.0, progress))


func at(x: float, h: float, z: float) -> Vector2:
	var middle := MIDDLE + F / walker_z() * side()
	return Vector2(middle + F * (x - side()) / z, HORIZON + F * (EYE - h) / z)


## Menu units to a metre, [param z] metres off.
func scale_at(z: float) -> float:
	return F / maxf(z, 0.01)


func walker_scale() -> float:
	return scale_at(walker_z())


## How far the camera is from a thing [param along] metres from the first tree.
func z_of(along: float) -> float:
	return walker_z() + along - progress * meters


func tree_z() -> float:
	return z_of(meters + TREE_GAP)


## How far the line hangs below the trees' anchors under the walker.
func belly() -> float:
	return sag * 4.0 * progress * (1.0 - progress)


## The ground's height (below the line, so negative).
func ground() -> float:
	return belly() - up


## The line's height [param z] metres off, hanging in a V from the walker.
func line_h(z: float) -> float:
	var ahead := z - walker_z()
	var far := maxf(meters - progress * meters + TREE_GAP, 0.01) if ahead > 0.0 else maxf(progress * meters, 0.6)
	return belly() * clampf(absf(ahead) / far, 0.0, 1.0)
