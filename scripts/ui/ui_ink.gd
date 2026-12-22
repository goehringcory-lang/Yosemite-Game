class_name UiInk
extends RefCounted
## The colours of the menus and the HUD: dark ink on a warm cream card with a
## honey-oak rim (stage 5 of the look in docs/LOOK_TEST.md). Every screen takes
## its text colours from here, so they all change together, and
## tests/ui_ink_test checks each one is easy to read on each kind of paper.
##
## A panel that holds plain Labels calls [method on_paper], which gives them
## the dark ink. Labels laid straight over the world or over a picture keep the
## project theme's cream letters.

## The papers, as tools/ui/ui_art.gd paints them.
const PAPER := Color("f6ecd2")
const CARD := Color("ecdcb6")
const TAB := Color("f2c472")
const TAB_IDLE := Color("e3cd9c")
const WELL := Color("dcc593")

## The rim round a panel: honey oak, its lit and shaded edges, and the line
## outside it.
const OAK := Color("c98a40")
const OAK_LIT := Color("ecba66")
const OAK_SHADE := Color("a06430")
const OUTLINE := Color("5c3a22")

## The inks. Body text, headings and the chosen line, and quieter text.
const TEXT := Color("3a2a22")
const HEADING := Color("80360f")
const DIM := Color("5f4936")
## The name on a honey tab.
const TITLE := Color("4a2412")
## Something done, something you're short of, and the two side-quest inks.
const GOOD := Color("37591d")
const SHORT := Color("962a12")
const GREEN := Color("37591d")
const BLUE := Color("25506f")

## Rules and dividers, and the bar behind a chosen row.
const RULE := Color(0.722, 0.482, 0.216, 0.7)
const RULE_SOFT := Color(0.722, 0.482, 0.216, 0.4)
const ROW := Color(0.929, 0.682, 0.286, 0.42)

## A label shown but not in play (a setting that can't change now), as a
## modulate: it fades the ink rather than tinting it.
const FADED := Color(1, 1, 1, 0.6)

const PAPER_THEME := preload("res://assets/ui/paper.tres")


## Gives everything inside [param panel] dark ink for light paper.
static func on_paper(panel: Control) -> void:
	panel.theme = PAPER_THEME
