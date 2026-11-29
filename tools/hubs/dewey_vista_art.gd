extends "res://tools/hubs/glacier_vista_art.gd"
## The painting seen over the south rim at Dewey, Crocker and Stanford Points
## (build_dewey_point.gd), in the same hand as Glacier Point's
## (glacier_vista_art.gd): the view north across Yosemite Valley from about
## 7,400 feet.
##
## Left to right: the Merced's gorge running out of the Valley to the west
## under low wooded ridges; the cliff Ribbon Fall leaps from (in spring);
## El Capitan straight across, its summit at about eye level and two miles
## off, the pale south-west face lit and the Nose prow where it turns, the
## south-east face edge-on in shade with the dark diorite of the North
## America Wall on it; then up the Valley, the Three Brothers stepping back,
## Yosemite Falls small in the distance, and Half Dome and Clouds Rest on the
## horizon; and near at hand on the right, the dark tops of Leaning Tower and
## the Cathedral Rocks, across the gorge of Bridalveil Creek. Below it all,
## 3,400 feet down, the Valley floor with El Capitan Meadow and the Merced.
##
## Drawn at 16px scale (820 x 500, then shrunk to 492 x 300) into assets/sprites/glacier/dewey_vista.png;
## tools/hubs/rebuild_glacier_road.sh upgrades it like Glacier Point's.

## The falls in the painting, for the shimmer: top and bottom of each, in
## painting pixels at 16px scale, and the half width at the top and bottom.
const DEWEY_FALLS := [
	[Vector2(176, 92), Vector2(178, 196), Vector2(0.8, 2.0)], # Ribbon Fall
	[Vector2(586, 116), Vector2(587, 150), Vector2(0.5, 0.9)], # Upper Yosemite Fall, far off
]
## El Capitan: where its west shoulder starts, its summit, the Nose prow and
## the foot of its east side, in painting x.
const EC_WEST := 196.0
const EC_SUMMIT := 316.0
const EC_PROW := 430.0
const EC_EAST := 492.0
const FLOOR := 236
## How much the painting is shrunk once drawn.
const SCALE := 0.6
const DEWEY_MERCED := [Vector2(820, 300), Vector2(700, 286), Vector2(600, 268), Vector2(520, 262), Vector2(430, 268),
	Vector2(330, 262), Vector2(240, 270), Vector2(150, 290), Vector2(70, 330), Vector2(0, 380)]


func vista() -> Image:
	_v = K.make(VISTA_SIZE.x, VISTA_SIZE.y)
	_sd = 9300
	_sky()
	_clouds()
	_far_sierra()
	_half_dome_far()
	_up_valley_walls()
	_ribbon_cliff()
	_west_ridges()
	_el_capitan()
	_valley_floor()
	_cathedral_rocks()
	for f: Array in DEWEY_FALLS:
		_fall(f[0], f[1], f[2])
	# Seen from the rim the whole view, sky to floor, has to fit above the
	# points, so the painting is drawn big and shrunk to SCALE.
	_v.resize(int(VISTA_SIZE.x * SCALE), int(VISTA_SIZE.y * SCALE), Image.INTERPOLATE_LANCZOS)
	return _v


## The falls at the painting's final size.
static func falls() -> Array:
	var out := []
	for f: Array in DEWEY_FALLS:
		out.append([f[0] * SCALE, f[1] * SCALE, f[2] * SCALE])
	return out


# ---------------------------------------------------------------- far off

## The Sierra crest, low on the horizon up the Valley to the east only (the
## rest is hidden behind the north rim).
func _far_sierra() -> void:
	for x in range(500, VISTA_SIZE.x):
		var ridge := 1.0 - absf(vnoise(x * 0.02, 1.0, _sd + 5) * 2.0 - 1.0)
		var top := int(112.0 - ridge * 14.0 - vnoise(x * 0.08, 2.0, _sd + 6) * 6.0)
		for y in range(top, 170):
			var depth := y - top
			var col: Color = RANGE[1] if vnoise(x * 0.3, 0.0, _sd + 7) > 0.5 else RANGE[0]
			if depth < 2 or (depth < 10 and vnoise(x * 0.25, y * 0.2, _sd + 8) > 0.55):
				col = RANGE[3] if depth < 6 else RANGE[2]
			_v.set_pixel(x, y, _haze(col, 0.55 + depth * 0.004))


## Half Dome and Clouds Rest, small and blue with distance, up the Valley.
func _half_dome_far() -> void:
	# Clouds Rest: a long ridge rising from the left to behind Half Dome
	for x in range(560, 700):
		var t := (x - 560) / 140.0
		var top := int(lerpf(118.0, 96.0, t) + (vnoise(x * 0.1, 4.0, _sd + 9) - 0.5) * 3.0)
		for y in range(top, 170):
			_v.set_pixel(x, y, _haze(_along(SHADE, 0.62 - (y - top) * 0.01), 0.75))
	# Half Dome: the sheer face to the west (left), the rounded back east
	for x in range(612, 660):
		var top := 0.0
		if x < 622:
			top = 104.0 - (x - 612) * 1.2
		elif x < 626:
			top = 91.0
		else:
			top = 91.0 + pow((x - 626) / 34.0, 2.0) * 30.0
		for y in range(int(top), 170):
			var t := 0.5 if x < 626 else 0.8 - (x - 626) * 0.006
			_v.set_pixel(x, y, _haze(_along(SHADE, t - (y - top) * 0.004), 0.45))


## The north wall east of El Capitan, stepping back up the Valley: the Three
## Brothers (Eagle Peak the top step), then Yosemite Point's cliff with the
## falls, small and hazy.
func _up_valley_top(x: float) -> float:
	var n := (vnoise(x * 0.06, 5.0, _sd + 12) - 0.5) * 6.0
	if x < 560.0:
		# the Three Brothers: three tilted steps, each lower to the east
		var step := fmod(x - EC_EAST, 24.0) / 24.0
		return 86.0 + (x - EC_EAST) * 0.22 - step * 10.0 + n * 0.4
	if x < 600.0:
		return 112.0 + n * 0.5
	if x < 670.0:
		return 140.0 + n * 0.5
	return 128.0 + (x - 670.0) * 0.06 + n * 0.5


func _up_valley_walls() -> void:
	for x in range(int(EC_EAST) - 8, VISTA_SIZE.x):
		var top := int(_up_valley_top(x))
		var far := clampf((x - EC_EAST) / 260.0, 0.0, 1.0)
		for y in range(top, FLOOR + 8):
			var depth := y - top
			var streak := vnoise(x * 0.5, y * 0.03, _sd + 14)
			var t := 0.7 - depth * 0.003 + (vnoise(x * 0.06, y * 0.01, _sd + 13) - 0.5) * 0.3
			var col := _along(SHADE, t if streak > 0.25 else t - 0.25)
			if depth < 1:
				col = SHADE[6]
			if vnoise(x * 0.12, y * 0.35, _sd + 15) > 0.93 - depth * 0.001:
				col = LEAF[1]
			_v.set_pixel(x, y, _haze(col, 0.35 + far * 0.4))
		if K.hash2(x, 0, _sd + 19) > 0.6:
			_conifer(x, top + 1, 2 + int(K.hash2(x, 1, _sd + 19) * 2.0), 0.5 + far * 0.3)


# ---------------------------------------------------------------- west

## The cliff west of El Capitan that Ribbon Fall drops from, in a recess.
func _ribbon_cliff() -> void:
	for x in range(110, int(EC_WEST) + 20):
		var top := int(86.0 + absf(x - 170.0) * 0.12 + (vnoise(x * 0.07, 6.0, _sd + 20) - 0.5) * 5.0)
		for y in range(top, FLOOR + 6):
			var depth := y - top
			var recess := absf(x - 177.0) < 14.0
			var t := 0.6 - depth * 0.003 + (vnoise(x * 0.3, y * 0.05, _sd + 21) - 0.5) * 0.25
			if recess:
				t -= 0.18
			var col := _along(SHADE, t)
			if depth < 1:
				col = SHADE[5]
			if vnoise(x * 0.1, y * 0.3, _sd + 22) > 0.9 - depth * 0.001:
				col = LEAF[1]
			_v.set_pixel(x, y, _haze(col, 0.3))
		if K.hash2(x, 0, _sd + 23) > 0.4:
			_conifer(x, top + 1, 3 + int(K.hash2(x, 1, _sd + 23) * 3.0), 0.3)


## Low wooded ridges falling west toward the Merced's gorge, out of the Valley.
func _west_ridges() -> void:
	for x in range(0, 130):
		var top := int(120.0 + (130 - x) * 0.45 + (vnoise(x * 0.05, 7.0, _sd + 24) - 0.5) * 10.0)
		for y in range(top, VISTA_SIZE.y):
			var grove := _fbm(x * 0.05, y * 0.05, _sd + 25)
			var col := _along([LEAF[0], LEAF[1], LEAF[2]], 0.3 + (grove - 0.5) * 1.1)
			if vnoise(x * 0.2, y * 0.08, _sd + 26) > 0.78:
				col = _along(SHADE, 0.55)
			_v.set_pixel(x, y, _haze(col, 0.45 - (y - top) * 0.002))
		if K.hash2(x, 3, _sd + 27) > 0.35:
			_conifer(x, top + 1, 3 + int(K.hash2(x, 4, _sd + 27) * 3.0), 0.4)


# ---------------------------------------------------------------- El Capitan

## The skyline of El Capitan: up from the west shoulder to the broad summit,
## level to the Nose, then down the edge-on south-east face and the East
## Buttress to the valley.
func _ec_top(x: float) -> float:
	var n := (vnoise(x * 0.08, 9.0, _sd + 30) - 0.5) * 3.0
	if x < EC_SUMMIT:
		var u := (x - EC_WEST) / (EC_SUMMIT - EC_WEST)
		return lerpf(84.0, 26.0, sin(u * PI * 0.5)) + n
	if x < EC_PROW:
		return 26.0 + (x - EC_SUMMIT) * 0.04 + n * 0.6
	var v := (x - EC_PROW) / (EC_EAST - EC_PROW)
	return 31.0 + pow(v, 1.6) * 62.0 + n


func _el_capitan() -> void:
	for x in range(int(EC_WEST), int(EC_EAST) + 1):
		var top := _ec_top(x)
		var east_face := x > EC_PROW
		for y in range(int(top), FLOOR + 10):
			var depth := y - top
			var broad := vnoise(x * 0.035, y * 0.008, _sd + 31)
			var streak := vnoise(x * 0.7, y * 0.018, _sd + 32)
			var t: float
			if east_face:
				# the south-east face, edge-on and in shade
				t = 0.42 - (x - EC_PROW) * 0.002 + (broad - 0.5) * 0.15
			else:
				# the south-west face, lit: palest in the middle of the wall,
				# rounding into shade toward the prow
				t = 0.86 - depth * 0.0018 + (broad - 0.5) * 0.22 - smoothstep(EC_PROW - 24.0, EC_PROW, x) * 0.22
			if streak < 0.2:
				t -= 0.3 # black water streaks
			elif streak > 0.86:
				t += 0.06
			var col := _along(SHADE, t)
			# the dark diorite of the North America Wall on the south-east face
			if east_face and y > 70 and y < 170:
				var d := Vector2((x - 462.0) / 22.0, (y - 118.0) / 44.0).length() + (vnoise(x * 0.2, y * 0.1, _sd + 33) - 0.5) * 0.6
				if d < 1.0:
					col = _along([Color("23222c"), Color("34333c"), Color("47464d")], 0.5 + (streak - 0.5))
			# the Nose: a thin bright edge where the two faces meet
			if absf(x - EC_PROW) < 1.0 and depth > 4:
				col = SHADE[5]
			# ledges with a few trees: Dolt Tower, El Cap Tower, the summit forest
			if vnoise(x * 0.12, y * 0.4, _sd + 34) > 0.965 - depth * 0.0004 and K.hash2(x / 2, y / 2, _sd + 35) > 0.6:
				col = LEAF[1]
			if depth < 1.5:
				col = SHADE[6] if not east_face else SHADE[4]
			_v.set_pixel(x, y, _haze(col, 0.18))
		# the summit forest
		if top < 40.0 and K.hash2(x, 0, _sd + 36) > 0.35:
			_conifer(x, int(top) + 1, 2 + int(K.hash2(x, 1, _sd + 36) * 3.0), 0.2)
	# talus and forest at the foot
	for x in range(int(EC_WEST) - 6, int(EC_EAST) + 6):
		var foot := FLOOR - 14 + int(vnoise(x * 0.08, 11.0, _sd + 37) * 8.0)
		for y in range(foot, FLOOR + 6):
			var col := _along([LEAF[0], LEAF[1], SHADE[3]], vnoise(x * 0.3, y * 0.3, _sd + 38))
			_v.set_pixel(x, y, _haze(col, 0.25))


# ---------------------------------------------------------------- the floor

func _valley_floor() -> void:
	for x in VISTA_SIZE.x:
		var top := FLOOR + int(vnoise(x * 0.05, 12.0, _sd + 40) * 6.0)
		if x < 130:
			top = maxi(top, int(120.0 + (130 - x) * 0.45) + 40)
		for y in range(top, VISTA_SIZE.y):
			var near := clampf((y - FLOOR) / 260.0, 0.0, 1.0)
			var grove := _fbm(x * 0.02, y * 0.05, _sd + 41)
			var col := _along([LEAF[0], LEAF[1], LEAF[2]], 0.25 + (grove - 0.5) * 1.2)
			# El Capitan Meadow under the wall, and Bridalveil Meadow to the right
			var m1 := Vector2((x - 330.0) / 52.0, (y - 252.0) / 9.0).length()
			var m2 := Vector2((x - 560.0) / 40.0, (y - 278.0) / 10.0).length()
			if minf(m1, m2) + (vnoise(x * 0.1, y * 0.2, _sd + 42) - 0.5) * 0.5 < 1.0:
				col = _along([LEAF[3], GRASS[0], GRASS[1]], 0.3 + vnoise(x * 0.15, y * 0.3, _sd + 43) * 0.6)
			_v.set_pixel(x, y, _haze(col, 0.4 - near * 0.3))
	# the Merced, catching the sky
	for x in VISTA_SIZE.x:
		for y in range(FLOOR, VISTA_SIZE.y):
			var near := clampf((y - FLOOR) / 260.0, 0.0, 1.0)
			var d := _dist_to_line(Vector2(x, y), DEWEY_MERCED, 1.0)
			var w := lerpf(1.2, 4.0, near)
			if d < w + 1.0:
				var col: Color = LEAF[0] if d >= w else (WATER[2] if K.hash2(x / 3, y, _sd + 44) > 0.55 else WATER[1])
				_v.set_pixel(x, y, _haze(col, 0.35))
	# rows of trees
	var y := float(FLOOR)
	var row := 0
	while y < VISTA_SIZE.y + 12:
		var near := clampf((y - FLOOR) / 260.0, 0.0, 1.0)
		var h := lerpf(4.0, 12.0, near)
		var x := -4.0 + K.hash2(row, 0, _sd + 45) * h
		while x < VISTA_SIZE.x + 4:
			var yy := int(y + (K.hash2(int(x), row, _sd + 46) - 0.5) * h * 0.6)
			var meadow := Vector2((x - 330.0) / 52.0, (yy - 252.0) / 9.0).length() < 1.1 \
				or Vector2((x - 560.0) / 40.0, (yy - 278.0) / 10.0).length() < 1.1
			var river := _dist_to_line(Vector2(x, yy), DEWEY_MERCED, 1.0) < lerpf(2.0, 5.0, near)
			if not meadow and not river and K.hash2(int(x), row, _sd + 47) < 0.6:
				_conifer(int(x), yy, int(h * (0.7 + K.hash2(int(x), row, _sd + 48) * 0.6)), 0.4 - near * 0.3)
			x += h * (0.45 + K.hash2(int(x), row, _sd + 49) * 0.5)
		y += h * 0.4
		row += 1


## Leaning Tower and the Cathedral Rocks, near and below eye level, across the
## gorge of Bridalveil Creek on the right: dark, steep granite in the
## afternoon shade, with red fir on their shoulders.
func _cathedral_rocks() -> void:
	for x in range(700, VISTA_SIZE.x):
		var u := (x - 700) / 120.0
		var top := 190.0 - sin(u * PI * 0.8) * 52.0 - pow(maxf(0.0, u - 0.55), 2.0) * 40.0
		top += (vnoise(x * 0.1, 13.0, _sd + 50) - 0.5) * 6.0
		# Leaning Tower's overhanging west face on the left
		if x < 724:
			top = 180.0 - (x - 700) * 1.2
		for y in range(int(top), VISTA_SIZE.y):
			var depth := y - top
			var t := 0.36 + u * 0.2 - depth * 0.001 + (vnoise(x * 0.4, y * 0.04, _sd + 51) - 0.5) * 0.25
			var col := _along(SHADE, t)
			if depth < 1.5:
				col = SHADE[5]
			if vnoise(x * 0.12, y * 0.3, _sd + 52) > 0.88 - depth * 0.002:
				col = LEAF[0] if K.hash2(x, y, _sd + 53) > 0.5 else LEAF[1]
			_v.set_pixel(x, y, _haze(col, 0.05))
		if K.hash2(x, 0, _sd + 54) > 0.45:
			_conifer(x, int(top) + 1, 4 + int(K.hash2(x, 1, _sd + 54) * 4.0), 0.05)
