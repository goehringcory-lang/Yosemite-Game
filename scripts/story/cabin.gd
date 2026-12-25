class_name Cabin
extends Node2D
## Your cabin at the homestead, from outside: James Lamon's old log cabin on
## the Guardian's spot, empty and leaky when you arrive. As keepers give you
## things for it (Camp.CABIN) it changes here: a patched roof, then a new
## shake roof and chinked walls, glass in the windows, a window box, a stone
## chimney that smokes, a front porch, a lean-to kitchen, a loft window under
## the roof, and a nameplate over the door.
##
## It draws itself from a picture for each piece (ART), so the homestead map
## never needs a rebuild. The way in is the BuildingDoor in
## scenes/story/doors/lamon_homestead.tscn; the porch chair and mailbox are
## CabinPieces of their own, so you can look at them.

## Where the middle of the front wall's foot stands at the homestead.
const POS := Vector2(752, 290)
## The room inside (scenes/regions/guardian_cabin.tscn).
const ROOM_REGION := "guardian_cabin"
## Map decoration under the cabin and its yard that gives way to it (plants
## and rocks the region scene put there), relative to POS.
const CLEAR := Rect2(-104, -96, 252, 140)

const INK := CampPiece.INK
const LOG := Color("8a5f3a")
const LOG_HI := Color("b0804e")
const LOG_DARK := Color("5a3a22")
const LOG_END := Color("c89a62")
const CHINK := Color("d8c8a0")
const GAP := Color("2a1b14")
const STONE := Color("a8a296")
const STONE_HI := Color("cfc9bc")
const STONE_DARK := Color("6f6a60")

## Its pictures, one for each piece the keepers' gifts add: modelled and lit
## in Blender by tools/blender/buildings/home.py, which also has the sizes.
const ART := "res://assets/sprites/homestead/"
## Where each piece's top left corner goes, from the middle of the front
## wall's foot.
const AT := {
	"front": Vector2(-100, -140), "chimney": Vector2(-114, -140), "kitchen": Vector2(76, -88),
	"latch": Vector2(-12, -46), "nameplate": Vector2(-20, -60), "window_box": Vector2(-65, -25),
	"doorstep": Vector2(-16, -1), "porch_deck": Vector2(-94, -4), "porch_steps": Vector2(-18, 15),
}
## The rows of the front's picture that hold the loft window.
const LOFT_ROWS := 80.0

var _body: StaticBody2D
var _kitchen_shape: CollisionShape2D
var _chimney_shape: CollisionShape2D
var _light: PointLight2D
var _smoke_t := 0.0


## Puts the cabin (and its chair and mailbox) at the homestead, clearing the
## map's plants and rocks from under it.
static func build(region: Node) -> void:
	if region.entities.has_node("Cabin"):
		return
	var area := Rect2(POS + CLEAR.position, CLEAR.size)
	var dressing: Node = region.entities.get_node_or_null("WildDressing")
	for parent: Node in [region.entities, dressing]:
		if parent == null:
			continue
		for child in parent.get_children():
			if not child is Node2D or (parent == region.entities and not str(child.name).begins_with("Dec_")):
				continue
			if area.has_point((child as Node2D).global_position if child.is_inside_tree() else (child as Node2D).position):
				child.free()
	var cabin := Cabin.new()
	cabin.name = "Cabin"
	cabin.position = POS
	region.entities.add_child(cabin)
	region.entities.add_child(CabinPorch.make())
	for id: String in CabinPiece.OUTSIDE_AT:
		region.entities.add_child(CabinPiece.make(Camp.get_piece(id), POS + CabinPiece.OUTSIDE_AT[id]))


func _ready() -> void:
	_body = StaticBody2D.new()
	_body.name = "Body"
	_body.collision_mask = 0
	# the log walls, and the chimney at the west end
	_add_shape(Rect2(-84, -46, 168, 46))
	_chimney_shape = _add_shape(Rect2(-106, -30, 24, 30))
	_kitchen_shape = _add_shape(Rect2(84, -40, 58, 40))
	add_child(_body)
	_light = PointLight2D.new()
	_light.name = "WindowLight"
	_light.set_script(load("res://scripts/world/night_light.gd"))
	_light.position = Vector2(0, -26)
	_light.set("radius", 120.0)
	_light.set("strength", 0.8)
	_light.set("flicker", 0.06)
	_light.set("outdoor_only", true)
	add_child(_light)
	Camp.changed.connect(_refresh)
	QuestLog.changed.connect(_refresh)
	GameClock.time_changed.connect(_on_time_changed)
	_refresh()


func _on_time_changed(_h: int, _m: int) -> void:
	queue_redraw()


func _add_shape(rect: Rect2) -> CollisionShape2D:
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	shape.position = rect.get_center()
	_body.add_child(shape)
	return shape


func _refresh() -> void:
	_kitchen_shape.set_deferred("disabled", not Camp.has("kitchen"))
	_chimney_shape.set_deferred("disabled", not Camp.has("hearth"))
	# NightLight owns its visibility: dark behind boards, lit behind glass
	_light.set("strength", 0.8 if Camp.has("glass_windows") else 0.0)
	queue_redraw()


const SHELL_UPGRADES := ["roof_patch", "window_box", "porch", "shake_roof"]


func _process(delta: float) -> void:
	var has_new := false
	for id: String in SHELL_UPGRADES:
		if Camp.is_new(id):
			has_new = true
			break
	if has_new:
		var scene := get_tree().get_first_node_in_group("world")
		var player: Node2D = scene.get("player") if scene else null
		if player and player.is_inside_tree() and player.global_position.distance_to(global_position) < CampPiece.SEEN_REACH + 80.0:
			for id: String in SHELL_UPGRADES:
				Camp.mark_seen(id)
	if not Camp.has("hearth") and not Camp.has("kitchen"):
		return
	_smoke_t += delta
	if _smoke_t >= 0.25:
		_smoke_t = 0.0
		queue_redraw()


## The fire's lit in the morning, the evening and all night, and all day in
## winter.
static func fire_lit() -> bool:
	var h := GameClock.hour
	return h < 9 or h >= 17 or GameClock.season == GameClock.Season.WINTER


static func night() -> bool:
	return GameClock.hour >= 19 or GameClock.hour < 6


## The pictures drawn so far. Drawing doesn't hold on to a texture, so
## something has to.
static var _art := {}


## One of the homestead's pictures, under its snow when enough lies on the
## roofs (as SeasonalDressing dresses every other building).
static func art(piece: String, lies := false) -> Texture2D:
	var path := "%sseasons/%s_snow.png" % [ART, piece] if lies else ART + piece + ".png"
	if not _art.has(path):
		_art[path] = load(path)
	return _art[path]


## True while the homestead's roofs are white.
static func snowed_in() -> bool:
	return Seasons.snow_cover(-1, -1, -1, "lamon_homestead") >= preload("res://scripts/world/seasonal_dressing.gd").ROOF_SNOW


## Which picture of the front matches what it has now.
static func front_art() -> String:
	var roof := "new" if Camp.has("shake_roof") else ("patched" if Camp.has("roof_patch") else "old")
	return "cabin_%s%s%s" % [roof, "_loft" if Camp.has("loft") else "", "_glass" if Camp.has("glass_windows") else ""]


func _draw() -> void:
	# the trodden yard round the door
	draw_set_transform(Vector2(0, 8), 0.0, Vector2(1.0, 0.22))
	draw_circle(Vector2.ZERO, 112.0, Color(0.36, 0.25, 0.14, 0.35))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var snow := snowed_in()
	if Camp.has("hearth"):
		draw_texture(art("chimney", snow), AT.chimney)
	if Camp.has("kitchen"):
		var kitchen := "kitchen" if Camp.has("shake_roof") else "kitchen_old"
		draw_texture(art(kitchen, snow), AT.kitchen)
		if fire_lit():
			draw_texture(art(kitchen + "_lit"), AT.kitchen)
	var front := front_art()
	draw_texture(art(front, snow), AT.front)
	_draw_lamplight(front)
	if Camp.has("register_stand") and not Camp.has("porch"):
		draw_texture(art("nameplate"), AT.nameplate)
	if Camp.has("window_box"):
		draw_texture(art("window_box", snow), AT.window_box)
	if Camp.has("porch"):
		draw_texture(art("latch"), AT.latch)
		draw_texture(art("porch_deck"), AT.porch_deck)
		# steps down to the yard (granite ones, once Anderson has set them)
		if not Camp.has("stone_steps"):
			draw_texture(art("porch_steps"), AT.porch_steps)
	elif not Camp.has("stone_steps"):
		draw_texture(art("doorstep"), AT.doorstep)
	if Camp.has("hearth") or Camp.has("kitchen"):
		_draw_smoke()


## The panes with a lamp behind them: the loft's after dark, the two below
## from when the evening fire is lit.
func _draw_lamplight(front: String) -> void:
	if not (Camp.has("loft") or Camp.has("glass_windows")):
		return
	var lit := art(front + "_lit")
	var wide := float(lit.get_width())
	if Camp.has("loft") and night():
		draw_texture_rect_region(lit, Rect2(AT.front, Vector2(wide, LOFT_ROWS)), Rect2(0, 0, wide, LOFT_ROWS))
	if Camp.has("glass_windows") and (night() or (fire_lit() and GameClock.hour >= 17)):
		var rest := lit.get_height() - LOFT_ROWS
		draw_texture_rect_region(lit, Rect2(AT.front + Vector2(0, LOFT_ROWS), Vector2(wide, rest)), Rect2(0, LOFT_ROWS, wide, rest))


func _draw_smoke() -> void:
	if not fire_lit():
		return
	var t := Time.get_ticks_msec() / 1000.0
	var tops: Array[Vector2] = []
	if Camp.has("hearth"):
		tops.append(Vector2(-96, -138))
	if Camp.has("kitchen"):
		tops.append(Vector2(131, -84))
	for top in tops:
		for i in 4:
			var k := fmod(t * 0.35 + i * 0.25, 1.0)
			var at := top + Vector2(sin(k * 5.0 + i) * 4.0 + k * 10.0, -k * 40.0)
			draw_circle(at, 3.0 + k * 5.0, Color(0.85, 0.85, 0.85, 0.45 * (1.0 - k)))
