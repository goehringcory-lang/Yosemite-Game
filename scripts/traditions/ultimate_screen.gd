class_name UltimateScreen
extends CanvasLayer
## The Fletcher Creek Classic, seen from the sideline (rules: UltimateGame):
## the sand flat by Merced Lake with a rope laid for each end zone, the
## lodgepoles and the Clark Range behind, Merced Lake's Lowlanders against
## Vogelsang's Highlanders, four a side, the trail crew's Rocco playing for
## whichever side you didn't join. You're on the left end, attacking right.
##
## Controls: the stick or arrows run (and, holding the disc, aim at a
## teammate), interact throws (or, on defence, lays out for the block),
## cancel leaves (the game goes to the other side).

## [param won] is true if your side took the Classic.
signal finished(won: bool)

const UI := preload("res://scripts/climb/art/climb_ui.gd")
const ART := preload("res://scripts/slackline/slackline_art.gd")
const P := preload("res://scripts/climb/art/climb_paint.gd")
const SCREEN := Vector2(480, 270)
## Where the field's far sideline is on screen.
const TOP := 176.0
const OUTLINE := Color("15141c")
const SAND := Color("c9b48a")
const SAND_DARK := Color("a8946a")
const ROPE := Color("efe6cc")
const DISC := Color("f5eee0")
const DISC_RIM := Color("c8382e")
## What you see over the flat: the Clark Range and the peaks up the Merced.
const VIEW := [
	{"k": "mt_clark", "x": 300, "s": 1.0, "l": 1},
	{"k": "mt_florence", "x": 90, "s": 0.85, "l": 2},
	{"k": "sierra_crest", "x": 240, "s": 1.0, "l": 2},
]
## Shirts: the Lowlanders in lake green, the Highlanders in sky blue.
const SHIRTS := {"merced_lake": "4a8a3a", "vogelsang": "4a6a9a"}
const YOU_LOOK := {"id": "player", "skin": "f0c088", "hair": "6a4428", "hat": "8a5a2a", "hat_kind": "fedora", "top": "6a8a4a", "bottom": "3a4466"}
const BANTER := {
	"you_point": ["Point!", "Ha! Did you see that?", "Somebody write it in the log!"],
	"them_point": ["Home sand!", "Ten thousand feet of lungs!", "That one's for the mules."],
	"block": ["D!", "Off the fingertips!", "Not today!"],
	"drop": ["Oof, the sun.", "Butterfingers.", "Sand in the eyes, sand in the eyes."],
	"stall": ["Stall ten!", "Too slow!", "Throw it!"],
}

var game: UltimateGame
## The side you play for ("merced_lake" or "vogelsang"), and the people:
## [name, look] for players 0..7.
var side := "merced_lake"
var people: Array[Dictionary] = []
var _canvas: Control
var _time := 0.0
var _leaving := false
var _seed := -1
var _back_tex: Texture2D
var _pal: Dictionary
var _speech := {"text": "", "at": Vector2.ZERO, "age": 99.0}
var _over_age := 0.0
var _rng := RandomNumberGenerator.new()
var _facing: Array[float] = []


## [param your_side] is the camp you play for; a [param seed] of 0 or more
## plays the same game every time (tests).
func setup(your_side: String, seed := -1) -> void:
	side = your_side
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
	_rng.seed = maxi(_seed, 0) + 11
	_cast()
	game = UltimateGame.new(_seed)
	game.point_scored.connect(_on_point)
	game.turnover.connect(_on_turnover)
	game.caught.connect(func(_who: int) -> void: Sound.play("disc_catch", -4.0, 0.08))
	game.game_over.connect(func(_won: bool) -> void: Sound.play("item_get" if _won else "ui_back"))
	for i in UltimateGame.PLAYERS:
		_facing.append(1.0 if UltimateGame.team_of(i) == 0 else -1.0)
	_paint()
	Sound.play("ui_open")


## Who plays: you and your side's three, then the other side's three and
## Rocco, in each side's shirt.
func _cast() -> void:
	people.clear()
	var other := "vogelsang" if side == "merced_lake" else "merced_lake"
	var you := PlayerLook.belayer_look(YOU_LOOK).duplicate()
	you["top"] = SHIRTS[side]
	you["id"] = "ult_you_" + side
	people.append({"name": "You", "look": you})
	for who: String in CrewTraditions.CLASSIC.teams[side]:
		people.append(_person(who, side))
	for who: String in CrewTraditions.CLASSIC.teams[other]:
		people.append(_person(who, other))
	people.append(_person(CrewTraditions.CLASSIC.ringer, other))


func _person(who: String, team: String) -> Dictionary:
	var p: Dictionary = CrewTraditions.PEOPLE[who]
	var look := {"id": "ult_%s_%s" % [who, team], "skin": p.look.get("skin", "e0ac7e"), "hair": p.look.get("hair", "5a3a22"),
		"top": SHIRTS[team], "bottom": p.look.get("bottom", "4a4a58"), "no_harness": true}
	if p.look.has("hat"):
		look["hat"] = p.look.get("hat_color", "8a5a2a")
		look["hat_kind"] = "cap"
	return {"name": p.name, "look": look}


func _paint() -> void:
	_pal = ClimbSky.palette(14.0)
	var im: Image = ART.backdrop(_pal, 27, false, VIEW)
	var sand := ClimbProps._lit(SAND, _pal)
	var sand_dk := ClimbProps._lit(SAND_DARK, _pal)
	var top := int(TOP - 8)
	for y in range(top, int(SCREEN.y)):
		var t := float(y - top) / (SCREEN.y - top)
		var x0 := int(lerpf(18.0, 4.0, t))
		var x1 := int(lerpf(462.0, 476.0, t))
		for x in range(x0, x1):
			var edge := mini(x - x0, x1 - x)
			if edge < 4 and not P.dither(x, y, edge / 4.0):
				continue
			var n := P.smooth_noise(x * 0.11, y * 0.5, 5)
			im.set_pixel(x, y, sand if n > 0.42 else sand_dk)
	var rope := ClimbProps._lit(ROPE, _pal)
	var far := int(TOP) - 2
	var near := int(TOP + UltimateGame.DEPTH) + 6
	P.hline(im, int(UltimateGame.FIELD_L), far, int(UltimateGame.FIELD_R - UltimateGame.FIELD_L), rope)
	P.hline(im, int(UltimateGame.FIELD_L) - 8, near, int(UltimateGame.FIELD_R - UltimateGame.FIELD_L) + 16, rope)
	for x: float in [UltimateGame.FIELD_L, UltimateGame.FIELD_L + UltimateGame.END_W, UltimateGame.FIELD_R - UltimateGame.END_W, UltimateGame.FIELD_R]:
		var lean := -8.0 if x < 240.0 else 8.0
		P.line(im, Vector2(x, far), Vector2(x + lean, near), rope)
	_back_tex = ImageTexture.create_from_image(im)


func _process(delta: float) -> void:
	_time += delta
	_speech.age += delta
	if game and not _leaving:
		if game.is_over():
			_over_age += delta
		else:
			var stick := Vector2(Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
				Input.get_action_strength("move_down") - Input.get_action_strength("move_up"))
			game.stick = stick
			game.step(delta)
	_canvas.queue_redraw()


func _input(event: InputEvent) -> void:
	if _leaving:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		leave()
	elif event.is_action_pressed("interact") or event.is_action_pressed("use_tool"):
		get_viewport().set_input_as_handled()
		if game.is_over():
			if _over_age > 0.6:
				leave()
		else:
			game.press()


func leave() -> void:
	if _leaving:
		return
	_leaving = true
	Sound.play("ui_back")
	finished.emit(game != null and game.is_over() and game.won())
	queue_free()


## Game minutes the Classic took: about six a point.
func minutes() -> int:
	return 15 + (game.points_played if game else 0) * 6


func _on_point(team: int) -> void:
	Sound.play("item_get" if team == 0 else "ui_back", -6.0, 0.08)
	var who := game.holder if game.holder >= 0 else (0 if team == 0 else 4)
	_say("you_point" if team == 0 else "them_point", who)


func _on_turnover(by: int, how: String) -> void:
	Sound.play("climb_move", -6.0, 0.1)
	_say({"block": "block", "layout": "block", "drop": "drop", "stall": "stall"}.get(how, "drop"), by if by >= 0 else game.holder)


func _say(key: String, who: int) -> void:
	var lines: Array = BANTER[key]
	var at := Vector2(240, 150)
	if who >= 0:
		at = _screen(game.pos[who]) + Vector2(0, -44)
	_speech = {"text": lines[_rng.randi() % lines.size()], "at": at, "age": 0.0}


static func _screen(p: Vector2) -> Vector2:
	return Vector2(p.x, TOP + p.y)


# ------------------------------------------------------------------ drawing

func _draw_screen() -> void:
	var ci := _canvas
	if _back_tex:
		ci.draw_texture(_back_tex, Vector2.ZERO)
	if game == null:
		return
	# the one you'd throw to
	var target := game.aim_target()
	if target >= 0:
		var c := Color(UI.GOLD, 0.45 + 0.25 * sin(_time * 10.0))
		ci.draw_arc(_screen(game.pos[target]) + Vector2(0, 1), 8.0, 0.0, TAU, 16, c, 1.0)
	# where it's coming down, when it's coming to you
	if game.flying and game.receiver == UltimateGame.YOU:
		ci.draw_arc(_screen(game._to) + Vector2(0, 1), 6.0, 0.0, TAU, 12, Color(UI.CREAM, 0.6), 1.0)
	var order: Array = range(UltimateGame.PLAYERS)
	order.sort_custom(func(a: int, b: int) -> bool: return game.pos[a].y < game.pos[b].y)
	var disc_drawn := false
	for i: int in order:
		if not disc_drawn and game.disc.y < game.pos[i].y:
			_draw_disc(ci)
			disc_drawn = true
		_draw_person(ci, i)
	if not disc_drawn:
		_draw_disc(ci)
	_draw_hud(ci)


func _draw_person(ci: CanvasItem, i: int) -> void:
	var v := game.vel[i]
	if absf(v.x) > 4.0:
		_facing[i] = signf(v.x)
	elif i == game.holder or game.flying:
		_facing[i] = signf(game.disc.x - game.pos[i].x) if absf(game.disc.x - game.pos[i].x) > 2.0 else _facing[i]
	var mode := "ready"
	var frame := 0
	if game.pause > 0.0 and UltimateGame.team_of(i) == game.last_scorer:
		mode = "cheer"
		frame = int(_time * 6.0 + i) % 2
	elif i == game.holder:
		mode = "spot"
	elif i == UltimateGame.YOU and game.diving > 0.0:
		mode = "bump"
	elif v.length() > 8.0:
		frame = int(_time * 8.0 + i) % 2
	var look: Dictionary = people[i].look
	var tex := ClimbSprites.belayer(look, mode, frame)
	var w := float(tex.get_width())
	var h := float(tex.get_height())
	var feet := _screen(game.pos[i])
	var bob := 1.0 if v.length() > 8.0 and int(_time * 8.0 + i) % 2 == 0 else 0.0
	ci.draw_rect(Rect2(Vector2(feet.x - 7, feet.y - 1), Vector2(14, 2)), Color(0.082, 0.078, 0.11, 0.25))
	var at := (feet - Vector2(w / 2.0, h - 4 + bob)).round()
	if _facing[i] < 0.0:
		ci.draw_texture_rect(tex, Rect2(at + Vector2(w, 0), Vector2(-w, h)), false)
	else:
		ci.draw_texture(tex, at)
	if i == UltimateGame.YOU:
		ci.draw_colored_polygon(PackedVector2Array([at + Vector2(w / 2.0 - 3, -4), at + Vector2(w / 2.0 + 3, -4), at + Vector2(w / 2.0, 0)]), UI.GOLD)


func _draw_disc(ci: CanvasItem) -> void:
	var ground := _screen(game.disc)
	var height := 0.0
	if game.flying:
		height = sin(clampf(game.flight_t / game.flight_len, 0.0, 1.0) * PI) * 16.0 + 14.0
	elif game.holder >= 0:
		height = 18.0
		ground.x += 6.0 * signf(_facing[game.holder])
	ci.draw_rect(Rect2(ground + Vector2(-4, -1), Vector2(8, 2)), Color(0.082, 0.078, 0.11, 0.3))
	var p := (ground - Vector2(0, height)).round()
	ci.draw_rect(Rect2(p + Vector2(-5, -2), Vector2(10, 4)), OUTLINE)
	ci.draw_rect(Rect2(p + Vector2(-4, -2), Vector2(8, 3)), DISC)
	ci.draw_rect(Rect2(p + Vector2(-4, 0), Vector2(8, 1)), DISC_RIM)


func _draw_hud(ci: CanvasItem) -> void:
	var names: Dictionary = CrewTraditions.CLASSIC.names
	var other := "vogelsang" if side == "merced_lake" else "merced_lake"
	var card := Rect2(130, 6, 220, 30)
	UI.panel(ci, card)
	UI.ink(ci, Vector2(card.position.x + 8, card.position.y + 13), (names[side] as String).capitalize() + " (you)", UI.INK_SOFT, 8)
	UI.ink(ci, Vector2(card.end.x - 8, card.position.y + 13), (names[other] as String).capitalize(), UI.INK_SOFT, 8, -1.0, HORIZONTAL_ALIGNMENT_RIGHT)
	UI.ink(ci, Vector2(card.get_center().x, card.position.y + 25), "%d  -  %d" % game.score, UI.CREAM, 10, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
	if game.holder == UltimateGame.YOU and not game.is_over():
		var stall := mini(int(game.held_for / UltimateGame.STALL * 10.0) + 1, 10)
		UI.outlined(ci, _screen(game.pos[UltimateGame.YOU]) + Vector2(0, -50), "Stall %d" % stall, UI.WARN if stall >= 7 else UI.CREAM, 8, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
	if _speech.age < 1.8 and _speech.text != "":
		var at: Vector2 = _speech.at
		var w := minf(float(_speech.text.length()) * 5.0 + 12.0, 170.0)
		var r := Rect2(Vector2(clampf(at.x - w / 2.0, 4.0, SCREEN.x - w - 4.0), clampf(at.y - 20, 40.0, 220.0)), Vector2(w, 16))
		ci.draw_rect(r.grow(1), OUTLINE)
		ci.draw_rect(r, UI.CREAM)
		UI.ink(ci, Vector2(r.get_center().x, r.position.y + 11), _speech.text, UI.PAPER, 8, w - 6.0, HORIZONTAL_ALIGNMENT_CENTER)
	if game.is_over():
		var c := Rect2(140, 70, 200, 76)
		UI.panel(ci, c)
		var won := game.won()
		UI.ink(ci, Vector2(c.get_center().x, c.position.y + 20), ("%s WIN!" % (names[side] as String).to_upper()) if won else ("%s WIN" % (names[other] as String).to_upper()), UI.GOLD if won else UI.CREAM, 11, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
		UI.ink(ci, Vector2(c.get_center().x, c.position.y + 38), "%d - %d" % game.score, UI.CREAM, 10, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
		UI.ink(ci, Vector2(c.get_center().x, c.position.y + 54), "The Golden Ladle goes to %s." % _camp_name(side if won else other), UI.INK_SOFT, 8, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
		UI.ink(ci, Vector2(c.get_center().x, c.position.y + 68), "%s: done" % _use_button(), UI.INK_SOFT, 8, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
		return
	var verb := "Throw" if game.holder == UltimateGame.YOU else ("Lay out" if game.offense == 1 else "Cut")
	var hint := "[%s] Run / aim   [%s] %s   [%s] Leave" % [UI.button(ci, "Arrows", "Stick"), _use_button(), verb, UI.button(ci, "Esc", "B")]
	var w := UI.keys_width(hint, 8)
	var at := Vector2(SCREEN.x / 2.0 - w / 2.0, SCREEN.y - 13).round()
	ci.draw_rect(Rect2(at - Vector2(5, 2), Vector2(w + 10, 13)), Color(OUTLINE, 0.7))
	ButtonHints.draw_hint(ci, UI.font(), 8, hint, at, UI.CREAM)


static func _camp_name(camp: String) -> String:
	return CrewTraditions._camp_name(camp)


func _use_button() -> String:
	var hud := get_tree().get_first_node_in_group("hud") if is_inside_tree() else null
	return hud.interact_button() if hud and hud.has_method("interact_button") else "E"
