class_name SlackWebbing
extends RefCounted
## The slackline itself, seen from behind the walker: a ribbon of webbing that
## comes in under the camera, bends under their feet and runs away to the far
## tree. It swings with the walker, dips under their weight, and carries
## ripples off down its length when a foot lands or somebody comes down on it.
## It is flat tubular webbing with a dark stripe woven down each edge, and the
## weave's cross threads slide past as you walk.

const OUTLINE := Color("2a1b14")
const WEB := Color("d8a63b")
const LIT := Color("f1cf6a")
const DARK := Color("ad7a22")
const STRIPE := Color("a8442a")
const PAD := Color("437f45")
const STEEL := Color("bdb8ae")
## Half the webbing's width in metres (wider than the real 25 mm, to be seen).
const HALF := 0.037
## Metres between the stitches, and a ripple's speed, length and life.
const STITCH := 0.075
const RUN := 9.0
const WAVE := 1.5
const LIFE := 1.3

## How far the feet have pushed it sideways and down, in metres.
var push := 0.0
var dip := 0.0
## True while somebody's on it (it hangs in a V from them, not a curve).
var loaded := false

## Ripples on their way: {"t", "side" (metres), "down" (metres)}.
var _ripples: Array[Dictionary] = []
var _free := 0.0
var _free_t := 9.0


## A knock on the line under the walker, sideways and down, in metres.
func pluck(side_m: float, down_m: float) -> void:
	_ripples.append({"t": 0.0, "side": side_m, "down": down_m})
	if _ripples.size() > 6:
		_ripples.pop_front()


## Somebody has just left it: it whips back and forth.
func let_go() -> void:
	_free = 0.22
	_free_t = 0.0


func update(delta: float) -> void:
	_free_t += delta
	for r in _ripples:
		r.t += delta
	_ripples.assign(_ripples.filter(func(r: Dictionary) -> bool: return r.t < LIFE))


## How far the line is moved (sideways, down) in metres, [param d] metres
## from the walker along it (+ ahead), [param span] metres to its tree.
func offset(d: float, span: float) -> Vector2:
	var u := clampf(1.0 - absf(d) / maxf(span, 0.01), 0.0, 1.0)
	var o := Vector2(push, dip) * u
	for r in _ripples:
		var behind := float(r.t) * RUN - absf(d)
		if behind > 0.0 and behind < WAVE * 1.5:
			var a := sin(behind / WAVE * TAU) * (1.0 - float(r.t) / LIFE) * minf(u * 4.0, 1.0)
			o += Vector2(float(r.side), float(r.down)) * a
	if _free_t < 1.6:
		o.y += _free * exp(-_free_t * 3.2) * cos(_free_t * 21.0) * sin(u * PI * 0.5) * minf(u * 3.0, 1.0)
	return o


## The point on the line [param z] metres from the camera.
func point(view: SlackView, z: float) -> Vector2:
	var d := z - view.walker_z()
	var span := (1.0 - view.progress) * view.meters + SlackView.TREE_GAP if d > 0.0 else view.progress * view.meters + 1.6
	var o := offset(d, span)
	var h := view.line_h(z) if loaded else -_hang(view, z)
	return view.at(o.x, h - o.y, z)


## With nobody on it, it hangs in a shallow curve.
func _hang(view: SlackView, z: float) -> float:
	var u := clampf((z - view.walker_z() + view.progress * view.meters) / (view.meters + SlackView.TREE_GAP), 0.0, 1.0)
	return view.sag * 0.35 * 4.0 * u * (1.0 - u)


## The distances the ribbon is cut at: close together near the camera.
func _cuts(view: SlackView) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var z := SlackView.NEAR
	var end := view.tree_z()
	while z < end:
		out.append(z)
		z += 0.1 + z * 0.045
	out.append(end)
	return out


## Its shadow on the ground, thrown [param run] metres across per metre up.
func draw_shadow(ci: CanvasItem, view: SlackView, run: float, col: Color) -> void:
	var pts := PackedVector2Array()
	var g := view.ground()
	for z in _cuts(view):
		if z < 1.4:
			continue
		var o := offset(z - view.walker_z(), view.meters)
		pts.append(view.at(o.x - g * run * 0.5, g, z))
	if pts.size() > 1:
		ci.draw_polyline(pts, col, 1.5)


## The ribbon, near end to far, lit by [param pal].
func draw(ci: CanvasItem, view: SlackView, pal: Dictionary) -> void:
	var cuts := _cuts(view)
	var web := ClimbProps._lit(WEB, pal)
	var lit := ClimbProps._lit(LIT, pal)
	var dark := ClimbProps._lit(DARK, pal)
	var n := cuts.size()
	var mid := PackedVector2Array()
	var half := PackedFloat32Array()
	for z in cuts:
		mid.append(point(view, z))
		half.append(maxf(HALF * view.scale_at(z), 0.5))
	var stripe := ClimbProps._lit(STRIPE, pal)
	_ribbon(ci, mid, half, 0.5, -1.0, 1.0, OUTLINE)
	_ribbon(ci, mid, half, 0.0, -1.0, 1.0, web)
	_ribbon(ci, mid, half, 0.0, 0.25, 1.0, dark, 1.2)
	_ribbon(ci, mid, half, 0.0, -0.2, 0.25, lit, 1.6)
	# the weave, fixed to the line, so it slides by as you walk
	var walked := view.progress * view.meters
	var s := ceilf((SlackView.NEAR + 0.2 - view.walker_z() + walked) / STITCH) * STITCH
	while true:
		var z := view.z_of(s)
		var w := HALF * view.scale_at(z)
		if w < 1.4 or z > cuts[n - 1]:
			break
		var p := (point(view, z) * 2.0).round() * 0.5
		var odd := int(roundf(s / STITCH)) % 2 == 0
		ci.draw_rect(Rect2(p - Vector2(w * (0.85 if odd else 0.3), 0), Vector2(w * 1.05, 0.5)), web.lerp(dark, 0.55) if odd else dark)
		s += STITCH
	for side: float in [-1.0, 1.0]:
		_ribbon(ci, mid, half, 0.0, side * 0.86 - 0.14, side * 0.86 + 0.14, stripe, 1.6)
		_ribbon(ci, mid, half, 0.0, side * 0.55 - 0.05, side * 0.55 + 0.05, dark, 3.2)


## A strip of the ribbon from [param from] to [param to] across it (-1 left
## edge .. 1 right), grown by [param grow] units; skipped where the ribbon is
## under [param least] units wide.
func _ribbon(ci: CanvasItem, mid: PackedVector2Array, half: PackedFloat32Array, grow: float, from: float, to: float, col: Color, least := 0.0) -> void:
	# all in one go: a hundred little quads would be a hundred draws
	var pts := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in mid.size():
		if half[i] * 2.0 < least:
			break
		pts.append(mid[i] + Vector2(half[i] * from - grow, 0))
		pts.append(mid[i] + Vector2(half[i] * to + grow, 0))
		if i > 0:
			var k := i * 2
			idx.append_array([k - 2, k - 1, k + 1, k - 2, k + 1, k])
	if not idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), idx, pts, PackedColorArray([col]))


## The sling round the far tree and the ratchet on it. [param half_trunk] is
## half the trunk's width in metres.
func draw_anchor(ci: CanvasItem, view: SlackView, half_trunk: float, pal: Dictionary) -> void:
	var z := view.tree_z() - half_trunk * 0.3
	var u := view.scale_at(z)
	var c := view.at(0.0, view.belly() if loaded else 0.0, z)
	var w := half_trunk * 1.06 * u
	var h := maxf(0.2 * u, 1.0)
	var r := MiniArt.snap(Rect2(c.x - w, c.y - h * 0.5, w * 2.0, h))
	var pad := ClimbProps._lit(PAD, pal)
	# a quilted pad to save the bark, with the sling round it
	ci.draw_rect(r.grow(0.5), OUTLINE)
	ci.draw_rect(r, pad)
	ci.draw_rect(Rect2(r.position + Vector2(r.size.x * 0.68, 0), Vector2(r.size.x * 0.26, r.size.y)), pad.lightened(0.2))
	ci.draw_rect(Rect2(r.position, Vector2(r.size.x * 0.24, r.size.y)), pad.darkened(0.3))
	if u < 7.0:
		return
	for i in range(1, 7):
		ci.draw_rect(MiniArt.snap(Rect2(r.position + Vector2(r.size.x * i / 7.0, 0.5), Vector2(0.5, r.size.y - 1.0))), pad.darkened(0.35))
	var sling := MiniArt.snap(Rect2(r.position + Vector2(-0.5, r.size.y * 0.3), Vector2(r.size.x + 1.0, maxf(1.0, r.size.y * 0.36))))
	var web := ClimbProps._lit(Color("4a7cb0"), pal)
	ci.draw_rect(sling, web)
	ci.draw_rect(Rect2(sling.position, Vector2(sling.size.x, 0.5)), web.lightened(0.35))
	ci.draw_rect(Rect2(sling.position + Vector2(0, sling.size.y - 0.5), Vector2(sling.size.x, 0.5)), web.darkened(0.45))
	# the shackle and ratchet hanging in front of it, its red handle up
	var k := 0.085 * u
	var steel := ClimbProps._lit(STEEL, pal)
	var body := MiniArt.snap(Rect2(c.x - k * 0.8, c.y - k * 0.7, k * 1.6, k * 2.3))
	var handle := MiniArt.snap(Rect2(c.x - k * 0.55, c.y - k * 1.6, k * 1.1, k * 1.1))
	ci.draw_rect(handle.grow(0.5), OUTLINE)
	ci.draw_rect(handle, ClimbProps._lit(Color("c83c2c"), pal))
	ci.draw_rect(body.grow(0.5), OUTLINE)
	ci.draw_rect(body, steel)
	ci.draw_rect(Rect2(body.position + Vector2(body.size.x - maxf(0.5, k * 0.4), 0), Vector2(maxf(0.5, k * 0.4), body.size.y)), steel.lightened(0.4))
	ci.draw_rect(Rect2(body.position, Vector2(maxf(0.5, k * 0.35), body.size.y)), steel.darkened(0.35))
	ci.draw_rect(MiniArt.snap(Rect2(body.position + body.size * Vector2(0.25, 0.4), body.size * Vector2(0.5, 0.26))), OUTLINE)
	# the tail of the webbing left dangling
	if u > 12.0:
		var tail := MiniArt.snap(Rect2(c.x + k * 0.9, c.y + k * 0.6, maxf(1.0, k * 0.55), u * 0.42))
		ci.draw_rect(tail.grow(0.5), OUTLINE)
		ci.draw_rect(tail, ClimbProps._lit(WEB, pal))
		ci.draw_rect(Rect2(tail.position, Vector2(0.5, tail.size.y)), ClimbProps._lit(DARK, pal))
