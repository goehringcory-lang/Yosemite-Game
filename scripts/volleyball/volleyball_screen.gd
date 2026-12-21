class_name VolleyballScreen
extends CanvasLayer
## A pickup volleyball game at the Merced Lake High Sierra Camp, seen from
## the side: the court in the camp yard (decomposed granite raked smooth,
## the lines a laid rope, a patched net strung between peeled lodgepole
## posts), the pines and the Clark Range behind, you and a guest on the left
## against two of the camp crew on the right. The cook heckles from the
## cookhouse door. The rules are in VolleyballRally; this draws them and
## turns keys into moves and swings.
##
## Controls: Left/Right move, interact serves, digs, sets and spikes, cancel
## leaves (after a game, interact plays another).

## Emitted when the player leaves. [param won] is true if any game this
## visit was won; [param games] counts the games finished.
signal finished(won: bool, games: int)

const UI := preload("res://scripts/climb/art/climb_ui.gd")
const ART := preload("res://scripts/slackline/slackline_art.gd")
const P := preload("res://scripts/climb/art/climb_paint.gd")
const SCREEN := Vector2(480, 270)
## The rally's sand line drawn this far down the screen (into the ground band).
const DROP := 18.0
## What you see over the camp: the Clark Range to the south and the peaks up
## the Merced toward its sources.
const VIEW := [
	{"k": "mt_clark", "x": 330, "s": 1.0, "l": 1},
	{"k": "mt_florence", "x": 110, "s": 0.85, "l": 2},
	{"k": "sierra_crest", "x": 260, "s": 1.0, "l": 2},
]
const OUTLINE := Color("15141c")
const POST := Color("c9a878")
const POST_DARK := Color("8a6a44")
const NET := Color("e8e2d0")
const TWINE := Color("d8a63b")
const BALL := Color("f5eee0")
const BALL_SEAM := Color("c8382e")
const SAND := Color("c9b48a")
const SAND_DARK := Color("a8946a")
const ROPE := Color("efe6cc")
## The guest who plays on your side.
const PARTNER_LOOK := {"id": "vb_partner", "name": "Ruth", "skin": "c8905e", "hair": "2a1b14", "hat": "e8b040", "hat_kind": "cap", "top": "3a7a8a", "bottom": "5a4a3a"}
const YOU_LOOK := {"id": "player", "skin": "f0c088", "hair": "6a4428", "hat": "8a5a2a", "hat_kind": "fedora", "top": "b3362b", "bottom": "3a4466"}
## What the crew and your partner call out.
const BANTER := {
	"you_point": ["Nice!", "That's ours!", "Ruth, did you see that?", "Somebody write that down."],
	"crew_point": ["Ha! Kitchen rules!", "That one's for the mules.", "Lucky bounce!", "Crew one, guests zero. Well. Not zero."],
	"kill": ["Oof. Who taught you that?", "Okay, okay, I see you.", "Into the duff!"],
	"shank": ["Off the arms!", "Toward the river, again.", "Somebody go get it!"],
	"net": ["Into the net. Cook's buying.", "The net's patched for a reason."],
	"cook": ["The supper dishes are still in the sink, you know!", "Watch the woodpile!", "Dutch, you're slow tonight!", "Two more points and I'm ringing the bell!"],
}

var rally: VolleyballRally
## Games won and finished this visit.
var wins := 0
var games := 0
## Who you're playing: [name, look] per crew player (front, back).
var crew: Array[Dictionary] = []
## Who heckles from the side (a look) and their name, or empty.
var heckler: Dictionary = {}

var _canvas: Control
var _seed := -1
var _time := 0.0
var _pal: Dictionary
var _back_tex: Texture2D
var _speech := {"text": "", "at": Vector2.ZERO, "age": 99.0}
var _flash := {"text": "", "age": 99.0, "col": Color.WHITE}
var _rng := RandomNumberGenerator.new()
var _leaving := false
var _over_age := 0.0
var _played_rallies := 0


## Call before adding to the tree. [param crew_people] are up to two
## {"name", "look"} (a ClimbSprites belayer look) for the other side, and
## [param side_line] someone watching (same shape), or {}. A [param seed]
## of 0 or more plays the same rallies every time (tests).
func setup(crew_people: Array, side_line := {}, seed := -1) -> void:
	crew.clear()
	for p: Dictionary in crew_people:
		crew.append(p)
	while crew.size() < 2:
		crew.append({"name": "a camper", "look": {"id": "vb_camper%d" % crew.size(), "skin": "e0ac7e", "hair": "8a6a3a", "top": "b3362b", "bottom": "4a4a58"}})
	heckler = side_line
	_seed = seed


func _ready() -> void:
	layer = 20
	UiScale.layer(self)
	_canvas = Control.new()
	UiScale.fit(_canvas)
	UiText.keep_plain(_canvas)
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_screen)
	add_child(_canvas)
	var snap := ColorRect.new()
	UiScale.fit(snap)
	UiText.keep_plain(snap)
	snap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	snap.material = ShaderMaterial.new()
	snap.material.shader = load("res://assets/shaders/palette_snap.gdshader")
	add_child(snap)
	if _seed >= 0:
		_rng.seed = _seed
	else:
		_rng.randomize()
	if crew.is_empty():
		setup([])
	_paint()
	new_game()
	Sound.play("ui_open")
	# the first games, a card names the serve and the touch (Lessons)
	Lessons.begin("volleyball")


## Starts a game from 0-0.
func new_game() -> void:
	rally = VolleyballRally.new(_seed if _seed < 0 else _seed + games)
	rally.point_scored.connect(_on_point)
	rally.touched.connect(_on_touch)
	rally.game_over.connect(_on_over)
	_over_age = 0.0


func _paint() -> void:
	_pal = ClimbSky.palette(GameClock.minutes / 60.0)
	var im: Image = ART.backdrop(_pal, 21, false, VIEW)
	_paint_court(im)
	_back_tex = ImageTexture.create_from_image(im)


## The court on the ground band: raked granite sand between rope lines, the
## crate the ball lives in, and a chalk slate for the score on its stake.
func _paint_court(im: Image) -> void:
	var sand := ClimbProps._lit(SAND, _pal)
	var sand_dk := ClimbProps._lit(SAND_DARK, _pal)
	var top := int(VolleyballRally.GROUND_Y + DROP - 8.0)
	for y in range(top, int(SCREEN.y)):
		var t := float(y - top) / (SCREEN.y - top)
		var x0 := int(lerpf(46.0, 30.0, t))
		var x1 := int(lerpf(434.0, 450.0, t))
		for x in range(x0, x1):
			var edge := mini(x - x0, x1 - x)
			if edge < 4 and not P.dither(x, y, edge / 4.0):
				continue
			var n := P.smooth_noise(x * 0.11, y * 0.5, 5)
			im.set_pixel(x, y, sand if n > 0.42 else sand_dk)
	for i in 60:
		var x := _rng.randi_range(40, 440)
		var y := _rng.randi_range(top + 1, int(SCREEN.y) - 1)
		P.px(im, x, y, sand_dk.darkened(0.15))
	# the rope lines: the far sideline, the near one, the ends
	var rope := ClimbProps._lit(ROPE, _pal)
	var far := top + 3
	var near := int(SCREEN.y) - 5
	P.hline(im, int(VolleyballRally.LEFT_X) + 2, far, int(VolleyballRally.RIGHT_X - VolleyballRally.LEFT_X) - 4, rope)
	P.hline(im, int(VolleyballRally.LEFT_X) - 8, near, int(VolleyballRally.RIGHT_X - VolleyballRally.LEFT_X) + 16, rope)
	P.hline(im, int(VolleyballRally.LEFT_X) - 8, near + 1, int(VolleyballRally.RIGHT_X - VolleyballRally.LEFT_X) + 16, sand_dk.darkened(0.2))
	P.line(im, Vector2(VolleyballRally.LEFT_X + 2, far), Vector2(VolleyballRally.LEFT_X - 8, near), rope)
	P.line(im, Vector2(VolleyballRally.RIGHT_X - 2, far), Vector2(VolleyballRally.RIGHT_X + 8, near), rope)
	# the milk crate with a spare ball, by your end
	var cx := 16
	var cy := int(SCREEN.y) - 22
	P.rect(im, cx, cy, 14, 10, OUTLINE)
	P.rect(im, cx + 1, cy + 1, 12, 8, ClimbProps._lit(Color("b3362b"), _pal))
	for k in 3:
		P.rect(im, cx + 2 + k * 4, cy + 3, 2, 4, ClimbProps._lit(Color("6e1f1a"), _pal))
	P.ellipse(im, cx + 7, cy - 1, 4, 3, ClimbProps._lit(BALL, _pal).darkened(0.1))
	# the score slate on its stake, beyond the crew's end
	var sx := 458
	var sy := int(VolleyballRally.GROUND_Y + DROP) - 30
	P.rect(im, sx + 4, sy + 14, 2, 18, ClimbProps._lit(POST_DARK, _pal))
	P.rect(im, sx - 4, sy - 1, 18, 16, OUTLINE)
	P.rect(im, sx - 3, sy, 16, 14, ClimbProps._lit(Color("2e3a34"), _pal))



func _process(delta: float) -> void:
	_time += delta
	_speech.age += delta
	_flash.age += delta
	if rally and not _leaving:
		if rally.is_over():
			_over_age += delta
		else:
			var dir := Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
			rally.move(dir)
			rally.step(delta)
	_canvas.queue_redraw()


func _input(event: InputEvent) -> void:
	if _leaving:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		leave()
	elif event.is_action_pressed("interact") or event.is_action_pressed("use_tool"):
		get_viewport().set_input_as_handled()
		if rally.is_over():
			if _over_age > 0.6:
				new_game()
		else:
			if rally.your_serve():
				Lessons.did("volleyball", "serve")
			rally.press()


## Leaves the court (also what cancel does).
func leave() -> void:
	if _leaving:
		return
	_leaving = true
	Lessons.stop("volleyball")
	Sound.play("ui_back")
	finished.emit(wins > 0, games)
	queue_free()


## Game minutes this visit took: about three a rally, and a few to pick sides.
func minutes() -> int:
	var playing := rally.rallies if rally and not rally.is_over() else 0
	return 10 + (_played_rallies + playing) * 3


func _on_point(team: int) -> void:
	Sound.play("item_get" if team == 0 else "ui_back", -6.0, 0.08)
	var key := "you_point" if team == 0 else "crew_point"
	if team == 0 and rally.last_team == 0 and rally.last_quality == "perfect":
		key = "kill"
	_say(key, 1 if team == 0 else 2)
	if _rng.randf() < 0.25 and not heckler.is_empty():
		_say("cook", -1)


func _on_touch(who: int, kind: String, quality: String) -> void:
	Sound.play("ball_hit", -2.0 if quality == "perfect" else -5.0, 0.08)
	if quality == "shank":
		_say("shank", who)
		return
	if who == 0:
		Lessons.did("volleyball", "touch")
		var words := {"perfect": "Perfect %s!", "good": "Good %s", "ok": "%s"}
		var names := {"dig": "dig", "set": "set", "spike": "spike"}
		var text := (words.get(quality, "%s") as String) % names.get(kind, kind)
		_flash = {"text": text.capitalize() if quality == "ok" else text, "age": 0.0, "col": UI.GOLD if quality == "perfect" else UI.CREAM}


func _on_over(won: bool) -> void:
	games += 1
	_played_rallies += rally.rallies
	if won:
		wins += 1
	Sound.play("item_get" if won else "ui_back")


func _say(key: String, who: int) -> void:
	var lines: Array = BANTER[key]
	var at := Vector2(470, 150)
	if who >= 0 and rally:
		at = Vector2(rally.xs[who], VolleyballRally.GROUND_Y + DROP - 52.0)
	_speech = {"text": lines[_rng.randi() % lines.size()], "at": at, "age": 0.0}


# ------------------------------------------------------------------ drawing

func _draw_screen() -> void:
	var ci := _canvas
	if _back_tex:
		ci.draw_texture(_back_tex, Vector2.ZERO)
	if rally == null:
		return
	if not heckler.is_empty():
		var h: Dictionary = heckler.look.duplicate()
		h["no_harness"] = true
		h["id"] = "vb_%s" % h.get("id", "heckler")
		_draw_person(ci, h, Vector2(470, VolleyballRally.GROUND_Y + DROP - 6), "ready" if _speech.age > 1.5 else "cheer", false, 0)
	# where the ball's coming down, when it's yours to play
	if rally.phase == VolleyballRally.Phase.FLIGHT and rally.next_player == 0:
		var y := VolleyballRally.SET_PEAK_Y if rally.next_kind == "spike" else VolleyballRally.CONTACT_Y
		var x := rally.predict_x(y)
		if x != INF:
			var c := Color(UI.GOLD, 0.35 + 0.2 * sin(_time * 10.0))
			ci.draw_arc(Vector2(x, VolleyballRally.GROUND_Y + DROP + 2), 7.0, 0.0, TAU, 16, c, 1.0)
	# the far post first, then the players back to front, then the near post
	_draw_post(ci, -3.0)
	var order := [3, 1, 2, 0]
	for i: int in order:
		var look: Dictionary = YOU_LOOK if i == 0 else (PARTNER_LOOK if i == 1 else crew[i - 2].look)
		if i == 0:
			look = PlayerLook.belayer_look(YOU_LOOK)
		var feet := Vector2(rally.xs[i], VolleyballRally.GROUND_Y + DROP - rally.lift[i] - (2.0 if i % 2 == 1 else 0.0))
		look = look.duplicate()
		look["no_harness"] = true
		# its own cache key: the climbing screens draw the same people in harnesses
		look["id"] = "vb_%s" % look.get("id", i)
		_draw_person(ci, look, feet, _mode(i), i < 2, _frame(i))
	_draw_net(ci)
	_draw_ball(ci)
	_draw_post(ci, 3.0)
	_draw_hud(ci)


func _mode(i: int) -> String:
	var p: String = rally.pose[i]
	var age: float = rally.pose_age[i]
	if age > 0.45 and p != "cheer":
		return "ready"
	match p:
		"dig":
			return "bump"
		"set", "serve":
			return "spot"
		"spike", "cheer":
			return "cheer"
	return "ready"


func _frame(i: int) -> int:
	if rally.pose[i] == "cheer" and rally.pose_age[i] < 1.2:
		return int(_time * 6.0 + i) % 2
	if rally.pose[i] == "spike":
		return 1
	return 0


func _draw_person(ci: CanvasItem, look: Dictionary, feet: Vector2, mode: String, flip: bool, frame: int) -> void:
	var tex := ClimbSprites.belayer(look, mode, frame)
	var w := float(tex.get_width())
	var h := float(tex.get_height())
	ci.draw_rect(Rect2(Vector2(feet.x - 9, VolleyballRally.GROUND_Y + DROP - 1), Vector2(18, 2)), Color(0.082, 0.078, 0.11, 0.25))
	var pos := (feet - Vector2(w / 2.0, h - 4)).round()
	if flip:
		ci.draw_texture_rect(tex, Rect2(pos + Vector2(w, 0), Vector2(-w, h)), false)
	else:
		ci.draw_texture(tex, pos)


## A peeled lodgepole post (side view: the far one peeks out behind).
func _draw_post(ci: CanvasItem, off: float) -> void:
	var x := VolleyballRally.NET_X + off
	var foot := VolleyballRally.GROUND_Y + DROP + (2.0 if off > 0 else -6.0)
	var top := VolleyballRally.NET_TOP + DROP - 6.0
	var col := ClimbProps._lit(POST, _pal)
	var dk := ClimbProps._lit(POST_DARK, _pal)
	if off < 0:
		col = col.darkened(0.15)
	ci.draw_rect(Rect2(x - 2, top - 1, 5, foot - top + 1), OUTLINE)
	ci.draw_rect(Rect2(x - 1, top, 3, foot - top), col)
	ci.draw_rect(Rect2(x + 1, top, 1, foot - top), dk)
	for k in 3:
		ci.draw_rect(Rect2(x - 1, top + 9 + k * 13, 3, 1), dk)


## The net, end on: its top band, the mesh hanging under it, and the
## twine patch where it tore.
func _draw_net(ci: CanvasItem) -> void:
	var x := VolleyballRally.NET_X
	var top := VolleyballRally.NET_TOP + DROP
	var net := ClimbProps._lit(NET, _pal)
	ci.draw_rect(Rect2(x - 2, top - 1, 4, 3), OUTLINE)
	ci.draw_rect(Rect2(x - 1, top, 2, 1), net)
	for k in 11:
		var y := top + 2 + k * 2
		ci.draw_rect(Rect2(x - 1 + (k % 2), y, 1, 1), Color(net, 0.7))
	ci.draw_rect(Rect2(x - 1, top + 12, 2, 3), ClimbProps._lit(TWINE, _pal))
	ci.draw_rect(Rect2(x - 1, top + 24, 2, 1), Color(net, 0.8))


func _draw_ball(ci: CanvasItem) -> void:
	var b := rally.ball + Vector2(0, DROP)
	var ground := VolleyballRally.GROUND_Y + DROP
	var height := clampf((ground - b.y) / 120.0, 0.0, 1.0)
	ci.draw_rect(Rect2(Vector2(b.x - 4 + height * 2, ground - 1), Vector2(8 - height * 4, 2)), Color(0.082, 0.078, 0.11, 0.3 - height * 0.15))
	var p := b.round() + Vector2(0, -3)
	ci.draw_circle(p, 5.5, OUTLINE)
	ci.draw_circle(p, 4.5, BALL)
	var spin := _time * (8.0 if rally.ball_live else 0.0)
	ci.draw_line(p + Vector2(cos(spin), sin(spin)) * -4.0, p + Vector2(cos(spin), sin(spin)) * 4.0, BALL_SEAM, 1.0)
	ci.draw_rect(Rect2(p + Vector2(-2, -2), Vector2(1, 1)), Color.WHITE)


func _draw_hud(ci: CanvasItem) -> void:
	# the slate: the score in chalk
	var names := "You & %s" % PARTNER_LOOK.name
	var them := "%s & %s" % [crew[0].name, crew[1].name]
	var card := Rect2(140, 6, 200, 30)
	UI.panel(ci, card)
	UI.ink(ci, Vector2(card.position.x + 8, card.position.y + 13), names, UI.INK_SOFT, 8)
	UI.ink(ci, Vector2(card.end.x - 8, card.position.y + 13), them, UI.INK_SOFT, 8, -1.0, HORIZONTAL_ALIGNMENT_RIGHT)
	UI.ink(ci, Vector2(card.position.x + card.size.x / 2.0, card.position.y + 25), "%d  -  %d" % rally.score, UI.CREAM, 10, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
	ci.draw_string(ThemeDB.fallback_font, Vector2(459, VolleyballRally.GROUND_Y + DROP - 19), "%d-%d" % rally.score, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(1, 1, 1, 0.8))
	var hint := "[%s] Serve" % _use_button() if rally.your_serve() else "[%s] Move   [%s] Dig, set, spike   [%s] Leave" % [UI.button(ci, "Left/Right", "Stick"), _use_button(), UI.button(ci, "Esc", "B")]
	if not rally.is_over():
		# on a dark strip, to read against the sand
		var w := UI.keys_width(hint, 8)
		var at := Vector2(SCREEN.x / 2.0 - w / 2.0, SCREEN.y - 15).round()
		ci.draw_rect(Rect2(at - Vector2(5, 2), Vector2(w + 10, 15)), Color(OUTLINE, 0.7))
		ButtonHints.draw_hint(ci, UI.font(), 8, hint, at, UI.CREAM)
	if _flash.age < 1.0 and _flash.text != "":
		UI.outlined(ci, Vector2(rally.xs[0], VolleyballRally.GROUND_Y + DROP - 60 - _flash.age * 14.0), _flash.text, _flash.col, 10, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
	if _speech.age < 2.2 and _speech.text != "":
		var at: Vector2 = _speech.at
		var w := minf(float(_speech.text.length()) * 5.0 + 12.0, 170.0)
		var r := Rect2(Vector2(clampf(at.x - w / 2.0, 4.0, SCREEN.x - w - 4.0), at.y - 20), Vector2(w, 16))
		ci.draw_rect(r.grow(1), OUTLINE)
		ci.draw_rect(r, UI.CREAM)
		UI.ink(ci, Vector2(r.position.x + r.size.x / 2.0, r.position.y + 11), _speech.text, UI.PAPER, 8, w - 6.0, HORIZONTAL_ALIGNMENT_CENTER)
	if rally.is_over():
		var c := Rect2(150, 70, 180, 76)
		UI.panel(ci, c)
		var won := rally.won()
		UI.ink(ci, Vector2(c.position.x + c.size.x / 2.0, c.position.y + 20), "YOU WIN!" if won else "THE CREW WIN", UI.GOLD if won else UI.CREAM, 12, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
		UI.ink(ci, Vector2(c.position.x + c.size.x / 2.0, c.position.y + 36), "%d - %d" % rally.score, UI.CREAM, 10, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
		UI.ink(ci, Vector2(c.position.x + c.size.x / 2.0, c.position.y + 52), "Games tonight: %d won of %d" % [wins, games], UI.INK_SOFT, 8, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
		UI.ink(ci, Vector2(c.position.x + c.size.x / 2.0, c.position.y + 67), "%s: another   %s: done" % [_use_button(), UI.button(ci, "Esc", "B")], UI.INK_SOFT, 8, -1.0, HORIZONTAL_ALIGNMENT_CENTER)


func _use_button() -> String:
	var hud := get_tree().get_first_node_in_group("hud") if is_inside_tree() else null
	return hud.interact_button() if hud and hud.has_method("interact_button") else "E"
