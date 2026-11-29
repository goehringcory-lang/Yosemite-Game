extends "res://tools/hubs/vogelsang_art.gd"
## Lyell Canyon and Donohue Pass pixel art, in the Tuolumne look (the same
## granite massifs, krummholz and snow as vogelsang_art.gd):
##  - Mount Lyell (13,114 ft), the park's highest peak, from the upper Lyell
##    Fork basin to its north: a broad grey crest above the white apron of
##    the Lyell Glacier, its west lobe large, its east lobe a small remnant,
##    split by a rock rib; crevasses and a bergschrund under the summit
##    rocks, dirty ice and moraine at the snout;
##  - Mount Maclure (about 12,880 ft) just west of it: a sharper pyramid with
##    its own small glacier, where Muir drove his stakes in 1872;
##  - Donohue Peak (12,023 ft) north of the pass;
##  - the canyon's walls: Mammoth Peak and the long, serrated Kuna Crest on
##    the east side, Potter Point and Amelia Earhart Peak on the west;
##  - the steel trail signs, the brown Yosemite boundary sign at Donohue
##    Pass, and the plank footbridge over the Lyell Fork.
## Written to assets/sprites/lyell/ at 16px scale;
## tools/hubs/rebuild_lyell.sh moves them onto the 32px grid.

const GlenAulinArt = preload("res://tools/hubs/glen_aulin_art.gd")
const LY_OUT := "res://assets/sprites/lyell/"
## Each peak: [width, height, how far its solid base reaches back from the
## sprite's foot, in px] (the builders lay CLIFF under them).
const LY_PEAKS := {
	"mount_lyell": Vector3i(680, 420, 120),
	"mount_maclure": Vector3i(400, 380, 110),
	"donohue_peak": Vector3i(340, 260, 90),
	"mammoth_peak": Vector3i(400, 270, 90),
	"kuna_crest": Vector3i(560, 280, 90),
	"potter_point": Vector3i(300, 200, 80),
	"amelia_earhart_peak": Vector3i(360, 270, 90),
}
const ICE := Color("e6eef2")
const ICE_SHADE := Color("b4c6d2")
const CREVASSE := Color("5e7488")
const DIRTY_ICE := Color("8e9094")


func save_lyell() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(LY_OUT))
	_ly_write(mount_lyell(), "mount_lyell")
	_ly_write(mount_maclure(), "mount_maclure")
	_ly_write(donohue_peak(), "donohue_peak")
	_ly_write(mammoth_peak(), "mammoth_peak")
	_ly_write(kuna_crest(), "kuna_crest")
	_ly_write(potter_point(), "potter_point")
	_ly_write(amelia_earhart_peak(), "amelia_earhart_peak")
	_ly_write(canyon_sign(), "junction_canyon")
	_ly_write(head_sign(), "junction_head")
	_ly_write(boundary_sign(), "boundary_sign")
	_ly_write(GlenAulinArt.new().footbridge_ew(), "footbridge_ew")
	for i in 3:
		_ly_write(snow_patch(i), "snow_patch_%d" % i)
		_ly_write(krummholz(i), "krummholz_%d" % i)


func _ly_write(im: Image, sprite_name: String) -> void:
	im.save_png(ProjectSettings.globalize_path(LY_OUT + sprite_name + ".png"))


# ---------------------------------------------------------------- peaks

## Mount Lyell from the north: a long, broad summit crest, the true summit a
## little west of center with the lower east summit beyond, and under it
## the Lyell Glacier's white apron. Since the 2010s the glacier has stopped
## moving (an ice field now), but it still fills the north face.
func mount_lyell() -> Image:
	var size: Vector3i = LY_PEAKS.mount_lyell
	var towers := [
		[600.0, 120.0, 110.0, 0.3, 0.5, 0.1, 1.1],    # the east ridge toward Rodgers Peak
		[470.0, 46.0, 150.0, 0.35, 0.45, 0.08, 1.0],  # the east summit
		[90.0, 140.0, 110.0, 0.3, 0.45, 0.12, 1.1],   # the west ridge toward Maclure
		[290.0, 8.0, 250.0, 0.4, 0.38, 0.05, 0.95],   # the summit
		[340.0, 210.0, 320.0, 0.35, 0.4, 0.5, 1.3, 0.05], # the lower face under the ice
	]
	var im := _massif(size.x, size.y, 1871, towers, 0.5, 0, 44)
	# the West Lyell Glacier, wide, under the summit; the east lobe, a small
	# remnant under the east summit; the rib of rock between them
	_glacier(im, [[285.0, 0.0, 140.0, 0.2, 0.86], [490.0, 0.0, 58.0, 0.3, 0.8]], 1872)
	return im


## Mount Maclure from the north: steeper and sharper than Lyell, a pyramid
## with its small glacier tucked under the north-east face.
func mount_maclure() -> Image:
	var size: Vector3i = LY_PEAKS.mount_maclure
	var towers := [
		[300.0, 110.0, 90.0, 0.3, 0.45, 0.2, 1.1],   # the east ridge down to Lyell
		[70.0, 120.0, 80.0, 0.35, 0.4, 0.2, 1.1],    # the north-west ridge
		[180.0, 8.0, 170.0, 0.45, 0.32, 0.04, 0.9],  # the summit pyramid
		[200.0, 160.0, 150.0, 0.35, 0.4, 0.3, 1.0],  # the lower face
	]
	var im := _massif(size.x, size.y, 1872, towers, 0.55, 0, 40)
	_glacier(im, [[240.0, 0.0, 70.0, 0.4, 0.84]], 1873)
	return im


## Donohue Peak, north of the pass: a blocky summit over broken slabs.
func donohue_peak() -> Image:
	var size: Vector3i = LY_PEAKS.donohue_peak
	var towers := [
		[260.0, 80.0, 90.0, 0.3, 0.5, 0.15, 1.1],
		[160.0, 10.0, 140.0, 0.4, 0.4, 0.06, 1.0],
		[70.0, 100.0, 80.0, 0.3, 0.45, 0.15, 1.1],
	]
	return _massif(size.x, size.y, 1886, towers, 0.45, 0, 36)


## Mammoth Peak, at the north end of the Kuna Crest above the canyon's
## east side: a rounded summit over a broad face.
func mammoth_peak() -> Image:
	var size: Vector3i = LY_PEAKS.mammoth_peak
	var towers := [
		[310.0, 90.0, 100.0, 0.3, 0.5, 0.15, 1.1],
		[190.0, 10.0, 170.0, 0.4, 0.42, 0.12, 1.1],
		[70.0, 110.0, 80.0, 0.3, 0.45, 0.15, 1.1],
	]
	return _massif(size.x, size.y, 1930, towers, 0.35, 8, 36)


## The Kuna Crest: a long, serrated wall of dark granodiorite along the
## canyon's east side, one tooth after another, snow in its chutes.
func kuna_crest() -> Image:
	var size: Vector3i = LY_PEAKS.kuna_crest
	var towers := []
	var xs := [40.0, 110.0, 175.0, 245.0, 310.0, 380.0, 450.0, 515.0]
	for i in xs.size():
		var top := 10.0 + K.hash2(i, 1, 1931) * 60.0
		towers.append([xs[i], top, 60.0 + K.hash2(i, 2, 1931) * 20.0, 0.4, 0.4, 0.03, 0.9])
	towers.append([280.0, 140.0, 280.0, 0.35, 0.4, 0.6, 1.3, 0.05]) # the wall under the teeth
	return _massif(size.x, size.y, 1931, towers, 0.5, 6, 40)


## Potter Point, on the canyon's west side above the lodgepoles.
func potter_point() -> Image:
	var size: Vector3i = LY_PEAKS.potter_point
	var towers := [
		[190.0, 20.0, 120.0, 0.4, 0.45, 0.2, 1.2],
		[90.0, 80.0, 80.0, 0.3, 0.45, 0.2, 1.2],
	]
	return _massif(size.x, size.y, 1932, towers, 0.2, 12, 30)


## Amelia Earhart Peak, on the west wall near the canyon's head.
func amelia_earhart_peak() -> Image:
	var size: Vector3i = LY_PEAKS.amelia_earhart_peak
	var towers := [
		[260.0, 80.0, 100.0, 0.3, 0.5, 0.12, 1.1],
		[160.0, 8.0, 140.0, 0.42, 0.38, 0.04, 0.95],
		[70.0, 110.0, 70.0, 0.3, 0.45, 0.15, 1.1],
	]
	return _massif(size.x, size.y, 1937, towers, 0.4, 6, 36)


## Lays glacier ice over the rock of [param im]: each lobe is [center x,
## unused, half-width at its widest, top as a fraction of the height, snout
## as a fraction]. The ice takes its light from the rock face under it (so
## it keeps the face's facets and the upper-left light), narrow tongues run
## up the gullies under the summit, short broken crevasses bow downhill
## across the middle, rock ribs and boulders show through, and the snout is
## thin, grey and dirty over the moraine.
func _glacier(im: Image, lobes: Array, sd: int) -> void:
	var w := im.get_width()
	var h := im.get_height()
	var ice := FloraArt.ramp(["7f97ab", "9bb2c2", "b8cdd8", "d2e1e8", "e8f1f4", "f6fafa"])
	for lobe: Array in lobes:
		var cx: float = lobe[0]
		var hw: float = lobe[2]
		var top := float(lobe[3]) * h
		var snout := float(lobe[4]) * h
		for y in range(int(top), int(snout)):
			var f := (y - top) / maxf(1.0, snout - top)
			# narrow at the top, spreading down the face, the snout rounded off
			var half := hw * (0.3 + 0.7 * pow(f, 0.6))
			if f > 0.82:
				half *= sqrt(maxf(0.0, 1.0 - pow((f - 0.82) / 0.18, 2.0)))
			for x in range(maxi(0, int(cx - hw - 20)), mini(w, int(cx + hw + 20))):
				var rock := im.get_pixel(x, y)
				if rock.a < 0.5:
					continue
				# the ice's upper edge wanders along under the summit rocks
				var ty := top + vnoise(float(x) * 0.05, 7.0, sd) * h * 0.14
				if y < ty:
					continue
				var edge := (vnoise(float(y) * 0.06, float(x) * 0.05, sd) - 0.5) * hw * 0.5
				# tongues of ice up the gullies near the top
				if f < 0.35:
					edge += (vnoise(float(x) * 0.09, 3.0, sd + 5) - 0.5) * hw * 0.8 * (1.0 - f / 0.35)
				var d := absf(x - cx) - half + edge
				if d > 0.0:
					continue
				# rock showing through: ribs and boulders in the ice
				if vnoise(float(x) * 0.07, float(y) * 0.07, sd + 8) > 0.86 and f > 0.3:
					continue
				# the edge dithers into the rock
				if d > -3.0 and K.hash2(x, y, sd + 6) < 0.5:
					continue
				var t := clampf((rock.get_luminance() - 0.2) / 0.6, 0.0, 1.0) * 0.75 + 0.25
				t -= (x - cx) / maxf(1.0, hw) * 0.12
				t += (K.hash2(x / 2, y / 3, sd) - 0.5) * 0.12
				var col := FloraArt.shade(ice, clampf(t, 0.0, 1.0), x, y)
				# crevasses: short broken arcs bowed downhill, mid-glacier
				var u := (x - cx) / maxf(1.0, half)
				var arc := float(y) - u * u * 12.0
				var band := int(arc) % 13
				if f > 0.2 and f < 0.78 and K.hash2(x / 7, int(arc) / 13, sd + 2) < 0.45:
					if band == 0:
						col = CREVASSE
					elif band == 1:
						col = ice[5]
				# the bergschrund where the ice pulls off the summit rocks
				if y < ty + 2.0 and K.hash2(x / 2, 1, sd + 3) < 0.7:
					col = CREVASSE.darkened(0.25)
				# dirty ice at the snout
				if f > 0.93 + (vnoise(float(x) * 0.1, 9.0, sd) - 0.5) * 0.06:
					col = col.lerp(DIRTY_ICE, 0.6) if K.hash2(x, y, sd + 4) < 0.7 else DIRTY_ICE.darkened(0.2)
				K.px(im, x, y, col)


# ---------------------------------------------------------------- signs

## The steel junction sign where the Ireland Lake trail leaves the canyon.
func canyon_sign() -> Image:
	return _steel([["TUOLUMNE MDWS 5.6", 3, -1], ["DONOHUE PASS 7.0", 11, 1], ["IRELAND LAKE 4.4", 19, -1], ["EVELYN LAKE", 27, -1]])


## The steel sign at the canyon's head, where the trail starts to climb.
func head_sign() -> Image:
	return _steel([["TUOLUMNE MDWS 9", 3, -1], ["DONOHUE PASS 4", 11, 1], ["JOHN MUIR TRAIL", 19, 1]])


func _steel(plates: Array) -> Image:
	var w := 150
	var h := 44
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 2.5, 6.0, 1.6, 0.3)
	var steel := _ramp(["2a2a2c", "45464a", "64666a", "8a8c8e", "aeb0b0", "cfd0cc"])
	K.rect(im, w / 2 - 1, 4, 3, h - 6, steel[2])
	K.vline(im, w / 2 - 1, 4, h - 6, steel[4])
	for p: Array in plates:
		var label: String = p[0]
		var y: int = p[1]
		var dir: int = p[2]
		var bw := K.text_width(label) + 4
		var x := w / 2 - bw + 1 if dir < 0 else w / 2 + 1
		K.rect(im, x, y, bw, 7, steel[3])
		K.hline(im, x, y, bw, steel[5])
		K.hline(im, x, y + 6, bw, steel[1])
		K.text(im, x + 2, y + 1, label, Color("26282a"), Color(0, 0, 0, 0))
	K.outline(im, Color("1e1e20"))
	return im


## The boundary sign at Donohue Pass: a brown routed board on two posts,
## Yosemite on this side, the Ansel Adams Wilderness on the other.
func boundary_sign() -> Image:
	var w := 96
	var h := 34
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 2.5, w / 2.0 - 2.0, 2.0, 0.3)
	for px_ in [10, w - 13]:
		post(im, px_, 4, h - 7, 1984 + px_, 3)
	var bx := 3
	var by := 4
	var bw := w - 6
	var bh := 20
	for yy in bh:
		for xx in bw:
			var t := 0.42 + (K.hash2(xx / 4, yy, 1985) - 0.5) * 0.12 - float(xx) / bw * 0.1
			K.px(im, bx + xx, by + yy, timber[clampi(roundi(t * 5.0), 0, 5)])
	K.hline(im, bx, by, bw, timber[4])
	K.hline(im, bx, by + bh - 1, bw, timber[0])
	var cream := Color("ecdcb2")
	var cut := Color("2c1b12")
	K.text_centered(im, bx, bw, by + 2, "DONOHUE PASS 11056", cream, cut)
	K.text_centered(im, bx, bw, by + 8, "YOSEMITE NATL PARK", Color("d0bc8c"), cut)
	K.text_centered(im, bx, bw, by + 14, "ANSEL ADAMS WILD.", Color("d0bc8c"), cut)
	K.outline(im, Color("231a16"))
	return im
