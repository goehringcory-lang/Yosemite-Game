class_name CampFestivalSite
extends Node2D
## How a High Sierra Camp is dressed for its festival (Festivals.CAMP_FESTIVALS),
## put out by CampFestivalField by the camp's dining tent:
## - Megatron (Glen Aulin): the cardboard-box bear goes up through the first
##   days of fall with a stepladder against him, and stands headless on the
##   night until you bring his head. At the end of the party he's lit
##   (by Cobble, or by you with Cobble's torch) and burns while lanterns ring
##   him and guests cheer (MegatronBurn); after the party's hours he's a heap
##   of embers. The day after, the ash has gone out on the mules.
## - Sunrise Prom: the bedsheet banner and paper stars all day; at night
##   strings of lights, couples slow-dancing in hiking boots, a guitar and a
##   washtub bass.
## - The Merced Lake Beach Party: bunting and a lemonade cooler; guests
##   dancing in the afternoon and lanterns at dusk.
## - Space Camp (Vogelsang): the cardboard rocket; at night guests looking up
##   by red headlamp light (red keeps your eyes dark-adapted).
## - High Camp Christmas (all five): a tree of green army blankets on a tent
##   pole (nobody cuts one in a wilderness), parcels under it, everybody's
##   hiking socks on a line, guests swapping presents, and one of the crew as
##   Santa. The lights come on as it gets dark.
## No speakers, and lanterns and solar string lights only (Megatron is the
## one fire).

const PROPS := "res://assets/sprites/high_sierra/festival/"
const COOLER_TEX := preload("res://assets/sprites/curry/cooler.png")
## Who comes to the parties: the looks of guests and hikers.
const GUESTS := ["visitor_backpacker", "traveler_thru_hiker", "traveler_day_hiker", "visitor_camper",
	"visitor_photographer", "hetchy_backpacker", "visitor_tourist", "traveler_camp_kid",
	"visitor_painter", "visitor_angler"]
const LOOKS := "res://data/characters/visitors/%s.tres"
## The crew member in the Santa hat and beard (tools/art32/camp_life_people.gd).
const SANTA_LOOK := {"skin": "e0ac7e", "hair": "f0ece0", "beard": "long", "beard_color": "f0ece0", "hat": "toboggan", "hat_color": "c0302a",
	"hat_band": "f5eee0", "top": "c0302a", "top_style": "coat", "top2": "f0ece0", "bottom": "8a2a24", "belt": "2a2420", "shoes": "2a2420"}
const SANTA_SHEET := "res://assets/sprites/people/camp_life/santa.png"
const WARM := Color(1.0, 0.78, 0.45)
const RED_LAMP := Color(1.0, 0.25, 0.2)

## Where everything stands, from the site's middle, for each festival:
## "prop" the big piece, "lights" lantern poles, "guests" [offset, pose,
## facing], with pose cheer / sway / dance / play / look_up, swap_a and
## swap_b (two facing each other, handing presents over and back) or santa.
const LAYOUTS := {
	"megatron": {
		"lights": [Vector2(-70, 10), Vector2(70, 10), Vector2(0, 52)],
		"guests": [[Vector2(-46, 30), "cheer", "up"], [Vector2(-20, 40), "cheer", "up"], [Vector2(22, 42), "cheer", "up"],
			[Vector2(48, 30), "cheer", "up"], [Vector2(-60, 46), "play", "right"]],
	},
	"sunrise_prom": {
		"lights": [Vector2(-96, 4), Vector2(96, 4)],
		"guests": [[Vector2(-62, 34), "sway", "right"], [Vector2(-42, 34), "sway", "left"],
			[Vector2(30, 30), "sway", "right"], [Vector2(50, 30), "sway", "left"],
			[Vector2(-18, 62), "sway", "right"], [Vector2(2, 62), "sway", "left"],
			[Vector2(-92, 44), "play", "right"], [Vector2(78, 60), "cheer", "left"]],
	},
	"beach_party": {
		"lights": [Vector2(-74, 4), Vector2(74, 4)],
		"guests": [[Vector2(-40, 30), "dance", "down"], [Vector2(-10, 38), "dance", "down"], [Vector2(24, 30), "dance", "down"],
			[Vector2(50, 40), "dance", "left"], [Vector2(-56, 44), "cheer", "right"]],
	},
	"space_camp": {
		"lights": [Vector2(-56, 20), Vector2(56, 20)],
		"guests": [[Vector2(-44, 30), "look_up", "up"], [Vector2(-16, 52), "look_up", "up"], [Vector2(20, 40), "look_up", "up"],
			[Vector2(48, 58), "look_up", "up"], [Vector2(-56, 64), "look_up", "up"]],
	},
	"camp_christmas": {
		"lights": [Vector2(-82, 14), Vector2(82, 14)],
		"guests": [[Vector2(-72, 40), "swap_a", "right"], [Vector2(-44, 40), "swap_b", "left"],
			[Vector2(44, 44), "swap_a", "right"], [Vector2(72, 44), "swap_b", "left"],
			[Vector2(-20, 62), "cheer", "up"], [Vector2(-52, 12), "santa", "down"]],
	},
}

static var _glow: GradientTexture2D

var festival_id := ""
var state := ""
## Megatron's fire, while he burns or as embers.
var burn: MegatronBurn
var guests: Array[Node2D] = []
var _clock := 0.0
var _lights: Array[PointLight2D] = []
## The lanterns wait for dark (a party that starts in the morning).
var _at_dusk := false


func _init() -> void:
	name = "CampFestivalSite"
	y_sort_enabled = true


## What [param camp] looks like for its festival right now: "" for nothing,
## else "<festival id>:<part>", part one of building / headless / done (for
## Megatron, done once his head's come up from the Valley) or day, plus
## ":on" while the party is on. Megatron once his party's been had (he's
## lit at the end of it): burning while it's on, then embers.
static func state_for(camp: String) -> String:
	if not HighSierraCamps.is_open(camp):
		return ""
	var megatron := Festivals.get_festival("megatron")
	if camp == megatron.camp and GameClock.season == megatron.season and GameClock.day <= megatron.day:
		if GameClock.day < megatron.day:
			return "megatron:building"
		if Festivals.went_this_year("megatron"):
			return "megatron:burning:on" if Festivals.is_on() else "megatron:embers"
		var part := "done" if Festivals.is_ready(megatron) else "headless"
		return "megatron:%s%s" % [part, ":on" if Festivals.is_on() else ""]
	var festival := Festivals.camp_today(camp)
	if festival.is_empty():
		return ""
	return "%s:day%s" % [festival.id, ":on" if Festivals.is_on() else ""]


## Builds the dressing for [param for_state] (state_for) around
## [param center_local] in [param region].
func setup(region: Region, center_local: Vector2, for_state: String) -> void:
	state = for_state
	festival_id = for_state.get_slice(":", 0)
	position = center_local
	var on := for_state.ends_with(":on")
	var layout: Dictionary = LAYOUTS.get(festival_id, {})
	match festival_id:
		"megatron":
			var finished := for_state.contains(":done") or for_state.contains(":burning")
			if for_state.contains(":embers"):
				burn = MegatronBurn.new(true)
				add_child(burn)
			else:
				_prop("megatron.png" if finished else "megatron_half.png", Vector2.ZERO, Vector2(64, 12), "Megatron")
			if for_state.contains(":burning"):
				burn = MegatronBurn.new(false, get_node("Megatron/Sprite"))
				burn.position = Vector2(0, 1)
				add_child(burn)
		"sunrise_prom":
			_prop("prom_banner.png", Vector2(0, -8), Vector2(0, 0), "PromBanner")
			add_child(_StringLights.new(Vector2(-62, -66), Vector2(-96, -26), Vector2(62, -66), Vector2(96, -26), on))
		"beach_party":
			add_child(_Bunting.new(Vector2(-74, 0), Vector2(74, 0)))
			var cooler := Sprite2D.new()
			cooler.name = "LemonadeCooler"
			cooler.texture = COOLER_TEX
			cooler.offset = Vector2(0, -12)
			cooler.position = Vector2(60, 18)
			add_child(cooler)
		"space_camp":
			_prop("space_rocket.png", Vector2.ZERO, Vector2(30, 10), "Rocket")
			if Festivals.is_ready(Festivals.get_festival("space_camp")):
				# the scope you carried up, on its tripod by the rocket
				_prop("scope_tripod.png", Vector2(40, 4), Vector2(20, 6), "Scope")
		Festivals.CHRISTMAS_ID:
			_prop("christmas_socks.png", Vector2(0, -14), Vector2.ZERO, "StockingLine")
			_prop("christmas_tree.png", Vector2.ZERO, Vector2(44, 12), "ChristmasTree")
			_prop("christmas_presents.png", Vector2(8, 12), Vector2(70, 8), "Presents")
			var strings := _StringLights.new(Vector2(-2, -84), Vector2(-84, -22), Vector2(2, -84), Vector2(84, -22), on)
			strings.at_dusk = true
			add_child(strings)
			if on:
				# all those little bulbs, as one glow on the tree
				var glow := PointLight2D.new()
				glow.name = "TreeGlow"
				glow.texture = _glow_texture()
				glow.texture_scale = 2.0
				glow.color = WARM.darkened(0.35)
				glow.position = Vector2(0, -40)
				add_child(glow)
				_lights.append(glow)
	if not on:
		return
	var grid := WalkGrid.of(region)
	var center_world := region.to_global(center_local)
	for at: Vector2 in layout.get("lights", []):
		add_child(_lantern(at, RED_LAMP if festival_id == "space_camp" else WARM))
	_at_dusk = festival_id == Festivals.CHRISTMAS_ID
	var looks := GUESTS.duplicate()
	var i := 0
	for guest: Array in layout.get("guests", []):
		var look: CharacterData = load(LOOKS % looks[(i + hash(festival_id)) % looks.size()]) \
			if ResourceLoader.exists(LOOKS % looks[(i + hash(festival_id)) % looks.size()]) else null
		if guest[1] == "santa":
			look = CharacterData.new()
			look.sprite_sheet = load(SANTA_SHEET)
		var spot := grid.nearest_open(center_world + guest[0], 4)
		# two swapping presents keep the same time
		var offset := float(i / 2) * 2.3 if str(guest[1]).begins_with("swap") else float(i) * 0.37
		var figure := _Guest.new(look, guest[1], guest[2], offset)
		figure.name = "Guest%d" % i
		figure.position = (spot if spot != Vector2.INF else center_world + guest[0]) - center_world
		add_child(figure)
		guests.append(figure)
		i += 1


func _prop(file: String, at: Vector2, feet: Vector2, prop_name: String) -> void:
	var body := StaticBody2D.new()
	body.name = prop_name
	body.position = at
	body.collision_mask = 0
	var sprite := Sprite2D.new()
	sprite.name = "Sprite"
	sprite.texture = load(PROPS + file)
	sprite.offset = Vector2(0, -sprite.texture.get_height() / 2.0 + 2.0)
	body.add_child(sprite)
	LitSprites.attach_sprite(sprite)
	if feet != Vector2.ZERO:
		var shape := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = feet
		shape.shape = box
		shape.position = Vector2(0, -feet.y / 2.0)
		body.add_child(shape)
	add_child(body)


func _lantern(at: Vector2, color: Color) -> Node2D:
	var pole := _Lantern.new()
	pole.color = color
	pole.position = at
	var light := PointLight2D.new()
	light.texture = _glow_texture()
	light.texture_scale = 1.6
	light.color = color
	light.energy = 0.9
	light.position = Vector2(0, -30)
	pole.add_child(light)
	_lights.append(light)
	return pole


static func _glow_texture() -> GradientTexture2D:
	if _glow == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.6), Color(1, 1, 1, 0.15), Color(1, 1, 1, 0)])
		_glow = GradientTexture2D.new()
		_glow.gradient = g
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(1.0, 0.5)
		_glow.width = 96
		_glow.height = 96
	return _glow


func _process(delta: float) -> void:
	_clock += delta
	# lantern flames flicker a little
	var gate := NightLight.sun_gate() if _at_dusk else 1.0
	for i in _lights.size():
		_lights[i].visible = gate > 0.0
		_lights[i].energy = gate * (0.85 + 0.08 * sin(_clock * 7.0 + i * 1.7) + 0.04 * sin(_clock * 13.0 + i))


## A guest at the party: a sprite from a visitor's sheet doing one thing
## over and over (cheering Megatron on, slow-dancing, dancing, playing an
## instrument, looking up at the stars, swapping presents).
class _Guest extends Node2D:
	## A swap, in seconds: one holds a parcel (HOLD), hands it over (HAND),
	## and the other holds it up; then the other hands one back. APART is how
	## far they stand from each other.
	const SWAP := 8.0
	const HOLD := 1.4
	const HAND := 0.7
	const APART := 28.0
	const PARCELS := [[Color("c04a3a"), Color("f0eadb")], [Color("417ea4"), Color("efcb4c")]]
	var pose := "cheer"
	var facing := Vector2i.DOWN
	var phase := 0.0
	var _sprite: Sprite2D
	var _parcel: _Parcel
	var _clock := 0.0

	func _init(look: CharacterData, for_pose: String, face: String, offset: float) -> void:
		pose = for_pose
		phase = offset
		facing = {"up": Vector2i.UP, "down": Vector2i.DOWN, "left": Vector2i.LEFT, "right": Vector2i.RIGHT}.get(face, Vector2i.DOWN)
		if look and look.sprite_sheet:
			_sprite = Sprite2D.new()
			CharacterSheet.setup(_sprite, look.sprite_sheet)
			_sprite.offset = Vector2(0, -22)
			add_child(_sprite)
			LitSprites.attach_sprite(_sprite)
		if pose.begins_with("swap") or pose == "santa":
			_parcel = _Parcel.new(PARCELS[0 if pose == "swap_a" else 1])
			add_child(_parcel)

	## Someone in a swap at [param t] seconds into it: the first half,
	## swap_a's parcel goes across; the second half, swap_b's comes back.
	## Returns the column to show, and puts their own parcel in their hands,
	## between the two, or held up by the other one.
	func _swap(t: float) -> int:
		var half := SWAP / 2.0
		var since := fposmod(t if pose == "swap_a" else t - half, SWAP)
		var giving := since < half
		if not giving:
			since -= half
		var across := clampf((since - HOLD) / HAND, 0.0, 1.0)
		_parcel.visible = giving
		_parcel.position = Vector2(facing.x * lerpf(9.0, APART if across >= 1.0 else APART - 9.0, across), -46.0 if across >= 1.0 else -13.0)
		if across > 0.0 and across < 1.0:
			return CharacterSheet.Col.REACH
		if giving:
			return CharacterSheet.Col.CARRY if across <= 0.0 else CharacterSheet.Col.STAND
		return CharacterSheet.Col.STAND if across <= 0.0 else CharacterSheet.Col.ARMS_UP

	func _process(delta: float) -> void:
		_clock += delta
		if _sprite == null:
			return
		var t := _clock + phase
		var col: int = CharacterSheet.Col.STAND
		var lift := 0.0
		var sway := 0.0
		match pose:
			"cheer":
				col = CharacterSheet.Col.ARMS_UP if int(t * 2.5) % 2 == 0 else CharacterSheet.Col.STAND
				lift = absf(sin(t * PI * 2.5)) * 3.0
			"sway":
				col = CharacterSheet.Col.STEP_A if int(t * 0.8) % 2 == 0 else CharacterSheet.Col.STEP_B
				sway = sin(t * PI * 0.8) * 2.0
			"dance":
				col = [CharacterSheet.Col.ARMS_UP, CharacterSheet.Col.STEP_A, CharacterSheet.Col.STAND, CharacterSheet.Col.STEP_B][int(t * 4.0) % 4]
				lift = absf(sin(t * PI * 2.0)) * 4.0
			"play":
				col = CharacterSheet.Col.TALK if int(t * 4.0) % 2 == 0 else CharacterSheet.Col.STAND
				lift = absf(sin(t * PI * 2.0)) * 1.0
			"look_up":
				col = CharacterSheet.Col.BLINK if CharacterSheet.blinking(t, hash(name)) else CharacterSheet.Col.STAND
			"swap_a", "swap_b":
				col = _swap(fposmod(t, SWAP))
			"santa":
				# a parcel in his arms, and a wave now and then
				var waving := fposmod(t, 7.0) < 2.4
				_parcel.visible = not waving
				_parcel.position = Vector2(0, -13)
				col = CharacterSheet.Col.CARRY if not waving else \
					(CharacterSheet.Col.WAVE_A if int(t * 4.0) % 2 == 0 else CharacterSheet.Col.WAVE_B)
		_sprite.frame = CharacterSheet.frame(_sprite.texture, facing, col)
		_sprite.position = Vector2(roundf(sway), -roundf(lift))
		queue_redraw()

	func _draw() -> void:
		GroundShadow.draw_under(self)


## A present in somebody's hands: paper and a ribbon, [paper, ribbon].
class _Parcel extends Node2D:
	var _paper: Color
	var _ribbon: Color

	func _init(colors: Array) -> void:
		name = "Parcel"
		_paper = colors[0]
		_ribbon = colors[1]

	func _draw() -> void:
		draw_rect(Rect2(-6, -5, 12, 10), Color("2c1b1a"))
		draw_rect(Rect2(-5, -4, 10, 8), _paper)
		draw_rect(Rect2(-5, 2, 10, 2), _paper.darkened(0.25))
		draw_rect(Rect2(-1, -4, 2, 8), _ribbon)
		draw_rect(Rect2(-3, -7, 2, 2), _ribbon)
		draw_rect(Rect2(1, -7, 2, 2), _ribbon)


## A lantern on a pole (a pack-out lantern, not a torch).
class _Lantern extends Node2D:
	var color := Color.WHITE
	var _clock := 0.0

	func _process(delta: float) -> void:
		_clock += delta
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(-1, -28, 2, 28), Color("4a3220"))
		draw_rect(Rect2(-3, -1, 6, 2), Color("4a3220"))
		draw_rect(Rect2(-3, -36, 6, 8), Color("2a1f1a"))
		var flicker := 0.85 + 0.15 * sin(_clock * 9.0)
		draw_rect(Rect2(-2, -35, 4, 6), Color(color.r, color.g * flicker, color.b * flicker))
		draw_rect(Rect2(-2, -38, 4, 2), Color("2a1f1a"))


## Strings of solar lights hung from the banner's poles out to two stakes,
## drooping, with bulbs in four colors. They glow once the party's on.
class _StringLights extends Node2D:
	var spans: Array = []
	var lit := false
	## Lit only once the sun's down (NightLight.sun_gate).
	var at_dusk := false
	var _clock := 0.0

	func _init(a1: Vector2, b1: Vector2, a2: Vector2, b2: Vector2, on: bool) -> void:
		name = "StringLights"
		spans = [[a1, b1], [a2, b2]]
		lit = on
		z_index = 1

	func _process(delta: float) -> void:
		_clock += delta
		if lit:
			queue_redraw()

	func _draw() -> void:
		var colors := [Color("ffd86a"), Color("f2a6c0"), Color("a8d0f0"), Color("b8f0a0")]
		var glowing := lit and (not at_dusk or NightLight.sun_gate() > 0.3)
		for span: Array in spans:
			var a: Vector2 = span[0]
			var b: Vector2 = span[1]
			# a stake at the far end
			draw_rect(Rect2(b.x - 1, b.y, 2, 26), Color("4a3220"))
			var prev := a
			for i in range(1, 13):
				var t := i / 12.0
				var p := a.lerp(b, t) + Vector2(0, sin(t * PI) * 8.0)
				draw_line(prev, p, Color("2a2420"), 1.0)
				prev = p
			for i in range(1, 12):
				var t := i / 12.0
				var p := (a.lerp(b, t) + Vector2(0, sin(t * PI) * 8.0 + 2)).round()
				var c: Color = colors[i % colors.size()]
				if glowing:
					if at_dusk:
						# bright enough to read through the night's tint
						c = Color(c.r * 2.4, c.g * 2.4, c.b * 2.4)
					var twinkle := 0.75 + 0.25 * sin(_clock * 2.0 + i * 1.3)
					draw_circle(p, 3.5, Color(c.r, c.g, c.b, 0.25 * twinkle))
					draw_rect(Rect2(p - Vector2(1, 1), Vector2(2, 3)), c.lightened(0.3))
				else:
					draw_rect(Rect2(p - Vector2(1, 1), Vector2(2, 3)), c.darkened(0.35))


## Bunting: a line of cloth flags between two posts, sagging in the middle.
class _Bunting extends Node2D:
	var a := Vector2.ZERO
	var b := Vector2.ZERO

	func _init(from: Vector2, to: Vector2) -> void:
		name = "Bunting"
		a = from
		b = to

	func _draw() -> void:
		var colors := [Color("e05a4a"), Color("f2c84a"), Color("4aa0d8"), Color("6ac05a"), Color("f08ab0")]
		for post: Vector2 in [a, b]:
			draw_rect(Rect2(post.x - 1, post.y - 34, 3, 34), Color("6a4a2c"))
			draw_rect(Rect2(post.x - 1, post.y - 34, 1, 34), Color("8a6a48"))
		var top_a := a + Vector2(0, -32)
		var top_b := b + Vector2(0, -32)
		var prev := top_a
		var count := 14
		for i in range(1, count + 1):
			var t := float(i) / count
			var p := top_a.lerp(top_b, t) + Vector2(0, sin(t * PI) * 10.0)
			draw_line(prev, p, Color("3a2a20"), 1.0)
			if i < count:
				var c: Color = colors[i % colors.size()]
				draw_colored_polygon(PackedVector2Array([p + Vector2(-4, 0), p + Vector2(4, 0), p + Vector2(0, 8)]), c)
			prev = p
