class_name CabinPiece
extends Node2D
## One thing a keeper gave for your cabin (Camp.CABIN) that you can walk up
## to and look at: the rope bed, the table, the hearth, the cookstove and
## the rest inside, and the porch chair and mailbox outside. It isn't there
## until you have it. What is indoors has a baked picture (CabinArt), with its
## shadow and any fire drawn here.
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
	"rail_lantern": Vector2(14, 4),
	"mule_bell": Vector2(12, 4),
}
## What each thing on the wall covers, for the shade it throws on the logs.
const HUNG := {
	"valley_map": [Rect2(-22, -82, 44, 34)],
	"loop_map": [Rect2(-20, -84, 40, 34)],
	"patrol_map": [Rect2(-15, -80, 30, 24)],
	"blaze_rubbings": [Rect2(-16, -82, 32, 24)],
	"pass_print": [Rect2(-13, -82, 26, 30)],
	"prints": [Rect2(-26, -80, 24, 28), Rect2(2, -80, 24, 28)],
	"trail_permit": [Rect2(-10, -77, 15, 19), Rect2(7, -73, 4, 12)],
	"hetch_sketch": [Rect2(-11, -80, 22, 18)],
	"lamon_note": [Rect2(-6, -77, 12, 16)],
}
const HUNG_SHADE := Color(0.08, 0.04, 0.06, 0.3)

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
var _art: Sprite2D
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
		_art = CabinArt.sprite(piece.id)
		# a fire is drawn over it, a shadow under it
		_art.show_behind_parent = _light != null
		add_child(_art)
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
	# gold stars on Mary's map and a gold stamp on the permit, for each walked
	# in one go
	if piece.id == "loop_map":
		_art.texture = CabinArt.texture("loop_map_gold" if HighSierraStory.walked_unbroken() else "loop_map")
	elif piece.id == "trail_permit":
		_art.texture = CabinArt.texture("trail_permit_gold" if QuestLog.is_unlocked(ThroughHike.UNBROKEN) else "trail_permit")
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

## What stands on the porch and by the path is a picture, like the yard's
## things (CampPiece.YARD): its corner, and the size of its shadow.
const PORCH := {
	"porch_chair": [Vector2(-14, -34), Vector2(20, 5)],
	"mailbox": [Vector2(-14, -44), Vector2(10, 4)],
	"porch_bench": [Vector2(-24, -32), Vector2(42, 6)],
	"stone_steps": [Vector2(-22, -14), Vector2(0, 0)],
	"boot_scraper": [Vector2(-12, -16), Vector2(0, 0)],
	"homestead_sign": [Vector2(-28, -48), Vector2(14, 4)],
}


func _draw() -> void:
	if not is_shown():
		return
	if PORCH.has(piece.id):
		var place: Array = PORCH[piece.id]
		if place[1].x > 0:
			_shadow(place[1].x, place[1].y)
		draw_texture(Cabin.art("yard/" + piece.id), place[0])
	if SHADOWS.has(piece.id):
		_shadow(SHADOWS[piece.id].x, SHADOWS[piece.id].y)
	for r: Rect2 in HUNG.get(piece.id, []):
		draw_rect(Rect2(r.position + Vector2(2, 3), r.size), HUNG_SHADE)
	match piece.id:
		"hearth": _draw_hearth()
		"kitchen": _draw_stove()
	_draw_twinkle()


func _shadow(width: float, height := 6.0) -> void:
	draw_set_transform(Vector2(0, -1), 0.0, Vector2(1.0, height / width))
	draw_circle(Vector2.ZERO, width / 2.0, SHADOW)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _fire(at: Vector2, width: float) -> void:
	# the logs, and tongues of flame over them, a column at a time
	draw_rect(Rect2(at.x - width / 2.0 + 2, at.y - 3, width - 4, 3), Color("5a3018"))
	draw_rect(Rect2(at.x - width / 2.0, at.y - 1, width, 2), Color("3a2018"))
	if not Cabin.fire_lit():
		return
	var t := Time.get_ticks_msec() / 1000.0
	var half := int(width / 2.0) - 3
	for i in range(-half, half + 1):
		var x := at.x + i
		# three tongues that lean and leap, lower toward the sides
		var leap := absf(sin(i * 0.52 + 0.9 * sin(t * 2.1))) * 0.65 + 0.35 * absf(sin(i * 1.3 - t * 3.7))
		var h := roundf((1.0 - pow(absf(i) / (half + 1.0), 2.0)) * (5.0 + 13.0 * leap))
		if h < 2.0:
			continue
		draw_rect(Rect2(x, at.y - 2 - h, 1, h), Color("d8501e"))
		if h > 4.0:
			draw_rect(Rect2(x, at.y - 2 - roundf(h * 0.72), 1, roundf(h * 0.72)), FLAME)
		if h > 7.0:
			draw_rect(Rect2(x, at.y - 2 - roundf(h * 0.4), 1, roundf(h * 0.4)), FLAME_HI)
	draw_rect(Rect2(at.x - half, at.y - 2, half * 2 + 1, 1), Color("f8d868"))


## The fire in the baked hearth, and the lantern's flame on its mantel.
func _draw_hearth() -> void:
	_fire(Vector2(0, -8), 26)
	if Cabin.fire_lit():
		draw_rect(Rect2(22, -56, 3, 5), FLAME)


## The fire behind the baked cookstove's firebox door.
func _draw_stove() -> void:
	if Cabin.fire_lit():
		draw_rect(Rect2(6, -16, 10, 6), FLAME)
		draw_rect(Rect2(8, -14, 6, 3), FLAME_HI)


const GRANITE := CampPiece.GRANITE
const GRANITE_HI := CampPiece.GRANITE_HI
const GRANITE_SHADE := CampPiece.GRANITE_SHADE
const GRANITE_DARK := CampPiece.GRANITE_DARK
