class_name VolleyballCourt
extends Node2D
## The volleyball court in the Merced Lake High Sierra Camp's yard, between
## the cookhouse and the campfire ring: decomposed granite raked smooth, the
## lines a laid rope, a net patched with twine strung between two peeled
## lodgepole posts. The ball lives in a milk crate by the crew tent. No camp
## record says there's a court here; it's the game's (Fable's notes on what
## would fit a mule-supplied camp: docs/MERCED_LAKE.md).
##
## After supper, while the camps are open, the manager and the housekeeper
## walk over for a pickup game (CampCrews), and you can join it with a
## guest on your side: interact opens VolleyballScreen. Any other time the
## court is just a court, and interact reads about it.
##
## Placed by scenes/story/dressing/merced_lake.tscn, with the
## volleyball_court marker at its middle. Festivals can start a game with
## [method play] (the Merced Lake Beach Party's final, for one) and check
## [method is_busy] first.

signal game_finished(won: bool, games: int)

const SCREEN := preload("res://scripts/volleyball/volleyball_screen.gd")
const P := preload("res://scripts/climb/art/climb_paint.gd")
## The rope rectangle, and the raked ground round it, in world pixels.
const COURT := Vector2(224, 96)
const RAKED := Vector2(252, 118)
## How tall the net's top is over the ground, and its posts.
const NET_HIGH := 56
const POST_HIGH := 62
## The pickup game: after supper until dark (the crew get there at a quarter to seven), in game minutes from midnight.
const GAME_FROM := 18 * 60 + 45
const GAME_UNTIL := 21 * 60
const CAMP := "merced_lake"
## Who plays for the crew (front, back), and who heckles from the cookhouse door.
const CREW := ["hsc_merced_lake_manager", "hsc_merced_lake_housekeeper"]
const HECKLER := "hsc_merced_lake_cook"
## Friendship for a night's games with the crew (once a day), and the unlock
## for the first win.
const PLAY_POINTS := 20
const WIN_POINTS := 10
const WON := "merced_lake_volleyball_won"
const TITLE := "Volleyball court"
const ABOUT := "Granite sand raked smooth between rope lines, and a net patched with baling twine between two peeled lodgepole posts. The ball lives in a milk crate by the crew tent: it's a little soft, because nobody packed in a pump."
const WHEN := "The crew play pickup after supper, from about a quarter to seven until dark, every day the camp is open."

## Where Friendship.talked keeps the day the crew last paid out for a game
## (it is saved, so loading the evening's save doesn't pay out again).
const PLAYED_KEY := "volleyball_crew"

static var _textures := {}

var _playing := false


func _ready() -> void:
	y_sort_enabled = true
	_build()


func _build() -> void:
	var ground := Sprite2D.new()
	ground.name = "Ground"
	ground.texture = _texture("ground")
	ground.z_index = -7
	add_child(ground)
	# the far post, then the net and the near post (which sorts at the near
	# sideline, so people on the court stand behind it)
	var far := Sprite2D.new()
	far.name = "FarPost"
	far.texture = _texture("post")
	far.position = Vector2(0, -COURT.y / 2.0)
	far.offset = Vector2(0, -POST_HIGH / 2.0)
	add_child(far)
	var near := Sprite2D.new()
	near.name = "Net"
	near.texture = _texture("net")
	near.position = Vector2(0, COURT.y / 2.0)
	near.offset = Vector2(0, -(COURT.y + POST_HIGH) / 2.0 + 1)
	add_child(near)
	var crate := Sprite2D.new()
	crate.name = "BallCrate"
	crate.texture = _texture("crate")
	crate.position = Vector2(COURT.x / 2.0 + 20, -COURT.y / 2.0 + 6)
	crate.offset = Vector2(0, -6)
	add_child(crate)
	var hitbox := Area2D.new()
	hitbox.name = "Hitbox"
	hitbox.collision_layer = 4
	hitbox.collision_mask = 0
	hitbox.monitoring = false
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(96, COURT.y + 16)
	shape.shape = rect
	hitbox.add_child(shape)
	add_child(hitbox)


## True while the crew are on the court for their evening game.
static func game_on() -> bool:
	var camps: Node = Engine.get_main_loop().root.get_node_or_null("HighSierraCamps") if Engine.get_main_loop() else null
	if camps and not camps.is_open(CAMP):
		return false
	return GameClock.minutes >= GAME_FROM and GameClock.minutes < GAME_UNTIL


## True while a game on this court is being played.
func is_busy() -> bool:
	return _playing


func get_prompt() -> String:
	return "Play: Volleyball" if game_on() else "Look: %s" % TITLE


func interact(player: Player) -> void:
	if not game_on():
		get_tree().call_group("hud", "show_info", TITLE, "%s\n\n%s" % [ABOUT, WHEN])
		return
	player.can_act = false
	var box := DialogueBox.open(player)
	var manager := _name(CREW[0])
	var choice := await box.choose("%s is tossing the ball up and down. \"We're two short. Grab a side? You're with Ruth from tent nine. First to seven.\"" % manager,
		["Play", "Not tonight"], manager)
	box.close()
	if choice != 0:
		player.can_act = true
		return
	await play(player)
	player.can_act = true


## Opens the game screen against the crew (or [param crew_ids], two
## character ids) and waits for the player to leave it; game time passes for
## the rallies played. Friendship with the crew grows once a day, and the
## first win is remembered (QuestLog unlock [constant WON]).
func play(player: Node, crew_ids: Array = CREW) -> void:
	if _playing:
		return
	_playing = true
	var was_paused := GameClock.paused
	GameClock.paused = true
	var screen: VolleyballScreen = SCREEN.new()
	var people := []
	for id: String in crew_ids:
		people.append({"name": _name(id).get_slice(" ", 0), "look": look_of(id)})
	screen.setup(people, {"name": _name(HECKLER), "look": look_of(HECKLER, true)})
	player.get_tree().root.add_child(screen)
	ScreenWipe.attach(screen)
	var result: Array = await screen.finished
	var spent := screen.minutes()
	GameClock.paused = was_paused
	_playing = false
	var won: bool = result[0]
	var games: int = result[1]
	if games > 0 or result[0]:
		_reward(crew_ids, won)
	if spent > 0:
		GameClock.advance_minutes(spent)
	game_finished.emit(won, games)


func _reward(crew_ids: Array, won: bool) -> void:
	var today := Friendship.today()
	if int(Friendship.talked.get(PLAYED_KEY, -1)) != today:
		Friendship.talked[PLAYED_KEY] = today
		for id: String in crew_ids:
			Friendship.add(id, PLAY_POINTS + (WIN_POINTS if won else 0))
	if won and not QuestLog.is_unlocked(WON):
		QuestLog.unlocks.append(WON)
		QuestLog.changed.emit()
		get_tree().call_group("hud", "show_message", "You beat the Merced Lake crew at volleyball! They'll be talking about it at breakfast.")


static func _name(id: String) -> String:
	var path := "res://data/characters/staff/%s.tres" % id
	if ResourceLoader.exists(path):
		var c: Resource = load(path)
		if c and str(c.get("display_name")) != "":
			return str(c.get("display_name"))
	return "One of the crew"


## A look for the side-on figures (ClimbSprites.belayer) read off someone's
## sprite sheet; [param apron] ties one on (the cook).
static func look_of(id: String, apron := false) -> Dictionary:
	var look := {"id": "vb_" + id, "skin": "e0ac7e", "hair": "5a3a22", "hat": "", "top": "8a4a6a", "bottom": "4a4a58"}
	var path := "res://data/characters/staff/%s.tres" % id
	if ResourceLoader.exists(path):
		var c: Resource = load(path)
		var sheet: Texture2D = c.get("sprite_sheet") if c else null
		var im := sheet.get_image() if sheet else null
		if im and im.get_width() >= 32 and im.get_height() >= 48:
			if im.is_compressed():
				im.decompress()
			look["skin"] = im.get_pixel(14, 18).to_html(false)
			look["top"] = im.get_pixel(14, 28).to_html(false)
			look["bottom"] = im.get_pixel(13, 38).to_html(false)
			look["hair"] = im.get_pixel(16, 5).to_html(false)
	if apron:
		look["apron"] = "e8e2d0"
	return look


# ------------------------------------------------------------------ the art

static func _texture(key: String) -> Texture2D:
	if not _textures.has(key):
		var im: Image
		match key:
			"ground":
				im = _paint_ground()
			"post":
				im = _paint_post()
			"net":
				im = _paint_net()
			_:
				im = _paint_crate()
		_textures[key] = ImageTexture.create_from_image(im)
	return _textures[key]


const OUTLINE := Color("2a1b14")
const SAND := [Color("cdb88e"), Color("bfa97e"), Color("ad966c"), Color("97815b")]
const ROPE := Color("efe6cc")
const ROPE_SHADE := Color("9c8a5c")
const POLE := Color("d2b486")
const POLE_LIT := Color("e6cfa2")
const POLE_DARK := Color("9a7a50")
const NET := Color("eae4d2")
const TWINE := Color("d8a63b")


## The raked court: pale granite sand, darker where feet scuff it by the net
## and the ends, a ragged edge into the duff, and the rope lines.
static func _paint_ground() -> Image:
	var w := int(RAKED.x)
	var h := int(RAKED.y)
	var im := P.make(w, h)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1928
	var c := Vector2(w, h) / 2.0
	for y in h:
		for x in w:
			var d := Vector2((x - c.x) / (c.x), (y - c.y) / (c.y))
			# a rounded rectangle, roughened at its edge
			var r := pow(pow(absf(d.x), 6.0) + pow(absf(d.y), 6.0), 1.0 / 6.0)
			r += (P.smooth_noise(x * 0.15, y * 0.15, 3) - 0.5) * 0.12
			if r > 1.0:
				continue
			var edge := clampf((1.0 - r) / 0.08, 0.0, 1.0)
			if edge < 1.0 and not P.dither(x, y, edge):
				continue
			var v := P.smooth_noise(x * 0.08, y * 0.2, 7) * 1.4
			# raked rows, faint
			if (y + int(x * 0.05)) % 6 == 0:
				v += 0.5
			# scuffed where people stand: by the net and at each end
			var scuff := maxf(1.0 - absf(x - c.x) / 26.0, maxf(1.0 - absf(absf(x - c.x) - 84.0) / 22.0, 0.0))
			v += scuff * P.smooth_noise(x * 0.3, y * 0.3, 9) * 1.3
			v += 0.6 * (1.0 - edge)
			var k := clampi(int(v + (P.BAYER[y % 4][x % 4] / 16.0 - 0.5) * 0.9), 0, 3)
			im.set_pixel(x, y, SAND[k])
	for i in 70:
		var x := rng.randi_range(4, w - 5)
		var y := rng.randi_range(4, h - 5)
		if im.get_pixel(x, y).a > 0.0:
			im.set_pixel(x, y, SAND[3].darkened(0.12))
	# pine cones blown in
	for p: Vector2i in [Vector2i(18, 12), Vector2i(231, 97), Vector2i(60, 104), Vector2i(205, 15)]:
		P.rect(im, p.x, p.y, 3, 2, Color("6b4829"))
		P.px(im, p.x, p.y, Color("92693d"))
	# the rope: two sidelines, two ends, and the center line under the net
	var r0 := Vector2i(int((RAKED.x - COURT.x) / 2.0), int((RAKED.y - COURT.y) / 2.0))
	var r1 := r0 + Vector2i(COURT)
	for x in range(r0.x, r1.x + 1):
		for y: int in [r0.y, r1.y]:
			im.set_pixel(x, y, ROPE)
			im.set_pixel(x, y + 1, ROPE_SHADE)
	for y in range(r0.y, r1.y + 1):
		for x: int in [r0.x, r1.x, w / 2]:
			if x == w / 2 and (y - r0.y) % 5 == 4:
				continue
			im.set_pixel(x, y, ROPE)
			im.set_pixel(x + 1, y, ROPE_SHADE)
	# the stakes the rope is tied to at the corners
	for p: Vector2i in [r0, Vector2i(r1.x, r0.y), Vector2i(r0.x, r1.y), r1]:
		P.rect(im, p.x - 1, p.y - 1, 3, 3, OUTLINE)
		P.px(im, p.x, p.y, POLE_DARK)
	return im


## A peeled lodgepole post, its foot at the bottom middle.
static func _paint_post() -> Image:
	var im := P.make(10, POST_HIGH + 2)
	P.rect(im, 2, 0, 6, POST_HIGH + 1, OUTLINE)
	P.rect(im, 3, 1, 4, POST_HIGH - 1, POLE)
	P.rect(im, 3, 1, 1, POST_HIGH - 1, POLE_LIT)
	P.rect(im, 6, 1, 1, POST_HIGH - 1, POLE_DARK)
	for k in 6:
		P.px(im, 4 + k % 2, 6 + k * 9, POLE_DARK)
	# a knot of twine where the net's tied on
	P.rect(im, 2, POST_HIGH - NET_HIGH - 1, 6, 2, TWINE)
	# set into the ground, with a few rocks round its foot
	P.rect(im, 0, POST_HIGH, 3, 2, Color("8a8478"))
	P.rect(im, 7, POST_HIGH, 3, 2, Color("8a8478"))
	return im


## The net from end to end of the court as you look down on it: its top
## band runs from the far post's knot to the near one's, the mesh hangs
## under it, and the near post stands at the bottom. Foot at the bottom middle.
static func _paint_net() -> Image:
	var span := int(COURT.y)
	var w := 14
	var h := span + POST_HIGH + 2
	var im := P.make(w, h)
	var cx := w / 2
	var top0 := POST_HIGH - NET_HIGH
	# the mesh: a shaded strip under the band, open weave
	for y in range(top0 + 2, top0 + span + 22):
		for x in range(cx - 3, cx + 3):
			if (x + y) % 2 == 0:
				P.px(im, x, y, Color(NET, 0.55))
			elif (y % 4) == 0:
				P.px(im, x, y, Color(OUTLINE, 0.35))
	# the shadow of the band on the mesh, then the band
	for y in range(top0, top0 + span + 1):
		P.px(im, cx - 2, y, OUTLINE)
		P.px(im, cx - 1, y, NET)
		P.px(im, cx, y, NET)
		P.px(im, cx + 1, y, Color("c8c0aa"))
		P.px(im, cx + 2, y, OUTLINE)
	# twine patches where it tore
	P.rect(im, cx - 1, top0 + 30, 3, 3, TWINE)
	P.rect(im, cx - 2, top0 + 71, 2, 2, TWINE)
	# the near post
	var post := _paint_post()
	im.blend_rect(post, Rect2i(Vector2i.ZERO, post.get_size()), Vector2i(cx - 5, h - post.get_height() + 2 - 2))
	return im


## A red milk crate with the ball in it.
static func _paint_crate() -> Image:
	var im := P.make(18, 16)
	P.rect(im, 1, 5, 16, 11, OUTLINE)
	P.rect(im, 2, 6, 14, 9, Color("b3362b"))
	for k in 3:
		P.rect(im, 3 + k * 5, 8, 2, 5, Color("6e1f1a"))
	P.rect(im, 2, 6, 14, 1, Color("d9574a"))
	P.ellipse(im, 9, 5, 5, 4, OUTLINE)
	P.ellipse(im, 9, 5, 4, 3, Color("f5eee0"))
	P.px(im, 7, 3, Color.WHITE)
	P.line(im, Vector2(6, 6), Vector2(12, 4), Color("c8382e"))
	return im
