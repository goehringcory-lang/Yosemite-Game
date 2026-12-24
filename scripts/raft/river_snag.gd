class_name RiverSnag
extends Node2D
## A rock, a fallen tree, a bridge pier or a gravel bar standing in the Merced
## for the rafts to go round (River.Snag, data/raft/river.json), with the water
## breaking white round it. A bar only shows once the river has dropped to it.
## RiverDressing puts them in the areas; their pictures are modelled in Blender
## (tools/blender/raft/river.py).

const ART_DIR := "res://assets/sprites/raft/river/"
const ROCK_ART := "res://assets/sprites/ahwahnee/%s.png"
## Bars lie on the river bed, under everything that floats; the white water is
## just over them.
const BAR_Z := -5
const FOAM_Z := -4
## Under the rafts that go by it, which are under the bridge.
const PIER_Z := -3
const FOAM := Color(0.93, 0.98, 0.97, 0.85)
const FOAM_SOFT := Color(0.74, 0.91, 0.9, 0.5)
## Seconds between one drawing of the white water and the next.
const FOAM_STEP := 0.12

static var _feet := {}

var snag: River.Snag
var _foam := Node2D.new()
var _time := 0.0
var _wait := 0.0


func _init(what: River.Snag) -> void:
	snag = what
	name = "River_" + what.id


func _ready() -> void:
	# (an area's own boulder is there already: it only gets the white water)
	if snag.id.begins_with("RockRiver"):
		pass
	elif snag.kind == River.Kind.ROCK:
		var rock := Sprite2D.new()
		rock.texture = load(ROCK_ART % snag.art)
		rock.offset = Vector2(0, 6 - rock.texture.get_height() / 2.0)
		add_child(rock)
	else:
		_picture(snag.id)
		if snag.kind == River.Kind.BAR:
			z_index = BAR_Z
		elif snag.kind == River.Kind.PIER:
			# only its two ends stick out from under the bridge
			_picture(snag.id + "_tail")
			z_index = PIER_Z
	if snag.kind != River.Kind.BAR:
		_foam.name = "Foam"
		_foam.z_index = FOAM_Z
		_foam.draw.connect(_draw_foam)
		add_child(_foam)
		_time = fmod(absf(snag.at.x) * 0.37, 6.0)
		var seen := VisibleOnScreenNotifier2D.new()
		seen.rect = Rect2(-110, -60, 170, 120)
		seen.screen_entered.connect(set_process.bind(true))
		seen.screen_exited.connect(set_process.bind(false))
		add_child(seen)
	set_process(false)
	GameClock.day_started.connect(_on_day_started)
	refresh()


func _picture(id: String) -> void:
	var picture := Sprite2D.new()
	picture.texture = load(ART_DIR + id + ".png")
	picture.centered = false
	picture.offset = -foot_of(id)
	add_child(picture)


## Where [member River.Snag.at] falls in the picture of [param id].
static func foot_of(id: String) -> Vector2:
	if _feet.is_empty():
		_feet = JSON.parse_string(FileAccess.get_file_as_string(ART_DIR + "river_art.json"))
	var at: Array = _feet.get(id, [0, 0])
	return Vector2(at[0], at[1]).round()


## Shows a bar once the river's down to it, and hides it again when it's up.
func refresh() -> void:
	visible = River.gage() < snag.below


func _on_day_started(_day: int, _season: int, _year: int) -> void:
	refresh()


func _process(delta: float) -> void:
	_time += delta
	_wait -= delta
	if _wait <= 0.0:
		_wait = FOAM_STEP
		_foam.queue_redraw()


## The water piles up on the upstream side and trails off behind in two lines
## that spread and break up.
func _draw_foam() -> void:
	var push := lerpf(0.35, 1.0, River.high())
	var here := position
	var along := snag.to - snag.at
	# (a pier runs with the river, from its downstream end up to its nose)
	var noses: Array[Vector2] = [along if snag.kind == River.Kind.PIER else Vector2.ZERO]
	var tails: Array[Vector2] = [Vector2.ZERO]
	if snag.kind == River.Kind.LOG:
		noses = [Vector2.ZERO, along * 0.5, along]
		tails = noses
	for i in noses.size():
		var flow := RiverChart.current(snag.at + noses[i])
		if flow.length() < 0.05:
			continue
		var at := noses[i] + (snag.at - _placed_at())
		var way := flow.normalized()
		var side := way.orthogonal()
		var r := snag.r + 2.0
		# the cushion on the upstream side
		for k in range(-3, 4):
			var bend := absf(k) / 3.0
			var p := at - way * (r + 1.5 - bend * bend * 5.0) + side * k * r / 3.0
			if fposmod(_time * 1.7 + k * 0.31 + i, 1.0) < 0.55 + push * 0.4:
				_dash(p + here, 3, FOAM if (k + i) % 2 == 0 else FOAM_SOFT)
		# two lines of broken water behind it
		at = tails[i] + (snag.at - _placed_at())
		var long := roundi(lerpf(4.0, 11.0, push))
		for s: float in [-1.0, 1.0]:
			for k in long:
				var t := (k + fposmod(_time * (1.2 + push), 1.0)) / long
				var p := at + way * (r * 0.4 + t * lerpf(26.0, 76.0, push)) + side * s * (r * 0.9 + t * 9.0 + sin(_time * 2.0 + k * 1.7) * 1.2)
				if fposmod(k * 0.618 + i * 0.29 + s * 0.13, 1.0) < 0.75:
					_dash(p + here, maxi(roundi(4.0 * (1.0 - t)) + 1, 1), Color(FOAM_SOFT, FOAM_SOFT.a * (1.0 - t * t)))


## [member River.Snag.at] or, for a rock, its middle: where this node stands.
func _placed_at() -> Vector2:
	return (snag.at + snag.to) * 0.5 if snag.kind == River.Kind.ROCK else snag.at


## A dash of [param wide] whole pixels at [param p] (this node's parent's px).
func _dash(p: Vector2, wide: int, color: Color) -> void:
	_foam.draw_rect(Rect2(p.round() - position + Vector2(-floori(wide / 2.0), 0), Vector2(wide, 1)), color)
