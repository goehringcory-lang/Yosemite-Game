class_name ClimbInk
extends RefCounted
## The look of everything drawn over the climb: the same cream paper, honey-oak
## rim and dark inks as the rest of the game (UiInk), plus the few colours only
## climbing needs. Every climbing overlay takes its colours and boxes from here.
##
## Two kinds of surface:
##   - paper (cards, gauges, key hints): dark ink, UiInk's colours;
##   - the rock itself (hold rings, tags by a hold): light marks with a dark
##     edge, so they read on pale and on dark granite alike.

const PAPER := UiInk.PAPER
const CARD := UiInk.CARD
const WELL := UiInk.WELL
const OAK := UiInk.OAK
const OUTLINE := UiInk.OUTLINE
const RULE := UiInk.RULE_SOFT
const ROW := UiInk.ROW

const TEXT := UiInk.TEXT
const HEADING := UiInk.HEADING
const DIM := UiInk.DIM
const GOOD := UiInk.GOOD
const WARN := Color("8a4a00")
const BAD := UiInk.SHORT
const BLUE := UiInk.BLUE

## Fills for gauges on paper: the pump as it builds, and energy.
const PUMP := Color("d9822b")
const PUMP_HIGH := Color("c23b22")
const ENERGY := Color("5f9a3a")
const ENERGY_LOW := Color("c23b22")
const ROPE := Color("c9761a")

## Marks on the rock, and the dark edge drawn under them.
const RING_SOLID := Color("ffffff")
const RING_STRAINED := Color("ffc04d")
const RING_BREAKING := Color("ff8a3c")
const RING_CANT := Color("ff5a48")
const EDGE := Color(0.10, 0.07, 0.06, 0.72)


## The slim cream card of the HUD's small notices.
static func card(pad_x := 8.0, pad_y := 5.0) -> StyleBoxTexture:
	return MenuInput.float_card_style(pad_x, pad_x, pad_y, pad_y)


## The full panel (route card, result card).
static func panel(pad_x := 20.0, pad_y := 16.0) -> StyleBoxTexture:
	return MenuInput.nine_slice("res://assets/ui/panel.png", 8.0, pad_x, pad_y)


static var _drawn_card: StyleBoxTexture


## For overlays that draw themselves: a cream card at [param rect].
static func draw_card(on: CanvasItem, rect: Rect2, alpha := 1.0) -> void:
	if _drawn_card == null:
		_drawn_card = card(0.0, 0.0)
	_drawn_card.modulate_color = Color(1, 1, 1, alpha)
	on.draw_style_box(_drawn_card, rect)


## Font sizes on the 960x540 climbing screen. The rest of the game's HUD is
## drawn at twice its size, so anything under 13 here reads as fine print.
const SMALL := 13
const BODY := 14
const LEAD := 16
const TITLE := 21

## Room kept along the foot of the screen for the key line.
static func foot() -> float:
	return UiText.px(31.0)


static var _key_words: RegEx
static var _key_colon: RegEx


## A phase's hint with its keys in brackets, so ButtonHints draws them as
## buttons: "Space: tug pin · Z swap" becomes "[Space] tug pin · [Z] swap".
## Keys already in brackets stay as they are.
static func bracket(hint: String) -> String:
	if _key_words == null:
		_key_words = RegEx.create_from_string("(?<![A-Za-z\\[/])(Left/Right|Up/Down|R/Space|Space/Esc|Arrows|Space|Shift|Esc|LB|X(?= move)|B(?= to square)|[EZRTV])(?![A-Za-z\\]/'])")
		_key_colon = RegEx.create_from_string("\\]: ")
	var out := _key_words.sub(hint.replace("↑↓", "Up/Down").replace("Left stick", "[L stick]").replace("Right stick", "[R stick]").replace("Stick leans", "[Stick] leans"), "[$1]", true)
	return _key_colon.sub(out, "] ", true)


## A label on paper, in the climbing screen's sizes.
static func label(text: String, font_size := BODY, color := TEXT, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = align
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	return lbl


## The small card in honey instead of cream: the thing to do now.
static func lit_card(pad_x := 8.0, pad_y := 5.0) -> StyleBoxTexture:
	var box := card(pad_x, pad_y)
	box.modulate_color = Color(1.0, 0.86, 0.52)
	return box
