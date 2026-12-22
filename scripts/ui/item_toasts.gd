class_name ItemToasts
extends Control
## The little cards at the top left that say what you just got: the item's
## picture, its name, and how many. A second pickup of the same thing while
## its card is up adds to the count and bumps the card instead of stacking a
## new one. HUD makes one and feeds it from Inventory.added and Gear.added.

## Seconds a card stays before it fades.
const HOLD := 3.0
const FADE := 0.4
## Most cards at once; the oldest goes when another comes.
const MAX_CARDS := 3
## Every card is at least this wide, so a stack reads as one even column.
const CARD_WIDTH := 124.0
const CARD_HEIGHT := 20.0
const GAP := 2.0
## Pixels the card slides in from the left: from the screen's edge to its
## place (a longer slide drew it cut off by the edge while it faded up).
const LEFT := 4.0
const SLIDE := LEFT
const NAME_COLOR := UiInk.HEADING
## The widest a card's text gets; a longer name is cut short with "…".
const MAX_TEXT_WIDTH := 220.0

## Each entry: {"key", "card", "count", "label", "time"}.
var _cards: Array[Dictionary] = []
## Pixels from the top of the screen to the first card, clear of the bottom
## left where a find's description shows. HUD lowers it while the place
## name banner is up.
var top_margin := 4.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiScale.fit(self)


## Shows (or adds to) the card for [param key].
func notify(key: String, icon: Texture2D, display_name: String, amount: int) -> void:
	if amount <= 0:
		return
	for entry in _cards:
		if entry.key == key and entry.time < HOLD:
			entry.count += amount
			entry.time = 0.0
			_set_text(entry, display_name)
			_bump(entry.card)
			return
	if _cards.size() >= MAX_CARDS:
		var oldest: Dictionary = _cards.pop_front()
		oldest.card.queue_free()
	var entry := {"key": key, "count": amount, "time": 0.0}
	entry.card = _make_card(icon, entry)
	_set_text(entry, display_name)
	add_child(entry.card)
	_cards.append(entry)
	_layout()
	# a little pop as it slides into place (once it has its size)
	var settle: Tween = (entry.card as Control).create_tween()
	settle.tween_interval(0.1)
	settle.tween_callback(_bump.bind(entry.card))


func dismiss_all() -> void:
	for entry in _cards:
		entry.card.queue_free()
	_cards.clear()


## True if a card was added or counted up within [param seconds].
func has_fresh(seconds := 1.5) -> bool:
	return _cards.any(func(entry: Dictionary) -> bool: return entry.time < seconds)


## How wide the widest card showing is (at least CARD_WIDTH), so the HUD can
## tell whether the place name banner would reach over them.
func widest() -> float:
	var width := CARD_WIDTH
	for entry in _cards:
		width = maxf(width, (entry.card as Control).size.x)
	return width


## Number of cards showing (for tests).
func count() -> int:
	return _cards.size()


## The text on the card for [param key], or "" (for tests).
func text_for(key: String) -> String:
	for entry in _cards:
		if entry.key == key:
			return entry.label.text
	return ""


func _make_card(icon: Texture2D, entry: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	UiInk.on_paper(card)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The light card the HUD's other notes wear (not the menus' heavy brass),
	# slim so a stack of them doesn't crowd the screen.
	card.add_theme_stylebox_override("panel", MenuInput.float_card_style(5.0, 5.0, 2.0, 2.0))
	card.custom_minimum_size.x = CARD_WIDTH
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	card.add_child(row)
	var picture := TextureRect.new()
	picture.texture = ItemArt.row(icon)
	picture.custom_minimum_size = Vector2(16, 16)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(picture)
	var label := Label.new()
	label.add_theme_color_override("font_color", NAME_COLOR)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	entry.label = label
	card.modulate.a = 0.0
	return card


func _set_text(entry: Dictionary, display_name: String) -> void:
	var tail := "" if entry.count == 1 else " x%d" % entry.count
	var label: Label = entry.label
	var font := label.get_theme_font("font")
	var size := label.get_theme_font_size("font_size")
	var name_text := display_name
	var kept := display_name.length()
	while kept > 3 and font.get_string_size(name_text + tail, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > MAX_TEXT_WIDTH:
		kept -= 1
		name_text = display_name.left(kept).strip_edges() + "…"
	label.text = name_text + tail


## A quick pop when a card's count goes up. It swells from its left end, so
## it never pushes past the screen's edge.
func _bump(card: Control) -> void:
	card.pivot_offset = Vector2(0.0, card.size.y / 2.0)
	var tween := card.create_tween()
	tween.tween_property(card, "scale", Vector2(1.12, 1.12), 0.06)
	tween.tween_property(card, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	var gone := false
	for entry in _cards:
		entry.time += delta
		var card: Control = entry.card
		var t: float = entry.time
		if t < 0.15:
			card.modulate.a = t / 0.15
		elif t < HOLD:
			card.modulate.a = 1.0
		else:
			card.modulate.a = maxf(0.0, 1.0 - (t - HOLD) / FADE)
			gone = gone or t >= HOLD + FADE
	if gone:
		for entry in _cards.filter(func(e: Dictionary) -> bool: return e.time >= HOLD + FADE):
			entry.card.queue_free()
			_cards.erase(entry)
	_layout()
	_slide(delta)


## Oldest card at the top, newer ones stacked below.
func _layout() -> void:
	for i in _cards.size():
		var card: Control = _cards[i].card
		var y := top_margin + i * (CARD_HEIGHT + GAP)
		card.set_meta("target_y", y)
		if not card.has_meta("placed"):
			card.set_meta("placed", true)
			card.position = Vector2(LEFT - SLIDE, y)


## Eases each card toward its slot, sliding new ones in from the left.
func _slide(delta: float) -> void:
	var k := 1.0 - exp(-delta * 14.0)
	for entry in _cards:
		var card: Control = entry.card
		var target := Vector2(LEFT, card.get_meta("target_y", card.position.y))
		# eased in full, drawn on whole pixels so the card's edges stay crisp
		var at: Vector2 = card.get_meta("at", card.position)
		at = at.lerp(target, k)
		card.set_meta("at", at)
		card.position = at.round()
		card.size = card.get_combined_minimum_size()
