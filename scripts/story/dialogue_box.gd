class_name DialogueBox
extends CanvasLayer
## The conversation box at the bottom of the screen. Shows lines one at a
## time and can offer a list of choices.
##
##   var box := DialogueBox.open(player)
##   await box.say(lines)             # lines: [{"speaker": "...", "text": "..."}]
##   var i := await box.choose("Build it?", ["Yes", "No"])   # -1 if cancelled
##   var i := await box.choose("Buy?", names, "Clerk", icons)  # a picture per option (or null)
##   var i := await box.choose("Add?", names, "", icons, cards, 3)  # start on the fourth option
##   box.close()
##
## Or, for a one-off conversation: DialogueBox.say_to(player, lines)
##
## Text appears letter by letter at the Text speed setting (Settings); confirm
## while it's still appearing shows the whole page, and confirm again goes on.

const NAME_COLOR := UiInk.HEADING
## Room left at the start of each option for the arrow (MenuInput.mark), so a
## long option that wraps keeps its second line under its first word.
const CURSOR_ROOM := 10.0
const HINT_COLOR := UiInk.DIM
## The box's width. It sits centered and only as tall as its page, so a
## short line gets a short box, as Stardew Valley's and Eastward's do; it
## widens only for a list of choices with a card beside it (the shops).
const BOX_WIDTH := 360.0
const BOX_WIDTH_CARD := 464.0
## Room the box's frame takes on the left and right (the panel's margins),
## and the portrait with the gap before it.
const FRAME_SIDES := 16.0
const PORTRAIT_ROOM := 92.0
## The card beside a list of choices that tells about the one picked, like
## Stardew Valley's crafting and shop menus (see choose's details).
const DETAIL_WIDTH := 168.0
const DETAIL_SHORT := UiInk.SHORT
const DETAIL_DIM := UiInk.DIM
## Portraits are painted at 40 px and shown at exactly twice that, so they
## stay crisp and read at a glance, like Stardew's 64 px faces.
const PORTRAIT_SIZE := Vector2(80, 80)
## The box never comes closer than this to the screen's edges: every line in
## it wraps to its column (long names, long costs, long notes), and a list
## longer than MAX_ROWS scrolls with the cursor, so it can't grow past the
## screen.
const SCREEN_MARGIN := 4.0
const MAX_ROWS := 8
const MORE_COLOR := UiInk.DIM
## A talking blip every this many letters while a person's line types out.
const BLIP_EVERY := 3
## How far the box rises as it opens, in pixels, and how long it takes.
const OPEN_RISE := 8.0
const OPEN_TIME := 0.14
## How far the next arrow bobs, in pixels, and how many bobs a second.
const ARROW_BOB := 1.0
const ARROW_SPEED := 1.2

var _panel: PanelContainer
var _name_label: Label
var _text_label: Label
var _options_box: VBoxContainer
var _options_gap: Control
var _hint_label: Label
## Letters shown so far on this page (fractional while revealing).
var _shown := 0.0
var _hint_time := 0.0
var _options: PackedStringArray = []
## A picture for each option (or null), when the list has any: the shops'
## goods, the campfire's dishes.
var _icons: Array = []
var _details: Array = []
var _detail_panel: PanelContainer
var _detail_column: VBoxContainer
var _cursor := 0
## Where the list was scrolled to when the last choose() ended, so a menu
## that asks again after each pick (a shop) can pass it back as first_row.
var last_first_row := 0
## The first option showing when the list is longer than MAX_ROWS, and the
## "more" lines above and below the rows that show.
var _first_row := 0
## How many options show at once: MAX_ROWS, or fewer when long options wrap
## to two lines and eight of them would reach the top of the screen.
var _row_cap := MAX_ROWS
var _more_above: Label
var _more_below: Label
## How wide the words column is for the page showing.
var _column_width := BOX_WIDTH - FRAME_SIDES
## Steps the card's words are drawn smaller so a tall card fits the screen
## at a bigger Text size (never smaller than Normal draws them).
var _card_step := 0
var _opened_frame := 0
## The brass tag the speaker's name sits on, the bar behind the chosen option,
## and the arrow that bobs when the page is waiting for E.
var _tag_style: StyleBoxTexture
var _select_style: StyleBoxTexture
var _plain_style: StyleBoxEmpty
## The same, with room on the left for the arrow (lists without pictures).
var _select_indent: StyleBoxTexture
var _plain_indent: StyleBoxEmpty
var _arrow: TextureRect
var _hint_text_width := 0.0
## The speaker's face, in a frame at the right of the box.
var _portrait_frame: PanelContainer
var _portrait: TextureRect
var _portrait_tween: Tween
var _backdrop: TextureRect
## The face showing: whose, in what mood, and which frame (still, blinking,
## mid-word), and the clock their blinks keep to.
var _face_mood := "neutral"
var _face_frame := 0
var _face_time := 0.0
## The speaker's voice pitch, and the last letter that blipped.
var _voice := 1.0
var _blipped := 0
var _speaker := ""
## 0 while waiting, 1 after confirm, -1 after cancel.
var _answer := 0


## Creates a box on top of everything and returns it.
static func open(from: Node) -> DialogueBox:
	var box := DialogueBox.new()
	from.get_tree().root.add_child(box)
	return box


## The screen row of the box's top edge, so the HUD can keep clear of it.
func top() -> float:
	return _panel.get_global_rect().position.y if _panel else 0.0


## The say_to boxes open now, and whether the player could act before the
## first of them opened. When boxes overlap (a box opened by something that
## isn't awaited while another is up), only the last one to close hands
## control back, and it hands back what the first one found, so the player is
## never left frozen by boxes closing out of order. A box freed some other way
## drops out of the list.
static var _saying: Array = []
static var _was_able := true


## Shows [param lines] with the player frozen, then closes the box.
static func say_to(player: Player, lines: Array) -> void:
	if lines.is_empty():
		return
	_saying = _saying.filter(is_instance_valid)
	if _saying.is_empty():
		_was_able = player.can_act
	player.can_act = false
	var box := open(player)
	_saying.append(box)
	await box.say(lines)
	box.close()
	_saying = _saying.filter(func(other: Object) -> bool: return other != box and is_instance_valid(other))
	if _saying.is_empty() and is_instance_valid(player):
		player.can_act = _was_able


func _ready() -> void:
	layer = 30
	UiScale.layer(self)
	add_to_group("dialogue_box") # World waits for the box to close before passing the player out
	_opened_frame = Engine.get_process_frames()
	var root := Control.new()
	UiScale.fit(root)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	# Sits on the bottom edge of the screen and grows upward, so a long list of
	# choices (the stores, a campfire with every recipe) never runs off the bottom.
	_panel = PanelContainer.new()
	UiInk.on_paper(_panel)
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = -box_width(false) / 2.0
	_panel.offset_right = box_width(false) / 2.0
	_panel.offset_top = -40.0
	_panel.offset_bottom = -8.0
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.custom_minimum_size = Vector2(box_width(false), 0)
	root.add_child(_panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_panel.add_child(row)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 1)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(column)
	_portrait_frame = PanelContainer.new()
	_portrait_frame.add_theme_stylebox_override("panel", MenuInput.portrait_frame(3.0))
	_portrait_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_portrait_frame.visible = false
	row.add_child(_portrait_frame)
	# a soft wash of the speaker's own color behind their face
	_backdrop = TextureRect.new()
	_backdrop.custom_minimum_size = PORTRAIT_SIZE
	_backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_backdrop.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait_frame.add_child(_backdrop)
	_portrait = TextureRect.new()
	_portrait.custom_minimum_size = PORTRAIT_SIZE
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait_frame.add_child(_portrait)
	_name_label = Label.new()
	_name_label.add_theme_color_override("font_color", UiInk.TITLE)
	# a brass-edged tab on the box's top-left edge, the speaker's name sitting in it
	_tag_style = _style("res://assets/ui/tag.png", 4.0)
	_tag_style.content_margin_left = 4.0
	_tag_style.content_margin_right = 4.0
	_tag_style.expand_margin_top = 5.0
	_tag_style.expand_margin_left = 2.0
	_name_label.add_theme_stylebox_override("normal", _tag_style)
	_name_label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN # the tab hugs the name
	column.add_child(_name_label)
	_text_label = Label.new()
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_label.custom_minimum_size = Vector2(box_width(false) - FRAME_SIDES, 0)
	column.add_child(_text_label)
	# a breath between a question and its first answer, so the chosen
	# answer's bar doesn't touch the question
	_options_gap = Control.new()
	_options_gap.custom_minimum_size.y = 2
	_options_gap.visible = false
	column.add_child(_options_gap)
	_more_above = _more_label()
	column.add_child(_more_above)
	_options_box = VBoxContainer.new()
	_options_box.add_theme_constant_override("separation", 0)
	column.add_child(_options_box)
	_more_below = _more_label()
	column.add_child(_more_below)
	_detail_panel = PanelContainer.new()
	_detail_panel.add_theme_stylebox_override("panel", MenuInput.card_style(6.0, 5.0, 3.0, 3.0))
	_detail_panel.custom_minimum_size.x = detail_width()
	_detail_panel.visible = false
	row.add_child(_detail_panel)
	# the card sits between the words and the face, so the face keeps the
	# box's right end, as it does in Stardew Valley
	row.move_child(_detail_panel, _portrait_frame.get_index())
	_detail_column = VBoxContainer.new()
	_detail_column.add_theme_constant_override("separation", 1)
	_detail_panel.add_child(_detail_column)
	# Pushes the hint to the bottom edge of the box.
	var filler := Control.new()
	filler.size_flags_vertical = Control.SIZE_EXPAND_FILL
	filler.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(filler)
	_hint_label = ButtonHints.new()
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint_label.add_theme_color_override("font_color", HINT_COLOR)
	column.add_child(_hint_label)
	# the next arrow: drawn over the box, just left of the "Next" hint
	_arrow = TextureRect.new()
	_arrow.texture = FineArt.tex("res://assets/ui/next.png")
	_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrow.visible = false
	root.add_child(_arrow)
	_select_style = _style("res://assets/ui/select.png", 3.0)
	_select_style.content_margin_left = 2.0
	_select_style.expand_margin_top = 1.0
	_select_style.expand_margin_bottom = 1.0
	# the bar reaches past the line instead of padding it, so the chosen
	# row is as tall as the others and the list doesn't shift as you move
	_select_style.content_margin_top = 0.0
	_select_style.content_margin_bottom = 0.0
	_plain_style = StyleBoxEmpty.new()
	_plain_style.content_margin_left = 2.0
	_select_indent = _select_style.duplicate()
	_select_indent.content_margin_left = CURSOR_ROOM
	_plain_indent = _plain_style.duplicate()
	_plain_indent.content_margin_left = CURSOR_ROOM
	var hud := get_tree().get_first_node_in_group("hud") as HUD
	if hud:
		hud.device_changed.connect(_refresh_hint)
	# The box rises into place as it opens.
	root.modulate.a = 0.0
	root.position.y = OPEN_RISE
	var tween := create_tween().set_parallel()
	tween.tween_property(root, "modulate:a", 1.0, OPEN_TIME)
	tween.tween_property(root, "position:y", 0.0, OPEN_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	Sound.play("ui_open", -2.0)


## A dim "2 more" line for a list that scrolls.
func _more_label() -> Label:
	var label := Label.new()
	label.add_theme_color_override("font_color", MORE_COLOR)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.visible = false
	return label


## A nine-slice style from a texture, with its corners [param margin] pixels in.
func _style(path: String, margin: float) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = FineArt.tex(path)
	style.texture_margin_left = margin
	style.texture_margin_top = margin
	style.texture_margin_right = margin
	style.texture_margin_bottom = margin
	return style


## Longest text shown at once. Longer lines are split at sentence breaks so
## they fit the box (about four lines of the pixel font).
const PAGE_CHARS := 220


func say(lines: Array) -> void:
	for line: Dictionary in lines:
		var mood: String = line.get("mood", Portraits.mood_for(line.get("text", "")))
		var first := true
		for page in pages(line.get("text", "")):
			_show(line.get("speaker", ""), page, [], mood)
			if first and is_inside_tree():
				# whoever is speaking shows it over their head (NPC.on_line)
				get_tree().call_group("talkers", "on_line", line.get("speaker", ""), line.get("text", ""), mood)
				first = false
			await _next_input()


## [param text] split into pages of at most [constant PAGE_CHARS], breaking
## after a sentence where it can and between words where it can't.
static func pages(text: String) -> PackedStringArray:
	var result := PackedStringArray()
	var rest := text.strip_edges()
	while rest.length() > PAGE_CHARS:
		var cut := -1
		for mark in [". ", "? ", "! ", ": ", "; "]:
			cut = maxi(cut, rest.rfind(mark, PAGE_CHARS))
		if cut < PAGE_CHARS / 3:
			cut = rest.rfind(" ", PAGE_CHARS)
		if cut <= 0:
			break
		result.append(rest.left(cut + 1).strip_edges())
		rest = rest.substr(cut + 1).strip_edges()
	result.append(rest)
	return result


## Returns the chosen option's index, or -1 if the player cancels.
##
## [param details], if given, has a card per option shown beside the list for
## the one under the cursor: {"title": String, "rows": [[icon or null, text,
## short (true draws it in red)], ...], "picture": Texture2D (at its own size), "facts": String,
## "note": String}. Options without one (Leave) show an empty card.
func choose(prompt: String, options: Array, speaker := "", icons := [], details := [], cursor := 0, first_row := 0) -> int:
	_cursor = clampi(cursor, 0, maxi(options.size() - 1, 0))
	_first_row = first_row
	_row_cap = MAX_ROWS
	_card_step = 0
	_icons = icons
	_details = details
	_show(speaker, prompt, options)
	var confirmed: bool = await _next_input()
	var picked := _cursor if confirmed else -1
	last_first_row = _first_row
	_icons = []
	_details = []
	_show("", "", [])
	return picked


func close() -> void:
	queue_free()


func _show(speaker: String, text: String, options: Array, mood := "neutral") -> void:
	# your own lines carry the name you gave
	_name_label.text = PlayerLook.display_name() if speaker == "You" else speaker
	_name_label.visible = speaker != ""
	var face := Portraits.for_speaker(speaker, mood)
	var new_face := speaker != _speaker or mood != _face_mood
	_portrait.texture = face
	_face_mood = mood
	_face_frame = PortraitPainter.STILL
	_portrait_frame.visible = face != null
	if face != null:
		_backdrop.texture = Portraits.backdrop(speaker)
	if face != null and text != "" and new_face:
		# a new face fades up rather than squashing (scaling pixel art
		# resamples its rows unevenly)
		if _portrait_tween and _portrait_tween.is_valid():
			_portrait_tween.kill()
		_portrait.modulate.a = 0.55
		_portrait_tween = _portrait.create_tween()
		_portrait_tween.tween_property(_portrait, "modulate:a", 1.0, 0.12)
	var card := not _details.is_empty()
	# with a card and bigger letters, the list and the card take the face's
	# room (the name tab still says who it is)
	if card and UiText.big():
		face = null
		_portrait_frame.visible = false
	var width := box_width(card)
	_detail_panel.custom_minimum_size.x = detail_width()
	_column_width = width - FRAME_SIDES - (PORTRAIT_ROOM if face else 0.0) - (detail_width() + 6.0 if card else 0.0)
	_text_label.custom_minimum_size.x = _column_width
	_panel.custom_minimum_size.x = width
	_fit_name()
	_speaker = speaker
	_voice = Portraits.voice_pitch(speaker)
	_blipped = 0
	_text_label.text = text
	_options = PackedStringArray(options)
	_shown = 0.0 if Settings.chars_per_second() > 0.0 else float(text.length())
	_text_label.visible_characters = -1 if is_revealed() else 0
	_hint_time = 0.0
	_refresh_options()
	_refresh_hint()
	_fit()


## The box's width at this Text size: the designed one at Normal, growing
## with the letters as far as the screen lets it, so a page of speech keeps
## about the same lines.
static func box_width(card: bool) -> float:
	return UiText.px_up_to(BOX_WIDTH_CARD if card else BOX_WIDTH, UiScale.SCREEN.x - SCREEN_MARGIN * 2.0)


## The card's width at this Text size.
static func detail_width() -> float:
	return UiText.px_up_to(DETAIL_WIDTH, 204.0)


## The name tag hugs the name, but a name longer than the column is cut
## short with "..." instead of pushing the box wider.
func _fit_name() -> void:
	var font := _name_label.get_theme_font("font")
	var font_size := _name_label.get_theme_font_size("font_size")
	var wide := font.get_string_size(_name_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 8.0
	var fits := wide <= _column_width
	_name_label.clip_text = not fits
	_name_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING if fits else TextServer.OVERRUN_TRIM_ELLIPSIS
	_name_label.custom_minimum_size.x = 0.0 if fits else _column_width


## Shrinks the box to its page. A Control grows to hold its contents but
## never shrinks back on its own, so after a long list of choices the next
## short line would sit in a tall box. Collapsing it to its bottom edge lets
## it grow back up (grow_vertical) to just the height the page needs.
func _fit() -> void:
	var half := roundf(_panel.custom_minimum_size.x / 2.0)
	_panel.offset_left = -half
	_panel.offset_right = half
	_panel.offset_bottom = -8.0
	_panel.offset_top = _panel.offset_bottom


## Nudges the box back inside the screen if it ever grew past an edge, so
## nothing in it is cut off whatever is in it.
func _keep_on_screen() -> void:
	var rect := _panel.get_rect()
	var low := Vector2(SCREEN_MARGIN, SCREEN_MARGIN)
	var high := UiScale.SCREEN - Vector2(SCREEN_MARGIN, SCREEN_MARGIN)
	var shift := 0.0
	if rect.position.x < low.x:
		shift = low.x - rect.position.x
	elif rect.end.x > high.x:
		shift = maxf(high.x - rect.end.x, low.x - rect.position.x)
	if shift != 0.0:
		_panel.offset_left += shift
		_panel.offset_right += shift
	# too tall: show fewer options at a time rather than lose the top or bottom
	if rect.position.y < low.y and _row_cap > 3 and _options.size() > 3:
		_row_cap = mini(_row_cap, _options.size()) - 1
		_refresh_options()
		_fit()
	elif rect.position.y < low.y and UiText.big() and not _details.is_empty() and _card_step < 10 - roundi(10 / UiText.scale()):
		# still too tall at this Text size: the card's words a step smaller
		_card_step += 1
		_refresh_detail()
		_fit()


## True once the whole page is showing.
func is_revealed() -> bool:
	return _shown >= _text_label.text.length()


## Shows the rest of the page at once.
func reveal_all() -> void:
	_shown = float(_text_label.text.length())
	_text_label.visible_characters = -1
	_refresh_hint()


func _process(delta: float) -> void:
	_keep_on_screen()
	_animate_face(delta)
	if not is_revealed():
		_shown += delta * Settings.chars_per_second()
		if is_revealed():
			reveal_all()
		else:
			_text_label.visible_characters = int(_shown)
			_blip()
	elif _options.is_empty() and _hint_label.text != "":
		# The next arrow bobs beside "Next", so the box reads as waiting for you.
		_hint_time += delta
		_position_arrow()


## The speaker's face as their words type out: the mouth opens on letters
## and closes on spaces and stops, and between words and once they've said
## it all they blink now and then.
func _animate_face(delta: float) -> void:
	if not _portrait_frame.visible or _speaker == "":
		return
	_face_time += delta
	var typing := not is_revealed() and Settings.chars_per_second() > 0.0
	var at := int(_shown)
	var letter := _text_label.text[at] if typing and at < _text_label.text.length() else ""
	var frame := face_frame(typing, at, letter, CharacterSheet.blinking(_face_time, hash(_speaker)))
	if frame != _face_frame:
		_face_frame = frame
		_portrait.texture = Portraits.for_speaker(_speaker, _face_mood, frame)


## Which face (PortraitPainter.STILL, BLINK or TALK) to show: mid-word while
## words type out (the mouth opening every other pair of letters, shut on
## spaces and stops), else a blink when one is due.
static func face_frame(typing: bool, shown: int, letter: String, blink: bool) -> int:
	if typing:
		if letter == "" or letter in [" ", ".", ",", "!", "?", ";", ":", "-"]:
			return PortraitPainter.STILL
		return PortraitPainter.TALK if (shown / 2) % 2 == 0 else PortraitPainter.STILL
	return PortraitPainter.BLINK if blink else PortraitPainter.STILL


## A soft syllable in the speaker's voice as their words type out. Narration
## (no speaker) types out silently.
func _blip() -> void:
	var at := int(_shown)
	if _speaker == "" or at - _blipped < BLIP_EVERY or at >= _text_label.text.length():
		return
	_blipped = at
	var letter := _text_label.text[at]
	if letter == " " or letter == "." or letter == ",":
		return
	Sound.play("talk", 0.0, 0.06, _voice)


## Shows the bobbing arrow just left of the "Next" hint, and hides it otherwise.
func _position_arrow() -> void:
	var waiting := _options.is_empty() and is_revealed() and _hint_label.text.ends_with("Next")
	_arrow.visible = waiting
	if not waiting:
		return
	var hint := _hint_label.get_global_rect()
	var bob := roundf(sin(_hint_time * TAU * ARROW_SPEED) * ARROW_BOB)
	_arrow.position = Vector2(hint.end.x - _hint_text_width - _arrow.size.x - 4.0, hint.position.y + (hint.size.y - _arrow.size.y) / 2.0 + bob).round()


## "[E] Next", or the choice controls, in the current device's buttons.
func _refresh_hint() -> void:
	_hint_label.modulate.a = 1.0
	var tree := get_tree()
	if _text_label.text == "" and _options.is_empty():
		_hint_label.text = ""
	elif not _options.is_empty():
		_hint_label.text = "[%s] Choose   [%s] OK   [%s] Cancel" % [
			MenuInput.button(tree, "Up/Down", "D-pad"), MenuInput.button(tree, "E", "A"), MenuInput.button(tree, "Esc", "B")]
	elif not is_revealed():
		_hint_label.text = "[%s] Skip" % MenuInput.button(tree, "E", "A")
	else:
		_hint_label.text = "[%s] Next" % MenuInput.button(tree, "E", "A")
	_hint_text_width = (_hint_label as ButtonHints).content_width()
	_arrow.visible = false


func _refresh_options() -> void:
	_options_gap.visible = not _options.is_empty()
	for child in _options_box.get_children():
		_options_box.remove_child(child)
		child.queue_free()
	_refresh_detail()
	var pictures := _icons.any(func(icon: Variant) -> bool: return icon != null)
	# a long list shows MAX_ROWS at a time and scrolls with the cursor
	var rows := mini(_options.size(), _row_cap)
	if _cursor < _first_row:
		_first_row = _cursor
	elif _cursor >= _first_row + rows:
		_first_row = _cursor - rows + 1
	_first_row = clampi(_first_row, 0, maxi(_options.size() - rows, 0))
	_more_above.visible = _first_row > 0
	_more_above.text = "%d more" % _first_row
	var below := _options.size() - _first_row - rows
	_more_below.visible = below > 0
	_more_below.text = "%d more" % below
	for i in _options.size():
		var label := Label.new()
		label.text = _options[i]
		# a long option wraps to the column instead of widening the box
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		MenuInput.mark(label, i == _cursor)
		if i == _cursor:
			label.add_theme_color_override("font_color", NAME_COLOR)
			label.add_theme_stylebox_override("normal", _select_indent)
		else:
			label.add_theme_stylebox_override("normal", _plain_indent)
		var shown := i >= _first_row and i < _first_row + rows
		if not pictures:
			label.custom_minimum_size.x = _column_width - 2.0
			label.visible = shown
			_options_box.add_child(label)
			continue
		# a picture after the cursor; options without one keep the column
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 3)
		var picture := TextureRect.new()
		picture.custom_minimum_size = Vector2(16, 16)
		picture.texture = ItemArt.row(_icons[i]) if i < _icons.size() else null
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var cursor := Control.new()
		cursor.custom_minimum_size = Vector2(8, 14)
		MenuInput.mark(cursor, i == _cursor)
		label.text = _options[i]
		MenuInput.mark(label, false) # the arrow goes in its own column here
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.custom_minimum_size.x = _column_width - 2.0 - 8.0 - 16.0 - 6.0
		row.add_child(cursor)
		row.add_child(picture)
		row.add_child(label)
		# the highlight runs under the whole row, picture and all
		label.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		var holder := PanelContainer.new()
		holder.add_theme_stylebox_override("panel", _select_style if i == _cursor else _plain_style)
		holder.add_child(row)
		holder.visible = shown
		_options_box.add_child(holder)


## Fills the card beside the list for the option under the cursor.
func _refresh_detail() -> void:
	_detail_panel.visible = not _details.is_empty() and not _options.is_empty()
	for child in _detail_column.get_children():
		_detail_column.remove_child(child)
		child.queue_free()
	if not _detail_panel.visible or _cursor >= _details.size() or not _details[_cursor] is Dictionary:
		return
	var card: Dictionary = _details[_cursor]
	if card.get("title", "") != "":
		var title := Label.new()
		title.text = card.title
		title.add_theme_color_override("font_color", NAME_COLOR)
		_wrap(title, detail_width() - 12.0)
		_detail_column.add_child(title)
	for entry: Array in card.get("rows", []):
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 3)
		if entry[0] != null:
			var picture := TextureRect.new()
			picture.custom_minimum_size = Vector2(16, 16)
			picture.texture = ItemArt.row(entry[0])
			picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			line.add_child(picture)
		var text := Label.new()
		text.text = entry[1]
		_wrap(text, detail_width() - 12.0 - (19.0 if entry[0] != null else 0.0))
		if entry.size() > 2 and entry[2]:
			text.add_theme_color_override("font_color", DETAIL_SHORT)
		line.add_child(text)
		_detail_column.add_child(line)
	if card.get("picture") is Texture2D:
		# (a menu's pixel is two of the game's)
		var shown := TextureRect.new()
		shown.name = "Picture"
		shown.texture = card.picture
		shown.custom_minimum_size.y = card.picture.get_height() / 2.0
		shown.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		shown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shown.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_detail_column.add_child(shown)
	if card.get("facts", "") != "":
		var facts := Label.new()
		facts.text = card.facts
		_wrap(facts, detail_width() - 12.0)
		_detail_column.add_child(facts)
	if card.get("note", "") != "":
		var note := Label.new()
		note.text = card.note
		_wrap(note, detail_width() - 12.0)
		note.add_theme_color_override("font_color", DETAIL_DIM)
		_detail_column.add_child(note)


## Makes a line on the card wrap at [param width] instead of widening it.
func _wrap(label: Label, width: float) -> void:
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = width
	if _card_step > 0:
		label.add_theme_font_size_override("font_size", 10 - _card_step)


## Waits for confirm (true) or cancel (false).
func _next_input() -> bool:
	_answer = 0
	while _answer == 0:
		await get_tree().process_frame
	return _answer == 1


func _input(event: InputEvent) -> void:
	# Ignore the key press that opened the box, and any event after close().
	if is_queued_for_deletion() or Engine.get_process_frames() == _opened_frame:
		return
	# On a page with nothing to choose, back reads on like confirm (a gamepad's
	# B always did), so a pad player can tap either through a talk.
	var reads_on := _options.is_empty() and MenuInput.is_pad_back(event)
	if MenuInput.confirm(event) or reads_on:
		get_viewport().set_input_as_handled()
		if not is_revealed():
			reveal_all() # the first press finishes the page
		else:
			_answer = 1
			Sound.play("ui_select", -3.0)
			if _cursor >= 0 and _cursor < _options_box.get_child_count():
				MenuInput.press(_options_box.get_child(_cursor) as Control)
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_answer = -1
		Sound.play("ui_back")
	elif not _options.is_empty() and (MenuInput.pressed(event, "move_up") or MenuInput.pressed(event, "ui_up")):
		get_viewport().set_input_as_handled()
		_cursor = wrapi(_cursor - 1, 0, _options.size())
		_refresh_options()
		_fit() # the rows showing may be shorter or taller
		Sound.play("ui_move")
	elif not _options.is_empty() and (MenuInput.pressed(event, "move_down") or MenuInput.pressed(event, "ui_down")):
		get_viewport().set_input_as_handled()
		_cursor = wrapi(_cursor + 1, 0, _options.size())
		_refresh_options()
		_fit()
		Sound.play("ui_move")


## For tests: act as if the player pressed confirm (true) or cancel (false).
func press(confirm := true) -> void:
	reveal_all()
	_answer = 1 if confirm else -1
