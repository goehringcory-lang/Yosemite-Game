class_name TuolumneStables
extends Node2D
## The Tuolumne Meadows Stables (PackTrains.dress lays them in the meadow):
## the concession's pack station on the north edge of the meadow, where the
## mule strings for the High Sierra Camps are loaded. A hay barn of weathered
## boards under a galvanized roof, a pole corral with a few mules in it, a
## hitch rail by the barn. Its origin is the barn's foot; the corral lies to
## the east and the packers load in front (PackTrains.STABLES_SPOT).
## Art: tools/npcgen/stables_art.gd, tools/wildlife/animals.

const B := "res://assets/sprites/buildings/"
const BARN := Vector2(0, 0)
## The corral's front rail, south of the barn toward the river (the edge
## woods close in to the east), and the hitch rail west of the barn door.
const CORRAL := Vector2(210, 210)
const HITCH := Vector2(150, 24)
## The next day's loads, weighed and paired, stacked by the hitch rail.
const LOADS := Vector2(78, 34)
## Bare mules resting in the corral: where, which coat (a frame of
## pack_string.png's bare row) and which way.
const PENNED := [[Vector2(40, 44), 0, false], [Vector2(92, 58), 3, true], [Vector2(118, 76), 4, false]]

var _penned: Array[Sprite2D] = []
var _clock := 0.0


func _ready() -> void:
	name = "TuolumneStables"
	y_sort_enabled = true
	_piece("Barn", B + "stables_barn.png", BARN, Vector2(0, -54), Rect2(-110, -30, 220, 30))
	_piece("Hitch", B + "stables_hitch.png", HITCH, Vector2(0, -10), Rect2(-82, -4, 164, 4))
	_piece("Loads", B + "stables_loads.png", LOADS, Vector2(0, -10), Rect2(-30, -8, 60, 8))
	# the corral: its back and sides drawn behind what's in it, its front
	# rail in front; fenced all round but the gate
	var back := _piece("CorralBack", B + "stables_corral_back.png", CORRAL + Vector2(0, -80), Vector2(0, 44), Rect2(-72, 0, 144, 4))
	_fence(back, Rect2(-72, 0, 4, 84))
	_fence(back, Rect2(68, 0, 4, 84))
	_piece("CorralFront", B + "stables_corral_front.png", CORRAL, Vector2(0, -10), Rect2(-72, -4, 144, 4))
	for pen: Array in PENNED:
		var mule := Sprite2D.new()
		mule.texture = MuleString.ART
		mule.region_enabled = true
		mule.region_rect = MuleString.bare_cell(pen[1], false)
		mule.offset = Vector2(0, -MuleString.MULE_SIZE.y / 2.0 + 2.0)
		mule.flip_h = pen[2]
		mule.position = CORRAL + Vector2(-72, -80) + pen[0]
		add_child(mule)
		_penned.append(mule)


## Each flicks an ear and swishes its tail now and then, in its own time.
func _process(delta: float) -> void:
	_clock += delta
	for i in _penned.size():
		_penned[i].region_rect = MuleString.bare_cell(PENNED[i][1], MuleString.stirring(_clock, i))


## A sprite with its foot at [param at] (drawn up from there by
## [param offset]) and a body over [param foot] (relative to [param at]).
func _piece(piece_name: String, art: String, at: Vector2, offset: Vector2, foot: Rect2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.name = piece_name
	body.position = at
	body.collision_mask = 0
	var sprite := Sprite2D.new()
	sprite.name = "Sprite"
	sprite.texture = load(art)
	sprite.offset = offset
	body.add_child(sprite)
	_fence(body, foot)
	add_child(body)
	return body


func _fence(body: StaticBody2D, area: Rect2) -> void:
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = area.size
	shape.shape = box
	shape.position = area.get_center()
	body.add_child(shape)
