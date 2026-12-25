class_name ParkedBike
extends Node2D
## A bike standing on its kickstand where someone left it: the Bike Share
## bike you have out, your own, or one a visitor left a long way from its hub
## (Bikes keeps where each is). Use rides it. Nothing solid, so it is never
## in your way.

## How near you have to be to take hold of it.
const REACH := Vector2(34, 24)
## Puts the picture's ground point on the spot it stands on.
const OFFSET := Vector2(0.0, BikePainter.H / 2.0 - BikePainter.GROUND)

## Which bike it is ("share", "own" or "stray:<id>"), and its paint.
var kind := "share"
var style: Dictionary = BikePainter.SHARE
## The heading it stands on (BikePainter.HEADINGS).
var way := Vector2i(-1, 0)
## Being wheeled to or from a rack (Bikes), and nobody's to take meanwhile.
var wheeled := false
var sprite: Sprite2D

## Pictures of parked bikes, once painted: hash of paint and heading -> texture.
static var _pictures: Dictionary = {}


static func make(bike_kind: String, bike_style: Dictionary, at: Vector2, heading: Vector2i) -> ParkedBike:
	var bike := ParkedBike.new()
	bike.kind = bike_kind
	bike.style = bike_style
	bike.way = heading
	bike.position = at.round()
	bike.name = "Bike_" + bike_kind.replace(":", "_")
	return bike


## One on its way to or from a rack, for Bikes to move along.
static func make_wheeled(bike_kind: String, bike_style: Dictionary, at: Vector2, heading: Vector2i) -> ParkedBike:
	var bike := ParkedBike.make(bike_kind, bike_style, at, heading)
	bike.name = "WheeledBike"
	bike.wheeled = true
	return bike


## The picture of a bike painted [param bike_style], standing on [param heading].
static func picture(bike_style: Dictionary, heading: Vector2i) -> Texture2D:
	var key := hash([bike_style, heading])
	if not _pictures.has(key):
		_pictures[key] = ImageTexture.create_from_image(BikePainter.parked(bike_style, heading))
	return _pictures[key]


## One seen side on, with a little room round it, for a menu.
static func portrait(bike_style: Dictionary) -> Texture2D:
	var whole := picture(bike_style, Vector2i(-1, 0))
	var shown := AtlasTexture.new()
	shown.atlas = whole
	shown.region = Rect2(whole.get_image().get_used_rect()).grow_individual(0, 6, 0, 6)
	return shown


## A sprite of one, its ground point at the sprite's position.
static func sprite_of(bike_style: Dictionary, heading: Vector2i) -> Sprite2D:
	var made := Sprite2D.new()
	made.texture = picture(bike_style, heading)
	made.offset = OFFSET
	return made


func _ready() -> void:
	sprite = ParkedBike.sprite_of(style, way)
	sprite.name = "Sprite"
	add_child(sprite)
	if wheeled:
		return
	var area := Area2D.new()
	area.name = "Hitbox"
	area.collision_layer = 4
	area.collision_mask = 0
	area.monitoring = false
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = REACH
	shape.shape = box
	shape.position = Vector2(0, -6)
	area.add_child(shape)
	add_child(area)


## Turns it to head [param heading].
func turn(heading: Vector2i) -> void:
	if heading == way:
		return
	way = heading
	sprite.texture = ParkedBike.picture(style, way)
	queue_redraw()


func _draw() -> void:
	BikeRide.draw_shadow(self, way, false)


## What Use offers at a bike of [param bike_kind].
static func prompt(bike_kind: String) -> String:
	if bike_kind != "own":
		return "Ride the bike"
	return "Your bike" if Bikes.put_away() else "Ride your bike"


func get_prompt() -> String:
	return ParkedBike.prompt(kind)


func interact(player: Player) -> void:
	Bikes.take(self, player)
