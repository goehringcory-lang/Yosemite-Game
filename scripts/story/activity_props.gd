class_name ActivityProps
extends Node2D
## The things people have with them as they go about their day, so you can
## see what they're doing from across a meadow: a mug or a plate at a meal,
## a book on the porch, a roasting stick or a guitar by the fire, a lantern
## swinging at their side on the way home after dark. At work their gear is
## set down beside them: a climber's rope coiled on a tarp or the rack laid
## out, a photographer's camera on its tripod, a painter's easel. A ranger
## carries a clipboard, a naturalist a field notebook, a cook a tray of
## loaves (art: tools/art32/activity_props.py). A DJ stands behind his
## decks, their lights pulsing to the beat, nodding along.
##
##   ActivityProps.pick("ansel_adams", "work", 7 * 60, false)
##       # {"held": Prop.NONE, "ground": Prop.CAMERA_TRIPOD}
##
## What shows is worked out from who they are (IdleHabits' groups), what
## their stop has them doing (Routines.ACTIVITIES) and the hour, and nothing
## is saved. Each NPC carries one of these (NPC._ready). The Native
## characters carry nothing new: their looks went through tribal review.

const SHEET: Texture2D = preload("res://assets/sprites/people/activity_props.png")
const CELL := 32

## In the order of tools/art32/activity_props.py's PROPS.
enum Prop { NONE = -1, MUG, BOOK, CLIPBOARD, PLATE, NOTEBOOK, BREAD_TRAY, LANTERN, GUITAR, STICK, ROPE_TARP, RACK_TARP, CAMERA_TRIPOD, EASEL, CAMP_POT, CHOP_BLOCK, DJ_DECKS }

## Invented people who bring a guitar to the fire or the porch.
const MUSICIANS := ["mateo_reyes", "wren_alvarez", "visitor_dirtbag"]
## Picture makers who paint rather than photograph.
const PAINTERS := ["thomas_hill", "visitor_painter"]
## Invented people who play records outside after dark: their decks stand on a
## table in front of them (Zach Jones, outside Vogelsang).
const DJS := ["visitor_zach_jones"]
## The decks' table stands this far in front of the DJ's feet.
const DECKS_AHEAD := 9.0
## The beat a DJ nods to (seconds a beat: about 118 to the minute), how far
## he reaches to the decks now and then, and his lights.
const BEAT := 0.51
const DECKS_REACH_EVERY := Vector2(2.5, 5.0)
const DECKS_LIGHT := Color(0.32, 0.62, 1.0)
## People who keep the rescue cache coiled.
const ROPE_KEEPERS := ["mateo_reyes"]

## Dark enough for a lantern from this hour, until DAWN.
const DUSK := 20 * 60
const DAWN := 6 * 60
## Hot drinks and plates steam on a cool morning or evening.
const STEAM_BEFORE := 10 * 60
const STEAM_AFTER := 17 * 60
## Where a held thing sits, from the feet, facing down, left and right (the
## people are 32x48 with their feet at the origin; their hands are about
## 14 px up). Facing away, it's hidden behind them.
const HANDS := {Vector2i.DOWN: Vector2(0, -13), Vector2i.LEFT: Vector2(-7, -14), Vector2i.RIGHT: Vector2(7, -14)}
## A lantern hangs at the side, lower down.
const LANTERN_AT := Vector2(8, -9)
## How far to the side gear is set down, and how long it takes to set it out
## or pack it up (a fade, not a pop).
const GEAR_SIDE := 18.0
## Gear worked at arm's length (the pot, the chopping block) sits closer.
const WORK_SIDE := 15.0
## Wood chips flying off a stroke of the axe: how long they're in the air.
const CHIPS_TIME := 0.4
const GEAR_FADE := 0.5
## Most lanterns lit at once, for the work the lights take.
const MAX_LANTERNS := 6
## A lantern in an area laid beside yours, farther than this from you, gives
## its light back, so the few lit ones are the ones you can see.
const LANTERN_REACH := 720.0
## Seconds between looks at what to show.
const CHECK := 0.3
## A musician by the fire plays a note now and then; standing still close by
## to listen gets a flourish.
const NOTE_EVERY := Vector2(3.5, 6.0)
const LISTEN_REACH := 72.0
const LISTEN_TIME := 2.0
const FLOURISH_AGAIN := 30.0

static var _lanterns_lit := 0
## Off for a "before" picture (tools/shots/activity_props_shot).
static var enabled := true

var _npc: NPC
var _held: Sprite2D
var _ground: Sprite2D
var _held_prop := Prop.NONE
var _ground_prop := Prop.NONE
var _ground_want := false
var _check := 0.0
var _clock := 0.0
var _light: NightLight
var _lit := false
var _steam := false
var _note := 0.0
var _listened := 0.0
var _flourished := -1000.0
var _rng := RandomNumberGenerator.new()
var _chips := 0.0
var _decks_light: NightLight
var _reach := 0.0


## What [param id] has with them doing [param activity] at [param minutes]
## past midnight, as {"held": Prop, "ground": Prop}. [param walking] is true
## between stops. [param activity] is "" for people who keep no timetable
## (they stand at their post: treated as at work) and for walkers.
static func pick(id: String, activity: String, minutes: int, walking: bool) -> Dictionary:
	var out := {"held": Prop.NONE, "ground": Prop.NONE}
	if id == "" or id in IdleHabits.REVIEWED:
		return out
	var dark := minutes >= DUSK or minutes < DAWN
	var seed := absi(hash(id))
	if walking:
		if dark:
			out.held = Prop.LANTERN
		return out
	match activity:
		"bed", "festival":
			return out
		"meal":
			out.held = Prop.MUG if minutes < STEAM_BEFORE or seed % 3 == 0 else Prop.PLATE
		"fire":
			if id in MUSICIANS:
				out.held = Prop.GUITAR
			else:
				out.held = Prop.STICK if seed % 2 == 0 else Prop.MUG
		"porch":
			if id in MUSICIANS:
				out.held = Prop.GUITAR
			elif dark:
				out.held = Prop.LANTERN
			else:
				out.held = Prop.BOOK if seed % 3 != 0 else Prop.MUG
		"walk":
			if dark:
				out.held = Prop.LANTERN
		"work", "":
			out = _work(id, seed)
			if dark and out.held == Prop.NONE and out.ground != Prop.DJ_DECKS and activity == "work":
				out.held = Prop.LANTERN
	return out


## At their post: gear set down for the climbers and picture makers, and
## something in hand for the rest.
static func _work(id: String, seed: int) -> Dictionary:
	var out := {"held": Prop.NONE, "ground": Prop.NONE}
	if id in DJS:
		out.ground = Prop.DJ_DECKS
	elif id in ROPE_KEEPERS:
		out.ground = Prop.ROPE_TARP
	elif id in IdleHabits.CLIMBERS:
		out.ground = Prop.ROPE_TARP if seed % 2 == 0 else Prop.RACK_TARP
	elif id in IdleHabits.WOODCUTTERS:
		out.ground = Prop.CHOP_BLOCK
	elif IdleHabits.is_pot_cook(id):
		out.ground = Prop.CAMP_POT
	elif id in PAINTERS:
		out.ground = Prop.EASEL
	elif id in IdleHabits.PICTURE_MAKERS:
		out.ground = Prop.CAMERA_TRIPOD
	elif id in IdleHabits.NATURALISTS:
		out.held = Prop.NOTEBOOK
	elif id in IdleHabits.COOKS or id.ends_with("_cook") or id.ends_with("baker"):
		out.held = Prop.BREAD_TRAY
	elif id in IdleHabits.RANGERS or id.contains("ranger") or id == "jo_tolliver":
		out.held = Prop.CLIPBOARD
	return out


## Which side of them their gear is set down: 1 right, -1 left.
static func gear_side_of(npc_name: String) -> float:
	return 1.0 if absi(hash(npc_name)) % 2 == 0 else -1.0


## Where [param prop] is set down beside someone whose post is [param home]
## (a DJ's decks: in front of him).
static func gear_spot(npc_name: String, home: Vector2, prop: int) -> Vector2:
	if prop == Prop.DJ_DECKS:
		return home + Vector2(0.0, DECKS_AHEAD)
	var reach := WORK_SIDE if prop == Prop.CAMP_POT or prop == Prop.CHOP_BLOCK else GEAR_SIDE
	return home + Vector2(reach * gear_side_of(npc_name), 2.0)


## True if [param prop] is set on the ground rather than held.
static func is_ground(prop: int) -> bool:
	return prop >= Prop.ROPE_TARP


static func _cell(prop: int) -> Rect2:
	return Rect2(prop * CELL, 0, CELL, CELL)


func _ready() -> void:
	name = "ActivityProps"
	_npc = get_parent() as NPC
	_rng.seed = absi(hash(str(get_path())))
	_check = _rng.randf_range(0.0, CHECK)
	_note = _rng.randf_range(NOTE_EVERY.x, NOTE_EVERY.y)
	_held = Sprite2D.new()
	_held.texture = SHEET
	_held.region_enabled = true
	_held.visible = false
	add_child(_held)


func _exit_tree() -> void:
	_set_lit(false)
	if is_instance_valid(_ground):
		_ground.queue_free()


## The thing in their hands now, and the gear set down at their spot.
func held_prop() -> int:
	return _held_prop if _held.visible else Prop.NONE


func ground_prop() -> int:
	return _ground_prop if is_instance_valid(_ground) and _ground_want else Prop.NONE


func _process(delta: float) -> void:
	if _npc == null:
		return
	_clock += delta
	_check -= delta
	if _check <= 0.0:
		_check = CHECK
		_refresh()
	_place_held()
	if _held_prop == Prop.GUITAR and _held.visible:
		_play(delta)
	if _ground_prop == Prop.DJ_DECKS:
		_spin(delta)
	if _steam or _chips > 0.0 or (_ground_prop == Prop.CAMP_POT and _ground_want):
		_chips = maxf(_chips - delta, 0.0)
		queue_redraw()


## Looks again at what they'd have with them now.
func _refresh() -> void:
	var id: String = _npc.character.id if _npc.character else ""
	var walking := _npc.is_travelling() or _npc._heading_home
	var activity := _npc.activity()
	# a traveler on their way, or anyone keeping no timetable, has nothing
	# set down; out walking they carry a lantern after dark
	if _npc is Traveler:
		walking = _npc.velocity != Vector2.ZERO
		activity = "walk" if walking else ""
	var keeps_post := _npc._stops.is_empty() and not _npc is Traveler
	if activity == "" and not walking and not keeps_post and not _npc is Traveler:
		activity = "walk"
	var want := pick(id, activity, GameClock.minutes, walking)
	if not _npc._out or not _npc.visible:
		# gone in for the night (or not about): their things go with them
		want = {"held": Prop.NONE, "ground": Prop.NONE}
	elif _npc._dozing or _indoors():
		want = {"held": Prop.NONE, "ground": want.ground if not _npc._dozing else Prop.NONE}
	if want.held == Prop.LANTERN and (_indoors() or (_npc is Traveler and AstronomyProgram.is_member(_npc.plan_id))):
		# (the night sky program carries red flashlights instead: RedFlashlight)
		want.held = Prop.NONE
	if (want.ground == Prop.CAMP_POT or want.ground == Prop.CHOP_BLOCK) and (_indoors() or not _npc.at_post()):
		# no coals or wood chips on a kitchen floor, nor out on the trail
		want.ground = Prop.NONE
	_held_prop = want.held
	if _held_prop != Prop.NONE:
		_held.region_rect = _cell(_held_prop)
	_set_ground(want.ground)
	_set_lit(_held_prop == Prop.LANTERN and _npc.is_visible_in_tree() and _near_you())
	var warm := GameClock.minutes < STEAM_BEFORE or GameClock.minutes >= STEAM_AFTER
	var steaming := (_held_prop == Prop.MUG or _held_prop == Prop.PLATE) and warm
	if steaming != _steam:
		_steam = steaming
		queue_redraw()


func _indoors() -> bool:
	var region: Region = _npc._region_of
	return region != null and region.indoors


## Puts the held thing in their hands for the way they face and the pose
## they're in (lower when crouched by the fire), hidden when they're turned
## away or have their arms up.
func _place_held() -> void:
	var show := _held_prop != Prop.NONE and _npc.visible
	var col := _npc._pose_col if _npc._pose_left > 0.0 else CharacterSheet.Col.STAND
	if col == CharacterSheet.Col.ARMS_UP or col == CharacterSheet.Col.REACH or col >= CharacterSheet.Col.WAVE_A:
		show = show and _held_prop == Prop.LANTERN
	if _npc._hauling and _npc._walking:
		# both arms round the box
		show = false
	var facing: Vector2i = _npc.facing
	if _held_prop == Prop.LANTERN:
		var side := -1.0 if facing == Vector2i.LEFT or facing == Vector2i.UP else 1.0
		_held.position = Vector2(LANTERN_AT.x * side, LANTERN_AT.y)
		# swinging a little as they walk
		if _npc._walking:
			_held.position.y += roundf(sin(_clock * 9.0))
		_held.z_index = -1 if facing == Vector2i.UP else 1
	elif HANDS.has(facing):
		_held.position = HANDS[facing]
		_held.z_index = 1
	else:
		show = false
	if col == CharacterSheet.Col.CROUCH or _npc._sit_shift > 0.0:
		_held.position.y += 5.0
	elif _npc._seated and _held_prop != Prop.LANTERN:
		# in the lap, on the knees
		_held.position.y += 3.0
	_held.flip_h = facing == Vector2i.LEFT
	if _held.visible != show:
		_held.visible = show
		queue_redraw()


## The gear at their spot: set out (fading in) when they're at work there,
## packed up (fading out) when they go.
func _set_ground(prop: int) -> void:
	var want := prop != Prop.NONE
	if want and (not is_instance_valid(_ground) or prop != _ground_prop):
		if is_instance_valid(_ground):
			_ground.queue_free()
		_ground = Sprite2D.new()
		_ground.name = "Gear_%s" % _npc.name
		_ground.texture = SHEET
		_ground.region_enabled = true
		_ground.region_rect = _cell(prop)
		_ground.offset = Vector2(0, -CELL / 2.0)
		_ground.modulate.a = 0.0
		_ground_prop = prop
		var holder := _npc.get_parent()
		if holder == null:
			return
		holder.add_child(_ground)
		_ground.global_position = gear_spot(_npc.name, _npc.gear_base(), prop)
		_ground_want = false
	if not is_instance_valid(_ground):
		return
	if want and _ground_want:
		# they may have moved their post (a new stop): carry it along
		var spot := gear_spot(_npc.name, _npc.gear_base(), _ground_prop)
		if _ground.global_position.distance_squared_to(spot) > 64.0 and _ground.modulate.a < 0.05:
			_ground.global_position = spot
	if want != _ground_want:
		_ground_want = want
		var tween := _ground.create_tween()
		tween.tween_property(_ground, "modulate:a", 1.0 if want else 0.0, GEAR_FADE)


## In the area you're in, or close enough to you in the one laid beside it,
## to be worth one of the few lantern lights.
func _near_you() -> bool:
	if not is_instance_valid(_npc._world):
		_npc._world = get_tree().get_first_node_in_group("world")
	var world := _npc._world
	if world == null or not "region" in world or world.region == null or world.region.is_ancestor_of(_npc):
		return true
	var player: Node2D = world.player if "player" in world else null
	return player != null and player.global_position.distance_squared_to(_npc.global_position) < LANTERN_REACH * LANTERN_REACH


## A lantern's warm pool of light (a NightLight, so it comes up only after
## dark and outdoors), up to MAX_LANTERNS at once.
func _set_lit(on: bool) -> void:
	if on == _lit:
		return
	if on and _lanterns_lit >= MAX_LANTERNS:
		return
	_lit = on
	_lanterns_lit += 1 if on else -1
	if on:
		if _light == null:
			_light = NightLight.new()
			_light.strength = 0.45
			_light.radius = 56.0
			_light.flicker = 0.1
			_light.halo = 0.4
			_light.outdoor_only = true
			add_child(_light)
		_light.visible = true
	elif _light:
		_light.visible = false


## By the fire with a guitar: a note now and then, and a flourish for you if
## you stop to listen.
func _play(delta: float) -> void:
	if _npc._talking or _npc._noticing:
		return
	_note -= delta
	if _note <= 0.0:
		_note = _rng.randf_range(NOTE_EVERY.x, NOTE_EVERY.y)
		Emote.ambient(_npc, "glad")
	var player := _npc._free_player()
	var listening: bool = player != null and player.global_position.distance_squared_to(_npc.global_position) < LISTEN_REACH * LISTEN_REACH \
		and ("velocity" in player and player.velocity.length_squared() < 1.0)
	_listened = _listened + delta if listening else 0.0
	if _listened >= LISTEN_TIME and _clock - _flourished > FLOURISH_AGAIN:
		_flourished = _clock
		Emote.ambient(_npc, "sparkle")


## Behind the decks after dark: the lights pulse to the beat, he nods along
## (down a pixel on each beat), reaches to the decks now and then, and a note
## floats up; stop close by to listen and he throws you a flourish.
func _spin(delta: float) -> void:
	var decks := ground_sprite()
	var on := decks != null and _npc.visible and _npc.at_post()
	_set_decks_light(on, decks)
	var sprite: Node2D = _npc._sprite
	var busy: bool = _npc._talking or _npc._noticing or _npc._walking or _npc._dozing
	if not on or busy:
		if sprite and _npc._nod == 0.0 and _npc._impact == 0.0:
			sprite.position.y = 0.0
		return
	var beat := fposmod(_clock, BEAT) / BEAT
	if _decks_light:
		_decks_light.strength = 0.3 + 0.15 * (1.0 - beat)
	if sprite and _npc._nod == 0.0 and _npc._impact == 0.0:
		sprite.position.y = 1.0 if beat < 0.3 else 0.0
	_reach -= delta
	if _reach <= 0.0:
		_reach = _rng.randf_range(DECKS_REACH_EVERY.x, DECKS_REACH_EVERY.y)
		if _npc._pose_left == 0.0 and _npc.facing == Vector2i.DOWN:
			_npc._pose_col = CharacterSheet.Col.REACH
			_npc._pose_left = BEAT
	_play(delta)


## The decks' own glow, blue off the mixer's lights (a NightLight, so only
## after dark and outdoors).
func _set_decks_light(on: bool, decks: Sprite2D) -> void:
	if on and _decks_light == null:
		_decks_light = NightLight.new()
		_decks_light.strength = 0.45
		_decks_light.radius = 72.0
		_decks_light.halo = 0.5
		_decks_light.outdoor_only = true
		add_child(_decks_light)
		_decks_light.color = DECKS_LIGHT
	if _decks_light:
		if on:
			_decks_light.global_position = decks.global_position + Vector2(0, -18)
		else:
			# (a NightLight shows itself after dark: dark it by its strength)
			_decks_light.strength = 0.0


## The gear set out beside them now (a Sprite2D in their parent), or null.
func ground_sprite() -> Sprite2D:
	return _ground if is_instance_valid(_ground) and _ground_want else null


## A stroke of the axe landing: chips fly off the block and it knocks.
func chop() -> void:
	var block := ground_sprite()
	if block == null or _ground_prop != Prop.CHOP_BLOCK:
		return
	_chips = CHIPS_TIME
	Sound.play_at("axe_chop", block.global_position, -6.0, 260.0)
	queue_redraw()


## Steam off a hot mug or plate on a cool morning or evening (or the pot on
## the coals): a few pale pixels rising and fading. Chips off the block.
func _draw() -> void:
	_draw_chips()
	if _ground_prop == Prop.CAMP_POT and ground_sprite() != null:
		var pot := to_local(_ground.global_position) + Vector2(0, -14)
		for i in 3:
			var t := fposmod(_clock * 0.6 + i / 3.0, 1.0)
			var at := pot + Vector2(roundf(sin(t * 5.0 + i * 2.0) * 1.5) - 2.0 + i * 2.0, -roundf(t * 9.0))
			draw_rect(Rect2(at, Vector2.ONE), Color(0.96, 0.93, 0.88, 0.6 * (1.0 - t)))
	if not _steam or not _held.visible:
		return
	_draw_steam()


func _draw_steam() -> void:
	for i in 3:
		var t := fposmod(_clock * 0.7 + i / 3.0, 1.0)
		var at := _held.position + Vector2(roundf(sin(t * 6.0 + i) * 1.5) - 1.0 + i, -4.0 - roundf(t * 7.0))
		draw_rect(Rect2(at, Vector2.ONE), Color(0.96, 0.93, 0.88, 0.7 * (1.0 - t)))


## Four chips of pale wood thrown up off the block and falling.
func _draw_chips() -> void:
	if _chips <= 0.0 or ground_sprite() == null:
		return
	var t := 1.0 - _chips / CHIPS_TIME
	var at := to_local(_ground.global_position) + Vector2(0, -10)
	for i in 4:
		var dir := -1.0 if i % 2 == 0 else 1.0
		var x := dir * (2.0 + i) * t * 4.0
		var y := -10.0 * t * (1.0 + i * 0.3) + 18.0 * t * t
		draw_rect(Rect2(at + Vector2(roundf(x), roundf(y)), Vector2.ONE), Color("d8b070") if i < 2 else Color("92693d"))
