class_name CampLifePerson
extends NPC
## Someone in a High Sierra Camp's day (CampLife): a guest or one of the
## crew. Where they are and what they're doing comes from the clock alone,
## along their [member timeline] (segments CampLife.Places.timeline built
## for today): standing somewhere at something (a pose: coffee, a book,
## dishes, cards, a beer by the fire), walking the way between, or gone (in
## their tent, off up the trail). They fade in and out as they come and go,
## and stop to talk when you speak to them.

const NPC_SCENE := preload("res://scenes/story/npc.tscn")
const PROPS := preload("res://assets/sprites/people/activity_props.png")
const FADE := 0.6
## Faster than this (pixels a second) between ticks and the clock has
## jumped: put them there rather than walk.
const JUMP := 400.0
const FACES := {"up": Vector2i.UP, "down": Vector2i.DOWN, "left": Vector2i.LEFT, "right": Vector2i.RIGHT}
## Held things by ActivityProps.Prop cell.
const MUG := 0
const BOOK := 1
const PLATE := 3
const LANTERN := 6
const GUITAR := 7
## What's in hand for each pose.
const HELD := {"mug": MUG, "read": BOOK, "eat": PLATE, "eat_pack": PLATE, "serve": PLATE,
	"guitar": GUITAR, "lamp": LANTERN, "pack_lamp": LANTERN}
## Sheets loaded once.
static var _sheets := {}

## Segments of today (see CampLife.Places.timeline).
var timeline: Array = []
## guest, crew or named (one of the three crew from CampCrews).
var kind := "guest"
## What they say, by a segment's "say" (CampLife.GUEST_LINES / CREW_TALK).
var lines: Dictionary = {}
var camp := ""
var _pack_sheet: Texture2D
var _bare_sheet: Texture2D
var _seg := -1
var _shown := true
var _t := 0.0
var _phase := 0.0
var _held: Sprite2D
var _can: Node2D
var _lamp: NightLight
var _said := ""
var _region_cache: Region


## A person for [param info] (CampLife.roster) at [param at_camp], or null.
static func make(info: Dictionary, at_camp: String) -> CampLifePerson:
	var data: CharacterData
	if info.kind == "named":
		var named: CharacterData = load(info.character)
		if named == null:
			return null
		data = named.duplicate()
	else:
		data = CharacterData.new()
		data.id = info.id
		data.display_name = info.name if info.kind == "guest" else "%s (camp crew)" % info.name
		data.affiliation = str(info.get("affiliation", "High Sierra Camp guest" if info.kind == "guest" else "High Sierra Camps crew"))
		data.bio = "An invented person."
		data.sprite_sheet = _sheet(info.sheet)
		if data.sprite_sheet == null:
			return null
	data.visitor = true
	data.staff = info.kind != "guest"
	var raw: Node = NPC_SCENE.instantiate()
	raw.set_script(CampLifePerson)
	var person := raw as CampLifePerson
	person.name = "CampLife_" + str(info.id)
	person.character = data
	person.stands_still = true
	person.kind = info.kind
	person.lines = info.lines
	person.camp = at_camp
	person._pack_sheet = data.sprite_sheet
	person._bare_sheet = _sheet(info.bare) if str(info.bare) != "" else null
	person._phase = float(absi(hash(info.id)) % 1000) / 100.0
	return person


static func _sheet(path: String) -> Texture2D:
	if path == "":
		return null
	if not _sheets.has(path):
		_sheets[path] = load(path) if ResourceLoader.exists(path) else null
	return _sheets[path]


func is_out() -> bool:
	return true


func _ready() -> void:
	super._ready()
	# their things are their own (below), not ActivityProps'
	for child in get_children():
		if child is ActivityProps:
			child.queue_free()
	collision_mask = 0
	collision_layer = 0
	_held = Sprite2D.new()
	_held.name = "Held"
	_held.texture = PROPS
	_held.region_enabled = true
	_held.visible = false
	add_child(_held)
	_can = _Can.new()
	_can.name = "Can"
	_can.visible = false
	_can.tint = [Color("c8ccd0"), Color("3a6aa8"), Color("b83a2a"), Color("d8b040")][absi(hash(name)) % 4]
	add_child(_can)
	_region_cache = _find_region()
	_update(true)


## Their own day, not NPC's timetable.
func _process(delta: float) -> void:
	_idle_life(delta)


func _physics_process(delta: float) -> void:
	_t += delta
	_update(false, delta)


## The segment the clock has them on, as an index into [member timeline].
func segment_at(minutes: float) -> int:
	for i in timeline.size():
		var seg: Dictionary = timeline[i]
		if minutes >= float(seg.from) and minutes < float(seg.to):
			return i
	return -1


## Where they are for the clock now, and what they're doing.
func _update(snap: bool, delta := 0.0) -> void:
	if _talking:
		velocity = Vector2.ZERO
		return
	var m := CampLife.now()
	var i := segment_at(m)
	var seg: Dictionary = timeline[i] if i >= 0 else {"kind": "gone"}
	var changed := i != _seg
	_seg = i
	var show: bool = seg.kind != "gone"
	if show != _shown or snap:
		_set_shown(show, snap)
	if not show:
		return
	var region := _region_cache if is_instance_valid(_region_cache) else _find_region()
	if region == null:
		return
	var want: Vector2
	var dir := Vector2.ZERO
	if seg.kind == "walk":
		var points: PackedVector2Array = seg.points
		var length := Travelers.length_of(points)
		var f := clampf((m - float(seg.from)) / maxf(float(seg.to) - float(seg.from), 0.001), 0.0, 1.0)
		var at: Array = Travelers.point_along(points, f * length)
		want = region.to_global(at[0])
		dir = at[1]
	else:
		want = region.to_global(seg.at)
	var step := want - global_position
	if snap or (changed and seg.kind != "walk" and step.length() > 48.0) or (delta > 0.0 and step.length() / delta > JUMP):
		global_position = want
		var smooth := get_node_or_null("SmoothMotion") as SmoothMotion
		if smooth:
			smooth.settle()
	elif step.length() > 0.05:
		velocity = step / maxf(delta, 0.0001)
		move_and_slide()
		global_position = want
	var walking: bool = seg.kind == "walk" and step.length() > 0.05
	if walking:
		if dir != Vector2.ZERO:
			_face(dir)
		_walk_time += delta
	else:
		velocity = Vector2.ZERO
		var face: Vector2 = seg.get("face", Vector2.ZERO)
		if face != Vector2.ZERO and region.to_local(global_position).distance_to(face) > 4.0:
			_face(face - region.to_local(global_position))
	_set_pack(str(seg.get("pose", "")) in ["pack", "eat_pack", "pack_lamp", "unpack"] or (walking and str(seg.get("pose", "")) == "pack"))
	_pose(str(seg.get("pose", "")), walking)


## Shows or hides them, fading (or at once, [param now]).
func _set_shown(show: bool, now: bool) -> void:
	_shown = show
	set_deferred("collision_layer", 0)
	var hitbox := get_node_or_null("Hitbox") as Area2D
	if hitbox:
		hitbox.set_deferred("monitorable", show)
	if now:
		visible = show
		modulate.a = 1.0 if show else 0.0
		return
	visible = true
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 1.0 if show else 0.0, FADE)
	if not show:
		tween.tween_callback(func() -> void: visible = _shown)


func _set_pack(on: bool) -> void:
	if _sprite == null or _bare_sheet == null:
		return
	var want := _pack_sheet if on else _bare_sheet
	if _sprite.texture != want:
		_sprite.texture = want


## The frame for [param pose], and what's in their hands.
func _pose(pose: String, walking: bool) -> void:
	if _sprite == null:
		return
	var t := _t + _phase
	var col: int = CharacterSheet.Col.STAND
	var lift := 0.0
	var held := int(HELD.get(pose, -1))
	var can := false
	var sip := false
	if walking:
		var cycle: Array = CharacterSheet.HAUL_WALK if pose == "haul" else CharacterSheet.WALK
		col = cycle[int(_walk_time / (FRAME_TIME / 2.0)) % cycle.size()]
		if pose != "haul":
			col = CharacterSheet.walk_col(_sprite.texture, _walk_time / (FRAME_TIME / 2.0))
		held = LANTERN if _dark() else -1
	else:
		var blink := CharacterSheet.blinking(t, _name_hash)
		match pose:
			"stretch":
				var beat := int(t * 0.5) % 6
				col = CharacterSheet.Col.ARMS_UP if beat == 0 else (CharacterSheet.Col.BLINK if blink else CharacterSheet.Col.STAND)
			"pack", "unpack":
				col = CharacterSheet.Col.CROUCH if int(t * 0.7) % 3 != 2 else CharacterSheet.Col.STAND
			"read", "eat", "eat_pack", "sit":
				col = CharacterSheet.Col.SIT_BLINK if blink else CharacterSheet.Col.SIT
			"mug":
				col = CharacterSheet.Col.BLINK if blink else CharacterSheet.Col.STAND
			"serve":
				# plates out, a word to each
				var beat := int(t * 1.5) % 5
				col = [CharacterSheet.Col.REACH, CharacterSheet.Col.STAND, CharacterSheet.Col.TALK, CharacterSheet.Col.STAND, CharacterSheet.Col.BLINK][beat]
				if beat == 0:
					held = -1
			"stir":
				col = CharacterSheet.Col.STIR_A if int(t * 3.0) % 2 == 0 else CharacterSheet.Col.STIR_B
				if int(t * 0.25) % 4 == 3:
					col = CharacterSheet.Col.STAND
			"dishes":
				col = CharacterSheet.Col.STIR_A if int(t * 2.4) % 2 == 0 else CharacterSheet.Col.STIR_B
				if int(t * 0.3) % 5 == 4:
					col = CharacterSheet.Col.REACH
			"haul":
				col = CharacterSheet.Col.HAUL if int(t * 0.5) % 4 != 3 else CharacterSheet.Col.CROUCH
			"cards":
				col = CharacterSheet.Col.SIT
				if int(t * 0.6) % 4 == 1:
					col = CharacterSheet.Col.TALK if int(t * 6.0) % 2 == 0 else CharacterSheet.Col.SIT
				elif blink:
					col = CharacterSheet.Col.SIT_BLINK
			"hacky":
				# a kick, a hop, watching it come down
				var beat := int(t * 3.0) % 6
				col = [CharacterSheet.Col.STEP_A, CharacterSheet.Col.STAND, CharacterSheet.Col.STEP_B, CharacterSheet.Col.ARMS_UP, CharacterSheet.Col.STAND, CharacterSheet.Col.BLINK][beat]
				lift = 2.0 if beat == 3 else 0.0
			"beer":
				col = CharacterSheet.Col.SIT_BLINK if blink else CharacterSheet.Col.SIT
				can = true
				# a sip now and then, and a laugh
				var cycle := fmod(t, 9.0)
				sip = cycle < 1.1
				if cycle > 5.0 and cycle < 5.8:
					col = CharacterSheet.Col.TALK if int(t * 6.0) % 2 == 0 else CharacterSheet.Col.SIT
			"guitar":
				col = CharacterSheet.Col.SIT
				lift = 0.0
			_:
				col = CharacterSheet.Col.BLINK if blink else (CharacterSheet.Col.BREATHE if CharacterSheet.breathing(t, _name_hash) else CharacterSheet.Col.STAND)
	if pose in ["lamp", "pack_lamp"] and not walking and not _dark():
		held = -1
	_sprite.frame = CharacterSheet.frame(_sprite.texture, facing, col)
	_sprite.position = Vector2(0, -roundf(lift))
	_show_held(held, col)
	_show_can(can, sip, col)
	_set_lamp(held == LANTERN)


func _dark() -> bool:
	var m := GameClock.minutes
	return m >= 20 * 60 + 15 or m < 6 * 60


## Puts [param prop] (an ActivityProps cell, or -1) in their hands.
func _show_held(prop: int, col: int) -> void:
	var show := prop >= 0 and (ActivityProps.HANDS.has(facing) or prop == LANTERN)
	if show:
		_held.region_rect = Rect2(prop * ActivityProps.CELL, 0, ActivityProps.CELL, ActivityProps.CELL)
		if prop == LANTERN:
			var side := -1.0 if facing == Vector2i.LEFT or facing == Vector2i.UP else 1.0
			_held.position = Vector2(ActivityProps.LANTERN_AT.x * side, ActivityProps.LANTERN_AT.y)
			_held.z_index = -1 if facing == Vector2i.UP else 1
		else:
			_held.position = ActivityProps.HANDS[facing]
			_held.z_index = 1
			if col == CharacterSheet.Col.SIT or col == CharacterSheet.Col.SIT_BLINK or col == CharacterSheet.Col.TALK:
				_held.position.y += 3.0
		_held.flip_h = facing == Vector2i.LEFT
	if _held.visible != show:
		_held.visible = show


func _show_can(show: bool, sip: bool, col: int) -> void:
	var visible_now := show and facing != Vector2i.UP
	_can.visible = visible_now
	if not visible_now:
		return
	var hand: Vector2 = ActivityProps.HANDS.get(facing, Vector2(0, -13))
	var at := hand + Vector2(2.0 if facing != Vector2i.LEFT else -2.0, 3.0)
	if sip:
		# up to the mouth
		at = Vector2(1.0 if facing == Vector2i.RIGHT else (-1.0 if facing == Vector2i.LEFT else 3.0), -21.0)
	_can.position = at.round()
	_can.z_index = 1


## A small lantern light while one's in hand after dark (the few nearest).
func _set_lamp(on: bool) -> void:
	if on and _lamp == null:
		_lamp = NightLight.new()
		_lamp.name = "Lamp"
		_lamp.strength = 0.55
		_lamp.radius = 56.0
		_lamp.flicker = 0.25
		_lamp.position = Vector2(0, -10)
		add_child(_lamp)
	elif not on and _lamp:
		_lamp.queue_free()
		_lamp = null


## What they say now: about what they're doing.
func line_now() -> String:
	var seg: Dictionary = timeline[_seg] if _seg >= 0 and _seg < timeline.size() else {}
	var key: String = str(seg.get("say", ""))
	var pool: Array = []
	if key == "fire" and camp in CampLife.NO_FIRE:
		pool = CampLife.VOGELSANG_FIRE
	elif lines.has(key):
		pool = lines[key]
	if kind == "named" and key != "fire" and key != "night":
		pool = []
	if pool.is_empty():
		pool = Array(character.idle_lines) if character else []
	if pool.is_empty():
		return "Hi there."
	var pick: String = pool[_rng.randi() % pool.size()]
	if pick == _said and pool.size() > 1:
		pick = pool[(pool.find(pick) + 1) % pool.size()]
	_said = pick
	return pick


func interact(player: Player) -> void:
	if not _shown:
		return
	_talking = true
	_last_emote = ""
	velocity = Vector2.ZERO
	var was := facing
	_face(player.global_position - global_position)
	if _sprite:
		_sprite.frame = CharacterSheet.frame(_sprite.texture, facing, CharacterSheet.Col.STAND)
	_hop()
	var speaker := character.display_name if character else ""
	await DialogueBox.say_to(player, [{"speaker": speaker, "text": line_now()}])
	facing = was
	_talking = false
	talked_to.emit()


## A can of beer in hand: a few pixels, catching the firelight.
class _Can extends Node2D:
	var tint := Color("c8ccd0")

	func _draw() -> void:
		draw_rect(Rect2(-1, -4, 3, 5), tint)
		draw_rect(Rect2(-1, -4, 3, 1), Color("e8ecee"))
		draw_rect(Rect2(1, -3, 1, 4), tint.darkened(0.3))
