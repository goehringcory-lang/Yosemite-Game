extends Node
## The mini-games' painted backgrounds (MiniArt): the real view behind each
## one, a flat calm sky, and the clearing in front of them.
## Run: godot --headless --path . res://tests/mini_art_test.tscn

## The views behind the mini-games, and the menu row each stands its level line on.
const VIEWS := {"game_badger": 132.0, "game_merced_lake": 164.0, "game_glen_aulin": 176.0}

var fails := 0


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1


func _ready() -> void:
	_far_views()
	_sky()
	_storm()
	_clearing()
	print("\n%s" % ("ALL PASS" if fails == 0 else "FAILED: %d failure(s)" % fails))
	get_tree().quit(1 if fails > 0 else 0)


## Every view a mini-game asks for has been baked, fills the screen, and
## stands with its level line where the screen wants it.
func _far_views() -> void:
	for id: String in VIEWS:
		check(VistaPicture.has_view(id), "%s: the view is painted" % id)
		var meta := VistaPicture.facts(id)
		if meta.is_empty():
			continue
		var size := VistaPicture.size_of(meta)
		check(size.x >= UiScale.SCREEN.x, "%s: it's as wide as the screen (%s)" % [id, size])
		var level: float = VIEWS[id]
		var pic := MiniArt.far_view(id, level, 12.0)
		var mat := pic.material as ShaderMaterial
		check(mat != null, "%s: it has its light" % id)
		var origin: Vector2 = mat.get_shader_parameter("origin")
		check(absf(origin.y + VistaPicture.horizon_of(meta) - level) <= 0.5, "%s: the level line stands on row %d (%.1f)" % [id, level, origin.y + VistaPicture.horizon_of(meta)])
		check(origin.y <= 0.0 or not meta.get("top_land", false), "%s: the land doesn't run off its top" % id)
		check(origin.y + size.y >= 206.0, "%s: the land reaches down behind the woods (%d)" % [id, origin.y + size.y])
		pic.free()


## Flat steps, one color to a row: no dithered seams, and no rings.
func _sky() -> void:
	for hour: float in [6.5, 12.0, 18.7]:
		var im := MiniArt.sky(ClimbSky.palette(hour))
		var colors := {}
		var speckled := 0
		for y in im.get_height():
			var first := im.get_pixel(0, y)
			colors[first] = true
			for x in range(0, 200):
				if im.get_pixel(x, y) != first:
					speckled += 1
		check(speckled == 0, "the sky at %.1f is flat steps (%d stray pixels)" % [hour, speckled])
		check(colors.size() > 12 and colors.size() <= MiniArt.SKY_STEPS, "and takes %d of them" % colors.size())


## A storm greys the light the foregrounds are painted in, as it does the view.
func _storm() -> void:
	GameClock.season = GameClock.Season.SPRING
	var clear := -1
	var wet := -1
	for day in range(1, 29):
		var rain := maxf(Weather.on_day(1, GameClock.Season.SPRING, day).get("rain", 0.0), Weather.on_day(1, GameClock.Season.SPRING, day).get("snow", 0.0))
		if rain <= 0.0 and clear < 0:
			clear = day
		if rain > 0.5 and wet < 0:
			wet = day
	check(clear > 0 and wet > 0, "a spring has both dry days and storms")
	GameClock.year = 1
	GameClock.day = clear
	var fair := MiniArt.palette(12.0)
	check(fair.top == ClimbSky.palette(12.0).top, "a clear day keeps the hour's own colors")
	GameClock.day = wet
	var storm := MiniArt.palette(12.0)
	check((storm.top as Color).s < (fair.top as Color).s * 0.7 and storm.lum < fair.lum, "a storm greys and dims them")


## The clearing leaves the view open and stands on solid ground.
func _clearing() -> void:
	GameClock.season = GameClock.Season.SUMMER
	var im := SlacklineArt.clearing(ClimbSky.palette(12.0), 21)
	check(im.get_size() == MiniArt.FULL, "the clearing is painted at full size")
	var open := 0
	for x in range(260, 700):
		for y in range(0, 260, 4):
			open += int(im.get_pixel(x, y).a < 0.5)
	check(open == 440 * 65, "nothing stands in front of the view")
	var holes := 0
	for x in im.get_width():
		for y in range(SlacklineArt.GROUND_Y * 2, im.get_height(), 8):
			holes += int(im.get_pixel(x, y).a < 1.0)
	check(holes == 0, "and the ground is whole")
