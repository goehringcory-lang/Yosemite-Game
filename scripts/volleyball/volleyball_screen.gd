class_name VolleyballScreen
extends CanvasLayer
## A pickup volleyball game at the Merced Lake High Sierra Camp, seen from
## the side: the court in the camp yard (decomposed granite raked smooth,
## the lines a laid rope, a patched net strung between peeled lodgepole
## posts), the pines and the wall across the lake behind, you and a guest on the left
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
const SCREEN := Vector2(480, 270)
## The rally's sand line drawn this far down the screen (into the ground band).
const DROP := 18.0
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
var _people := MiniPeople.new()
var _hud: Control
var _ball_frames: Array[Texture2D] = []
var _post: Texture2D
var _far_post: Texture2D
var _net: Texture2D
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
	# the granite wall across Merced Lake
	add_child(MiniArt.far_view("game_merced_lake", 164.0, GameClock.minutes / 60.0))
	_canvas = Control.new()
	UiScale.fit(_canvas)
	UiText.keep_plain(_canvas)
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_screen)
	add_child(_canvas)
	_hud = Control.new()
	UiScale.fit(_hud)
	UiText.keep_plain(_hud)
	_hud.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.draw.connect(func() -> void:
		if rally:
			_draw_hud(_hud))
	add_child(_hud)
	if _seed >= 0:
		_rng.seed = _seed
	else:
		_rng.randomize()
	if crew.is_empty():
		setup([])
	add_child(_people)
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
	_pal = MiniArt.palette(GameClock.minutes / 60.0)
	var im: Image = ART.clearing(_pal, 21)
	_paint_court(im)
	_back_tex = MiniArt.texture(im)


## The court on the ground band (painted at full size, so menu units are
## doubled here): raked granite sand between rope lines, the crate the ball
## lives in, and the slate for the score on its stake. All of it is baked
## (tools/blender/mini_yards.py and mini_games.py).
func _paint_court(im: Image) -> void:
	var top := int(VolleyballRally.GROUND_Y + DROP - 8.0) * 2
	MiniArt.lay(im, "court_volleyball", 0, top, _pal)
	MiniArt.lay(im, "crate", 24, im.get_height() - 70, _pal)
	MiniArt.lay(im, "slate", 900, top - 50, _pal)
	_ball_frames = MiniArt.frames("ball", 8, _pal)
	_net = MiniArt.texture(MiniArt.baked("net", _pal))
	_post = MiniArt.texture(MiniArt.baked("post", _pal))
	_far_post = MiniArt.texture(MiniArt.lit(MiniArt.baked("post"), _pal, 0.18))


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
	_hud.queue_redraw()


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
		_draw_person(ci, "heckler", heckler.look, Vector2(470, VolleyballRally.GROUND_Y + DROP - 6), "stand" if _speech.age > 1.5 else "cheer", -1.0)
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
		var look: Dictionary = PlayerLook.belayer_look(YOU_LOOK) if i == 0 else (PARTNER_LOOK if i == 1 else crew[i - 2].look)
		var feet := Vector2(rally.xs[i], VolleyballRally.GROUND_Y + DROP - rally.lift[i] - (2.0 if i % 2 == 1 else 0.0))
		_draw_person(ci, i, look, feet, _mode(i), 1.0 if i < 2 else -1.0)
	_draw_net(ci)
	_draw_ball(ci)
	_draw_post(ci, 3.0)
	_hud.queue_redraw()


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
		"spike":
			return "spike"
		"cheer":
			return "cheer" if age < 1.2 else "stand"
	return "ready"


func _draw_person(ci: CanvasItem, key: Variant, look: Dictionary, feet: Vector2, mode: String, facing: float) -> void:
	_people.add(key, look)
	_people.show_pose(key, MiniPeople.pose(mode, _time + hash(key) % 7, facing))
	ci.draw_rect(Rect2(Vector2(feet.x - 9, VolleyballRally.GROUND_Y + DROP - 1), Vector2(18, 2)), Color(0.082, 0.078, 0.11, 0.25))
	_people.draw(ci, key, feet)


## A peeled lodgepole post (side view: the far one peeks out behind).
func _draw_post(ci: CanvasItem, off: float) -> void:
	var foot := VolleyballRally.GROUND_Y + DROP + (2.0 if off > 0 else -6.0)
	ci.draw_texture(_post if off > 0 else _far_post, Vector2(VolleyballRally.NET_X + off - 3.5, foot - 59.5))


## The net, end on: its top band, the mesh hanging under it, and the
## twine patch where it tore.
func _draw_net(ci: CanvasItem) -> void:
	ci.draw_texture(_net, Vector2(VolleyballRally.NET_X - 5.5, VolleyballRally.NET_TOP + DROP - 1.0))


func _draw_ball(ci: CanvasItem) -> void:
	var b := rally.ball + Vector2(0, DROP)
	var ground := VolleyballRally.GROUND_Y + DROP
	var height := clampf((ground - b.y) / 120.0, 0.0, 1.0)
	ci.draw_rect(Rect2(Vector2(b.x - 5 + height * 2, ground - 1), Vector2(10 - height * 4, 2)), Color(0.082, 0.078, 0.11, 0.3 - height * 0.15))
	var spin := _time * (8.0 if rally.ball_live else 0.0)
	var tex := _ball_frames[int(fposmod(spin, TAU) / TAU * _ball_frames.size()) % _ball_frames.size()]
	ci.draw_texture(tex, MiniArt.snap(Rect2(b + Vector2(-6, -9), Vector2.ZERO)).position)


func _draw_hud(ci: CanvasItem) -> void:
	# the slate: the score in chalk
	var names := "You & %s" % PARTNER_LOOK.name
	var them := "%s & %s" % [crew[0].name, crew[1].name]
	var card := Rect2(140, 6, 200, 30)
	MiniArt.panel(ci, card)
	UI.ink(ci, Vector2(card.position.x + 8, card.position.y + 13), names, UiInk.DIM, 8)
	UI.ink(ci, Vector2(card.end.x - 8, card.position.y + 13), them, UiInk.DIM, 8, -1.0, HORIZONTAL_ALIGNMENT_RIGHT)
	UI.ink(ci, Vector2(card.position.x + card.size.x / 2.0, card.position.y + 25), "%d  -  %d" % rally.score, UiInk.TEXT, 10, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
	ci.draw_string(ThemeDB.fallback_font, Vector2(459, VolleyballRally.GROUND_Y + DROP - 19), "%d-%d" % rally.score, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(1, 1, 1, 0.8))
	var hint := "[%s] Serve" % _use_button() if rally.your_serve() else "[%s] Move   [%s] Dig, set, spike   [%s] Leave" % [UI.button(ci, "Left/Right", "Stick"), _use_button(), UI.button(ci, "Esc", "B")]
	if not rally.is_over():
		MiniArt.hint(ci, Vector2(SCREEN.x / 2.0, SCREEN.y - 15), hint)
	if _flash.age < 1.0 and _flash.text != "":
		UI.outlined(ci, Vector2(rally.xs[0], VolleyballRally.GROUND_Y + DROP - 60 - _flash.age * 14.0), _flash.text, _flash.col, 10, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
	if _speech.age < 2.2 and _speech.text != "":
		MiniArt.bubble(ci, _speech.at, _speech.text, SCREEN.x)
	if rally.is_over():
		var c := Rect2(150, 70, 180, 76)
		MiniArt.panel(ci, c)
		var won := rally.won()
		UI.ink(ci, Vector2(c.position.x + c.size.x / 2.0, c.position.y + 20), "YOU WIN!" if won else "THE CREW WIN", UiInk.HEADING if won else UiInk.TEXT, 12, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
		UI.ink(ci, Vector2(c.position.x + c.size.x / 2.0, c.position.y + 36), "%d - %d" % rally.score, UiInk.TEXT, 10, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
		UI.ink(ci, Vector2(c.position.x + c.size.x / 2.0, c.position.y + 52), "Games tonight: %d won of %d" % [wins, games], UiInk.DIM, 8, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
		UI.ink(ci, Vector2(c.position.x + c.size.x / 2.0, c.position.y + 67), "%s: another   %s: done" % [_use_button(), UI.button(ci, "Esc", "B")], UiInk.DIM, 8, -1.0, HORIZONTAL_ALIGNMENT_CENTER)


func _use_button() -> String:
	var hud := get_tree().get_first_node_in_group("hud") if is_inside_tree() else null
	return hud.interact_button() if hud and hud.has_method("interact_button") else "E"
