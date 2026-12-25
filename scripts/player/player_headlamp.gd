class_name PlayerHeadlamp
extends Node
## Your Trail Headlamp after dark. As night falls you stop, pull it over
## your head and click it on; its beam lies on the ground ahead of you and
## swings round as you turn. It clicks off going indoors (still on your
## head) and on again outside, and at dawn it clicks off and comes off.
## Loading a save at night you already have it on.
##
## Lives on the Player. Draws the lamp on your head over whatever look you
## made (it finds your head on each frame of your sheet), and owns the
## beam and the spill round your feet (HeadlampBeam).

## Darkness (0 day to 1 night, as NightLight reckons it) that has you put
## it on, and that it comes off under again: apart, so a flicker of dusk
## doesn't take it off and on.
const ON_DARK := 0.5
const OFF_DARK := 0.25
## Walking when night falls, you're not stopped: after this many seconds
## without a pause it just goes on as you walk.
const WAIT_FOR_PAUSE := 4.0
## The put-on: lamp in your hands, up over your head, settled on your
## forehead, the click, a beat standing. And the take-off at dawn.
const PUT_REACH := 0.25
const PUT_UP := 0.55
const PUT_SETTLE := 0.7
const PUT_END := 0.85
const OFF_UP := 0.3
const OFF_END := 0.55
## How long the lens flashes white on the click.
const FLASH := 0.08
## No more than one click in this many seconds.
const CLICK_GAP := 2.0

## The beam: a neutral cool LED white beside the warm lamps and fires.
const COLOR := Color(0.8, 0.9, 1.0)
## How far the beam reaches ahead (world pixels), and how much it's
## flattened up and down, as it lies on the ground in the 3/4 view.
const REACH := 165.0
const SQUASH := 0.7
const BEAM_ENERGY := 0.9
## The cone's share of that on High graphics, where RadianceGI's bounce and
## the mist's glow add to it: more, and the grass in the beam burnt out white.
const HIGH_SHARE := 0.5
## The spill round your feet: its radius and share of the beam.
const SPILL_RADIUS := 40.0
const SPILL_SHARE := 0.24
## Turning rate of the beam (radians a second).
const TURN_RATE := 11.0
## Seconds for the beam to come up and to die away.
const RISE := 0.12
const FALL := 0.3

## Strap, lamp housing and the lens when off.
const STRAP := Color(0.12, 0.12, 0.15)
const HOUSING := Color(0.22, 0.23, 0.27)
const LENS_OFF := Color(0.55, 0.6, 0.66)
## The lit lens (drawn added, bright enough to glow).
const LENS_ON := Color(2.4, 2.55, 2.8)

var player: Player
## On your head, and switched on.
var worn := false
var on := false
## "put_on" or "take_off" while one is playing, and seconds into it.
var anim := ""
var anim_t := 0.0
## How brightly the beam shines now, 0 to 1.
var level := 0.0
## Which way the beam points (radians, 0 is right; down the screen is PI/2).
var angle := PI / 2.0

var beam: HeadlampBeam
var spill: HeadlampBeam
var _overlay: Node2D
var _lens: Node2D
var _waiting := 0.0
var _flash := 0.0
var _last_click := -100.0
var _settled := false
var _dark := 0.0
var _last_facing := Vector2i.DOWN
## "" as usual, "red" (dim, through Dara's filter) or "off" (Stargazing).
var _courtesy := ""
## The beam through the red filter, and how much of the light gets through.
const RED := Color(1.0, 0.16, 0.1)
const RED_SHARE := 0.35
var _aim_to := PI / 2.0
## Your head on each frame of the sheet shown: frame -> Vector3i(top row,
## left and right edges of the face).
var _heads := {}
var _heads_of: Texture2D


func _init(owner_player: Player) -> void:
	player = owner_player
	name = "Headlamp"


func _ready() -> void:
	# The lights hang straight off the player, so RadianceGI and RoomLight
	# know them for the player's own.
	beam = HeadlampBeam.new()
	beam.name = "HeadlampLight"
	beam.texture = HeadlampBeam.cone_texture()
	beam.texture_scale = REACH / (HeadlampBeam.CONE_SIZE / 2.0)
	beam.color = COLOR
	beam.height = 24.0
	beam.radius = 70.0
	beam.energy = 0.0
	beam.visible = false
	player.add_child.call_deferred(beam)
	spill = HeadlampBeam.new()
	spill.name = "HeadlampSpill"
	spill.texture = HeadlampBeam.round_texture()
	spill.texture_scale = SPILL_RADIUS * 2.0 / 64.0
	spill.color = COLOR
	spill.height = 24.0
	spill.radius = SPILL_RADIUS
	spill.position = Vector2(0, -6)
	spill.energy = 0.0
	spill.visible = false
	player.add_child.call_deferred(spill)
	# drawn on the sprite, so it bobs, squashes and lifts with it
	_overlay = Node2D.new()
	_overlay.name = "HeadlampOverlay"
	_overlay.draw.connect(_draw_overlay)
	player.sprite.add_child.call_deferred(_overlay)
	_lens = Node2D.new()
	_lens.name = "HeadlampLens"
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_lens.material = add
	_lens.draw.connect(_draw_lens)
	player.sprite.add_child.call_deferred(_lens)
	Gear.changed.connect(_on_gear_changed)


## True if you have a headlamp at all.
func owned() -> bool:
	return Gear.count("headlamp") > 0


## How dark it is outside now (0 day to 1 night, NightLight's measure), or
## -1 indoors, where the world's night tint is off.
static func darkness(tree: SceneTree) -> float:
	var tint := NightLight.world_tint(tree)
	if tint == null:
		return 0.0
	if not tint.visible:
		return -1.0
	var c := tint.color
	var lum := (c.r + c.g + c.b) / 3.0
	var dark := clampf((0.9 - lum) / 0.45, 0.0, 1.0) if lum < 0.9 else 0.0
	return minf(dark, NightLight.sun_gate())


## The way the beam points, as a unit vector on screen.
func direction() -> Vector2:
	return Vector2.from_angle(angle)


## Puts it straight on (or leaves it off) for how dark it is now, with no
## animation or click: a save loaded, or the first moment in the world.
func snap() -> void:
	_dark = darkness(get_tree()) if is_inside_tree() else 0.0
	anim = ""
	_waiting = 0.0
	worn = owned() and _dark >= ON_DARK
	on = worn
	level = _target() if on else 0.0
	angle = Vector2(player.facing).angle()
	_aim_to = angle
	_last_facing = player.facing
	_settled = true
	_apply()


func _on_gear_changed() -> void:
	if not owned() and (worn or anim != ""):
		# handed back or traded: gone, light and all
		worn = false
		on = false
		anim = ""
		_apply()


func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player.sprite):
		return
	if not _settled:
		if NightLight.world_tint(get_tree()) == null:
			return
		snap()
	_dark = darkness(get_tree())
	# out on the night sky field, or taking a sky reading: off, or red with
	# Dara's filter (Stargazing.headlamp_courtesy)
	_courtesy = Stargazing.headlamp_courtesy(player)
	if _courtesy == "off" and _dark > 0.0:
		_dark = minf(_dark, OFF_DARK - 0.01)
	if player._asleep:
		# into bed it comes off; morning or not, you wake without it
		worn = false
		on = false
		anim = ""
		level = 0.0
		_apply()
		return
	if anim != "":
		_play(delta)
	else:
		_decide(delta)
	var want := _target() if on else 0.0
	level = move_toward(level, want, delta / (RISE if want > level else FALL))
	_flash = maxf(_flash - delta, 0.0)
	_aim(delta)
	_apply()


## How bright the beam should be when on: most of the way at dusk, full
## once it's properly night.
func _target() -> float:
	return lerpf(0.7, 1.0, clampf((_dark - OFF_DARK) / 0.5, 0.0, 1.0))


## Night falling, going in or out, or dawn: what to do about it.
func _decide(delta: float) -> void:
	var outdoors := _dark >= 0.0
	var night := _dark >= ON_DARK or (on and _dark >= OFF_DARK) or (worn and not on and _dark >= OFF_DARK)
	if not owned():
		# no lamp yet: the first dark evening, a card says how to earn one
		if outdoors and _dark >= ON_DARK and player.can_act:
			# never takes over a lesson already on the card
			if Lessons.current() == "" or Lessons.current() == "dark":
				Lessons.begin("dark")
		elif Lessons.current() == "dark":
			Lessons.stop("dark")
		return
	if Lessons.current() == "dark":
		Lessons.learn("dark") # you have one now
		Lessons.stop("dark")
	if outdoors and night:
		if not worn:
			if not player.can_act:
				return
			if _free_to_stop():
				_start("put_on")
				return
			_waiting += delta
			if _waiting >= WAIT_FOR_PAUSE or Rescues.current_stage() == "carry":
				# on the move or hands full: on it goes as you walk
				worn = true
				if Lessons.current() == "" or Lessons.current() == "headlamp":
					Lessons.begin("headlamp")
				_click_on()
		elif not on and player.can_act:
			# back outside: it's already on your head
			_click_on()
		return
	_waiting = 0.0
	if on:
		# indoors, or the sun's up: off it goes
		on = false
		_click()
	if worn and outdoors and _dark < OFF_DARK and player.can_act and _free_to_stop():
		_start("take_off")


## Standing about with your hands free, not in a scene or sitting down.
func _free_to_stop() -> bool:
	return player.can_act and player.ride == null and player.action == "" and not player._sitting \
			and player._real_speed < Player.STILL_SPEED and player.velocity.length() < Player.STILL_SPEED \
			and Rescues.current_stage() != "carry"


func _start(kind: String) -> void:
	anim = kind
	if kind == "put_on":
		if Lessons.current() == "" or Lessons.current() == "headlamp":
			Lessons.begin("headlamp") # the first time: it comes on by itself
	anim_t = 0.0
	_waiting = 0.0
	if player.facing == Vector2i.UP:
		# facing away you'd hide it all: turn round to do it
		player.facing = Vector2i.DOWN
		player.interaction_area.position = Vector2(Vector2i.DOWN) * 24.0
	player.hold_still = (PUT_END if kind == "put_on" else OFF_END) + 0.02


func _play(delta: float) -> void:
	anim_t += delta
	if anim == "put_on":
		if anim_t < PUT_REACH:
			player.pose("reach", 0.05)
		elif anim_t < PUT_SETTLE:
			player.pose("arms_up", 0.05)
		elif not on:
			worn = true
			_click_on()
		if anim_t >= PUT_END:
			anim = ""
	else:
		if anim_t < OFF_UP:
			player.pose("arms_up", 0.05)
		elif anim_t < OFF_END:
			player.pose("reach", 0.05)
		else:
			worn = false
			anim = ""


func _click_on() -> void:
	on = true
	Lessons.did("headlamp", "on")
	_flash = FLASH
	_click()


func _click() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_click < CLICK_GAP:
		return
	_last_click = now
	Sound.play("headlamp_click", 0.0, 0.04, 1.0 if on else 0.88)


## Swings the beam round to where you're heading (any way, walking), or the
## way you turned to face standing; held where it was otherwise.
func _aim(delta: float) -> void:
	if player.velocity.length() > Player.STILL_SPEED:
		_aim_to = player.velocity.angle()
	elif player.facing != _last_facing:
		_aim_to = Vector2(player.facing).angle()
	_last_facing = player.facing
	angle = lerp_angle(angle, _aim_to, clampf(TURN_RATE * delta, 0.0, 1.0))


## Sets the lights and redraws the lamp on your head.
func _apply() -> void:
	if beam and beam.is_inside_tree():
		var lit := level > 0.01
		var gi := RadianceGI.active()
		beam.visible = lit
		spill.visible = lit
		var share := RED_SHARE if _courtesy == "red" else 1.0
		beam.color = RED if _courtesy == "red" else COLOR
		spill.color = beam.color
		beam.gi_energy = level * BEAM_ENERGY * share * (0.4 if gi else 1.0)
		beam.energy = level * BEAM_ENERGY * share * (HIGH_SHARE if gi else 0.8)
		spill.gi_energy = level * BEAM_ENERGY * SPILL_SHARE * share
		spill.energy = spill.gi_energy
		var d := direction()
		# rotate the cone, then flatten it onto the ground in screen space
		var squash := Transform2D(Vector2(1, 0), Vector2(0, SQUASH), Vector2.ZERO)
		var t := squash * Transform2D(angle, Vector2.ZERO)
		t.origin = Vector2(0, -8)
		beam.transform = t
		beam.spot = Vector2(0, -8) + Vector2(d.x, d.y * SQUASH) * REACH * 0.55
		spill.spot = spill.position
	if _overlay:
		_overlay.queue_redraw()
		_lens.queue_redraw()


# ------------------------------------------------------------------ the lamp on your head

## Your head on [param frame] of [param sheet]: the top row with anything
## on it and the face's left and right edges ten rows down (frame pixels).
func _head(sheet: Texture2D, frame: int) -> Vector3i:
	if sheet != _heads_of:
		_heads.clear()
		_heads_of = sheet
	if _heads.has(frame):
		return _heads[frame]
	var head := Vector3i(1, 9, 22)
	var img := sheet.get_image() if sheet else null
	if img:
		if img.is_compressed():
			img.decompress()
		var cols := CharacterSheet.columns(sheet)
		var ox := (frame % cols) * CharacterSheet.FRAME.x
		var oy := (frame / cols) * CharacterSheet.FRAME.y
		var top := -1
		for y in CharacterSheet.FRAME.y:
			for x in CharacterSheet.FRAME.x:
				if img.get_pixel(ox + x, oy + y).a > 0.5:
					top = y
					break
			if top >= 0:
				break
		if top >= 0:
			var left := -1
			var right := -1
			var row := mini(top + 10, CharacterSheet.FRAME.y - 1)
			for x in CharacterSheet.FRAME.x:
				if img.get_pixel(ox + x, oy + row).a > 0.5:
					if left < 0:
						left = x
					right = x
			if left >= 0:
				head = Vector3i(top, left, right)
	_heads[frame] = head
	return head


## Where the lamp sits now in the sprite's own pixels, the row the figure
## faces (0 down, 1 up, 2 left, 3 right), and the head: or a null row when
## there's nothing to draw.
func _lamp_place() -> Dictionary:
	if not worn and anim == "":
		return {}
	if player.ride:
		# riding, your head is where the ride draws it (nowhere, unless it says)
		return player.ride.call("lamp_place") if worn and player.ride.has_method("lamp_place") else {}
	var sprite := player.sprite
	if sprite.texture == null or sprite.rotation != 0.0:
		return {}
	var cols := maxi(sprite.hframes, 1)
	var row := sprite.frame / cols
	var head := _head(sprite.texture, sprite.frame)
	var origin := Vector2(-CharacterSheet.FRAME.x / 2.0, sprite.offset.y - CharacterSheet.FRAME.y / 2.0)
	var mid := (head.y + head.z) / 2.0
	# worn: across the forehead, or at the face's edge seen side on
	var worn_at := Vector2(mid, head.x + 7)
	if row == 2:
		worn_at.x = head.y
	elif row == 3:
		worn_at.x = head.z
	var hands := Vector2(mid, head.x + 26)
	if row == 2:
		hands.x = head.y - 1
	elif row == 3:
		hands.x = head.z + 1
	var over := Vector2(worn_at.x, head.x + 1)
	var at := worn_at
	var strap := true
	if anim == "put_on":
		if anim_t < PUT_REACH:
			at = hands
			strap = false
		elif anim_t < PUT_UP:
			at = hands.lerp(over, smoothstep(PUT_REACH, PUT_UP, anim_t))
			strap = false
		elif anim_t < PUT_SETTLE:
			at = over.lerp(worn_at, smoothstep(PUT_UP, PUT_SETTLE, anim_t))
	elif anim == "take_off":
		if anim_t < OFF_UP:
			at = worn_at.lerp(over, smoothstep(0.0, OFF_UP, anim_t))
		else:
			at = over.lerp(hands, smoothstep(OFF_UP, OFF_END, anim_t))
			strap = false
	return {"origin": origin, "at": at.round(), "row": row, "head": head, "strap": strap}


func _draw_overlay() -> void:
	var place := _lamp_place()
	if place.is_empty():
		return
	var o: Vector2 = place.origin
	var at: Vector2 = place.at
	var head: Vector3i = place.head
	var row: int = place.row
	if place.strap:
		# the band round your head at the lamp's height, a pixel past the
		# face each side so it reads over hair or a hat
		var y := at.y
		_overlay.draw_rect(Rect2(o + Vector2(head.y - 1, y), Vector2(head.z - head.y + 3, 1)), STRAP)
	if row == 1:
		# from behind: the band and the battery box on it
		_overlay.draw_rect(Rect2(o + at + Vector2(-1, -1), Vector2(3, 3)), STRAP)
		return
	# the lamp's body, dark round the lens so it shows on pale hats
	var body := Rect2(at + Vector2(-2, -1), Vector2(4, 3)) if row == 0 else Rect2(at + Vector2(-1, -1), Vector2(3, 3))
	_overlay.draw_rect(Rect2(o + body.position, body.size), HOUSING)
	_overlay.draw_rect(Rect2(o + body.position, body.size), STRAP, false, 1.0)
	if not on:
		_overlay.draw_rect(Rect2(o + _lens_rect(at, row).position, _lens_rect(at, row).size), LENS_OFF)


func _lens_rect(at: Vector2, row: int) -> Rect2:
	if row == 0:
		return Rect2(at + Vector2(-1, 0), Vector2(2, 1))
	if row == 2:
		return Rect2(at + Vector2(-1, 0), Vector2(1, 1))
	return Rect2(at + Vector2(1, 0), Vector2(1, 1))


func _draw_lens() -> void:
	if not on:
		return
	var place := _lamp_place()
	if place.is_empty() or place.row == 1:
		return
	var o: Vector2 = place.origin
	var lens := _lens_rect(place.at, place.row)
	var glow := (Color(2.4, 0.4, 0.3) if _courtesy == "red" else LENS_ON) * clampf(level + 0.3, 0.0, 1.0)
	_lens.draw_rect(Rect2(o + lens.position, lens.size), glow)
	if _flash > 0.0:
		# the click: a white wink round the lens
		_lens.draw_rect(Rect2(o + lens.position - Vector2(1, 1), lens.size + Vector2(2, 2)), Color(1.6, 1.6, 1.7) * (_flash / FLASH))
