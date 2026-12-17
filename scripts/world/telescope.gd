class_name Telescope
extends Node2D
## A telescope on the Valley School field, set up for the night sky program
## (SchoolField): a big Dobsonian in its box, a refractor and a
## Schmidt-Cassegrain on tripods. Out only on program nights; during the
## program you can look through one (what you see follows the season and
## the moon), and doing so counts the night as attended (Stargazing.attend).
## Then you can stay for the rest of the program, or go on your way.

## "dob", "refractor" or "sct".
var kind := "dob"
var title := "telescope"

var _sprite: Sprite2D
var _hitbox: Area2D
var _out := false
var _busy := false

static var _textures := {}


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = texture_for(kind)
	_sprite.centered = false
	_sprite.offset = Vector2(-_sprite.texture.get_width() / 2.0, -_sprite.texture.get_height() + 1)
	add_child(_sprite)
	_hitbox = Area2D.new()
	_hitbox.name = "Hitbox"
	_hitbox.collision_layer = 4
	_hitbox.collision_mask = 0
	_hitbox.monitoring = false
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(24, 24)
	shape.shape = rect
	shape.position = Vector2(0, -10)
	_hitbox.add_child(shape)
	add_child(_hitbox)
	visible = false
	_hitbox.monitorable = false


func set_out(out: bool) -> void:
	if out == _out:
		return
	_out = out
	visible = out
	_hitbox.set_deferred("monitorable", out)


func is_out() -> bool:
	return _out


func get_prompt() -> String:
	return "Look through the %s" % title


func interact(player: Player) -> void:
	if _busy or not _out:
		return
	if not AstronomyProgram.on_field(get_tree()):
		var line := "The cap's back on. The program's over for tonight."
		if GameClock.hour < Stargazing.FROM_HOUR:
			line = "The cap's still on. The program starts at nine; the group walks over from the Welcome Center."
		elif Stargazing.on_now():
			line = "The cap's still on. Dara's group is on its way over."
		get_tree().call_group("hud", "show_message", line)
		return
	_busy = true
	player.can_act = false
	player.facing = Vector2i.UP
	player.pose("reach", 1.2)
	var box := DialogueBox.open(player)
	await box.say([{"speaker": "", "text": sight()}])
	var lore := Stargazing.attend()
	if lore != "":
		await box.say([{"speaker": "Dara Whitlow", "text": lore}])
		get_tree().call_group("hud", "show_message", "Night sky program attended. The Journal keeps what you heard.")
	var left := Stargazing.TO_HOUR * 60 - GameClock.minutes
	if left > 20:
		var pick := await box.choose("Stay for the rest of the program?", ["Stay till eleven", "Not now"])
		if pick == 0:
			box.close()
			await _stay(player, left)
			_busy = false
			return
	box.close()
	player.can_act = true
	_busy = false


## The rest of the program goes by: a fade, the clock to 10:50, and a last
## line from Dara.
func _stay(player: Player, left: int) -> void:
	var cover := ColorRect.new()
	var layer := CanvasLayer.new()
	layer.layer = 25
	cover.color = Color(0.02, 0.03, 0.06, 0.0)
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(cover)
	get_tree().root.add_child(layer)
	var tween := create_tween()
	tween.tween_property(cover, "color:a", 1.0, 0.6)
	await tween.finished
	GameClock.advance_minutes(maxi(left - 10, 0))
	var more := Stargazing.more_lore()
	Travelers.forget()
	var back := create_tween()
	back.tween_property(cover, "color:a", 0.0, 0.8)
	await back.finished
	layer.queue_free()
	var lines: Array = []
	if more != "":
		lines.append({"speaker": "Dara Whitlow", "text": more})
	lines.append({"speaker": "Dara Whitlow", "text": "That's our time. Thanks for looking up with us. Red lights on the walk back, please."})
	await DialogueBox.say_to(player, lines)
	player.can_act = true


## What you see through this scope tonight, as a line of narration.
func sight() -> String:
	var phase := GameClock.moon_phase()
	var hour := GameClock.smooth_minutes() / 60.0
	if Stargazing.moon_up(phase, hour) and Stargazing.moon_lit(phase) > 0.08 and (kind != "dob" or Stargazing.moon_lit(phase) > 0.85):
		if Stargazing.moon_lit(phase) > 0.85:
			return "The Moon fills the eyepiece, too bright to look at long. Rays of pale dust splash out from the crater Tycho."
		return "The Moon, close enough to touch. Along the edge of the dark, crater rims catch the sunrise and throw long black shadows."
	match GameClock.season:
		GameClock.Season.SPRING:
			return "A bright yellow-orange star, steady and alone: Arcturus. Nothing to see but the star itself, but what a color." \
				if kind != "sct" else "The Beehive, a loose swarm of dozens of stars in Cancer. To the eye alone it's only a faint smudge."
		GameClock.Season.FALL:
			return "A faint oval glow with a bright middle: the Andromeda Galaxy, two and a half million light-years away." \
				if kind != "refractor" else "Saturn, small and sharp, with its rings tilted like a hat brim."
	if kind == "dob":
		return "A ball of stars, packed so tight the middle is a glow: the Great Cluster in Hercules, twenty-five thousand light-years out."
	if kind == "refractor":
		return "Mizar, the middle star of the Dipper's handle, splits into two in the eyepiece, with faint Alcor beside them."
	return "Albireo, in the swan's beak: two stars side by side, one gold and one blue."


## Drawn once per kind, in the 32px style: light from the upper left, a
## dark rim. Anchored at the foot.
static func texture_for(which: String) -> Texture2D:
	if _textures.has(which):
		return _textures[which]
	var img := Image.create_empty(24, 34, false, Image.FORMAT_RGBA8)
	var rim := Color("1c1a1e")
	var leg := Color("3a3a40")
	var leg_hi := Color("6a6a72")
	match which:
		"dob":
			# the rocker box on the ground, and the fat tube tilted up in it
			_box(img, Rect2i(6, 24, 12, 10), Color("8a5a32"), Color("b07a48"), Color("5e3a1e"), rim)
			_tube(img, Vector2(12, 26), Vector2(17, 3), 4, Color("e8e4dc"), Color("b8b4ac"), rim)
			_box(img, Rect2i(15, 2, 4, 3), Color("2a2a30"), Color("4a4a52"), Color("16161a"), rim)
		"refractor":
			_tripod(img, Vector2(12, 20), leg, leg_hi, rim)
			_tube(img, Vector2(8, 22), Vector2(17, 6), 2, Color("f0ece4"), Color("c4c0b8"), rim)
			_box(img, Rect2i(16, 3, 3, 3), Color("c8a040"), Color("e8c060"), Color("8a6a20"), rim)
			_box(img, Rect2i(5, 20, 3, 3), Color("2a2a30"), Color("4a4a52"), Color("16161a"), rim)
		_:
			_tripod(img, Vector2(12, 20), leg, leg_hi, rim)
			_box(img, Rect2i(8, 9, 9, 11), Color("2c4a8a"), Color("4a6ab0"), Color("1a2e5a"), rim)
			_box(img, Rect2i(9, 7, 7, 3), Color("3a3a40"), Color("5a5a62"), Color("222226"), rim)
			_box(img, Rect2i(6, 16, 3, 3), Color("2a2a30"), Color("4a4a52"), Color("16161a"), rim)
			# a red dew heater's light, and the finder
			img.set_pixel(17, 12, Color("e04030"))
	var tex := ImageTexture.create_from_image(img)
	_textures[which] = tex
	return tex


static func _box(img: Image, r: Rect2i, mid: Color, hi: Color, shade: Color, rim: Color) -> void:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var c := mid
			if x == r.position.x or y == r.position.y:
				c = hi
			elif x == r.end.x - 1 or y == r.end.y - 1:
				c = shade
			img.set_pixel(x, y, c)
	for x in range(r.position.x - 1, r.end.x + 1):
		_px(img, x, r.position.y - 1, rim)
		_px(img, x, r.end.y, rim)
	for y in range(r.position.y, r.end.y):
		_px(img, r.position.x - 1, y, rim)
		_px(img, r.end.x, y, rim)


static func _tube(img: Image, a: Vector2, b: Vector2, half: int, mid: Color, shade: Color, rim: Color) -> void:
	var steps := int(a.distance_to(b)) + 1
	var n := (b - a).normalized().orthogonal()
	for i in steps:
		var p := a.lerp(b, float(i) / steps)
		for k in range(-half - 1, half + 2):
			var q := (p + n * k).round()
			var c := rim if absi(k) == half + 1 else (shade if k > 0 else mid)
			if img.get_pixelv(Vector2i(q)).a < 0.5 or absi(k) <= half:
				_px(img, int(q.x), int(q.y), c)


static func _tripod(img: Image, top: Vector2, leg: Color, hi: Color, rim: Color) -> void:
	for foot: Vector2 in [Vector2(5, 33), Vector2(19, 33), Vector2(12, 31)]:
		var steps := int(top.distance_to(foot)) + 1
		for i in steps:
			var p := top.lerp(foot, float(i) / steps).round()
			_px(img, int(p.x), int(p.y), leg)
			_px(img, int(p.x) - 1, int(p.y), hi if foot.x < top.x else rim)


static func _px(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)
