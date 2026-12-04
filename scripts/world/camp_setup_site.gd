class_name CampSetupSite
extends Node2D
## A High Sierra Camp half put up, with the setup crew (CampSetupCrew) at
## it: bare tent frames on their platforms, canvas still rolled beside them,
## a stack of crates off the mules and the crew's cooler. The first day more
## of it is rolled up; the second most of the canvas is on. By day the crew
## works (CampSetupHand), after work they have a cookout round a lantern,
## and late at night only the half-built camp is there.

const COOLER_TEX := preload("res://assets/sprites/curry/cooler.png")
const NPC_SCENE := preload("res://scenes/story/npc.tscn")
const WARM := Color(1.0, 0.78, 0.45)

## Where each hand stands from the site's middle at work and at the party:
## [offset, facing].
const WORK_SPOTS := [
	[Vector2(-86, 34), "right"],
	[Vector2(-40, 10), "left"],
	[Vector2(18, 8), "right"],
	[Vector2(-12, 44), "right"],
	[Vector2(66, 46), "up"],
]
const PARTY_SPOTS := [
	[Vector2(-34, 52), "right"],
	[Vector2(-20, 30), "down"],
	[Vector2(22, 62), "left"],
	[Vector2(30, 34), "left"],
	[Vector2(6, 70), "up"],
]
## The lantern at the cookout.
const LANTERN_AT := Vector2(0, 46)

## Run-time sheets for the crew's looks (FigurePainter), drawn once.
static var _sheets: Dictionary = {}

var state := ""
var camp := ""
var hands: Array[CampSetupHand] = []
var _lights: Array[PointLight2D] = []
var _clock := 0.0


func _init() -> void:
	name = "CampSetupSite"
	y_sort_enabled = true


## Builds the half-built camp and its crew for [param for_state]
## (CampSetupCrew.state_for) around [param center_local] in [param region].
func setup(region: Region, center_local: Vector2, for_state: String) -> void:
	state = for_state
	camp = for_state.get_slice(":", 0)
	var day := int(for_state.get_slice(":", 1))
	var part := for_state.get_slice(":", 2)
	position = center_local
	# two tent frames: the first day both bare, the second one canvassed
	_frame(Vector2(-62, -2), day >= 2)
	_frame(Vector2(40, -6), false)
	var rolls: Array = [Vector2(-22, 26), Vector2(-6, 32), Vector2(10, 24)] if day < 2 else [Vector2(66, 14)]
	for i in rolls.size():
		var roll := _CanvasRoll.new()
		roll.name = "Canvas%d" % i
		roll.position = rolls[i]
		add_child(roll)
	var crates := _Crates.new()
	crates.name = "Crates"
	crates.position = Vector2(80, 30)
	add_child(crates)
	_solid(crates, Vector2(30, 10))
	var cooler := Sprite2D.new()
	cooler.name = "Cooler"
	cooler.texture = COOLER_TEX
	cooler.offset = Vector2(0, -12)
	cooler.position = Vector2(-62, 46)
	add_child(cooler)
	if part == "night":
		return
	if part == "party":
		var pole := CampFestivalSite._Lantern.new()
		pole.name = "Lantern"
		pole.color = WARM
		pole.position = LANTERN_AT
		var light := PointLight2D.new()
		light.texture = CampFestivalSite._glow_texture()
		light.texture_scale = 2.0
		light.color = WARM
		light.energy = 0.9
		light.position = Vector2(0, -30)
		pole.add_child(light)
		_lights.append(light)
		add_child(pole)
	var grid := WalkGrid.of(region)
	var center_world := region.to_global(center_local)
	var spots: Array = WORK_SPOTS if part == "work" else PARTY_SPOTS
	for i in CampSetupCrew.HANDS.size():
		var hand_info: Dictionary = CampSetupCrew.HANDS[i]
		var where: Array = spots[i]
		var want: Vector2 = center_world + where[0]
		var open := grid.nearest_open(want, 5)
		var raw: Node = NPC_SCENE.instantiate()
		raw.set_script(CampSetupHand)
		var hand := raw as CampSetupHand
		hand.name = "SetupHand%d" % i
		hand.character = character_for(i, camp, part)
		hand.stands_still = true
		hand.pose = str(hand_info.get(part, "rest"))
		hand.phase = float(i) * 0.53
		hand.facing = {"up": Vector2i.UP, "down": Vector2i.DOWN, "left": Vector2i.LEFT, "right": Vector2i.RIGHT}[where[1]]
		if i == 0 and part == "work":
			hand.say_instead = CampSetupCrew.foreman_lines(camp)
		hand.position = (open if open != Vector2.INF else want) - center_world
		add_child(hand)
		hands.append(hand)


## A tent frame on its plank platform, bare or with its canvas on.
func _frame(at: Vector2, canvassed: bool) -> void:
	var frame := _TentFrame.new()
	frame.name = "TentFrame%d" % get_child_count()
	frame.canvassed = canvassed
	frame.position = at
	add_child(frame)
	_solid(frame, Vector2(44, 12))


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


## Hand [param i]'s CharacterData for [param part] of the day at
## [param at_camp]: a visitor-style person with their own sheet and lines.
static func character_for(i: int, at_camp: String, part: String) -> CharacterData:
	var hand_info: Dictionary = CampSetupCrew.HANDS[i]
	var data := CharacterData.new()
	data.id = "hsc_setup_hand_%d" % i
	data.display_name = "%s (setup crew)" % hand_info.name
	data.visitor = true
	data.staff = true
	data.affiliation = "High Sierra Camps setup crew"
	data.bio = "One of the Teamsters who put the High Sierra Camps up each summer. An invented person."
	data.sprite_sheet = sheet(i)
	var lines := PackedStringArray()
	var pool: Array = CampSetupCrew.WORK_LINES if part == "work" else CampSetupCrew.PARTY_LINES
	for k in pool.size():
		# each hand has a few of the lines, not all of them
		if (k + i) % 2 == 0 or pool.size() <= 4:
			lines.append(CampSetupCrew.fill(pool[k], at_camp))
	data.idle_lines = lines
	return data


## Hand [param i]'s sprite sheet, painted from their look like the player's.
static func sheet(i: int) -> Texture2D:
	if not _sheets.has(i):
		var look: Dictionary = CampSetupCrew.HANDS[i].look
		_sheets[i] = ImageTexture.create_from_image(CharacterSheet.with_breath(Palette32.character_sheet(FigurePainter.new().draw_sheet(look))))
	return _sheets[i]


func _process(delta: float) -> void:
	_clock += delta
	for i in _lights.size():
		_lights[i].energy = 0.85 + 0.08 * sin(_clock * 7.0 + i * 1.7) + 0.04 * sin(_clock * 13.0 + i)


## A tent frame: a plank platform, four corner posts and a ridge pole, the
## bare wood showing, or with the white canvas laced on.
class _TentFrame extends Node2D:
	var canvassed := false

	func _draw() -> void:
		var wood := Color("8a6a48")
		var wood_dark := Color("5a4230")
		var plank := Color("a08460")
		# the platform
		draw_rect(Rect2(-24, -6, 48, 8), plank)
		for x in range(-24, 24, 8):
			draw_line(Vector2(x, -6), Vector2(x, 2), wood_dark, 1.0)
		draw_rect(Rect2(-24, 2, 48, 2), wood_dark)
		if canvassed:
			var canvas := Color("ece4d0")
			var shade := Color("c8bea6")
			draw_colored_polygon(PackedVector2Array([Vector2(-22, -6), Vector2(-22, -26), Vector2(0, -38), Vector2(22, -26), Vector2(22, -6)]), canvas)
			draw_colored_polygon(PackedVector2Array([Vector2(0, -38), Vector2(22, -26), Vector2(22, -6), Vector2(4, -6)]), shade)
			draw_rect(Rect2(-6, -20, 10, 14), Color("6a5a48"))
			draw_polyline(PackedVector2Array([Vector2(-22, -6), Vector2(-22, -26), Vector2(0, -38), Vector2(22, -26), Vector2(22, -6)]), Color("7a6e5a"), 1.0)
			return
		# bare posts and rafters
		for x in [-22, 21]:
			draw_rect(Rect2(x, -26, 2, 20), wood)
		draw_rect(Rect2(-1, -38, 2, 32), wood)
		draw_line(Vector2(-22, -26), Vector2(0, -38), wood, 2.0)
		draw_line(Vector2(22, -26), Vector2(0, -38), wood_dark, 2.0)
		draw_line(Vector2(-22, -26), Vector2(22, -26), wood_dark, 1.0)

	func _ready() -> void:
		queue_redraw()


## A roll of tent canvas, tied with rope, waiting by its frame.
class _CanvasRoll extends Node2D:
	func _draw() -> void:
		var canvas := Color("e4dac2")
		draw_rect(Rect2(-10, -7, 20, 7), canvas)
		draw_rect(Rect2(-10, -2, 20, 2), Color("b8ad94"))
		draw_circle(Vector2(10, -3.5), 3.5, Color("d4c8ae"))
		draw_circle(Vector2(10, -3.5), 1.5, Color("a89a80"))
		for x in [-5, 4]:
			draw_rect(Rect2(x, -7, 1, 7), Color("7a5a3a"))
		GroundShadow.draw_under(self)


## Wooden crates and a propane bottle, packed in on the mules.
class _Crates extends Node2D:
	func _draw() -> void:
		var wood := Color("9a7448")
		var dark := Color("6a4c2c")
		draw_rect(Rect2(-15, -12, 16, 12), wood)
		draw_rect(Rect2(-15, -12, 16, 12), dark, false, 1.0)
		draw_rect(Rect2(1, -10, 12, 10), wood.lightened(0.08))
		draw_rect(Rect2(1, -10, 12, 10), dark, false, 1.0)
		draw_rect(Rect2(-12, -22, 13, 10), wood.darkened(0.05))
		draw_rect(Rect2(-12, -22, 13, 10), dark, false, 1.0)
		draw_line(Vector2(-15, -6), Vector2(1, -6), dark, 1.0)
		# a propane bottle
		draw_rect(Rect2(15, -14, 6, 14), Color("d8d8d0"))
		draw_rect(Rect2(16, -16, 4, 2), Color("8a8a84"))
		draw_rect(Rect2(19, -14, 2, 14), Color("b0b0a8"))
