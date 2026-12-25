class_name SpareTime
extends RefCounted
## How much of a frame the work that can wait may take. When an area is laid
## out beside the one you're in, there is a good deal to get ready for it, each
## a slice a frame: the woods past its edges (SeamBackdrop), its shadows
## (SunShadows), what lights and shades it (RadianceGI), where its forage grows
## (ForageSpawner) and where its people can walk (WalkGrid). They all start at
## once, and their slices together made each of those frames 10 to 15 ms longer.
## So they share [constant A_FRAME] a frame between them, and a frame that has
## heavy work in it already (see [method none]) has next to none.
##
## What shows on the screen goes first. The rest ("after") has what that left
## the frame before: it runs first in a frame, so it can't know yet how much of
## this one will be left.

## What they may all take of one frame (usec).
const A_FRAME := 4000
## Each gets on by this much a frame (usec) whatever is left, so nothing waits
## for ever.
const LEAST := 250

## No sharing out: everybody has all the time they want, and gets done the
## frame they start. For pictures that have to come out the same on every
## computer (tools/shots/renderer_tour.gd): a slice is a stretch of real time,
## so how many frames a job is spread over depends on how fast this one is, and
## so does when the people of an area set off (WalkGrid).
static var unlimited := false

static var _frame := -1
## Handed out this frame, to what goes first and to the rest, and to what
## goes first the frame before.
static var _first := 0
static var _after := 0
static var _first_before := 0
## Up to this frame there is none to hand out (see none).
static var _none_until := -1


## The clock (usec, Time.get_ticks_usec) that a slice begun now may run to:
## [param want] on from now, or as much of that as there is.
static func until(want: int, after := false) -> int:
	if unlimited:
		return 1 << 62
	var frame := Engine.get_process_frames()
	if frame != _frame:
		_first_before = _first if frame == _frame + 1 else 0
		_frame = frame
		_first = 0
		_after = 0
	var left := A_FRAME - (_first_before + _after if after else _first)
	if frame <= _none_until:
		left = 0
	var slice := mini(want, maxi(left, LEAST))
	if after:
		_after += slice
	else:
		_first += slice
	return Time.get_ticks_usec() + slice


## This frame has heavy work in it that can't be cut up (an area put in the
## world, a piece of one set up), and so have the [param more] after it.
static func none(more := 0) -> void:
	_none_until = maxi(_none_until, Engine.get_process_frames() + more)


## Has this frame heavy work in it already (see none)? What can't be cut up
## itself waits for one that hasn't.
static func busy() -> bool:
	return Engine.get_process_frames() <= _none_until
