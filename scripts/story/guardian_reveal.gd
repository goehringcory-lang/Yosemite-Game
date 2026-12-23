class_name GuardianReveal
extends CanvasLayer
## The looking-glass, up close (GuardianMirror plays it as you lean in). The
## cave goes quiet and dark, then the last herbarium sheet fills the screen:
## "The Guardian of Yosemite" on the label, the specimen cut away, and in the
## oval where it should be, a small looking-glass with your own face in it
## (your look from the character screen, blinking once). Then the Guardian's
## theme comes in, full for the first time (Sound.GUARDIAN_MUSIC; the
## opening only had its first half), as "Collected by:" is written in by
## hand with your name.
##
## Then the sightings, the ones you saw come true (StoryMoments.seen), as a
## few seconds each of the view their witness had, quicker and quicker, each
## with its short words (GuardianMirror.SHORT): the speck on the granite was
## you every time. Any more go on one line, and then: "Every one of them.
## You." It fades back to the cave.
##
## Confirm moves it on (not in the first moments of the sheet, so a player
## pressing through the talk doesn't skip it); holding Esc (B) skips it.

signal finished

const SCREEN := Vector2(480, 270)
const INK := Color("2a1b14")
const PAPER := Color("efe4c8")
const PAPER_SHADE := Color("d8cba8")
const GOLD := Color("e8c068")
const HAND := Color("5a3a22")
const ROCK := Color("1c1614")
const GLASS := Color("8aa0b0")
const GLASS_HI := Color("c8d8e0")
const FRAME := Color("8a6a3a")
## Seconds of quiet black before the sheet, and the sheet's own beats.
const QUIET := 2.6
const SHEET_FADE := 1.6
const NAME_AFTER := 3.0
## Confirm does nothing for this long once the name is written.
const LOCK := 1.5
const SHEET_HOLD := 6.0
## The montage: at most this many views, the first this long, the last this.
const MONTAGE_MAX := 6
const MONTAGE_FIRST := 3.2
const MONTAGE_LAST := 1.6
const LAST_WORDS := "Every one of them. You."
## Seconds Esc has to be held to skip.
const SKIP_HOLD := 0.8
## The sheet's place on the screen, and the oval cut in it.
const SHEET := Rect2(140, 16, 200, 238)
const OVAL_CENTER := Vector2(240, 104)
const OVAL := Vector2(40, 54)
const SCALE := 2

var _player: Player
var _veil: ColorRect
var _sheet: Control
var _header: Label
var _label_title: Label
var _collected: Label
var _place: Label
var _words: Label
var _hint: ButtonHints
var _vista: StoryVista
var _time := 0.0
var _blink_at := 1.4
var _can_go := false
var _go := false
var _skip_held := 0.0
var _skipped := false


## Plays the reveal over the cave for [param player]; await finished.
static func play_for(player: Player) -> GuardianReveal:
	var reveal := GuardianReveal.new()
	reveal._player = player
	player.get_tree().root.add_child(reveal)
	return reveal


## The sightings for the montage: those whose moment the player has seen,
## in the story's order, each {"quest", "short"}; and the rest (sightings
## with no view, or past the cap) as short words.
static func montage() -> Dictionary:
	var views: Array[Dictionary] = []
	var rest := PackedStringArray()
	var moments: StoryMoments = null
	var tree := Engine.get_main_loop() as SceneTree
	if tree:
		moments = tree.get_first_node_in_group("story_moments")
	for sighting: Dictionary in GuardianSearch.SIGHTINGS:
		if not QuestLog.is_completed(sighting.quest):
			continue
		var short: String = GuardianMirror.SHORT.get(sighting.quest, "")
		if short == "":
			continue
		var seen: bool = moments != null and sighting.quest in moments.seen
		if seen and StoryMoments.MOMENTS.has(sighting.quest) and views.size() < MONTAGE_MAX:
			views.append({"quest": sighting.quest, "short": short})
		else:
			rest.append(short)
	return {"views": views, "rest": rest}


func _ready() -> void:
	layer = 31
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("guardian_reveal")
	UiScale.layer(self)
	_sheet = Control.new()
	_sheet.name = "Sheet"
	UiScale.fit(_sheet)
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.draw.connect(_draw_sheet)
	_sheet.modulate.a = 0.0
	add_child(_sheet)
	_header = _label(_sheet, Rect2(SHEET.position.x + 8, SHEET.position.y + 8, SHEET.size.x - 16, 12), INK.lerp(PAPER, 0.35),
		"Collected for the Guardian of Yosemite")
	var box := Rect2(SHEET.position.x + 64, SHEET.end.y - 66, SHEET.size.x - 72, 58)
	_label_title = _label(_sheet, Rect2(box.position.x + 4, box.position.y + 3, box.size.x - 8, 14), INK, "The Guardian of Yosemite")
	_collected = _label(_sheet, Rect2(box.position.x + 4, box.position.y + 20, box.size.x - 8, 14), HAND,
		"Collected by: %s" % _name())
	_collected.visible_characters = 0
	_place = _label(_sheet, Rect2(box.position.x + 4, box.position.y + 36, box.size.x - 8, 14), INK.lerp(PAPER, 0.3),
		"Yosemite Valley. %s" % GameClock.get_date_string())
	_place.modulate.a = 0.0
	_veil = ColorRect.new()
	_veil.name = "Veil"
	UiScale.fit(_veil)
	_veil.color = Color(0, 0, 0, 0)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_veil)
	move_child(_veil, 0)
	_words = _label(self, Rect2(60, 110, SCREEN.x - 120, 50), PAPER, "")
	_words.add_theme_color_override("font_outline_color", INK)
	_words.add_theme_constant_override("outline_size", 2)
	_hint = ButtonHints.new()
	_hint.add_theme_color_override("font_color", Color(PAPER, 0.45))
	_hint.text = "Hold [%s] Skip" % MenuInput.button(get_tree(), "Esc", "B")
	_hint.position = Vector2(SCREEN.x - 84, SCREEN.y - 14)
	add_child(_hint)
	_run()


func _label(parent: Node, rect: Rect2, color: Color, text: String) -> Label:
	var label := Label.new()
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", color)
	label.text = text
	parent.add_child(label)
	return label


static func _name() -> String:
	var name := PlayerLook.player_name.strip_edges()
	return name if name != "" else "you"


func _run() -> void:
	# the cave goes dark and quiet
	Sound.score("")
	Sound.set_ambience("")
	await _tween(_veil, "color:a", 1.0, 1.2)
	await _wait(QUIET)
	# the sheet
	if not _skipped:
		Sound.play("story_sting", -6.0, 0.0)
	await _tween(_sheet, "modulate:a", 1.0, SHEET_FADE)
	await _wait(NAME_AFTER)
	# the name, written in by hand, as the theme comes in
	Sound.score(Sound.GUARDIAN_MUSIC, 0.0)
	await _write(_collected)
	await _tween(_place, "modulate:a", 1.0, 0.8)
	await _wait(LOCK)
	_can_go = true
	await _wait(SHEET_HOLD, true)
	await _tween(_sheet, "modulate:a", 0.0, 1.2)
	await _say(GuardianMirror.LOOKING[GuardianMirror.LEAN_IN], 3.5)
	# the sightings, quicker and quicker
	var shown := montage()
	var views: Array = shown.views
	for i in views.size():
		if _skipped:
			break
		var t := float(i) / maxf(views.size() - 1, 1)
		var seconds := lerpf(MONTAGE_FIRST, MONTAGE_LAST, t)
		var spec: Dictionary = StoryMoments.MOMENTS[views[i].quest].duplicate()
		spec.seconds = seconds + 0.6
		spec.fade = 0.3
		# (most of the way up already: whoever was seen is in the picture)
		spec.risen = 0.6
		spec.rise = seconds + 1.0
		spec.quiet = true
		spec.title = ""
		spec.layer = layer + 1 # over the black: it fades in and out of its own
		_vista = StoryVista.new()
		_vista.setup(spec, {"text": _sentence(views[i].short)})
		add_child(_vista)
		await _vista.finished
		_vista = null
	var rest: PackedStringArray = shown.rest
	if not rest.is_empty() and not _skipped:
		await _say(_sentence(GuardianMirror._list(rest)), 3.0)
	await _say(LAST_WORDS, 3.0)
	_finish()


func _finish() -> void:
	if is_instance_valid(_vista):
		_vista.queue_free()
	_sheet.visible = false
	_words.visible = false
	_hint.visible = false
	var tween := create_tween()
	tween.tween_property(_veil, "color:a", 0.0, 1.4)
	await tween.finished
	finished.emit()
	queue_free()


## "the headlamp on the Nose" -> "The headlamp on the Nose."
static func _sentence(words: String) -> String:
	return words.left(1).to_upper() + words.substr(1) + "."


func _say(text: String, seconds: float) -> void:
	if _skipped:
		return
	_words.text = text
	_words.modulate.a = 0.0
	await _tween(_words, "modulate:a", 1.0, 0.8)
	await _wait(seconds, true)
	await _tween(_words, "modulate:a", 0.0, 0.8)


## Writes [param label] in, a letter at a time, slower than talk: by hand.
func _write(label: Label) -> void:
	var total := label.text.length()
	var shown := 0.0
	while shown < total and not _skipped:
		shown += get_process_delta_time() * 14.0
		label.visible_characters = int(shown)
		await get_tree().process_frame
	label.visible_characters = -1


func _wait(seconds: float, confirm_ends := false) -> void:
	var left := seconds
	while left > 0.0 and not _skipped:
		if confirm_ends and _go:
			_go = false
			return
		left -= get_process_delta_time()
		await get_tree().process_frame


func _tween(node: Object, property: String, to: float, seconds: float) -> void:
	if _skipped:
		node.set_indexed(property, to)
		return
	var tween := create_tween()
	tween.tween_property(node, property, to, seconds)
	await tween.finished


func _process(delta: float) -> void:
	_time += delta
	if _sheet.modulate.a > 0.0:
		_sheet.queue_redraw()
	if Input.is_action_pressed("ui_cancel") or Input.is_action_pressed("pause"):
		_skip_held += delta
		if _skip_held >= SKIP_HOLD:
			_skipped = true
	else:
		_skip_held = 0.0


func _input(event: InputEvent) -> void:
	get_viewport().set_input_as_handled()
	if MenuInput.confirm(event):
		if _can_go:
			_go = true


func is_skipped() -> bool:
	return _skipped


## The sheet: paper on the dark, pressed-plant tape at the corners, the
## oval cut away with the looking-glass behind it, and the label box.
func _draw_sheet() -> void:
	var c := _sheet
	c.draw_rect(Rect2(SHEET.position + Vector2(3, 3), SHEET.size), Color(0, 0, 0, 0.5))
	c.draw_rect(SHEET, PAPER)
	c.draw_rect(Rect2(SHEET.position, Vector2(SHEET.size.x, 2)), PAPER_SHADE)
	c.draw_rect(SHEET, PAPER_SHADE, false, 1.0)
	for corner: Vector2 in [SHEET.position + Vector2(6, 26), Vector2(SHEET.end.x - 18, SHEET.position.y + 26)]:
		c.draw_rect(Rect2(corner, Vector2(12, 4)), Color("d8c898"))
	# the oval where the specimen should be, cut away to the rock behind
	_oval(c, OVAL_CENTER, OVAL + Vector2(4, 4), PAPER_SHADE)
	_oval(c, OVAL_CENTER, OVAL + Vector2(2, 2), ROCK)
	# the looking-glass hung on the rock: a frame, the glass, and you
	_oval(c, OVAL_CENTER + Vector2(0, 2), OVAL - Vector2(6, 6), FRAME)
	_oval(c, OVAL_CENTER + Vector2(0, 2), OVAL - Vector2(9, 9), GLASS)
	_draw_face(c, OVAL_CENTER + Vector2(0, 6))
	# a glint across the glass
	var glint := 0.5 + 0.5 * sin(_time * 0.9)
	c.draw_line(OVAL_CENTER + Vector2(-20, -30), OVAL_CENTER + Vector2(-10, -40), Color(GLASS_HI, 0.35 + 0.3 * glint), 2.0)
	# the label, bottom right, as on every sheet in the press book
	var box := Rect2(SHEET.position.x + 64, SHEET.end.y - 66, SHEET.size.x - 72, 58)
	c.draw_rect(box, Color("f6efdc"))
	c.draw_rect(box, INK.lerp(PAPER, 0.5), false, 1.0)
	c.draw_line(box.position + Vector2(4, 18), Vector2(box.end.x - 4, box.position.y + 18), INK.lerp(PAPER, 0.6), 1.0)


## You in the glass: your own sprite, facing out, at a whole-number scale,
## clipped to the glass; one blink, a while after it appears.
func _draw_face(c: Control, at: Vector2) -> void:
	var sheet: Texture2D = _player.sprite.texture if _player and is_instance_valid(_player) else null
	if sheet == null:
		return
	var col := CharacterSheet.Col.STAND
	if _time > _blink_at + SHEET_FADE + QUIET and _time < _blink_at + SHEET_FADE + QUIET + 0.15:
		col = CharacterSheet.Col.BLINK
	var src := CharacterSheet.region(sheet, Vector2i.DOWN, col)
	# head and shoulders: the top two thirds of the frame
	src.size.y = roundf(src.size.y * 0.66)
	var size := src.size * SCALE
	var rect := Rect2((at - Vector2(size.x / 2.0, size.y * 0.55)).round(), size)
	# keep inside the glass: drop rows that would spill below it
	var bottom := OVAL_CENTER.y + 2 + OVAL.y - 9 - 2
	if rect.end.y > bottom:
		var cut := rect.end.y - bottom
		rect.size.y -= cut
		src.size.y -= cut / SCALE
	c.draw_texture_rect_region(sheet, rect, src, Color(0.92, 0.95, 1.0))


static func _oval(c: CanvasItem, center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 40:
		var a := TAU * i / 40.0
		points.append((center + Vector2(cos(a) * radii.x, sin(a) * radii.y)).round())
	c.draw_colored_polygon(points, color)
