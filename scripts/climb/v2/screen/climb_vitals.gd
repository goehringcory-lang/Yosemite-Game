class_name ClimbVitals
extends Control
## How you're holding up, bottom left of the climbing screen: how pumped your
## forearms are and how much energy is left in the day. The climber's body
## shows the same things (EffortSigns); this puts them where one look finds them.
##
## The pump bar also shows what the move you're aiming at would add (striped),
## and a darker part at its foot that no shake-out can clear. Each bar has a
## word or a number beside it, so nothing rests on colour alone.
## Reads the session; never changes it.

const LABEL_W := 48.0
const BAR_W := 84.0
const WORD_W := 54.0
const ROW_H := 19.0
const BAR_H := 10.0
const PAD := Vector2(9, 6)
## The bars glide to a new value this fast (share of the way per second).
const GLIDE := 9.0
const PHASES := [&"climb", &"clip", &"place", &"fall", &"special", &"belay"]
const WORDS := {&"fresh": "fresh", &"working": "warm", &"pumped": "pumped", &"boxed": "failing"}

var session: ClimbSession
## Put away while a full-screen card is up.
var off := false
var _pump := 0.0
var _gas := 0.0
var _after := -1.0
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if session:
		_pump = session.effort.pump
		_gas = session.effort.gas
		session.bus.move_previewed.connect(_on_previewed)
		session.bus.move_committed.connect(func(_m: V2Move) -> void: _after = -1.0)
		session.bus.aim_changed.connect(func(id: String) -> void:
			if id == "":
				_after = -1.0)
		session.bus.phase_changed.connect(func(_a: StringName, _b: StringName) -> void: _after = -1.0)


## How much room it takes at the chosen Text size.
static func card_size() -> Vector2:
	return Vector2(UiText.px(LABEL_W) + BAR_W + UiText.px(WORD_W), UiText.px(ROW_H) * 2.0) + PAD * 2.0


func shown() -> bool:
	# The systems let go of the session as the climb is put away.
	return not off and session != null and session.sys.effort.session != null and session.phase in PHASES


func _process(delta: float) -> void:
	visible = shown()
	if not visible:
		return
	_t += delta
	var k := minf(1.0, delta * GLIDE)
	_pump = lerpf(_pump, session.effort.pump, k)
	_gas = lerpf(_gas, session.effort.gas, k)
	size = card_size()
	queue_redraw()


func _on_previewed(move: V2Move) -> void:
	_after = -1.0
	if move and move.valid and move.cost:
		_after = clampf(session.effort.pump + move.cost.pump, 0.0, 1.0)


## The pump's word: the band the effort system puts it in.
func pump_word() -> String:
	var p := session.effort.pump
	var band: StringName = session.sys.effort.call("band") if session.sys.effort.has_method("band") else (&"fresh" if p < 0.4 else &"working")
	return WORDS.get(band, String(band))


func gas_share() -> float:
	return clampf(session.effort.gas / maxf(session.effort.gas_cap, 0.01), 0.0, 1.0)


func _draw() -> void:
	if not shown():
		return
	ClimbInk.draw_card(self, Rect2(Vector2.ZERO, size))
	var row := UiText.px(ROW_H)
	var p := session.effort.pump
	var high := p >= EffortTuning.PUMPED
	var bar := _row(0, "Pump", pump_word(), ClimbInk.BAD if high else ClimbInk.TEXT)
	var fill := ClimbInk.PUMP_HIGH if high else ClimbInk.PUMP
	if high:
		fill = fill.lerp(ClimbInk.PUMP, (0.5 + 0.5 * sin(_t * 5.0)) * 0.5 * Settings.flash_scale())
	_fill(bar, _pump, fill)
	var deep := float(session.sys.effort.call("deep")) if session.sys.effort.has_method("deep") else 0.0
	if deep > 0.02:
		_fill(bar, minf(deep, _pump), fill.darkened(0.28))
	if session.phase == &"climb" and _after >= 0.0 and _after > p + 0.004:
		_stripes(bar, p, _after, ClimbInk.PUMP_HIGH if _after >= EffortTuning.PUMPED else ClimbInk.PUMP)
	for at: float in [EffortTuning.PUMPED, EffortTuning.BOXED]:
		draw_rect(Rect2(bar.position.x + roundf(bar.size.x * at), bar.position.y - 2.0, 1.0, bar.size.y + 4.0), ClimbInk.OUTLINE)
	var low := gas_share() < EffortTuning.LOW_GAS
	var energy := roundi(session.effort.gas * 100.0)
	bar = _row(row, "Energy", ("%d low" if low else "%d") % energy, ClimbInk.BAD if low else ClimbInk.TEXT)
	_fill(bar, _gas / maxf(session.effort.gas_cap, 1.0), ClimbInk.ENERGY_LOW if low else ClimbInk.ENERGY)


## One row: its name, an empty bar and its word. Returns the bar.
func _row(y: float, title: String, word: String, word_color: Color) -> Rect2:
	var font := get_theme_default_font()
	var row := UiText.px(ROW_H)
	var base := PAD.y + y + roundf((row - font.get_height(ClimbInk.BODY)) * 0.5) + font.get_ascent(ClimbInk.BODY)
	draw_string(font, Vector2(PAD.x, base), title, HORIZONTAL_ALIGNMENT_LEFT, -1, ClimbInk.BODY, ClimbInk.TEXT)
	var bar := Rect2(PAD.x + UiText.px(LABEL_W), PAD.y + y + roundf((row - BAR_H) * 0.5), BAR_W, BAR_H)
	draw_rect(bar.grow(1.0), ClimbInk.OUTLINE)
	draw_rect(bar, ClimbInk.WELL)
	draw_string(font, Vector2(bar.end.x + 8.0, base), word, HORIZONTAL_ALIGNMENT_LEFT, -1, ClimbInk.BODY, word_color)
	return bar


func _fill(bar: Rect2, share: float, color: Color) -> void:
	var w := roundf(bar.size.x * clampf(share, 0.0, 1.0))
	if w <= 0.0:
		return
	draw_rect(Rect2(bar.position, Vector2(w, bar.size.y)), color)
	draw_rect(Rect2(bar.position, Vector2(w, 2.0)), color.lightened(0.28))


func _stripes(bar: Rect2, from: float, to: float, color: Color) -> void:
	var x := bar.position.x + roundf(bar.size.x * from)
	var end := bar.position.x + roundf(bar.size.x * to)
	draw_rect(Rect2(x, bar.position.y, end - x, bar.size.y), Color(color, 0.35))
	var i := 0
	while x < end:
		if i % 2 == 0:
			draw_rect(Rect2(x, bar.position.y, minf(2.0, end - x), bar.size.y), color)
		x += 2.0
		i += 1
