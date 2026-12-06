class_name Fingerpost
extends Node2D
## A trail-junction sign beside an area's ways out: the park's one rust-steel
## trail sign (TrailSignArt), a line for each trail or road that leaves near
## it, with an arrow the way it goes. Walk up to it and the sign's plate shows
## on screen (SignPlate): each way's name, where it goes, and how far.
##
## Fingerposts.place puts them down when an area loads; nothing is saved. A
## post beside a sign that's already there (a trail or trailhead sign, a
## kiosk, an interpretive sign) draws nothing of its own and lends that sign
## its plate, so one sign stands at each spot.

## Arms, nearest first: {dir (Vector2, unit), to (region id), name, trail,
## miles, closed, drive}.
var arms: Array[Dictionary] = []
## True when the post stands in for a sign already here and draws nothing.
var borrowed := false

## The sign it stands in for, when [member borrowed] (may be gone).
var lender: Node2D
## How tall (pixels) the sign it stands in for is, when [member borrowed].
var lend_height := 32

## The most ways the sign in the world lists; the plate on screen has all.
const SHOWN := 3


func _ready() -> void:
	add_to_group("fingerposts")
	z_as_relative = true


## The words on the sign (see TrailSignArt): an arrow, the place and miles.
func sign_lines() -> PackedStringArray:
	var out := PackedStringArray()
	for arm: Dictionary in arms.slice(0, SHOWN):
		out.append(TrailSignArt.line(str(arm.name), float(arm.miles), arm.dir))
	return out


func _draw() -> void:
	if borrowed or arms.is_empty():
		return
	var tex := TrailSignArt.texture(sign_lines())
	draw_texture(tex, Vector2(-floorf(tex.get_width() / 2.0), -tex.get_height()))


## How tall the sign in the world stands, in pixels.
func sign_height() -> int:
	if borrowed:
		return lend_height
	return TrailSignArt.texture(sign_lines()).get_height() if not arms.is_empty() else 0


## The post's plate title: the first arm's place, or "Trail junction".
func title() -> String:
	return "Trail junction" if arms.size() > 1 else "Trail"
