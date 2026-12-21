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
static func draw_card(on: CanvasItem, rect: Rect2) -> void:
	if _drawn_card == null:
		_drawn_card = card(0.0, 0.0)
	on.draw_style_box(_drawn_card, rect)
