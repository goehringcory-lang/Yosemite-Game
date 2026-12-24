class_name CabinPiece
extends Node2D
## One thing a keeper gave for your cabin (Camp.CABIN) that you can walk up
## to and look at: the rope bed, the table, the hearth, the cookstove and
## the rest inside, and the porch chair and mailbox outside. It isn't there
## until you have it. What stands indoors has a baked picture (CabinArt); the
## papers on the wall and the things outside draw themselves, like CampPiece.
##
## The bed's sleeping is a Tent (scripts/objects/tent.gd) laid over it by
## CabinRoom, so it works the way the tent does.

const NAME_PREFIX := "Cabin_"
## Where the outside things stand, from the middle of the cabin's front wall
## (Cabin.POS).
const OUTSIDE_AT := {"porch_chair": Vector2(56, 8), "mailbox": Vector2(-122, 30), "porch_bench": Vector2(-62, 6),
	"stone_steps": Vector2(0, 26), "boot_scraper": Vector2(26, 34), "homestead_sign": Vector2(-176, 52)}
## Solid footprint by piece (none for things on the wall).
const FOOTPRINT := {
	"rope_bed": Vector2(68, 34), "table": Vector2(64, 22), "bookshelf": Vector2(48, 10), "hearth": Vector2(60, 10),
	"kitchen": Vector2(50, 10), "loft": Vector2(18, 8), "writing_desk": Vector2(40, 14), "register_stand": Vector2(16, 8),
	"mailbox": Vector2(6, 6), "porch_chair": Vector2(16, 6),
	"porch_bench": Vector2(40, 6), "homestead_sign": Vector2(6, 6), "zone_chart": Vector2(24, 8),
	"specimen_drawer": Vector2(34, 10), "easel": Vector2(18, 8), "herbarium_case": Vector2(28, 10),
	"coat_tree": Vector2(10, 8), "exhibit_card": Vector2(14, 6),
	"snowshoes": Vector2(14, 6), "rail_lantern": Vector2(10, 6), "mule_bell": Vector2(8, 6),
	"sourdough_crock": Vector2(10, 6),
	"photo_plates": Vector2(16, 6),
}
## Pieces hung on the wall: you look at them from the floor below.
const ON_WALL := ["lamon_note", "valley_map", "prints", "loop_map", "pass_print", "trail_permit", "hetch_sketch", "curtains", "patrol_map", "blaze_rubbings"]
## Things that sit on furniture you already have, and the furniture.
const ON_TOP := {"quilt": "rope_bed", "brownie_shelf": "bookshelf", "field_notebooks": "writing_desk", "rim_jar": "table",
	"linen_cloth": "table", "rim_field_sheet": "writing_desk"}

## The soft shadow under each thing whose picture is baked (CabinArt).
const SHADOWS := {
	"rope_bed": Vector2(72, 10),
	"table": Vector2(70, 10),
	"bookshelf": Vector2(50, 6),
	"loft": Vector2(20, 4),
	"writing_desk": Vector2(46, 8),
	"register_stand": Vector2(18, 5),
	"zone_chart": Vector2(26, 5),
	"specimen_drawer": Vector2(38, 6),
	"easel": Vector2(20, 5),
	"exhibit_card": Vector2(16, 4),
	"herbarium_case": Vector2(30, 6),
	"erratic": Vector2(12, 4),
	"letter_rack": Vector2(12, 4),
	"coat_tree": Vector2(16, 4),
	"snowshoes": Vector2(20, 4),
	"sourdough_crock": Vector2(12, 4),
	"photo_plates": Vector2(18, 4),
}

const INK := CampPiece.INK
const WOOD := CampPiece.WOOD
const WOOD_HI := CampPiece.WOOD_HI
const WOOD_DARK := CampPiece.WOOD_DARK
const IRON := CampPiece.IRON
const IRON_HI := CampPiece.IRON_HI
const FLAME := CampPiece.FLAME
const FLAME_HI := CampPiece.FLAME_HI
const PAPER := CampPiece.PAPER
const SHADOW := CampPiece.SHADOW

## A Camp.CABIN entry.
var piece: Dictionary = {}

var _hitbox: Area2D
var _body: StaticBody2D
var _light: PointLight2D
var _tick := 0.0


static func make(for_piece: Dictionary, at: Vector2) -> CabinPiece:
	var node := CabinPiece.new()
	node.piece = for_piece
	node.name = NAME_PREFIX + str(for_piece.id)
	node.position = at
	return node


func _ready() -> void:
	var foot: Vector2 = FOOTPRINT.get(piece.id, Vector2.ZERO)
	if foot.x > 0.0:
		_body = StaticBody2D.new()
		_body.name = "Body"
		_body.collision_mask = 0
		var solid := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = foot
		solid.shape = rect
		solid.position = Vector2(0, -foot.y / 2.0)
		_body.add_child(solid)
		add_child(_body)
	# the bed's own reach is for sleeping (CabinRoom lays a Tent over it)
	if piece.id != "rope_bed":
		_hitbox = Area2D.new()
		_hitbox.name = "Hitbox"
		_hitbox.collision_layer = 4
		_hitbox.collision_mask = 0
		_hitbox.monitoring = false
		var shape := CollisionShape2D.new()
		var reach := RectangleShape2D.new()
		reach.size = Vector2(maxf(foot.x + 12.0, 32.0), 36)
		shape.shape = reach
		shape.position = Vector2(0, 10) if piece.id in ON_WALL else Vector2(0, -14)
		_hitbox.add_child(shape)
		add_child(_hitbox)
	if piece.id == "hearth" or piece.id == "kitchen":
		_light = PointLight2D.new()
		_light.name = "FireLight"
		_light.set_script(load("res://scripts/world/night_light.gd"))
		_light.position = Vector2(0, -18)
		_light.set("radius", 150.0 if piece.id == "hearth" else 100.0)
		_light.set("strength", 0.9)
		_light.set("flicker", 0.15)
		add_child(_light)
	if CabinArt.has(piece.id):
		var art := CabinArt.sprite(piece.id)
		# a fire is drawn over it, a shadow under it
		art.show_behind_parent = _light != null
		add_child(art)
	Camp.changed.connect(_refresh)
	QuestLog.changed.connect(_refresh)
	if piece.id == "lamon_note":
		var world := get_tree().get_first_node_in_group("world")
		if world and world.has_signal("region_changed"):
			world.region_changed.connect(_on_region_changed)
	_refresh()


## Seconds after you first step in before Lamon's note opens (the place
## name shows first).
const NOTE_DELAY := 2.8


## The first time you step into the cabin, Lamon's note opens by itself.
func _on_region_changed(region: Node) -> void:
	if Camp.note_read or region == null or region.get("region_id") != Cabin.ROOM_REGION:
		return
	# the opening walks you in after dark, and opens it in the morning
	if get_tree().get_first_node_in_group("opening"):
		return
	Camp.note_read = true
	# after the place name has come and gone across the screen
	get_tree().create_timer(NOTE_DELAY).timeout.connect(_read_note)


func _read_note() -> void:
	if not is_inside_tree():
		return
	get_tree().call_group("hud", "show_info", Camp.LAMON_NOTE_TITLE, Camp.LAMON_NOTE_TEXT)


## True if this piece's place is in the lean-to kitchen (CabinRoom.KITCHEN).
func in_kitchen() -> bool:
	return piece.get("where", "") != "outside" and piece.has("pos") and CabinRoom.KITCHEN.has_point(piece.pos)


func is_shown() -> bool:
	if piece.id == "lamon_note":
		return true
	# Things that stand or hang in the lean-to kitchen (Mary's loop map, the
	# naturalist's case and drawer...) wait until it's built: given before,
	# they stood out in the dark past the east wall, where nobody could get
	# to them.
	if in_kitchen() and not Camp.has("kitchen"):
		return false
	return Camp.has(piece.id) and (not ON_TOP.has(piece.id) or Camp.has(ON_TOP[piece.id]))


func _refresh() -> void:
	var shown := is_shown()
	visible = shown
	if _hitbox:
		_hitbox.set_deferred("monitorable", shown)
	if _body:
		for child in _body.get_children():
			(child as CollisionShape2D).set_deferred("disabled", not shown)
	queue_redraw()


func _process(delta: float) -> void:
	if Camp.is_new(piece.id) and visible:
		_twinkle += delta
		if fmod(_twinkle, 0.25) < delta:
			queue_redraw()
		var scene := get_tree().get_first_node_in_group("world")
		var player: Node2D = scene.get("player") if scene else null
		if player and player.is_inside_tree() and is_inside_tree() and player.global_position.distance_to(global_position) < CampPiece.SEEN_REACH:
			Camp.mark_seen(piece.id)
			Sparkle.burst(get_parent(), global_position + Vector2(0, -_twinkle_height()), Sparkle.GLOW)
			queue_redraw()
	if _light == null or not visible:
		return
	# NightLight owns its visibility: turn it down instead
	_light.set("strength", 0.9 if Cabin.fire_lit() else 0.0)
	_tick += delta
	if _tick >= 0.18:
		_tick = 0.0
		queue_redraw()


var _twinkle := 0.0


func _twinkle_height() -> float:
	return 96.0 if piece.id in ON_WALL or piece.id == "brownie_shelf" else 46.0


func _draw_twinkle() -> void:
	if not Camp.is_new(piece.id):
		return
	var big := int(_twinkle * 4.0) % 2 == 0
	var c := Vector2(0, -_twinkle_height() - 6.0)
	var arm := 5.0 if big else 4.0
	draw_rect(Rect2(c + Vector2(-1, -arm - 1), Vector2(3, arm * 2 + 3)), INK)
	draw_rect(Rect2(c + Vector2(-arm - 1, -1), Vector2(arm * 2 + 3, 3)), INK)
	draw_rect(Rect2(c + Vector2(0, -arm), Vector2(1, arm * 2 + 1)), FLAME_HI)
	draw_rect(Rect2(c + Vector2(-arm, 0), Vector2(arm * 2 + 1, 1)), FLAME_HI)


func get_prompt() -> String:
	if piece.id == "lamon_note":
		return "Read Lamon's note"
	if piece.id == "table" and Camp.can_harvest("table"):
		return "Take a loaf from the bread box"
	if _warms():
		return "Warm your hands"
	return "Look at the %s" % str(piece.name).to_lower()


func interact(_player: Player) -> void:
	if not is_shown():
		return
	if piece.id == "lamon_note":
		Camp.note_read = true
		_read_note()
		return
	if _warms():
		get_tree().call_group("hud", "show_message", RoomFixture.warm_line("stove" if piece.id == "kitchen" else "hearth", GameClock.season, Warmth.has_jacket()))
		Warmth.warm_up()
		return
	if piece.id == "hearth" or piece.id == "kitchen":
		set_meta("looked", true)
	Camp.mark_seen(piece.id)
	var picked := Camp.harvest(piece.id)
	if picked != "":
		Sound.play("pickup", 0.0, 0.08)
		get_tree().call_group("hud", "show_message", "From the bread box: %s. Bridget Degnan's doing, somehow." % picked)
		return
	get_tree().call_group("hud", "show_info", piece.name, Camp.describe(piece.id))


## True for the hearth and the cookstove inside, once you've read about them
## (here, this visit): from then on you warm your hands there
## (RoomFixture.warm_line).
func _warms() -> bool:
	return (piece.id == "hearth" or piece.id == "kitchen") and not Warmth.outdoors and has_meta("looked")


# ------------------------------------------------------------------ drawing

func _draw() -> void:
	if not is_shown():
		return
	if SHADOWS.has(piece.id):
		_shadow(SHADOWS[piece.id].x, SHADOWS[piece.id].y)
	match piece.id:
		"porch_chair": _draw_chair()
		"mailbox": _draw_mailbox()
		"valley_map": _draw_map()
		"hearth": _draw_hearth()
		"prints": _draw_prints()
		"kitchen": _draw_stove()
		"loop_map": _draw_loop_map()
		"pass_print": _draw_pass_print()
		"trail_permit": _draw_permit()
		"lamon_note": _draw_lamon_note()
		"porch_bench": _draw_porch_bench()
		"stone_steps": _draw_stone_steps()
		"boot_scraper": _draw_boot_scraper()
		"homestead_sign": _draw_homestead_sign()
		"hetch_sketch": _draw_hetch_sketch()
		"patrol_map": _draw_patrol_map()
		"blaze_rubbings": _draw_rubbings()
		"rail_lantern": _draw_rail_lantern()
		"mule_bell": _draw_mule_bell()
		"rim_field_sheet": _draw_field_sheet()
	_draw_twinkle()


func _shadow(width: float, height := 6.0) -> void:
	draw_set_transform(Vector2(0, -1), 0.0, Vector2(1.0, height / width))
	draw_circle(Vector2.ZERO, width / 2.0, SHADOW)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _box(rect: Rect2, fill: Color) -> void:
	draw_rect(rect.grow(1), INK)
	draw_rect(rect, fill)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, 1)), fill.lightened(0.25))
	draw_rect(Rect2(rect.position.x, rect.end.y - 1, rect.size.x, 1), fill.darkened(0.3))


func _fire(at: Vector2, width: float) -> void:
	if not Cabin.fire_lit():
		# cold ashes and a log
		draw_rect(Rect2(at.x - width / 2.0, at.y - 3, width, 3), Color("5a5550"))
		draw_rect(Rect2(at.x - width / 3.0, at.y - 6, width * 0.66, 3), WOOD_DARK)
		return
	var t := Time.get_ticks_msec() / 160
	draw_rect(Rect2(at.x - width / 2.0, at.y - 4, width, 4), Color("c8502a"))
	for i in 4:
		var h := 7.0 + float((t + i * 3) % 5) * 1.6
		var x := at.x - width / 2.0 + 2 + i * (width - 4) / 4.0
		draw_rect(Rect2(x, at.y - 3 - h, 3, h), FLAME)
		draw_rect(Rect2(x + 1, at.y - 3 - h * 0.6, 1, h * 0.6), FLAME_HI)


func _draw_chair() -> void:
	_shadow(20, 5)
	# incense cedar, with a woven rawhide seat
	var cedar := Color("a0603a")
	draw_rect(Rect2(-8, -26, 3, 26).grow(1), INK)
	draw_rect(Rect2(5, -26, 3, 26).grow(1), INK)
	draw_rect(Rect2(-8, -26, 3, 26), cedar)
	draw_rect(Rect2(5, -26, 3, 26), cedar)
	for y in [-24.0, -19.0]:
		draw_rect(Rect2(-7, y, 14, 2), cedar.lightened(0.15))
	draw_rect(Rect2(-9, -12, 18, 5).grow(1), INK)
	draw_rect(Rect2(-9, -12, 18, 5), Color("d8c4a0"))
	for x in [-6.0, -2.0, 2.0, 6.0]:
		draw_rect(Rect2(x, -12, 1, 5), Color("b8a070"))
	draw_rect(Rect2(-8, -7, 2, 7), cedar.darkened(0.2))
	draw_rect(Rect2(6, -7, 2, 7), cedar.darkened(0.2))


func _draw_mailbox() -> void:
	_shadow(10, 4)
	draw_rect(Rect2(-2, -26, 4, 26).grow(1), INK)
	draw_rect(Rect2(-2, -26, 4, 26), WOOD)
	draw_rect(Rect2(-8, -36, 16, 10).grow(1), INK)
	draw_rect(Rect2(-8, -36, 16, 10), Color("9aa0a0"))
	draw_rect(Rect2(-8, -36, 16, 2), Color("c8cccc"))
	draw_rect(Rect2(-8, -29, 16, 1), Color("6a7070"))
	# the flag's up when there's mail: always, in a cozy game
	draw_rect(Rect2(8, -40, 2, 10), IRON)
	draw_rect(Rect2(8, -40, 6, 4), Color("c83a2a"))


func _draw_map() -> void:
	var r := Rect2(-20, -80, 40, 30)
	draw_rect(r.grow(2), INK)
	draw_rect(r.grow(1), WOOD)
	draw_rect(r, Color("e8dcb8"))
	# the valley floor and its walls, contour lines and the river
	for i in 4:
		draw_arc(Vector2(0, -65), 6.0 + i * 4.0, 0.3, PI * 2 - 0.3, 12, Color("a08a60"), 1.0)
	draw_line(Vector2(-18, -60), Vector2(18, -68), Color("4a7ab0"), 1.0)
	draw_rect(Rect2(-12, -76, 10, 5), Color(0.4, 0.55, 0.8, 0.35))
	# a pin in the cabin's spot
	draw_rect(Rect2(3, -63, 2, 2), Color("c83a2a"))


## The fire in the baked hearth, and the lantern's flame on its mantel.
func _draw_hearth() -> void:
	_fire(Vector2(0, -8), 26)
	if Cabin.fire_lit():
		draw_rect(Rect2(22, -56, 3, 5), FLAME)


## Mary Tresidder's map of the High Sierra loop (HighSierraStory): a ring of
## trail through six camps, a star by each, and gold for a loop in one go.
func _draw_loop_map() -> void:
	var r := Rect2(-18, -82, 36, 30)
	draw_rect(r.grow(2), INK)
	draw_rect(r.grow(1), WOOD_HI)
	draw_rect(r, Color("ece2c4"))
	# a granite shading and a lake or two
	draw_rect(Rect2(-16, -80, 14, 8), Color("d8ccb0"))
	draw_rect(Rect2(6, -66, 6, 3), Color(0.4, 0.55, 0.8, 0.5))
	# the loop: Tuolumne at the top right, round anticlockwise
	var camps := [Vector2(10, -76), Vector2(-4, -78), Vector2(-13, -70), Vector2(-9, -61), Vector2(0, -56), Vector2(12, -62)]
	for i in camps.size():
		draw_line(camps[i], camps[(i + 1) % camps.size()], Color("a0522d"), 1.0)
	var star := Color("e0b030") if HighSierraStory.walked_unbroken() else Color("c83a2a")
	for i in camps.size():
		draw_rect(Rect2(camps[i] - Vector2(1, 1), Vector2(2, 2)), Color("3a3a5a") if i == 0 else star)
	# your name at the bottom
	draw_line(Vector2(-12, -54), Vector2(4, -54), Color("3a3a5a"), 1.0)


## The Army's patrol map: a tracing, the route in red ink from the top right
## down to the left, a T at each blaze, and the pencil line where it stops.
func _draw_patrol_map() -> void:
	var r := Rect2(-15, -80, 30, 24)
	draw_rect(r.grow(1), INK)
	draw_rect(r, Color("ece2c4"))
	draw_rect(Rect2(-13, -78, 9, 6), Color("d8ccb0"))
	var stops := [Vector2(10, -77), Vector2(8, -71), Vector2(1, -68), Vector2(-4, -63), Vector2(-8, -66)]
	for i in stops.size() - 1:
		draw_line(stops[i], stops[i + 1], Color("a0522d"), 1.0)
	for at: Vector2 in stops:
		draw_rect(Rect2(at - Vector2(1, 1), Vector2(3, 1)), Color("3a3a5a"))
		draw_rect(Rect2(at, Vector2(1, 2)), Color("3a3a5a"))
	# where the ink stops, a pencil line runs on a little
	draw_line(Vector2(-8, -66), Vector2(-12, -60), Color("9a9a9a"), 1.0)
	draw_rect(Rect2(-1, -82, 2, 2), IRON_HI)


## Two charcoal rubbings in one pine frame: the T and the herder's sheep.
func _draw_rubbings() -> void:
	var r := Rect2(-14, -80, 28, 20)
	draw_rect(r.grow(2), INK)
	draw_rect(r.grow(1), WOOD_HI)
	draw_rect(r, Color("f1ece0"))
	# charcoal shading over the bark, with the marks left pale
	for x in [-12.0, 2.0]:
		draw_rect(Rect2(x, -78, 10, 16), Color(0.22, 0.2, 0.19, 0.85))
	draw_rect(Rect2(-10, -76, 6, 2), Color("e8e2d2"))
	draw_rect(Rect2(-8, -74, 2, 9), Color("e8e2d2"))
	# the sheep: a round body, legs, a curl
	draw_rect(Rect2(4, -73, 6, 4), Color("e8e2d2"))
	draw_rect(Rect2(9, -75, 2, 2), Color("e8e2d2"))
	for x in [4.0, 6.0, 8.0]:
		draw_rect(Rect2(x, -69, 1, 3), Color("e8e2d2"))
	draw_rect(Rect2(3, -74, 1, 1), Color("e8e2d2"))


## Ansel's print of Donohue Pass: a pass between dark peaks, a river below.
func _draw_pass_print() -> void:
	var r := Rect2(-11, -80, 22, 26)
	draw_rect(r.grow(2), INK)
	draw_rect(r.grow(1), Color("e8e4dc"))
	draw_rect(Rect2(-8, -77, 16, 20), Color("6a6a6a"))
	draw_colored_polygon(PackedVector2Array([Vector2(-8, -66), Vector2(-4, -74), Vector2(-1, -69), Vector2(2, -71), Vector2(8, -63), Vector2(8, -57), Vector2(-8, -57)]), Color("2a2a2a"))
	draw_rect(Rect2(-3, -70, 4, 2), Color("f0f0f0"))
	draw_line(Vector2(-6, -57), Vector2(2, -62), Color("d0d0d0"), 1.0)


## Hodges's permit, pinned up, with a scrap of bark beside it.
func _draw_permit() -> void:
	var r := Rect2(-9, -76, 14, 18)
	draw_rect(r.grow(1), INK)
	draw_rect(r, PAPER)
	for y in [-72.0, -69.0, -66.0]:
		draw_line(Vector2(-7, y), Vector2(3, y), Color("8a8070"), 1.0)
	# Hodges's stamp: gold for a walk in one go
	draw_circle(Vector2(0, -62), 3.0, Color("e0b030") if QuestLog.is_unlocked(ThroughHike.UNBROKEN) else Color(0.7, 0.2, 0.2, 0.8))
	draw_rect(Rect2(-3, -78, 2, 2), IRON_HI)
	draw_rect(Rect2(7, -72, 4, 10).grow(1), INK)
	draw_rect(Rect2(7, -72, 4, 10), Color("8a5a3a"))


func _draw_prints() -> void:
	for x in [-14.0, 14.0]:
		var r := Rect2(x - 10, -78, 20, 24)
		draw_rect(r.grow(2), INK)
		draw_rect(r.grow(1), Color("e8e4dc"))
		draw_rect(Rect2(x - 7, -75, 14, 18), Color("2a2a2a"))
		if x < 0.0:
			# Half Dome in snow
			draw_colored_polygon(PackedVector2Array([Vector2(x - 6, -58), Vector2(x - 2, -72), Vector2(x + 4, -72), Vector2(x + 6, -58)]), Color("b8b8b8"))
			draw_rect(Rect2(x - 7, -60, 14, 3), Color("f0f0f0"))
		else:
			# an oak at dawn
			draw_rect(Rect2(x - 7, -75, 14, 6), Color("8a8a8a"))
			draw_circle(Vector2(x, -67), 5.0, Color("4a4a4a"))
			draw_rect(Rect2(x - 1, -64, 2, 7), Color("1a1a1a"))


## The fire behind the baked cookstove's firebox door.
func _draw_stove() -> void:
	if Cabin.fire_lit():
		draw_rect(Rect2(6, -16, 10, 6), FLAME)
		draw_rect(Rect2(8, -14, 6, 3), FLAME_HI)


# ------------------------------------------------- the homestead's additions

const GRANITE := CampPiece.GRANITE
const GRANITE_HI := CampPiece.GRANITE_HI
const GRANITE_SHADE := CampPiece.GRANITE_SHADE
const GRANITE_DARK := CampPiece.GRANITE_DARK
const CREAM := Color("ece2c4")
const PARKS_BROWN := Color("6a4426")


func _draw_porch_bench() -> void:
	_shadow(42, 6)
	_box(Rect2(-20, -14, 40, 4), WOOD_HI)
	_box(Rect2(-20, -24, 40, 3), WOOD)
	for x: float in [-18.0, 16.0]:
		draw_rect(Rect2(x, -21, 2, 21), WOOD_DARK)


func _draw_stone_steps() -> void:
	for i in 3:
		var s := Rect2(-17 + i * 2, -10 + i * 5, 34 - i * 4, 5)
		draw_rect(s.grow(1), INK)
		draw_rect(s, GRANITE if i % 2 == 0 else GRANITE_SHADE)
		draw_rect(Rect2(s.position, Vector2(s.size.x, 1)), GRANITE_HI)
		draw_rect(Rect2(s.position.x + 6 + i * 5, s.position.y + 2, 3, 1), GRANITE_DARK)


func _draw_boot_scraper() -> void:
	_box(Rect2(-7, -5, 14, 5), GRANITE_SHADE)
	draw_rect(Rect2(-5, -10, 2, 6), IRON)
	draw_rect(Rect2(3, -10, 2, 6), IRON)
	draw_rect(Rect2(-5, -10, 10, 2), IRON_HI)


func _draw_homestead_sign() -> void:
	_shadow(14, 4)
	draw_rect(Rect2(-2, -30, 4, 30).grow(1), INK)
	draw_rect(Rect2(-2, -30, 4, 30), PARKS_BROWN)
	# a routed board in the camps' brown and cream, pointing to the cabin
	var board := PackedVector2Array([Vector2(-24, -42), Vector2(20, -42), Vector2(27, -36), Vector2(20, -30), Vector2(-24, -30)])
	var rim := PackedVector2Array([Vector2(-25, -43), Vector2(21, -43), Vector2(29, -36), Vector2(21, -29), Vector2(-25, -29)])
	draw_colored_polygon(rim, INK)
	draw_colored_polygon(board, PARKS_BROWN)
	draw_rect(Rect2(-21, -39, 36, 1), CREAM)
	draw_rect(Rect2(-21, -36, 26, 1), CREAM)
	draw_rect(Rect2(8, -36, 1, 1), CREAM)
	draw_rect(Rect2(10, -36, 2, 1), Color(CREAM, 0.6))


func _draw_hetch_sketch() -> void:
	var r := Rect2(-11, -80, 22, 18)
	draw_rect(r.grow(1), INK)
	draw_rect(r, PAPER)
	# Kolana Rock, the valley floor, a fall on the right, in pencil
	draw_colored_polygon(PackedVector2Array([Vector2(-10, -64), Vector2(-6, -76), Vector2(-2, -66), Vector2(-2, -64)]), Color("9a9a9a"))
	draw_line(Vector2(-10, -66), Vector2(10, -66), Color("8a8a8a"), 1.0)
	draw_line(Vector2(6, -78), Vector2(6, -67), Color("b0b0b0"), 1.0)
	draw_rect(Rect2(-1, -62, 1, 4), IRON_HI)


func _draw_rail_lantern() -> void:
	_shadow(12, 4)
	var red := Color("b8322a")
	# bail, cap, red globe, base
	draw_rect(Rect2(-4, -26, 8, 1), IRON)
	draw_rect(Rect2(-5, -25, 1, 4), IRON)
	draw_rect(Rect2(4, -25, 1, 4), IRON)
	draw_rect(Rect2(-5, -21, 10, 3).grow(1), INK)
	draw_rect(Rect2(-5, -21, 10, 3), IRON)
	draw_rect(Rect2(-4, -18, 8, 11).grow(1), INK)
	draw_rect(Rect2(-4, -18, 8, 11), red)
	draw_rect(Rect2(-3, -17, 2, 8), red.lightened(0.45))
	draw_rect(Rect2(-6, -7, 12, 4).grow(1), INK)
	draw_rect(Rect2(-6, -7, 12, 4), IRON)
	draw_rect(Rect2(-6, -7, 12, 1), IRON_HI)


func _draw_mule_bell() -> void:
	_shadow(10, 4)
	# an oak post with a crossarm, the bell on a leather strap
	draw_rect(Rect2(-1, -34, 3, 34).grow(1), INK)
	draw_rect(Rect2(-1, -34, 3, 34), WOOD)
	draw_rect(Rect2(-1, -34, 10, 2), WOOD_DARK)
	draw_rect(Rect2(6, -32, 1, 5), Color("6a4022"))
	var brass := Color("c8a040")
	draw_colored_polygon(PackedVector2Array([Vector2(4, -27), Vector2(9, -27), Vector2(11, -19), Vector2(2, -19)]), INK)
	draw_colored_polygon(PackedVector2Array([Vector2(5, -26), Vector2(8, -26), Vector2(10, -20), Vector2(3, -20)]), brass)
	draw_rect(Rect2(5, -25, 1, 4), brass.lightened(0.4))
	draw_rect(Rect2(6, -19, 1, 2), IRON)


## Matthes's plane-table sheet of the south rim, tacked to the front of the
## writing desk: contours in pencil, the lake in blue, the trail up to the
## Survey's cook fly and a red square for the kitchen.
func _draw_field_sheet() -> void:
	var r := Rect2(-2, -28, 18, 14)
	draw_rect(r.grow(1), INK)
	draw_rect(r, PAPER)
	for i in 2:
		draw_arc(Vector2(4, -20), 2.5 + i * 3.0, PI * 0.9, PI * 2.1, 8, Color("a08a6a"), 1.0)
	draw_rect(Rect2(10, -27, 5, 3), Color("6a9ac0"))
	draw_line(Vector2(-1, -15), Vector2(10, -24), Color("8a5a3a"), 1.0)
	draw_rect(Rect2(11, -23, 2, 2), Color("b3362b"))
	draw_rect(Rect2(6, -29, 2, 2), IRON_HI)


func _draw_lamon_note() -> void:
	# a sheet tacked to the log wall with one nail
	var r := Rect2(-5, -76, 11, 14)
	draw_rect(r.grow(1), INK)
	draw_rect(r, PAPER)
	for i in 4:
		draw_rect(Rect2(-3, -73 + i * 3, 7 - (i % 2) * 2, 1), Color("6a6a7a"))
	draw_rect(Rect2(0, -77, 1, 2), IRON)


