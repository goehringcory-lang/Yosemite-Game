class_name Captions
extends CanvasLayer
## Written captions for sounds a player might miss (Settings.captions). Sound
## calls [method note] when it plays a sound; a line shows low on the left for
## a couple of seconds, up to three at once. Calls (birds, thunder) say which
## side of the view they came from.

const HOLD := 2.4
const FADE := 0.5
const MAX_LINES := 3
## The same caption doesn't repeat inside this many seconds.
const REPEAT := 2.0
const TEXT := {
	"thunder": "Thunder rolls",
	"door": "A door",
	"fire_whoomp": "A fire catches",
	"fire_roar": "A fire roars",
	"grease_whoosh": "A fireball whooshes",
	"grease_sizzle": "Grease sizzles",
	"climb_fall": "A fall",
	"climb_clip": "A clip snaps shut",
	"climb_pin": "A piece set in the rock",
	"climb_topout": "Topped out",
	"climb_crux": "A hard move",
	"slack_twang": "The line twangs",
	"slack_thud": "A thud",
	"shutter": "The camera clicks",
	"quest_done": "Quest done",
	"heart": "A warm moment",
	"trade": "Coins change hands",
	"pack_bell": "A bell",
	"bike_bell": "A bike bell rings",
	"hoof": "Hooves",
	"axe_chop": "An axe chops",
	"camp_laugh": "Laughter",
	"camp_clink": "Mugs clink",
	"creak": "Wood creaks",
	"snow_slump": "Snow slumps",
	"flutter": "Wings flutter",
	"bear_huff": "A bear huffs",
	"deer_snort": "A deer snorts",
	"bird_dive": "A small splash",
	"call_chickadee": "A chickadee calls",
	"call_jay": "A jay calls",
	"call_robin": "A robin sings",
	"call_warbler": "A warbler sings",
	"call_woodpecker": "A woodpecker drums",
	"call_raven": "A raven croaks",
	"call_owl": "An owl hoots",
	"call_frogs": "Frogs chorus",
	"call_swift": "Swifts chitter",
	"call_coyote": "A coyote howls",
	"call_nutcracker": "A nutcracker rattles",
	"call_pika": "A pika squeaks",
	"call_canyon_wren": "A canyon wren's song falls",
	"call_marmot": "A marmot whistles",
	"call_toad": "A toad trills",
	"call_kingfisher": "A kingfisher rattles",
	"raft_bump": "The raft bumps something",
	"raft_scrape": "Rubber on sand",
	"rope_throw": "A rope flies out",
	"card_punch": "A ticket punch bites",
}

static var _instance: Captions

var _box: VBoxContainer
## Caption text -> seconds since it last showed.
var _recent := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 60
	UiScale.layer(self)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 1)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.position = Vector2(6, UiScale.SCREEN.y - 58)
	_box.size = Vector2(200, 40)
	_box.alignment = BoxContainer.ALIGNMENT_END
	add_child(_box)
	_instance = self


func _process(delta: float) -> void:
	for text: String in _recent.keys():
		_recent[text] += delta
		if _recent[text] > REPEAT:
			_recent.erase(text)


## The caption for sound [param id] ("" if it has none).
static func text_for(id: String) -> String:
	return TEXT.get(id, "")


## Shows the caption for sound [param id] if captions are on. [param side] is
## -1 for off to the left, 1 for the right, 0 for no side.
static func note(id: String, side := 0) -> void:
	if not Settings.captions or _instance == null:
		return
	var text := text_for(id)
	if text == "":
		return
	_instance._show(text, side)


func _show(text: String, side: int) -> void:
	if side != 0:
		text += " (%s)" % ("left" if side < 0 else "right")
	if _recent.has(text):
		return
	_recent[text] = 0.0
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", Settings.ui_font())
	label.add_theme_font_size_override("font_size", 10)
	label.add_theme_color_override("font_color", Color(1, 0.97, 0.88))
	label.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.02))
	label.add_theme_constant_override("outline_size", 3)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(label)
	while _box.get_child_count() > MAX_LINES:
		var old := _box.get_child(0)
		_box.remove_child(old)
		old.queue_free()
	var tween := label.create_tween()
	tween.tween_interval(HOLD)
	tween.tween_property(label, "modulate:a", 0.0, FADE)
	tween.tween_callback(label.queue_free)
