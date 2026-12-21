class_name CrewTraditionSite
extends Node2D
## One of the crews' traditions as it looks in camp (CrewTraditionsField):
## - after:<festival>: the after-party, the camp's crew and friends from
##   other camps round a lantern turned low, away from the tent cabins.
## - classic: the Fletcher Creek Classic's field on the sand flat, a rope for
##   each end zone, and both crews warming up.
## - sandwiches: the sack-lunch table outside the kitchen at dawn, bread,
##   tickets on a string, paper bags, and Cass still in her grass skirt.
## - pack_out:<packer>[:loaded]: the closing string at the corral, five mules
##   at the hitch rail, the camp in a pile beside them; loaded once you've
##   helped.
## - walk_start:<walk> / walk_end:<walk>: the crew member walking home,
##   waiting to set off, or there before you at the other end.

const NPC_SCENE := preload("res://scenes/story/npc.tscn")
const MULES := preload("res://assets/sprites/pack_string.png")
const WARM := Color(1.0, 0.78, 0.45)
const OUTLINE := Color("2a1b14")

## Who stands where for each kind, from the site's middle: [who, offset,
## facing, pose]. "who" is a PEOPLE key, a role of the camp's crew
## ("@manager"), "@visitor<n>" for the after-party's visitors, or "@packer".
const LAYOUTS := {
	"after": [
		["@manager", Vector2(-36, 46), "right", "rest"],
		["@cook", Vector2(36, 48), "left", "play"],
		["@housekeeper", Vector2(-18, 76), "up", "rest"],
		["@visitor0", Vector2(20, 78), "up", "rest"],
		["@visitor1", Vector2(0, 26), "down", "cheer"],
	],
	"classic": [
		["cass", Vector2(-20, 50), "right", "rest"],
		["pip", Vector2(-50, 26), "right", "dance"],
		["lupe", Vector2(-70, 48), "right", "cheer"],
		["mags", Vector2(20, 50), "left", "rest"],
		["tobi", Vector2(50, 24), "left", "dance"],
		["wes", Vector2(70, 50), "left", "cheer"],
		["rocco", Vector2(0, 14), "down", "rest"],
	],
	"sandwiches": [
		["cass", Vector2(0, -6), "down", "cook"],
	],
	"pack_out": [
		["@packer", Vector2(-100, 18), "right", "clipboard"],
	],
	"walk_start": [
		["@guide", Vector2(0, 0), "down", "rest"],
	],
	"walk_end": [
		["@guide", Vector2(0, 0), "down", "rest"],
	],
}

var state := ""
var camp := ""
var hands: Array[CrewHand] = []
var _lights: Array[PointLight2D] = []
var _clock := 0.0


func _init() -> void:
	name = "CrewTraditionSite"
	y_sort_enabled = true


## Builds the site for [param for_state] around [param center_local] in
## [param region], at [param at_camp].
func setup(region: Region, center_local: Vector2, for_state: String, at_camp: String) -> void:
	state = for_state
	camp = at_camp
	position = center_local
	var kind := for_state.get_slice(":", 0)
	var detail := for_state.get_slice(":", 1)
	match kind:
		"after":
			_lantern(Vector2(0, 52), 1.8)
		"classic":
			var field := _Field.new()
			field.name = "Field"
			add_child(field)
		"sandwiches":
			var table := _Table.new()
			table.name = "LunchTable"
			table.position = Vector2(0, 14)
			add_child(table)
			_solid(table, Vector2(60, 10))
			_lantern(Vector2(-40, 10), 1.2)
		"pack_out":
			_string(for_state.ends_with(":loaded"))
		"walk_end":
			if detail == "breakfast_run":
				_lantern(Vector2(-22, 6), 1.0)
	var grid := WalkGrid.of(region)
	var center_world := region.to_global(center_local)
	var i := 0
	for spot: Array in LAYOUTS.get(kind, []):
		var who := _who(spot[0], kind, detail)
		if who == "":
			continue
		var data := CrewTraditions.character_of(who)
		if data == null or data.sprite_sheet == null:
			continue
		var want: Vector2 = center_world + spot[1]
		var open := grid.nearest_open(want, 5)
		var raw: Node = NPC_SCENE.instantiate()
		raw.set_script(CrewHand)
		var hand := raw as CrewHand
		hand.name = "CrewHand%d" % i
		hand.character = data
		hand.who = who
		hand.kind = for_state
		hand.stands_still = true
		hand.pose = spot[3]
		if kind == "walk_end" and detail == "breakfast_run":
			hand.pose = "cook"
		hand.phase = float(i) * 0.61
		hand.facing = {"up": Vector2i.UP, "down": Vector2i.DOWN, "left": Vector2i.LEFT, "right": Vector2i.RIGHT}[spot[2]]
		hand.position = (open if open != Vector2.INF else want) - center_world
		add_child(hand)
		hands.append(hand)
		i += 1


## Who stands at a layout's spot: [param key] as given, or filled in.
func _who(key: String, kind: String, detail: String) -> String:
	if not key.begins_with("@"):
		return key
	var role := key.trim_prefix("@")
	if role in CampCrews.ROLES:
		var id := "hsc_%s_%s" % [camp, role]
		return id if ResourceLoader.exists("res://data/characters/staff/%s.tres" % id) else ""
	if role.begins_with("visitor"):
		var visitors: Array = CrewTraditions.AFTER_PARTIES[detail].visitors
		var n := int(role.trim_prefix("visitor"))
		return visitors[n] if n < visitors.size() else ""
	if role == "packer":
		return detail
	if role == "guide":
		return CrewTraditions.WALKS[detail].guide
	return ""


func _lantern(at: Vector2, scale_light: float) -> void:
	var pole := CampFestivalSite._Lantern.new()
	pole.name = "Lantern"
	pole.color = WARM
	pole.position = at
	var light := PointLight2D.new()
	light.texture = CampFestivalSite._glow_texture()
	light.texture_scale = scale_light
	light.color = WARM
	light.energy = 0.8
	light.position = Vector2(0, -30)
	pole.add_child(light)
	_lights.append(light)
	add_child(pole)


func _solid(node: Node2D, feet: Vector2) -> void:
	var body := StaticBody2D.new()
	body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = feet
	shape.shape = box
	shape.position = Vector2(0, -feet.y / 2.0)
	body.add_child(shape)
	node.add_child(body)


## The closing string at the hitch rail: five mules, bare (waiting for their
## sawbucks to be loaded) or loaded, and the camp in a pile beside them.
func _string(loaded: bool) -> void:
	var rail := _Rail.new()
	rail.name = "HitchRail"
	rail.position = Vector2(42, 2)
	add_child(rail)
	for i in 5:
		var mule := Sprite2D.new()
		mule.name = "Mule%d" % i
		mule.texture = MULES
		mule.region_enabled = true
		var rect := Rect2(i * 48, 5 * 44, 48, 44) if not loaded else Rect2(MuleString.STAND * 48, i * 44, 48, 44)
		mule.region_rect = rect
		mule.offset = Vector2(0, -20)
		mule.position = Vector2(-50 + i * 46, 16)
		add_child(mule)
		LitSprites.attach_sprite(mule)
	if not loaded:
		var pile := _Pile.new()
		pile.name = "CampPile"
		pile.position = Vector2(54, 58)
		add_child(pile)
		_solid(pile, Vector2(64, 12))


func _process(delta: float) -> void:
	_clock += delta
	for i in _lights.size():
		_lights[i].energy = 0.75 + 0.07 * sin(_clock * 6.0 + i * 1.7) + 0.03 * sin(_clock * 13.0 + i)


## The sand flat's field: a rope laid for each end zone line and the
## sidelines, and a frisbee waiting in the middle.
class _Field extends Node2D:
	func _init() -> void:
		z_index = -6

	func _draw() -> void:
		var rope := Color("efe6cc")
		var shade := Color(0.08, 0.07, 0.1, 0.25)
		var r := Rect2(-90, 0, 180, 70)
		for k in 2:
			var c := shade if k == 0 else rope
			var o := Vector2(0, 1) if k == 0 else Vector2.ZERO
			draw_line(r.position + o, Vector2(r.end.x, r.position.y) + o, c, 1.0)
			draw_line(Vector2(r.position.x, r.end.y) + o, r.end + o, c, 1.0)
			draw_line(r.position + o, Vector2(r.position.x, r.end.y) + o, c, 1.0)
			draw_line(Vector2(r.end.x, r.position.y) + o, r.end + o, c, 1.0)
			draw_line(Vector2(r.position.x + 30, r.position.y) + o, Vector2(r.position.x + 30, r.end.y) + o, c, 1.0)
			draw_line(Vector2(r.end.x - 30, r.position.y) + o, Vector2(r.end.x - 30, r.end.y) + o, c, 1.0)
		# the disc, white with a red rim, and its shadow
		draw_rect(Rect2(-4, 35, 9, 2), shade)
		draw_rect(Rect2(-4, 32, 8, 3), OUTLINE)
		draw_rect(Rect2(-3, 32, 6, 2), Color("f5eee0"))
		draw_rect(Rect2(-3, 34, 6, 1), Color("c8382e"))


## The plank table outside the kitchen: bread loaves, a jar, paper bags in a
## row, and the night's tickets pegged on a string above.
class _Table extends Node2D:
	func _draw() -> void:
		var wood := Color("a8784a")
		var wood_dk := Color("6a4a2c")
		draw_rect(Rect2(-32, -16, 64, 4), OUTLINE)
		draw_rect(Rect2(-31, -16, 62, 3), wood)
		draw_rect(Rect2(-31, -13, 62, 1), wood_dk)
		for x in [-28, 26]:
			draw_rect(Rect2(x, -12, 3, 12), wood_dk)
		# loaves, a jar of jam, bags
		draw_rect(Rect2(-26, -21, 9, 5), Color("c88a4a"))
		draw_rect(Rect2(-25, -22, 7, 1), Color("e0a868"))
		draw_rect(Rect2(-14, -22, 4, 6), Color("8a2a4a"))
		for k in 4:
			draw_rect(Rect2(2 + k * 7, -23, 5, 7), Color("c8a878"))
			draw_rect(Rect2(2 + k * 7, -23, 5, 1), Color("e0c898"))
		# the ticket string
		draw_line(Vector2(-30, -34), Vector2(30, -34), Color("3a2a20"), 1.0)
		for k in 5:
			draw_rect(Rect2(-26 + k * 12, -33, 6, 7), Color("f2ede0"))
			draw_rect(Rect2(-25 + k * 12, -30, 4, 1), Color("6a6a70"))


## A peeled lodgepole hitch rail on two posts.
class _Rail extends Node2D:
	func _init() -> void:
		z_index = 0

	func _draw() -> void:
		var pole := Color("c9a878")
		var dk := Color("8a6a44")
		for x in [-120, 120]:
			draw_rect(Rect2(x - 2, -22, 4, 22), OUTLINE)
			draw_rect(Rect2(x - 1, -22, 2, 22), dk)
		draw_rect(Rect2(-122, -24, 244, 3), OUTLINE)
		draw_rect(Rect2(-121, -24, 242, 2), pole)


## The camp in a pile: duffels, kitchen boxes, rolled canvas, a coffee can.
class _Pile extends Node2D:
	func _draw() -> void:
		var pieces := [
			[Rect2(-30, -10, 16, 10), Color("6a7a4a")],
			[Rect2(-14, -12, 14, 12), Color("a8784a")],
			[Rect2(0, -9, 18, 9), Color("e8e2d0")],
			[Rect2(18, -11, 12, 11), Color("4a6a9a")],
			[Rect2(-8, -20, 12, 8), Color("c99a5e")],
			[Rect2(8, -16, 5, 7), Color("9a9aa0")],
		]
		for piece: Array in pieces:
			var r: Rect2 = piece[0]
			draw_rect(r.grow(1), OUTLINE)
			draw_rect(r, piece[1])
			draw_rect(Rect2(r.position, Vector2(r.size.x, 1)), (piece[1] as Color).lightened(0.2))
