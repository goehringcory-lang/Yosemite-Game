extends "res://tools/hubs/vogelsang_art.gd"
## Tioga Pass country pixel art, in the Tuolumne look (the ramps, upper-left
## light and dark rim of valley_art.gd), for the three areas east of
## Tuolumne Meadows (tools/hubs/build_tioga_pass.gd):
##  - the peaks: Mount Dana (13,061 ft) and Mount Gibbs (12,773 ft) on the
##    Sierra crest east of Dana Meadows, Gaylor Peak (11,004 ft) over the
##    Gaylor Lakes and Mount Lewis south of Mono Pass, all of the old
##    metamorphic rock of the crest, rusty red-brown and dark, not the grey
##    granite to the west; Mammoth Peak (12,117 ft) at the north end of the
##    Kuna Crest, which is granodiorite, grey like the rest of the park;
##  - the Tioga Pass entrance station: a small rustic building of rough
##    granite and logs under a shake roof (built in 1931), its road kiosk,
##    and the stone piers of the gate;
##  - the Great Sierra Mine on Tioga Hill: the roofless dry-laid stone cabin
##    with its chimney, and a fenced shaft with its waste-rock dump;
##  - the log cabins of the Golden Crown and Ella Bloss mines near Mono Pass,
##    whitebark-pine logs gone silver, their roofs fallen in;
##  - the low stone guard walls along the Tioga Road.
## Written to assets/sprites/tioga/ at 16px scale; tools/hubs/rebuild_tioga.sh
## moves them onto the 32px grid.

const SunriseArt = preload("res://tools/hubs/sunrise_art.gd")
const TG_OUT := "res://assets/sprites/tioga/"
## Each peak: [width, height, how far the solid base reaches back from the
## sprite's foot, in px] (the builder lays CLIFF under them).
const TG_PEAKS := {
	"mount_dana": Vector3i(520, 250, 110),
	"mount_gibbs": Vector3i(440, 210, 100),
	"mammoth_peak": Vector3i(380, 200, 96),
	"gaylor_peak": Vector3i(280, 140, 70),
	"mount_lewis": Vector3i(320, 160, 80),
}
## The rusty metamorphic rock of the crest, dark to light.
const RUST := ["1e1416", "2e1d1c", "422924", "56342c", "6a4234", "7e523e", "92644c", "a6785e", "bc9076"]
## Silvered whitebark-pine logs.
const SILVER_LOG := ["2e2824", "4a423a", "665c52", "847a6c", "a29888", "c0b8a8"]

var rust: Array[Color] = []
var silver: Array[Color] = []
var _sun: RefCounted


func _init() -> void:
	super._init()
	rust = _ramp(RUST)
	silver = _ramp(SILVER_LOG)
	_sun = SunriseArt.new()


func save_tioga() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TG_OUT))
	_tg_write(mount_dana(), "mount_dana")
	_tg_write(mount_gibbs(), "mount_gibbs")
	_tg_write(mammoth_peak(), "mammoth_peak")
	_tg_write(gaylor_peak(), "gaylor_peak")
	_tg_write(mount_lewis(), "mount_lewis")
	var st := entrance_station()
	_tg_write(st[0], "entrance_station")
	_tg_write(st[1], "entrance_station_glow")
	var k := kiosk()
	_tg_write(k[0], "kiosk")
	_tg_write(k[1], "kiosk_glow")
	_tg_write(gate_pier(), "gate_pier")
	_tg_write(stone_cabin(), "great_sierra_cabin")
	_tg_write(mine_shaft(), "mine_shaft")
	for v in 2:
		_tg_write(log_cabin(v), "log_cabin_%d" % v)
	_tg_write(road_wall(), "road_wall")
	_tg_write(tailings(), "tailings")
	_tg_write(trail_sign([["GAYLOR LAKES", -1], ["GT SIERRA MINE", -1], ["TIOGA PASS", 1]]), "sign_gaylor")
	_tg_write(trail_sign([["MT DANA", 1], ["TIOGA PASS", -1]]), "sign_dana")
	_tg_write(trail_sign([["MONO PASS", 1], ["TUOLUMNE", -1]]), "sign_mono")
	_tg_write(trail_sign([["MONO PASS", 1], ["SPILLWAY LK", -1], ["DANA MDWS", -1]]), "sign_spillway")
	_tg_write(trail_sign([["MONO PASS", 1], ["PARKER PASS", -1], ["DANA MDWS", -1]]), "sign_parker")


func _tg_write(im: Image, sprite_name: String) -> void:
	im.save_png(ProjectSettings.globalize_path(TG_OUT + sprite_name + ".png"))


# ---------------------------------------------------------------- peaks

## Mount Dana from Dana Meadows: a huge, rounded, rust-brown mass, not a
## spire, its summit a broad dome a little south of center, the long west
## slope stepped with benches of red talus, snow lying in the gullies of
## its north side.
func mount_dana() -> Image:
	var size: Vector3i = TG_PEAKS.mount_dana
	var towers := [
		[440.0, 96.0, 120.0, 0.3, 0.5, 0.16, 1.1, 0.1],    # the ridge on to Mount Gibbs
		[290.0, 8.0, 230.0, 0.35, 0.45, 0.1, 0.9, 0.08],   # the summit dome
		[110.0, 112.0, 130.0, 0.3, 0.45, 0.22, 1.0, 0.08], # the west shoulder, the plateau
		[250.0, 140.0, 260.0, 0.35, 0.4, 0.3, 1.1, 0.06],  # the lower slopes
	]
	return _to_rust(_massif(size.x, size.y, 1863, towers, 0.3, 4, 44), 1863)


## Mount Gibbs: a long, smooth-backed rust-brown mountain south of Dana.
func mount_gibbs() -> Image:
	var size: Vector3i = TG_PEAKS.mount_gibbs
	var towers := [
		[80.0, 100.0, 100.0, 0.3, 0.45, 0.18, 1.0, 0.1],
		[230.0, 12.0, 210.0, 0.4, 0.4, 0.12, 0.9, 0.08],
		[370.0, 80.0, 110.0, 0.3, 0.5, 0.18, 1.0, 0.1],
		[220.0, 120.0, 220.0, 0.35, 0.4, 0.3, 1.1, 0.06],
	]
	return _to_rust(_massif(size.x, size.y, 1864, towers, 0.25, 3, 40), 1864)


## Mammoth Peak, the north end of the Kuna Crest, in grey granodiorite: a
## blocky summit with a snowy north face over Dana Meadows.
func mammoth_peak() -> Image:
	var size: Vector3i = TG_PEAKS.mammoth_peak
	var towers := [
		[300.0, 70.0, 100.0, 0.3, 0.5, 0.12, 1.0, 0.08],   # the crest running on south
		[180.0, 8.0, 150.0, 0.4, 0.35, 0.08, 0.9, 0.08],   # the summit
		[70.0, 90.0, 90.0, 0.3, 0.45, 0.15, 1.0, 0.08],    # the west shoulder
		[190.0, 120.0, 170.0, 0.35, 0.4, 0.3, 1.1, 0.06],  # the lower face
	]
	return _massif(size.x, size.y, 1865, towers, 0.6, 6, 40)


## Gaylor Peak: a dark, broken rust-and-grey knob right above the saddle.
func gaylor_peak() -> Image:
	var size: Vector3i = TG_PEAKS.gaylor_peak
	var towers := [
		[200.0, 50.0, 80.0, 0.3, 0.5, 0.15, 1.0, 0.1],
		[120.0, 6.0, 110.0, 0.4, 0.4, 0.1, 0.9, 0.1],
		[150.0, 66.0, 130.0, 0.35, 0.4, 0.25, 1.1, 0.07],
	]
	return _to_rust(_massif(size.x, size.y, 1878, towers, 0.15, 2, 30), 1878, 0.25)


## Mount Lewis, south of Mono Pass: a rust-brown summit over Summit Lake.
func mount_lewis() -> Image:
	var size: Vector3i = TG_PEAKS.mount_lewis
	var towers := [
		[230.0, 60.0, 90.0, 0.3, 0.5, 0.14, 1.0, 0.1],
		[140.0, 8.0, 120.0, 0.4, 0.4, 0.1, 0.9, 0.08],
		[160.0, 80.0, 150.0, 0.35, 0.4, 0.28, 1.1, 0.07],
	]
	return _to_rust(_massif(size.x, size.y, 1879, towers, 0.25, 3, 34), 1879)


## Re-colours a grey granite massif as the crest's metamorphic rock: each
## grey pixel takes the rust ramp at its own lightness, so the lighting,
## ledges and talus stay; snow and the green krummholz are left alone.
## [param grey] keeps that much of the old grey, for rock that is mixed.
func _to_rust(im: Image, sd: int, grey := 0.0) -> Image:
	var src := im.duplicate() as Image
	var iw := im.get_width()
	var ih := im.get_height()
	for y in ih:
		for x in iw:
			var c := src.get_pixel(x, y)
			if c.a < 0.5:
				continue
			if c.s > 0.22 or c.v > 0.86:
				continue # krummholz, lichen, snow
			# bands of darker and redder rock across the face
			# soften the granite's fine joints: the old rock is broken, not jointed
			var v := c.v * 0.5
			var n := 0.0
			for d: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
				var q := Vector2i(clampi(x + d.x, 0, iw - 1), clampi(y + d.y, 0, ih - 1))
				var o := src.get_pixel(q.x, q.y)
				if o.a >= 0.5 and o.s <= 0.22 and o.v <= 0.86:
					v += o.v * 0.125
					n += 0.125
			v = v / (0.5 + n)
			var band := (vnoise(x * 0.015, y * 0.05, sd + 40) - 0.5) * 0.14
			var t := clampf(v * 1.05 + band, 0.0, 1.0)
			var col := FloraArt.shade(rust, t, x, y)
			if grey > 0.0:
				col = col.lerp(c, grey)
			im.set_pixel(x, y, Color(col.r, col.g, col.b, c.a))
	return im


# ---------------------------------------------------------------- the entrance station

## The Tioga Pass entrance station (1931): a small rustic building with a
## base and corner piers of rough granite boulders, log walls above, a steep
## shake roof with a stone chimney, and a window looking onto the road.
func entrance_station() -> Array:
	var w := 96
	var h := 72
	var sd := 1931
	windows.clear()
	glass_snap = null
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 2.5, w / 2.0 - 2.0, 2.6, 0.3)
	var base := h - 3
	var wall_top := 34
	# log walls between the stone piers
	_vb_logs(im, 8, wall_top, w - 16, base - wall_top - 10, sd + 1)
	# the boulder base and corner piers
	stone_wall(im, 4, base - 12, w - 8, 12, sd + 2, 0.5, 4, 3, true)
	stone_wall(im, 2, wall_top - 2, 10, base - wall_top + 2, sd + 3, 0.55, 4, 3, true)
	stone_wall(im, w - 12, wall_top - 2, 10, base - wall_top + 2, sd + 4, 0.45, 4, 3, true)
	# windows onto the road and a plank door
	_vb_window(im, 18, wall_top + 5, 12, 8, false, sd + 5)
	_vb_window(im, 62, wall_top + 5, 12, 8, true, sd + 6)
	plank_door(im, 46, base - 1, 18, sd + 7, 10)
	# the steep shake roof, wide eaves
	_vb_roof(im, 0, 8, w, wall_top - 7, sd + 8, 0.38)
	_vb_eave(im, 2, wall_top - 1, w - 4)
	chimney(im, 70, 0, 16, sd + 9)
	# the routed sign over the door
	K.rect(im, 30, wall_top + 1, 32, 3, timber[1])
	K.hline(im, 31, wall_top + 2, 30, Color("e6d6a8"))
	shade(im, w - 18, wall_top, 14, base - wall_top, Color("1e1834"), 0.0, 0.8, 0.25, false)
	K.outline(im, Color("2a2420"))
	return [im, _glow_image(im, w, h)]


## The road kiosk where the rangers take the fees: a little log booth with
## sliding windows on both sides, under a shake roof.
func kiosk() -> Array:
	var w := 34
	var h := 44
	var sd := 1932
	windows.clear()
	glass_snap = null
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 2.5, w / 2.0 - 1.0, 2.2, 0.3)
	var base := h - 3
	stone_wall(im, 3, base - 6, w - 6, 6, sd, 0.5, 3, 2, false)
	_vb_logs(im, 4, 18, w - 8, base - 24, sd + 1)
	_vb_window(im, 8, 21, 18, 7, true, sd + 2)
	_vb_roof(im, 0, 4, w, 14, sd + 3, 0.34)
	_vb_eave(im, 1, 17, w - 2)
	K.outline(im, Color("2a2420"))
	return [im, _glow_image(im, w, h)]


## One of the gate's stone piers: rough granite boulders in a squat column
## with a flat cap stone.
func gate_pier() -> Image:
	var w := 16
	var h := 30
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 2.0, w / 2.0, 2.0, 0.3)
	stone_wall(im, 1, 4, w - 2, h - 6, 1933, 0.5, 4, 3, true)
	K.rect(im, 0, 2, w, 3, granite[4])
	K.hline(im, 0, 2, w, granite[6])
	K.hline(im, 0, 4, w, granite[1])
	K.outline(im, Color("2a2420"))
	return im


## A run of the low stone guard wall along the Tioga Road.
func road_wall() -> Image:
	var w := 64
	var h := 12
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 2.0, w / 2.0, 1.8, 0.26)
	stone_wall(im, 0, 2, w, h - 4, 1961, 0.5, 3, 2, true)
	K.hline(im, 0, 2, w, granite[5])
	K.outline(im, Color("2a2420"))
	return im


# ---------------------------------------------------------------- mines

## The Great Sierra Mine's stone cabin on Tioga Hill (about 1882): dry-laid
## walls of the dark, flat local rock with no mortar, the roof long gone,
## one gable end with its chimney still standing, the doorway open.
func stone_cabin() -> Image:
	var w := 72
	var h := 52
	var sd := 1882
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 2.5, w / 2.0 - 2.0, 2.6, 0.32)
	var base := h - 3
	# the back wall, seen over the front one, ragged along its top
	for x in range(6, w - 6):
		var top := 18 + int(vnoise(x * 0.2, 1.0, sd) * 6.0)
		_dry_stone(im, x, top, 1, base - 14 - top, sd)
	# the gable end on the west with its chimney
	for y in range(4, base):
		var half := mini(int((y - 4) * 0.9) + 2, 10)
		for x in range(2, 2 + half * 2):
			if y < 18 and absi(x - 12) > half:
				continue
			_dry_stone(im, x, y, 1, 1, sd + 1)
	# the front wall: lower, fallen to a rubble heap in the middle, with
	# the doorway
	for x in range(2, w - 2):
		var top := base - 14 + int(vnoise(x * 0.15, 4.0, sd) * 5.0)
		if x > 38 and x < 52:
			top = base - 5 - int(K.hash2(x, 0, sd) * 3.0)
		if x >= 22 and x < 30:
			continue # the doorway
		_dry_stone(im, x, top, 1, base - top, sd + 2)
	# fallen stones at the foot
	for i in 14:
		var x := int(6 + K.hash2(i, 1, sd) * (w - 12))
		var y := base - int(K.hash2(i, 2, sd) * 2.0)
		K.rect(im, x, y, 3, 2, at(rust, 0.35 + K.hash2(i, 3, sd) * 0.3))
	K.outline(im, Color("1e1614"))
	return im


## One course-stone of dry-laid wall at (x, y), a column [param cw] wide and
## [param ch] tall: flat slabs of the dark metamorphic rock, lit on top.
func _dry_stone(im: Image, x: int, y: int, cw: int, ch: int, sd: int) -> void:
	for yy in range(y, y + ch):
		for xx in range(x, x + cw):
			if xx < 0 or yy < 0 or xx >= im.get_width() or yy >= im.get_height():
				continue
			var course := yy / 4
			var off := int(K.hash2(course, 0, 1882) * 7.0)
			var sw := 5 + int(K.hash2(course, 1, 1882) * 3.0)
			var stone := (xx + off) / sw
			var inx := (xx + off) % sw
			var lv := 0.42 + K.hash2(stone, course, 1882) * 0.3 + (0.5 - float(yy % 4) / 4.0) * 0.2
			var col := at(granite, lv).lerp(at(rust, lv), 0.4)
			if yy % 4 == 3 or inx == sw - 1:
				col = granite[0] # the dark gaps between dry-laid stones
			elif yy % 4 == 0:
				col = col.lightened(0.1)
			K.px(im, xx, yy, col)


## A mine shaft: a square timber collar, a rail fence round it, and the
## rusty waste rock dumped beside it.
func mine_shaft() -> Image:
	var w := 52
	var h := 32
	var sd := 1881
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 3.0, w / 2.0 - 2.0, 3.0, 0.3)
	# the waste-rock dump off to the right
	for y in range(10, h - 2):
		var half := (y - 10) * 1.1
		for x in range(int(38 - half), int(38 + half)):
			if x >= 0 and x < w:
				K.px(im, x, y, at(rust, 0.3 + vnoise(x * 0.4, y * 0.4, sd) * 0.5))
	# the dark hole and its collar of squared logs
	K.rect(im, 10, 16, 16, 10, Color("100c0c"))
	for side: Array in [[8, 14, 20, 2], [8, 26, 20, 2], [8, 14, 2, 14], [26, 14, 2, 14]]:
		K.rect(im, side[0], side[1], side[2], side[3], silver[2])
		K.hline(im, side[0], side[1], side[2], silver[4])
	# the fence
	for px_x in [4, 18, 32]:
		K.vline(im, px_x, 8, 18, silver[1])
		K.px(im, px_x, 8, silver[4])
	K.hline(im, 4, 11, 29, silver[3])
	K.hline(im, 4, 17, 29, silver[2])
	K.outline(im, Color("1e1614"))
	return im


## A low heap of rusty waste rock.
func tailings() -> Image:
	var w := 48
	var h := 18
	var sd := 1883
	var im := K.make(w, h)
	for y in h:
		var half := (y + 2) * 1.5
		for x in range(int(w / 2.0 - half), int(w / 2.0 + half)):
			if x >= 0 and x < w:
				var lv := 0.32 + vnoise(x * 0.5, y * 0.5, sd) * 0.45 + (0.5 - float(x) / w) * 0.15
				K.px(im, x, y, at(rust, lv))
	K.outline(im, Color("1e1614"))
	return im


## A miner's log cabin near Mono Pass, of whitebark-pine logs gone silver
## in a century of weather: the walls standing to shoulder height, the roof
## poles fallen in (cut [param variant]: 1 has kept half its roof).
func log_cabin(variant: int) -> Image:
	var w := 60
	var h := 40
	var sd := 1879 + variant
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 2.5, w / 2.0 - 2.0, 2.4, 0.3)
	var base := h - 3
	var top := 14 if variant == 1 else 18
	# the walls: silvered logs, notched at the corners
	for y in range(top, base):
		var course := (y - top) / 4
		var inrow := (y - top) % 4
		for x in range(4, w - 4):
			if variant == 0 and x > 34 and y < top + 6:
				continue # fallen in
			if x >= 24 and x < 32 and y > top + 6:
				continue # the doorway
			var lv := 0.5 + (K.hash2(course, sd, 1) - 0.5) * 0.3 + (0.5 - float(x) / w) * 0.2
			if inrow == 0:
				lv += 0.15
			elif inrow == 3:
				lv -= 0.3
			if K.hash2(x / 4, course, sd + 2) < 0.12:
				lv -= 0.12
			K.px(im, x, y, at(silver, lv))
		# log ends sticking out at the corners
		if inrow < 3:
			K.px(im, 2, y, silver[4])
			K.px(im, 3, y, silver[3])
			K.px(im, w - 3, y, silver[2])
			K.px(im, w - 4, y, silver[1])
	# the dark inside, seen through the doorway
	K.rect(im, 24, top + 7, 8, base - top - 7, Color("181412"))
	# roof poles
	if variant == 1:
		# a low roof of poles still on the west half, sagging
		for yy in range(top - 7, top + 1):
			var t := float(yy - (top - 7)) / 7.0
			for x in range(3 + int((1.0 - t) * 3.0), 34 - int((1.0 - t) * 2.0)):
				var lv := 0.62 - t * 0.25 + (K.hash2(x, yy / 2, sd + 9) - 0.5) * 0.2
				if (yy - top) % 2 == 0:
					lv -= 0.15
				K.px(im, x, yy, at(silver, lv))
	else:
		for i in 4:
			var x := 8 + i * 7
			for k in 10:
				K.px(im, x + k, top - 2 + k / 2, silver[2 + i % 2])
	K.outline(im, Color("1a1816"))
	return im


## A wooden trail post with routed arrow boards: [[label, -1 left / 1 right], ...].
func trail_sign(boards: Array) -> Image:
	var widest := 0
	for b: Array in boards:
		widest = maxi(widest, K.text_width(b[0]) + 8)
	var w := widest * 2 + 6
	var h := 14 + boards.size() * 7
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 2.5, 6.0, 1.6, 0.3)
	K.rect(im, w / 2 - 1, 3, 3, h - 5, timber[2])
	K.vline(im, w / 2 - 1, 3, h - 5, timber[4])
	K.vline(im, w / 2 + 1, 3, h - 5, timber[0])
	K.hline(im, w / 2 - 1, 2, 3, timber[4])
	for i in boards.size():
		var b: Array = boards[i]
		var label: String = b[0]
		var dir: int = b[1]
		var y := 5 + i * 7
		var bw := K.text_width(label) + 6
		var x := w / 2 - bw + 2 if dir < 0 else w / 2 - 1
		K.rect(im, x, y, bw, 7, timber[2])
		K.hline(im, x, y, bw, timber[4])
		K.hline(im, x, y + 6, bw, timber[0])
		var tip := x - 1 if dir < 0 else x + bw
		K.vline(im, tip, y + 1, 5, timber[2])
		K.vline(im, tip + dir, y + 2, 3, timber[2])
		K.px(im, tip + dir * 2, y + 3, timber[1])
		K.text(im, x + 3, y + 1, label, Color("ecdcb2"), timber[0])
	K.outline(im, Color("231a16"))
	return im
