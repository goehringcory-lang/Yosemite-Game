class_name PlayerSkis
extends Node2D
## The cross-country skis on your feet (SkiTouring): on by themselves wherever
## the snow lies up high and you have them with you, off at a door or down in
## the Valley. You walk and use things as ever, a good deal faster, and run on
## a little when you let go.
##
## This node draws the skis under the figure; the poles go over it (Poles).

## How much faster than on foot, and the seconds it takes to run to a stop.
const FASTER := 1.35
const STOP_TIME := 0.38
## A ski's length side on, and the length of it you see end on.
const LONG := 38
const LONG_END_ON := 26
## How far the skis slide past each other in a stride.
const SLIDE := 6.0
const EDGE := Color("4a1f1c")
const TOP := Color("c8402a")
const SHINE := Color("ee8a68")
const POLE := Color("3a3f4a")
const BASKET := Color("22242c")

var player: Player
var on := false

var _poles: Poles
var _shown: Array = []


## The poles, drawn over you.
class Poles extends Node2D:
	var skis: PlayerSkis

	func _draw() -> void:
		skis.draw_poles(self)


func _init(whose: Player) -> void:
	player = whose
	name = "Skis"
	show_behind_parent = true


func _ready() -> void:
	visible = false
	# (the player's child, not this one's, which draws behind the figure)
	_poles = Poles.new()
	_poles.name = "SkiPoles"
	_poles.skis = self
	_poles.visible = false
	player.add_child.call_deferred(_poles)


func speed_factor() -> float:
	return FASTER if on and Rescues.current_stage() != "carry" else 1.0


func stop_time() -> float:
	return STOP_TIME if on else Player.STOP_RAMP


## Whether they belong on your feet right now.
func _wanted() -> bool:
	if player.ride != null or player._asleep or player._sitting:
		return false
	var world := get_tree().get_first_node_in_group("world")
	return world != null and "region" in world and SkiTouring.worn_in(world.region)


func _physics_process(_delta: float) -> void:
	on = _wanted()
	if visible != on:
		visible = on
		_poles.visible = on


func _process(_delta: float) -> void:
	if not on:
		return
	var now := [player._shown_facing, roundi(_slide()), roundi(_plant())]
	if now != _shown:
		_shown = now
		queue_redraw()
		_poles.queue_redraw()


## How far the left ski is ahead of the right, in pixels.
func _slide() -> float:
	return sin(player._stride * PI / 2.0) * SLIDE if player._stride > 0.0 else 0.0


## Where the poles are in their swing (-1 to 1).
func _plant() -> float:
	return cos(player._stride * PI / 2.0) * 5.0 if player._stride > 0.0 else 0.0


func _draw() -> void:
	var way := player._shown_facing
	var slide := roundf(_slide())
	if way.x != 0:
		_side_on(Vector2(-slide * way.x, -5), way.x)
		_side_on(Vector2(slide * way.x, 0), way.x)
	else:
		_end_on(Vector2(-5, slide), way.y)
		_end_on(Vector2(5, -slide), way.y)


## A ski seen from the side, its tip turned up toward [param to].
func _side_on(at: Vector2, to: int) -> void:
	var back := -LONG / 2 + 3
	for part: Array in [[back, 0, LONG - 4, 2, EDGE], [back, -1, LONG - 4, 1, TOP], [back + 6, -1, 8, 1, SHINE],
			[back + LONG - 4, -2, 3, 2, TOP], [back + LONG - 4, 0, 2, 1, EDGE], [back + LONG - 2, -4, 2, 2, TOP]]:
		var r := Rect2(part[0], part[1], part[2], part[3])
		if to < 0:
			r.position.x = -r.position.x - r.size.x
		draw_rect(Rect2(at + r.position, r.size), part[4])


## A ski seen end on, running away from you or toward you ([param to]).
func _end_on(at: Vector2, to: int) -> void:
	var half := LONG_END_ON / 2
	draw_rect(Rect2(at + Vector2(-2, -half), Vector2(4, LONG_END_ON)), EDGE)
	draw_rect(Rect2(at + Vector2(-1, -half), Vector2(2, LONG_END_ON)), TOP)
	draw_rect(Rect2(at + Vector2(-1, -half + 4), Vector2(1, 6)), SHINE)
	var tip := half if to > 0 else -half - 2
	draw_rect(Rect2(at + Vector2(-1, tip), Vector2(2, 2)), TOP)


func draw_poles(ci: CanvasItem) -> void:
	var way := player._shown_facing
	var plant := roundf(_plant())
	if way.x != 0:
		_pole(ci, Vector2(3 * way.x, -17), Vector2((-7 + plant) * way.x, 1))
	else:
		_pole(ci, Vector2(-11, -17), Vector2(-14, plant))
		_pole(ci, Vector2(10, -17), Vector2(13, -plant))


## A pole from the hand to the snow, a pixel wide, with its basket.
func _pole(ci: CanvasItem, hand: Vector2, foot: Vector2) -> void:
	var rows := int(foot.y - hand.y)
	for i in rows:
		var x := roundf(lerpf(hand.x, foot.x, float(i) / rows))
		ci.draw_rect(Rect2(x, hand.y + i, 1, 1), POLE)
	ci.draw_rect(Rect2(foot.x - 1, foot.y - 2, 3, 1), BASKET)
