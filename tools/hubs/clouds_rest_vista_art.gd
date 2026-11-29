extends "res://tools/hubs/glacier_vista_art.gd"
## The painting seen past the north-west edge of the Clouds Rest ridge: the
## view west and north-west from 9,926 feet, looking down on everything.
## Left to right (south-west round to north): the Quarter Domes ridge
## leading out to Half Dome, its rounded back toward you and its sheer
## north-west face in profile on the right, its summit below eye level;
## Glacier Point and Sentinel Dome small behind it; the slot of Yosemite
## Valley with El Capitan tiny and hazy at its far end; North Dome and
## Basket Dome on the north rim; Mount Watkins, big, near and pale, across
## Tenaya Canyon; the canyon's slabby floor curving away north-east to a
## glint of Tenaya Lake; and Mount Hoffmann at the far right, the one thing
## higher than you. Along the bottom, the top of Clouds Rest's own north-west
## slab sweeps down into the canyon, smooth and streaked dark with water.
##
## Drawn at 16px scale, VISTA_SIZE like Glacier Point's painting; written
## to assets/sprites/clouds_rest/vista.png, and the 32px upgrade gives it the
## title painting's grade (tools/art32/passes.py, any ".../vista.png").

const CR_OUT := "res://assets/sprites/clouds_rest/"
## Eye level: the horizon of the far foothills.
const EYE := 150.0


func save_clouds_rest_vista() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CR_OUT))
	_sd = 9926
	var im := clouds_rest_vista()
	im.save_png(ProjectSettings.globalize_path(CR_OUT + "vista.png"))


func clouds_rest_vista() -> Image:
	_v = K.make(VISTA_SIZE.x, VISTA_SIZE.y)
	_sky()
	_clouds()
	_foothills()
	_hoffmann()
	_lowlands()
	_canyon_floor()
	_valley_slot()
	_dome_at(258.0, 214.0, 262.0, 22.0, 0.3, 0.7, _sd + 70) # Sentinel Dome, small and far
	_glacier_point_rim()
	_dome_at(402.0, 226.0, 270.0, 30.0, 0.5, 0.55, _sd + 71) # North Dome
	_dome_at(452.0, 222.0, 268.0, 22.0, 0.2, 0.55, _sd + 72) # Basket Dome
	_watkins()
	_quarter_domes()
	_half_dome_back()
	_tenaya_lake()
	_near_slab()
	return _v


# ---------------------------------------------------------------- far off

## The low blue foothills and the Coast Range haze along the western horizon.
func _foothills() -> void:
	for x in VISTA_SIZE.x:
		var top := int(EYE - 4.0 - vnoise(x * 0.012, 1.0, _sd + 5) * 10.0 - vnoise(x * 0.05, 2.0, _sd + 6) * 3.0)
		for y in range(top, 262):
			var col: Color = RANGE[1] if y - top < 6 else RANGE[0]
			if y - top < 1:
				col = RANGE[2]
			_v.set_pixel(x, y, _haze(col, 0.75 + (y - top) * 0.002))


## Everything far below eye level that no landmark covers: forested
## ridges and canyons going down into the haze, darker and clearer nearer.
func _lowlands() -> void:
	for x in VISTA_SIZE.x:
		var start := int(EYE + 6.0 + vnoise(x * 0.03, 11.0, _sd + 84) * 6.0)
		for y in range(start, VISTA_SIZE.y):
			var near := clampf((y - EYE) / 330.0, 0.0, 1.0)
			# ridgelines stepping down toward you, each lit along its crest
			var band := fmod(y * 0.035 + vnoise(x * 0.008, y * 0.004, _sd + 85) * 3.0, 1.0)
			var col := _along([LEAF[0], LEAF[1], LEAF[2]], 0.3 + (vnoise(x * 0.1, y * 0.15, _sd + 86) - 0.5) * 0.5 + (0.3 if band < 0.08 else 0.0))
			_v.set_pixel(x, y, _haze(col, 1.0 - near * 0.85))


## Mount Hoffmann at the right, 10,850 feet, above eye level: a broad grey
## massif with a snow-streaked north side.
func _hoffmann() -> void:
	for x in range(600, VISTA_SIZE.x):
		var u := clampf(1.0 - absf(x - 750.0) / 140.0, 0.0, 1.0)
		if u <= 0.0:
			continue
		var top := EYE + 40.0 - pow(u, 0.7) * 78.0 - (vnoise(x * 0.08, 3.0, _sd + 80) - 0.5) * 6.0 * u
		for y in range(int(top), 200):
			var depth := y - top
			var col := _along(RANGE, 0.75 - depth * 0.006 + (vnoise(x * 0.3, y * 0.1, _sd + 81) - 0.5) * 0.4)
			if vnoise(x * 0.25, y * 0.2, _sd + 82) > 0.62 and depth < 30:
				col = RANGE[3]
			_v.set_pixel(x, y, _haze(col, 0.45 + depth * 0.006))


# ---------------------------------------------------------------- Tenaya Canyon

## The canyon floor far below, a curving trough of slabs and forest from the
## bottom of the picture up and away to the north-east.
func _canyon_center(y: float) -> float:
	return lerpf(560.0, 735.0, smoothstep(470.0, 240.0, y))


func _canyon_floor() -> void:
	for y in range(236, VISTA_SIZE.y):
		var near := _nearness(y)
		var c := _canyon_center(y)
		var half := lerpf(18.0, 150.0, near)
		for x in range(int(c - half * 1.4), int(c + half * 1.4)):
			if x < 0 or x >= VISTA_SIZE.x:
				continue
			var e := absf(x - c) / half
			var col: Color
			if e < 1.0:
				# the floor: forest and polished slabs
				var slab := vnoise(x * 0.14, y * 0.25, _sd + 90)
				col = _along([LEAF[0], LEAF[1], LEAF[2]], 0.3 + (vnoise(x * 0.2, y * 0.2, _sd + 91) - 0.5))
				if slab > 0.7:
					col = _along(SHADE, 0.55 + (slab - 0.7))
			else:
				# the walls climbing out of it, slabby and pale
				var t := 0.7 - (e - 1.0) * 0.3 + (vnoise(x * 0.15, y * 0.04, _sd + 92) - 0.5) * 0.3
				if x > c:
					t -= 0.18
				col = _along(SHADE, t)
				if vnoise(x * 0.5, y * 0.03, _sd + 93) < 0.22:
					col = _along(SHADE, t - 0.3)
				if K.hash2(x, y, _sd + 94) < (e - 1.0) / 0.4:
					continue # the walls' outer edge breaks up into the forest
			_v.set_pixel(x, y, _haze(col, 0.45 - near * 0.4))


## A sliver of Tenaya Lake glinting at the head of the canyon.
func _tenaya_lake() -> void:
	for y in range(232, 240):
		var half := 14.0 - absf(y - 236.0) * 3.0
		for x in range(int(738 - half), int(738 + half)):
			_put(x, y, _haze(WATER[2] if K.hash2(x / 3, y, _sd + 95) > 0.4 else WATER[1], 0.3))


## Yosemite Valley far off down the canyon: El Capitan's prow, small and
## hazy, at the end of a pale gap in the forest.
func _valley_slot() -> void:
	for x in range(300, 380):
		var gap := 1.0 - absf(x - 340.0) / 40.0
		for y in range(int(EYE + 70.0), int(EYE + 70.0 + gap * 18.0)):
			_v.set_pixel(x, y, _haze(LEAF[3], 0.9))
	for y in range(212, 246):
		var half := 1.0 + (y - 212) * 0.35
		for x in range(int(338 - half), int(338 + half * 0.6) + 1):
			_v.set_pixel(x, y, _haze(SHADE[5] if x < 338 else SHADE[3], 0.75))


## Glacier Point and the south rim behind Half Dome, a low wooded swell.
func _glacier_point_rim() -> void:
	for x in range(214, 310):
		var u := (x - 214) / 96.0
		var top := 258.0 - sin(u * PI) * 26.0 + (vnoise(x * 0.1, 6.0, _sd + 99) - 0.5) * 3.0
		for y in range(int(top), 262):
			var col := _along(SHADE, 0.62 - (y - top) * 0.015)
			if y - top < 2 and K.hash2(x, 0, _sd + 100) > 0.4:
				col = LEAF[1]
			_v.set_pixel(x, y, _haze(col, 0.6))


## Mount Watkins across the canyon, near and pale: a broad granite hump
## whose sunlit south face falls into Tenaya Canyon, its top below you.
func _watkins() -> void:
	var cx := 560.0
	for x in range(450, 670):
		var u := (x - cx) / 90.0
		var top := 196.0 + u * u * 70.0 + (vnoise(x * 0.07, 7.0, _sd + 101) - 0.5) * 5.0
		var foot := 380.0 - absf(x - cx) * 0.2 + (vnoise(x * 0.1, 8.0, _sd + 107) - 0.5) * 20.0
		for y in range(int(top), int(foot)):
			var depth := y - top
			var t := 0.92 - depth * 0.0035 - maxf(0.0, u) * 0.25 + (vnoise(x * 0.06, y * 0.03, _sd + 102) - 0.5) * 0.2
			var col := _along(SHADE, t)
			if vnoise(x * 0.7, y * 0.025, _sd + 103) < 0.2:
				col = _along(SHADE, t - 0.3) # water streaks down the face
			if depth < 1.2:
				col = SHADE[6]
			if depth < 14 and K.hash2(x / 2, y / 2, _sd + 104) > 0.75:
				col = LEAF[1] # trees on the rounded top
			var to_foot := foot - y
			if to_foot < 50.0 and K.hash2(x / 2, y / 2, _sd + 105) > to_foot / 50.0:
				col = LEAF[1] if K.hash2(x, y, _sd + 106) > 0.5 else LEAF[2] # forest at its foot
			_v.set_pixel(x, y, _haze(col, 0.22))


# ---------------------------------------------------------------- Half Dome

## The ridge of the Quarter Domes leading in from the lower left toward Half
## Dome: forested shoulders and two pale granite humps.
func _quarter_domes() -> void:
	for x in range(0, 180):
		var top := 330.0 - x * 0.45 + (vnoise(x * 0.05, 8.0, _sd + 105) - 0.5) * 8.0
		var hump := maxf(0.0, 1.0 - absf(x - 60.0) / 26.0) * 24.0 + maxf(0.0, 1.0 - absf(x - 118.0) / 22.0) * 18.0
		top -= hump
		for y in range(int(top), VISTA_SIZE.y):
			var depth := y - top
			var col: Color
			if hump > 6.0 and depth < hump + 8.0:
				col = _along(SHADE, 0.88 - depth * 0.01 + (vnoise(x * 0.2, y * 0.1, _sd + 106) - 0.5) * 0.2)
			else:
				col = _along([LEAF[0], LEAF[1], LEAF[2]], 0.4 + (vnoise(x * 0.2, y * 0.2, _sd + 107) - 0.5) * 0.9)
			if depth < 1.0:
				col = SHADE[6] if hump > 6.0 else LEAF[3]
			_v.set_pixel(x, y, _haze(col, 0.12))


## Half Dome from above and behind: the rounded back toward you, lit, in
## broad shells, and the sheer north-west face in profile on the right,
## dropping straight to the canyon; its summit well below eye level.
const HD_LIP := 214.0
const HD_CREST := 196.0


func _hd_back_top(x: float) -> float:
	if x > HD_LIP:
		return HD_CREST + (x - HD_LIP) / 0.07 # the face, leaning out a little toward its foot
	var u := (HD_LIP - x) / 120.0
	return HD_CREST + pow(u, 1.8) * 120.0


func _half_dome_back() -> void:
	for x in range(40, int(HD_LIP) + 18):
		var top := _hd_back_top(x)
		for y in range(int(top), 440):
			var depth := y - top
			var u := clampf((HD_LIP - x) / 140.0, 0.0, 1.0)
			var t := 0.98 - (1.0 - u) * 0.2 - depth * 0.0022 + (vnoise(x * 0.05, y * 0.05, _sd + 110) - 0.5) * 0.12
			var shell := fmod(depth * 0.045 + vnoise(x * 0.02, y * 0.03, _sd + 111) * 1.6, 1.0)
			if shell < 0.05 and vnoise(x * 0.09, y * 0.09, _sd + 112) > 0.45:
				t -= 0.3
			# the north-west face, edge on: its last few pixels turn into cool shade
			var edge := HD_LIP + (y - HD_CREST) * 0.07 - x
			if edge < 2.5:
				t = 0.3 + (vnoise(x * 0.9, y * 0.035, _sd + 114) - 0.5) * 0.2
			var col := _along(SHADE, t)
			if depth < 1.5 and x <= HD_LIP:
				col = SHADE[6]
			if y > 300 and K.hash2(x / 2, y / 2, _sd + 113) > 1.2 - (y - 300) * 0.006:
				col = LEAF[1]
			_v.set_pixel(x, y, _haze(col, 0.12))


# ---------------------------------------------------------------- the slab

## The top of Clouds Rest's own north-west face along the bottom: one smooth
## sweep of granite going down into the canyon, streaked dark with water.
func _near_slab() -> void:
	for x in VISTA_SIZE.x:
		var top := 440.0 + (x - 410.0) * (x - 410.0) * -0.0001 + (vnoise(x * 0.02, 9.0, _sd + 120) - 0.5) * 10.0 + x * 0.03
		for y in range(int(top), VISTA_SIZE.y):
			var depth := y - top
			var t := 0.86 - depth * 0.004 + (vnoise(x * 0.04, y * 0.05, _sd + 121) - 0.5) * 0.14
			var col := _along(SHADE, t)
			if vnoise(x * 0.35, y * 0.012, _sd + 122) < 0.2:
				col = _along(SHADE, t - 0.35) # long dark water streaks down the slab
			if depth < 1.2:
				col = SHADE[6]
			_v.set_pixel(x, y, col)
