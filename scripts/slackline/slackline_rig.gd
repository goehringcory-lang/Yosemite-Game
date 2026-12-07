class_name SlacklineRig
extends RefCounted
## The rigging of the slackline screen: the webbing, how it hangs and moves,
## the two anchors and the two trees they're strung to, and the line's shadow
## on the dirt. SlacklineMinigame owns the game; this only draws and moves
## the line, so balance plays exactly as before.
##
## The webbing is a string of [constant N] points. Each frame it is pulled
## toward the shape it should hold (a rest curve, or a V under the walker's
## feet) and any disturbance runs along it as a damped wave, bounces off the
## tree ends and settles: a step, a buck, a landing, a gust. There is a second,
## slower wave for side-to-side sway, which you see as the webbing coming
## nearer or farther (thicker or thinner) and the shadow wobbling.
##
## For tricks that load the line (bounces, drops, jumps) call [method pluck]:
## [code]rig.pluck(u, 1.0)[/code] pushes the line down at u (0 = left tree,
## 1 = right tree) and sends a ripple both ways; a negative strength lifts it.
## [code]rig.sway(strength)[/code] sets the whole line swinging sideways.

const P := preload("res://scripts/climb/art/climb_paint.gd")

## Points along the line.
const N := 97
## How fast a ripple runs along the line, in line-lengths per second, and
## how fast side-to-side sway does.
const WAVE_SPEED := 2.1
const SWAY_SPEED := 1.3
const DAMPING := 1.35
## How hard the line is drawn back to the shape it holds (per second squared).
const TRACK := 90.0
const SWAY_DAMPING := 0.8
## Webbing, as the hardware sees it: the colours (dim at dusk with [code]pal[/code]).
const OUTLINE := Color("15141c")
const WEB := Color("d8a63b")
const WEB_LIT := Color("f6d977")
const WEB_DARK := Color("a8741f")
const WEB_WEAVE := Color("c4912c")
const STEEL := Color("bdb8ae")
const STEEL_LIT := Color("f5eee0")
const STEEL_DARK := Color("6d6a78")
const FELT := Color("8a7556")
const FELT_LIT := Color("b09a72")
const FELT_DARK := Color("574a37")
const SLING := Color("3a6fb0")
const SLING_LIT := Color("5f95d6")
const SLING_DARK := Color("234776")
const RED := Color("b3362b")
const CORD := Color("d9772a")

## Height of the line's ground track below the campground floor line.
const SHADOW_DROP := 17.0

var y := PackedFloat32Array() ## dip below the anchors' height, px
var v := PackedFloat32Array()
var _target := PackedFloat32Array()
var s := PackedFloat32Array() ## sideways, + is toward you, px
var sv := PackedFloat32Array()
var _time := 0.0
var _snap := true
var _energy := 0.0
## How far each tree's top is pulled in toward the other (px at the anchor),
## its speed, and where it's heading.
var _lean := [0.0, 0.0]
var _lean_v := [0.0, 0.0]
## Anchor height above the ground, set by the minigame (px).
var anchor_h := 60.0


func _init() -> void:
	y.resize(N)
	_target.resize(N)
	v.resize(N)
	s.resize(N)
	sv.resize(N)


## Next update, jump straight to the shape asked for instead of settling.
func snap() -> void:
	_snap = true


# ------------------------------------------------------------------ motion

## Pushes the line down at [param u] and sends a ripple along it.
func pluck(u: float, strength := 1.0, sideways := 0.35) -> void:
	for i in N:
		var d := (float(i) / (N - 1) - u) / 0.045
		var g := exp(-d * d)
		v[i] += 150.0 * strength * g
		sv[i] += 40.0 * sideways * strength * g * (1.0 if int(u * 977.0) % 2 == 0 else -1.0)
	_lean_v[0] += 5.0 * strength
	_lean_v[1] += 5.0 * strength


## Sets the whole line swinging sideways (strength about 0 to 1).
func sway(strength := 1.0) -> void:
	for i in N:
		sv[i] += 30.0 * strength * sin(PI * float(i) / (N - 1))


## The shape the line wants to hold: [param rest_sag] hangs free; when
## [param on_line] the walker's feet press it down [param foot_dip] px at
## [param progress] (0 to 1 along the line), two runs bowing a little under
## their own weight.
func _shape(rest_sag: float, progress: float, foot_dip: float, on_line: bool) -> void:
	var k := clampf(progress, 0.001, 0.999)
	for i in N:
		var u := float(i) / (N - 1)
		if on_line:
			var run := u / k if u <= k else (1.0 - u) / (1.0 - k)
			_target[i] = foot_dip * run + rest_sag * 0.12 * 4.0 * run * (1.0 - run)
		else:
			_target[i] = rest_sag * 0.35 * 4.0 * u * (1.0 - u)
	# Round off the point of the V: webbing doesn't kink, it curves round the feet.
	for pass_i in 1:
		var prev := _target[0]
		for i in range(1, N - 1):
			var cur := _target[i]
			_target[i] = (prev + cur * 2.0 + _target[i + 1]) * 0.25
			prev = cur


## Moves the line [param delta] seconds on: it is drawn to the shape the
## walker holds it in (see [method _shape]) and any ripple on it runs both
## ways, bounces off the trees and fades. [param wind] is 0 to 1,
## [param load_amount] 0 to 1 how hard the walker pulls on the trees.
func update(delta: float, rest_sag: float, progress: float, foot_dip: float, on_line: bool, wind: float, load_amount: float) -> void:
	_time += delta
	_shape(rest_sag, progress, foot_dip, on_line)
	if _snap:
		_snap = false
		for i in N:
			y[i] = _target[i]
			v[i] = 0.0
			s[i] = 0.0
			sv[i] = 0.0
		_lean = [0.0, 0.0]
		_lean_v = [0.0, 0.0]
	var steps := maxi(1, ceili(minf(delta, 0.1) / 0.0035))
	var dt := minf(delta, 0.1) / steps
	var dx := 1.0 / (N - 1)
	var c2 := WAVE_SPEED * WAVE_SPEED / (dx * dx)
	var sc2 := SWAY_SPEED * SWAY_SPEED / (dx * dx)
	var damp := exp(-DAMPING * dt)
	var sdamp := exp(-SWAY_DAMPING * dt)
	var gust := wind * (sin(_time * 3.1) + 0.6 * sin(_time * 7.3 + 1.0))
	for step in steps:
		for i in range(1, N - 1):
			var e := y[i] - _target[i]
			var lap := (y[i - 1] - _target[i - 1]) + (y[i + 1] - _target[i + 1]) - 2.0 * e
			v[i] = (v[i] + (c2 * lap - TRACK * e) * dt) * damp
			sv[i] = (sv[i] + (sc2 * (s[i - 1] + s[i + 1] - 2.0 * s[i]) - 1.5 * s[i] + gust * 14.0 * sin(PI * i * dx)) * dt) * sdamp
		for i in range(1, N - 1):
			y[i] += v[i] * dt
			s[i] += sv[i] * dt
	# The trees give a little: pulled in by the load on the line and by every
	# ripple that reaches them.
	var ripple := 0.0
	for i in [N / 8, N - 1 - N / 8]:
		ripple += absf(v[i]) * 0.02
	_energy = lerpf(_energy, ripple, minf(1.0, delta * 10.0))
	var goal := 0.3 + 0.9 * load_amount + 0.3 * _energy
	# stepped in the same small slices as the webbing: one big frame (a slow
	# machine, a hitch) would otherwise make this stiff spring blow up and
	# throw the anchors off the screen
	for step in steps:
		for side in 2:
			var acc: float = 140.0 * (goal - _lean[side]) - 11.0 * _lean_v[side]
			_lean_v[side] += acc * dt
			_lean[side] += _lean_v[side] * dt
	for side in 2:
		_lean[side] = clampf(_lean[side], -6.0, 8.0)


## The dip of the webbing at [param u] right now (px below the anchors).
func dip_at(u: float) -> float:
	var f := clampf(u, 0.0, 1.0) * (N - 1)
	var i := mini(int(f), N - 2)
	return lerpf(y[i], y[i + 1], f - i)


func _side_at(u: float) -> float:
	var f := clampf(u, 0.0, 1.0) * (N - 1)
	var i := mini(int(f), N - 2)
	return lerpf(s[i], s[i + 1], f - i)


## How far the anchor on [param side] (0 left, 1 right) has moved inward (px,
## whole pixels).
func anchor_dx(side: int) -> float:
	return float(roundi(_lean[side]))


func _lit(c: Color, pal: Dictionary) -> Color:
	return ClimbProps._lit(c, pal) if not pal.is_empty() else c


# ------------------------------------------------------------------- trees

## Draws [param tex] (a tree painted with its trunk's foot at [param foot])
## standing at ground point [param ground], leaning in toward the line by the
## pull on it: more the higher up, none at the roots. [param side] is 0 for the
## left tree, 1 for the right.
func draw_tree(ci: CanvasItem, tex: Texture2D, foot: Vector2, ground: Vector2, side: int, wind := 0.0) -> void:
	var dir := 1.0 if side == 0 else -1.0
	var w := tex.get_width()
	var h := tex.get_height()
	var top := ground.y - foot.y
	var left := ground.x - foot.x
	var pull: float = _lean[side]
	var row := 0
	while row < h:
		var rh := mini(3, h - row)
		var above := maxf(0.0, ground.y - (top + row + rh * 0.5))
		var shift := 0.0
		if above > 0.0 and anchor_h > 1.0:
			shift = dir * clampf(pull * pow(above / anchor_h, 1.5), 0.0, 7.0)
		# the wind bends the crown, most at the top
		var u := 1.0 - float(row) / float(h)
		shift += wind * u * u
		ci.draw_texture_rect_region(tex, Rect2(left + roundf(shift), top + row, w, rh), Rect2(0, row, w, rh))
		row += rh


# ------------------------------------------------------------------ shadow

## The line's shadow on the dirt: it sags where the line sags, wobbles with
## the sway and is paler at dusk and gone at night.
func draw_shadow(ci: CanvasItem, a0: Vector2, a1: Vector2, ground_y: float, pal: Dictionary) -> void:
	var night := ClimbProps.night_amount(pal) if not pal.is_empty() else 0.0
	var alpha := 0.34 * (1.0 - night)
	if alpha < 0.02:
		return
	var x0 := int(roundf(a0.x))
	var x1 := int(roundf(a1.x))
	var col := Color(0.082, 0.078, 0.11, alpha)
	var py := ground_y + SHADOW_DROP
	for x in range(x0, x1 + 1):
		var u := float(x - x0) / maxf(1.0, float(x1 - x0))
		# the shadow slides along the ground as the line drops
		var ry := py + dip_at(u) * 0.2 + _side_at(u) * 0.7
		var ix := x + int(roundf(dip_at(u) * 0.35))
		# the weave breaks the shadow into short dashes, like a woven edge
		if (x / 3) % 5 != 4:
			ci.draw_rect(Rect2(ix, roundf(ry), 1, 2), col)
			ci.draw_rect(Rect2(ix, roundf(ry) + 2, 1, 1), Color(col, alpha * 0.5))


# ------------------------------------------------------------------ webbing

## The webbing between the two anchors, as flat one-inch tape: a dark edge
## round it, a bright top edge, a woven body and a shaded underside. [param
## bump] is {"u": 0..1, "amp": px} for a ripple still on its way, or empty.
func draw_web(ci: CanvasItem, a0: Vector2, a1: Vector2, x_from: float, x_to: float, pal: Dictionary, bump := {}) -> void:
	var web := _lit(WEB, pal)
	var lit := _lit(WEB_LIT, pal)
	var dark := _lit(WEB_DARK, pal)
	var weave := _lit(WEB_WEAVE, pal)
	var out := OUTLINE
	var ax := a0.x
	var span := maxf(1.0, a1.x - a0.x)
	var xs := int(roundf(x_from))
	var xe := int(roundf(x_to))
	var prev := _web_y(ax, span, a0.y, xs, bump)
	for x in range(xs, xe + 1):
		var cy := prev
		var ny := _web_y(ax, span, a0.y, x + 1, bump)
		prev = ny
		var top := minf(cy, ny)
		var run := absf(ny - cy)
		var u := (float(x) - ax) / span
		var near := _side_at(u)
		# coming toward you the tape looks wider, going away narrower
		var t := 4 + (1 if near > 0.55 else 0)
		var t_h := int(roundf(top))
		var rows := t + int(roundf(run))
		ci.draw_rect(Rect2(x, t_h - 1, 1, rows + 2), out)
		for r in rows:
			var col := web
			if r == 0:
				col = lit
			elif r >= rows - 1:
				col = dark
			elif ((x + r * 2) / 2) % 2 == 0:
				col = weave # a diagonal twill, one tooth every other pair of columns
			ci.draw_rect(Rect2(x, t_h + r, 1, 1), col)
		# a sheen travelling along the top edge in daylight
		if (x + int(_time * 14.0)) % 37 == 0:
			ci.draw_rect(Rect2(x, t_h, 2, 1), _lit(STEEL_LIT, pal))


func _web_y(ax: float, span: float, ay: float, x: int, bump: Dictionary) -> float:
	var u := clampf((float(x) - ax) / span, 0.0, 1.0)
	var yy := ay + dip_at(u)
	if not bump.is_empty():
		var d := (u - float(bump.u)) * 30.0
		yy -= float(bump.amp) * exp(-d * d)
	return yy


# --------------------------------------------------------------- hardware

## Everything that holds the line to a tree: a felt pad round the trunk, a
## blue sling wrapped twice over it, a carabiner, and then a ratchet (left)
## or a line lock and a little pulley (right). [param trunk] is the trunk's
## half width, [param at] where the line leaves the hardware. Returns the x
## the webbing starts (or ends) at.
func draw_anchor(ci: CanvasItem, side: int, tree_x: float, trunk: float, at: Vector2, pal: Dictionary, small: bool) -> float:
	var felt := _lit(FELT, pal)
	var felt_lit := _lit(FELT_LIT, pal)
	var felt_dark := _lit(FELT_DARK, pal)
	var sling := _lit(SLING, pal)
	var sling_lit := _lit(SLING_LIT, pal)
	var sling_dark := _lit(SLING_DARK, pal)
	var steel := _lit(STEEL, pal)
	var steel_lit := _lit(STEEL_LIT, pal)
	var steel_dark := _lit(STEEL_DARK, pal)
	var dir := 1.0 if side == 0 else -1.0
	var ay := roundf(at.y)
	var pad_h := 8 if small else 11
	var pad_w := trunk * 2.0 + 3.0
	var px := roundf(tree_x) - trunk - 1.0
	var py := ay - pad_h / 2.0
	# the tree protection: a felt pad round the trunk, stitched, with a roll
	# at the top and the bottom
	ci.draw_rect(Rect2(px - 1, py - 1, pad_w + 2, pad_h + 2), OUTLINE)
	ci.draw_rect(Rect2(px, py, pad_w, pad_h), felt)
	ci.draw_rect(Rect2(px, py, pad_w, 2), felt_lit)
	ci.draw_rect(Rect2(px, py + pad_h - 2, pad_w, 2), felt_dark)
	ci.draw_rect(Rect2(px + pad_w - 3, py + 2, 3, pad_h - 4), felt_dark)
	for sx in range(int(px) + 2, int(px + pad_w) - 2, 3):
		ci.draw_rect(Rect2(sx, py + pad_h / 2.0, 1, 1), felt_dark)
	# the sling: two wraps crossing over the pad, then the loop out to the
	# carabiner at the trunk's edge
	var wy := py + 2.0
	var wh := pad_h - 4.0
	for k in 2:
		var wx := roundf(tree_x) - trunk * 0.55 + k * trunk * 0.7
		for r in int(wh):
			var off := float(r) * 0.35 * dir * (1.0 if k == 0 else -1.0)
			ci.draw_rect(Rect2(wx + roundf(off), wy + r, 3, 1), sling)
			ci.draw_rect(Rect2(wx + roundf(off), wy + r, 1, 1), sling_lit)
			ci.draw_rect(Rect2(wx + roundf(off) + 2, wy + r, 1, 1), sling_dark)
	var edge := roundf(tree_x) + dir * (trunk + 1.0)
	var loop_end := edge + dir * 3.0
	ci.draw_rect(Rect2(minf(edge, loop_end), ay - 1, 4, 3), OUTLINE)
	ci.draw_rect(Rect2(minf(edge, loop_end) + 1, ay, 3, 1), sling)
	# the carabiner
	var cx := loop_end + dir * 1.0
	var cw := 4.0 if small else 5.0
	var ch := 7.0 if small else 9.0
	var cl := cx if dir > 0 else cx - cw
	ci.draw_rect(Rect2(cl - 1, ay - ch / 2.0 - 1, cw + 2, ch + 2), OUTLINE)
	ci.draw_rect(Rect2(cl, ay - ch / 2.0, cw, ch), steel)
	ci.draw_rect(Rect2(cl + 1, ay - ch / 2.0 + 1, cw - 2, ch - 2), OUTLINE)
	ci.draw_rect(Rect2(cl, ay - ch / 2.0, cw, 1), steel_lit)
	ci.draw_rect(Rect2(cl + (cw - 1 if dir < 0 else 0), ay - ch / 2.0 + 1, 1, ch - 2), steel_dark)
	ci.draw_rect(Rect2(cl + (0 if dir < 0 else cw - 1), ay - 1, 1, 2), RED) # the gate's red sleeve
	var start := cl + (cw if dir > 0 else 0.0) + dir * 1.0
	if side == 0:
		return _ratchet(ci, start, ay, small, steel, steel_lit, steel_dark, pal)
	return _pulley(ci, start, ay, small, steel, steel_lit, steel_dark, pal)


## The ratchet: a steel body with its handle swung open and a red tail strap
## hanging below, swinging with the sideways sway.
func _ratchet(ci: CanvasItem, x: float, ay: float, small: bool, steel: Color, lit: Color, dark: Color, pal: Dictionary) -> float:
	var w := 11.0 if small else 14.0
	var h := 6.0
	var top := ay - h / 2.0
	ci.draw_rect(Rect2(x - 1, top - 1, w + 2, h + 2), OUTLINE)
	ci.draw_rect(Rect2(x, top, w, h), steel)
	ci.draw_rect(Rect2(x, top, w, 1), lit)
	ci.draw_rect(Rect2(x, top + h - 1, w, 1), dark)
	for k in range(2, int(w) - 2, 3):
		ci.draw_rect(Rect2(x + k, top + 2, 1, 2), dark) # the spool's teeth
	# the handle, open at an angle, with a grip
	var hx := x + w * 0.35
	for k in 6:
		ci.draw_rect(Rect2(hx + k * 0.8, top - 1 - k * 0.9, 2, 1), OUTLINE)
	for k in 5:
		ci.draw_rect(Rect2(hx + 1 + k * 0.8, top - 1 - k * 0.9, 1, 1), _lit(RED, pal))
	# the tail strap hangs with a little swing
	var sw := roundf(_side_at(0.08) * 0.5 + sin(_time * 1.3) * 0.5)
	var tx := x + 2.0
	for k in 7:
		var o := roundf(sw * float(k) / 6.0)
		ci.draw_rect(Rect2(tx + o - 1, top + h + k, 4, 1), OUTLINE)
		ci.draw_rect(Rect2(tx + o, top + h + k, 2, 1), _lit(WEB, pal) if k < 6 else _lit(RED, pal))
	return x + w


## The far end: a line lock, and the little two-wheeled pulley with its red
## cord that takes up the slack. Returns the x the webbing ends at.
func _pulley(ci: CanvasItem, x: float, ay: float, small: bool, steel: Color, lit: Color, dark: Color, pal: Dictionary) -> float:
	var w := 11.0 if small else 14.0
	var end := x - w
	# the line lock: a flat plate with two bars
	ci.draw_rect(Rect2(end - 1, ay - 3, w + 2, 6), OUTLINE)
	ci.draw_rect(Rect2(end, ay - 2, w, 4), steel)
	ci.draw_rect(Rect2(end, ay - 2, w, 1), lit)
	ci.draw_rect(Rect2(end + 2, ay - 1, 1, 2), dark)
	ci.draw_rect(Rect2(end + 5, ay - 1, 1, 2), dark)
	# the pulley hanging below on its cord
	var cord := _lit(CORD, pal)
	var px := end + 3.0
	ci.draw_rect(Rect2(px, ay + 3, 1, 4), cord)
	ci.draw_rect(Rect2(px - 3, ay + 6, 8, 5), OUTLINE)
	ci.draw_rect(Rect2(px - 2, ay + 7, 6, 3), steel)
	ci.draw_rect(Rect2(px - 2, ay + 7, 6, 1), lit)
	ci.draw_rect(Rect2(px - 1, ay + 8, 1, 1), dark)
	ci.draw_rect(Rect2(px + 2, ay + 8, 1, 1), dark)
	# the pull cord loops back to the carabiner
	for k in 5:
		ci.draw_rect(Rect2(x - 2 + k * 0.5, ay + 4 + k * 1.2, 1, 1), cord)
	return end
