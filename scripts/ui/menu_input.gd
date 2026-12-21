class_name MenuInput
extends RefCounted
## Input helpers shared by the menus.


## True when [param event] is a fresh press of [param action] ("move_up",
## "ui_down", ...). A key or button press counts once, but a held analog stick
## sends a motion event every frame it is past the deadzone, so a joypad axis
## only counts on the frame it crosses it. Without this one flick of the stick
## moves a menu cursor many steps.
static func pressed(event: InputEvent, action: StringName) -> bool:
	if not event.is_action_pressed(action):
		return false
	return not event is InputEventJoypadMotion or Input.is_action_just_pressed(action)


## The name to show for a control on the device in use: [param keyboard] or
## [param gamepad] (see HUD.prompt). Menus use it so every hint follows the
## same keyboard/gamepad switch and the Button prompts setting.
static func button(tree: SceneTree, keyboard: String, gamepad: String) -> String:
	var hud: HUD = null
	if tree:
		hud = tree.get_first_node_in_group("hud") as HUD
	if hud:
		return hud.prompt(keyboard, gamepad)
	Settings.ensure_loaded()
	match Settings.prompts:
		Settings.Prompts.GAMEPAD:
			return gamepad
		Settings.Prompts.KEYBOARD:
			return Settings.key_text(keyboard)
	return gamepad if pad_in_use else Settings.key_text(keyboard)


## Where there's no HUD (the title screen), whether the last thing pressed
## was on a gamepad, so hints there follow the device the way the HUD's do.
## The title screen keeps it up to date with [method note_device].
static var pad_in_use := false


## Notes which device [param event] came from; true when that changed.
static func note_device(event: InputEvent) -> bool:
	var was := pad_in_use
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		pad_in_use = true
	elif event is InputEventKey or event is InputEventMouseButton:
		pad_in_use = false
	return pad_in_use != was


## True for a fresh press of confirm (interact, use, or Enter). On a gamepad
## the back button (B) is never confirm, though the field shares it with
## use_tool and run: in a menu B always goes back.
static func confirm(event: InputEvent) -> bool:
	if is_pad_back(event):
		return false
	return event.is_action_pressed("interact") or event.is_action_pressed("use_tool") or event.is_action_pressed("ui_accept")


## True for a fresh press of back: Esc, the gamepad's B, or Start (pause),
## which closes a menu the way it opens the pause menu in the field.
static func back(event: InputEvent) -> bool:
	return event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause")


## True when [param event] is the gamepad's back button (B) going down.
static func is_pad_back(event: InputEvent) -> bool:
	return event is InputEventJoypadButton and event.is_action_pressed("ui_cancel")


## -1, 0 or +1 for a fresh Up/Down press (keys, D-pad, or a stick flick).
static func vertical(event: InputEvent) -> int:
	if pressed(event, "move_up") or pressed(event, "ui_up"):
		return -1
	if pressed(event, "move_down") or pressed(event, "ui_down"):
		return 1
	return 0


## -1, 0 or +1 for a fresh Left/Right press.
static func horizontal(event: InputEvent) -> int:
	if pressed(event, "move_left") or pressed(event, "ui_left"):
		return -1
	if pressed(event, "move_right") or pressed(event, "ui_right"):
		return 1
	return 0


## The size of a page's name in its brass tab (pause pages, the day's page,
## Report a problem): a clear step above the 10 px text, not a shout.
const TITLE_SIZE := 14

## The colors every menu shares: rust headings and quieter secondary text (UiInk).
const HEADING := UiInk.HEADING
const DIM := UiInk.DIM


## The warm dark veil that menus open over, the same one the title screen
## lays over its painting, so every menu sits on one kind of shade.
const SHADE := Color(0.055, 0.035, 0.03, 0.55)


## Adds the shade, full screen, under everything else in [param layer]
## (a menu's CanvasLayer). pop_in/pop_out on a panel in that layer fade it
## with the panel.
static func add_shade(layer: Node, alpha := 0.45) -> ColorRect:
	var shade := ColorRect.new()
	shade.name = "MenuShade"
	shade.color = Color(SHADE, alpha)
	shade.size = UiScale.SCREEN
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.visible = false
	layer.add_child(shade)
	layer.move_child(shade, 0)
	return shade


static func _shade_of(panel: Control) -> CanvasItem:
	# the shade sits beside the panel, or one level up when the panel is
	# centered by a container
	var parent := panel.get_parent()
	for _level in 2:
		if parent == null:
			return null
		var shade := parent.get_node_or_null("MenuShade") as CanvasItem
		if shade:
			return shade
		parent = parent.get_parent()
	return null


## Opens [param panel] with a quick fade and grow and the page swish, so
## menus don't just blink into place. [param sound] false leaves the swish
## out, for a panel that comes with a sound of its own.
static func pop_in(panel: Control, sound := true) -> void:
	_stop(panel)
	var shade := _shade_of(panel)
	if shade:
		_stop(shade)
		shade.visible = true
		var fade := shade.create_tween()
		fade.tween_property(shade, "modulate:a", 1.0, 0.16).from(0.0)
		shade.set_meta("menu_tween", fade)
	panel.visible = true
	panel.pivot_offset = panel.size / 2.0
	panel.modulate.a = 0.0
	panel.scale = Vector2(0.96, 0.96)
	var tween := panel.create_tween().set_parallel()
	tween.tween_property(panel, "modulate:a", 1.0, 0.12)
	tween.tween_property(panel, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	panel.set_meta("menu_tween", tween)
	if sound:
		Sound.play("ui_open")


## Closes [param panel] the way it opened, backwards: a quick fade and
## shrink, then hidden. The menu counts as closed from the start (keep its
## own open flag), so input and the HUD don't wait on the animation.
static func pop_out(panel: Control) -> void:
	_stop(panel)
	var shade := _shade_of(panel)
	if shade:
		_stop(shade)
		var fade := shade.create_tween()
		fade.tween_property(shade, "modulate:a", 0.0, 0.12)
		fade.tween_callback(shade.hide)
		shade.set_meta("menu_tween", fade)
	panel.pivot_offset = panel.size / 2.0
	var tween := panel.create_tween().set_parallel()
	tween.tween_property(panel, "modulate:a", 0.0, 0.1)
	tween.tween_property(panel, "scale", Vector2(0.97, 0.97), 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(panel.hide)
	panel.set_meta("menu_tween", tween)


static func _stop(panel: CanvasItem) -> void:
	if panel.has_meta("menu_tween"):
		var running: Tween = panel.get_meta("menu_tween")
		if running and running.is_valid():
			running.kill()


## Fades a page's new content in, for a tab or page turned in place.
static func fade_page(page: Control) -> void:
	if page.has_meta("fade_tween"):
		var running: Tween = page.get_meta("fade_tween")
		if running and running.is_valid():
			running.kill()
	page.modulate.a = 0.0
	var tween := page.create_tween()
	tween.tween_property(page, "modulate:a", 1.0, 0.12)
	page.set_meta("fade_tween", tween)


## Seconds a page takes to slide in, and how far (UI pixels) it travels.
const SLIDE_TIME := 0.14
const SLIDE_DISTANCE := 14.0


## Turns to [param page] (already shown) with a slide: it comes in from the
## right when [param direction] is 1 (going deeper) and from the left when
## it's -1 (going back), fading in as it settles. Short enough that a menu
## never waits on it; input isn't held. The page sits in a container, so
## its rest position is read once the container has placed it.
static func slide_page(page: Control, direction: int) -> void:
	settle_page(page)
	page.modulate.a = 0.0
	var rest := [page.position.x, false]
	var tween := page.create_tween()
	page.set_meta("slide_tween", tween)
	page.set_meta("slide_rest", rest)
	tween.tween_interval(0.02)
	tween.tween_callback(func() -> void:
		rest[0] = page.position.x
		rest[1] = true)
	tween.tween_method(func(t: float) -> void:
		page.position.x = rest[0] + (1.0 - t) * direction * SLIDE_DISTANCE
		page.modulate.a = t, 0.0, 1.0, SLIDE_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void: page.position.x = rest[0])


## Ends a page's slide where it stands: the page sits at rest, fully shown.
static func settle_page(page: Control) -> void:
	if page.has_meta("slide_tween"):
		var running: Tween = page.get_meta("slide_tween")
		if running and running.is_valid():
			running.kill()
			var rest: Array = page.get_meta("slide_rest")
			if rest.size() >= 2 and rest[1]:
				page.position.x = rest[0]
		page.remove_meta("slide_tween")
	page.modulate.a = 1.0


## The honey tab a menu's title sits on (the pause menu's), so every menu
## wears the same one. The tab hugs the title; [param center] puts it in
## the middle of the column instead of its left edge.
static func title_tab(title: Label, center := false) -> void:
	var tab := nine_slice("res://assets/ui/tag.png", 4.0, 6.0)
	tab.expand_margin_top = 5.0
	tab.expand_margin_left = 2.0
	title.add_theme_stylebox_override("normal", tab)
	title.add_theme_color_override("font_color", UiInk.TITLE)
	title.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if center else Control.SIZE_SHRINK_BEGIN


## The pointer beside the chosen line of a menu: a small orange arrow with a
## dark rim, drawn once.
static var _cursor: ImageTexture
const CURSOR_SHAPE := [
	"#....",
	"##...",
	"#=#..",
	"#==#.",
	"#==#.",
	"#=#..",
	"##...",
	"#....",
]


static func cursor_texture() -> Texture2D:
	if _cursor:
		return _cursor
	var im := Image.create_empty(5, 8, false, Image.FORMAT_RGBA8)
	for y in CURSOR_SHAPE.size():
		for x in 5:
			match CURSOR_SHAPE[y][x]:
				"#":
					im.set_pixel(x, y, Color("2a1b14"))
				"=":
					im.set_pixel(x, y, Color("f7a63c") if y < 4 else Color("d06a1e"))
	_cursor = ImageTexture.create_from_image(im)
	return _cursor


## Shows the arrow at the left of [param label] when [param chosen] (the
## label's text should start with two spaces to leave it room).
static func mark(label: Control, chosen: bool) -> void:
	var arrow := label.get_node_or_null("Cursor") as TextureRect
	if arrow == null:
		if not chosen:
			return
		arrow = TextureRect.new()
		arrow.name = "Cursor"
		arrow.texture = cursor_texture()
		arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		arrow.anchor_top = 0.5
		arrow.anchor_bottom = 0.5
		arrow.offset_left = 1.0
		arrow.offset_right = 6.0
		arrow.offset_top = -4.0
		arrow.offset_bottom = 4.0
		label.add_child(arrow)
	# A newly chosen line's arrow slides in from the left, so moving the
	# cursor reads as motion rather than a blink.
	if chosen and (not arrow.visible or arrow.get_meta("fresh", true)):
		arrow.set_meta("fresh", false)
		_stop_bob(arrow)
		var slide := arrow.create_tween()
		slide.tween_method(func(x: float) -> void:
			arrow.offset_left = roundf(x)
			arrow.offset_right = roundf(x) + 5.0, -2.0, 1.0, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		# then it nods a pixel to the right and back while it waits, so the
		# line you're on always looks alive
		slide.tween_callback(_bob.bind(arrow))
	elif not chosen:
		_stop_bob(arrow)
	arrow.visible = chosen


## The waiting arrow's slow nod: a pixel right and back every BOB_TIME.
const BOB_TIME := 0.7


static func _bob(arrow: TextureRect) -> void:
	if not is_instance_valid(arrow) or not arrow.visible:
		return
	_stop_bob(arrow)
	var nod := arrow.create_tween().set_loops()
	nod.tween_interval(BOB_TIME * 0.5)
	nod.tween_callback(func() -> void:
		arrow.offset_left = 2.0
		arrow.offset_right = 7.0)
	nod.tween_interval(BOB_TIME * 0.5)
	nod.tween_callback(func() -> void:
		arrow.offset_left = 1.0
		arrow.offset_right = 6.0)
	arrow.set_meta("bob", nod)


static func _stop_bob(arrow: TextureRect) -> void:
	if arrow.has_meta("bob"):
		var nod: Tween = arrow.get_meta("bob")
		if nod and nod.is_valid():
			nod.kill()
		arrow.remove_meta("bob")
		arrow.offset_left = 1.0
		arrow.offset_right = 6.0


## The line you just chose answers the press: it flashes bright and settles,
## and its arrow pokes in a pixel and back, so a choice lands like a button
## going down rather than only a sound. [param line] is the chosen label (or
## its row); its "Cursor" arrow, if any, is found inside it.
static func press(line: Control) -> void:
	if line == null or not line.is_inside_tree():
		return
	if line.has_meta("press_tween"):
		var running: Tween = line.get_meta("press_tween")
		if running and running.is_valid():
			running.kill()
	line.modulate = Color(1.9, 1.35, 0.9)
	var tween := line.create_tween()
	tween.tween_property(line, "modulate", Color.WHITE, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	line.set_meta("press_tween", tween)
	_bounce(line)
	var arrow := line.find_child("Cursor", true, false) as TextureRect
	if arrow and arrow.visible:
		_stop_bob(arrow)
		arrow.offset_left = 3.0
		arrow.offset_right = 8.0
		var poke := arrow.create_tween()
		poke.tween_method(func(x: float) -> void:
			arrow.offset_left = roundf(x)
			arrow.offset_right = roundf(x) + 5.0, 3.0, 1.0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		poke.tween_callback(_bob.bind(arrow))


## The chosen line goes down a pixel like a key, then springs a pixel up
## past where it sat and settles: whole pixels, so the text stays crisp.
## A line in a container is laid back down by it at the end, so a list that
## changed under the press still lands right.
static func _bounce(line: Control) -> void:
	if line.has_meta("press_hop"):
		var hopping: Tween = line.get_meta("press_hop")
		if hopping and hopping.is_valid():
			hopping.kill()
	var base: Vector2 = line.get_meta("press_base", line.position)
	line.set_meta("press_base", base)
	line.position = base + Vector2(0, 1)
	var hop := line.create_tween()
	hop.tween_interval(0.05)
	hop.tween_callback(func() -> void: line.position = base + Vector2(0, -1))
	hop.tween_interval(0.06)
	hop.tween_callback(func() -> void:
		line.remove_meta("press_base")
		line.remove_meta("press_hop")
		var box := line.get_parent() as Container
		if box:
			box.queue_sort()
		else:
			line.position = base)
	line.set_meta("press_hop", hop)


static var _boxes: Dictionary = {}


## A small checkbox, ticked or empty, for lists like the guidebook's.
static func checkbox_texture(ticked: bool) -> Texture2D:
	if _boxes.has(ticked):
		return _boxes[ticked]
	var im := Image.create_empty(8, 8, false, Image.FORMAT_RGBA8)
	var rim := Color("2a1b14")
	for y in range(0, 8):
		for x in range(0, 8):
			var edge := x == 0 or y == 0 or x == 7 or y == 7
			im.set_pixel(x, y, rim if edge else Color("fffaec") if ticked else UiInk.WELL)
	if ticked:
		for p in [Vector2i(2, 4), Vector2i(3, 5), Vector2i(4, 4), Vector2i(5, 3), Vector2i(6, 2), Vector2i(2, 3), Vector2i(3, 4)]:
			im.set_pixelv(p, Color("4a7f2a"))
	_boxes[ticked] = ImageTexture.create_from_image(im)
	return _boxes[ticked]


## Puts a picture at the left (or, with [param right], the right) of
## [param label], vertically centered; its text should leave room for it.
static func badge(label: Control, texture: Texture2D, right := false, flip := false) -> void:
	var icon := label.get_node_or_null("Badge") as TextureRect
	if icon == null:
		icon = TextureRect.new()
		icon.name = "Badge"
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_child(icon)
	icon.texture = texture
	icon.flip_v = flip
	var size := texture.get_size() if texture else Vector2.ZERO
	icon.anchor_top = 0.5
	icon.anchor_bottom = 0.5
	icon.anchor_left = 1.0 if right else 0.0
	icon.anchor_right = icon.anchor_left
	icon.offset_left = -size.x if right else 1.0
	icon.offset_right = 0.0 if right else 1.0 + size.x
	icon.offset_top = -size.y / 2.0
	icon.offset_bottom = size.y / 2.0
	icon.visible = texture != null


## A strip over the top or bottom edge of [param holder] that fades a
## scrolling page into the panel behind it, solid over its outer third so a
## row cut off at the edge never shows as a sliver of half letters. The
## colors are the theme panel's paper at its top and bottom. Starts hidden;
## show it while there's more page past that edge. [param right_gap] leaves a
## scroll bar clear.
static func edge_fade(holder: Control, top: bool, right_gap := 0.0) -> TextureRect:
	var gradient := Gradient.new()
	var paper := UiInk.PAPER
	gradient.set_color(0, Color(paper, 1.0 if top else 0.0))
	gradient.set_color(1, Color(paper, 0.0 if top else 1.0))
	gradient.add_point(0.35 if top else 0.65, Color(paper, 1.0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2(0, 0)
	texture.fill_to = Vector2(0, 1)
	texture.width = 4
	texture.height = 16
	var fade := TextureRect.new()
	fade.texture = texture
	fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fade.stretch_mode = TextureRect.STRETCH_SCALE
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.anchor_right = 1.0
	fade.offset_right = -right_gap
	if top:
		fade.offset_bottom = 8.0
	else:
		fade.anchor_top = 1.0
		fade.anchor_bottom = 1.0
		fade.offset_top = -18.0
	fade.visible = false
	holder.add_child(fade)
	return fade


## Shared nine-slice StyleBoxTexture helper for crafted UI art.
static func nine_slice(path: String, margin: float, content_x := -1.0, content_y := -1.0) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = FineArt.tex(path)
	style.texture_margin_left = margin
	style.texture_margin_top = margin
	style.texture_margin_right = margin
	style.texture_margin_bottom = margin
	if content_x >= 0.0:
		style.content_margin_left = content_x
		style.content_margin_right = content_x
	if content_y >= 0.0:
		style.content_margin_top = content_y
		style.content_margin_bottom = content_y
	return style


## The honey-oak frame worn by every portrait across the game.
static func portrait_frame(padding := 3.0) -> StyleBoxTexture:
	return nine_slice("res://assets/ui/portrait_frame.png", 6.0, padding, padding)


## The nested card of darker paper for quest entries, shop/campfire details,
## and pause/settings side cards.
static func card_style(left := 6.0, right := 5.0, top := 4.0, bottom := 4.0) -> StyleBoxTexture:
	return _card_box("res://assets/ui/card.png", left, right, top, bottom)


## The card for the HUD's small notices, laid straight over the world: cream
## paper in a slim oak rim. Heavier rims are for the clock and the menus.
static func float_card_style(left := 6.0, right := 5.0, top := 4.0, bottom := 4.0) -> StyleBoxTexture:
	return _card_box("res://assets/ui/float_card.png", left, right, top, bottom)


static func _card_box(path: String, left: float, right: float, top: float, bottom: float) -> StyleBoxTexture:
	var style := nine_slice(path, 5.0)
	style.content_margin_left = left
	style.content_margin_right = right
	style.content_margin_top = top
	style.content_margin_bottom = bottom
	return style
