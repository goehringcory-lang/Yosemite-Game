extends Node
## Headless test of the sky over the cliffs (OutdoorSky): every painting with
## a sky has it painted in the blues the shader knows; each gets one pane that
## keeps up with it; the sky is blue at noon, warm on the west side at sunset
## and starry at night; a storm closes it over; the overlooks' far views have
## theirs on; and the clouds' shadows are cut out where the sky is.
## Run: godot --headless --path . res://tests/outdoor_sky_test.tscn
## Exit code is the number of failed checks. Uses its own settings and save.

const TEST_PATH := "user://outdoor_sky_test.cfg"

var failures := 0
var world: Node


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	Settings.path = TEST_PATH
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
	Settings.load_settings()
	Settings.reset_defaults()
	SaveManager.save_path = "user://outdoor_sky_test_save.json"
	SaveManager.delete_save()
	_check_paintings()
	world = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	GameClock.paused = true
	GameClock.year = 1
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 3
	GameClock.minutes = 12 * 60
	await _check_wall()
	_check_hours()
	await _check_vista()
	SaveManager.delete_save()
	get_tree().quit(failures)


## The blues in the shader, as whole 0..255 colours.
func _blues() -> Array[Vector3i]:
	var code := OutdoorSky.SHADER.code
	var list := code.substr(code.find("vec3[15]("))
	list = list.substr(0, list.find(";"))
	var re := RegEx.create_from_string("vec3\\((\\d+)\\.0, (\\d+)\\.0, (\\d+)\\.0\\)")
	var out: Array[Vector3i] = []
	for m in re.search_all(list):
		out.append(Vector3i(int(m.get_string(1)), int(m.get_string(2)), int(m.get_string(3))))
	return out


func _check_paintings() -> void:
	var blues := _blues()
	check(blues.size() == 15, "the shader lists its 15 sky blues")
	var paths: Array = SeamBackdrop.wall_skies().keys() + OutdoorSky.SKY_ART.keys()
	var off: Array[String] = []
	for path: String in paths:
		var image := (load(path) as Texture2D).get_image()
		if image.is_compressed():
			image.decompress()
		var sky := 0
		var known := 0
		for x in range(0, image.get_width(), 16):
			var c := image.get_pixel(x, 1)
			if c.a > 0.9 and c.b > c.r + 0.1 and c.b > c.g and c.b > 0.6:
				sky += 1
				if Vector3i(c.r8, c.g8, c.b8) in blues:
					known += 1
		if sky > 0 and known < sky * 0.95:
			off.append("%s (%d of %d)" % [path.get_file(), known, sky])
	check(off.is_empty(), "every painted sky is in the shader's blues %s" % [off])


func _check_wall() -> void:
	await world.go_to_region("leidig_meadow", "arrival")
	var wall := world.region.get_node("ThreeBrothersWall") as Sprite2D
	var pane := wall.get_node_or_null("Sky") as Sprite2D
	check(pane != null and pane.texture == wall.texture, "the Three Brothers wall has its sky")
	OutdoorSky.attach(world.region)
	var count := 0
	for child in wall.get_children():
		if child is OutdoorSky.Pane:
			count += 1
	check(count == 1, "attaching again adds no second one")
	var was := wall.texture
	var other := load("res://assets/sprites/valley/el_capitan_wall.png") as Texture2D
	wall.texture = other
	await get_tree().process_frame
	await get_tree().process_frame
	check(pane.texture == other, "the sky keeps up when the season swaps the painting")
	wall.texture = was
	var over_seam := ShaderMaterial.new()
	over_seam.shader = Seam.WALL_SHADER
	over_seam.set_shader_parameter("seam_band", Vector2(10, 50))
	var had := wall.material
	wall.material = over_seam
	await get_tree().process_frame
	await get_tree().process_frame
	var mat := pane.material as ShaderMaterial
	check(mat.get_shader_parameter("seam_on") == true and mat.get_shader_parameter("seam_band") == Vector2(10, 50), "it thins out with the wall over an open seam")
	wall.material = had
	await get_tree().process_frame
	await get_tree().process_frame
	check(mat.get_shader_parameter("seam_on") == false, "and is whole again after")
	var shadows := world.get_node("CloudShadows") as CloudShadows
	Weather.park_today()
	Weather._today = {"snow": 0.0, "rain": 0.0, "clouds": 0.4}
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	check(shadows._cuts.has(pane) and (shadows._cuts[pane] as Sprite2D).visible, "the clouds' shadows are cut out where the sky is")


func _check_hours() -> void:
	var noon := OutdoorSky.colours(Sun.gradient_progress(12.0) * 24.0)
	check(noon.top.b > noon.top.r + 0.2, "the sky is blue at noon")
	check(OutdoorSky.stars_now() == 0.0, "no stars at noon")
	var t := Sun.times()
	GameClock.minutes = roundi((t.y - 0.2) * 60.0)
	var dusk := OutdoorSky.colours(Sun.gradient_progress() * 24.0)
	check(dusk.low.r > dusk.low.b, "the horizon is warm at sunset")
	GameClock.minutes = 23 * 60
	var night := OutdoorSky.colours(Sun.gradient_progress() * 24.0)
	check(night.top.get_luminance() < 0.12 and night.low.b > night.low.r, "the night sky is dark and blue to the horizon")
	check(OutdoorSky.stars_now() > 0.7, "the stars are out under a thin moon")
	Weather._today = {"snow": 0.0, "rain": 0.9, "clouds": 1.0}
	GameClock.minutes = 12 * 60
	check(OutdoorSky.overcast_now() > 0.95, "a storm closes the sky over")
	GameClock.minutes = 12 * 60


func _check_vista() -> void:
	for path: String in OutdoorSky.VISTA_ART:
		var painting := load(path) as Texture2D
		var rows: float = OutdoorSky.VISTA_ART[path]
		check(painting != null and rows > 0.0 and rows < painting.get_height(), "%s has sky over land" % path.get_file())
	await world.go_to_region("glacier_point", "arrival")
	var art := SeamBackdrop.vista_sprite(world.region)
	check(art != null, "Glacier Point has its far view")
	if art == null:
		return
	var mat := art.material as ShaderMaterial
	var shown := mat.get_shader_parameter("painting") as Texture2D
	check(shown != null and mat.get_shader_parameter("sky_rows") == OutdoorSky.VISTA_ART.get(shown.resource_path, -1.0), "it has the hour's sky")
	check(mat.get_shader_parameter("has_sun") == true and mat.get_shader_parameter("sun_map") != null, "and the hour's sun")
	var pane: OutdoorSky.Pane = art.get_node_or_null("Sky")
	check(pane != null and pane.drop and not pane.visible, "and keeps the clouds' shadows off it")
	_check_far_light()


## What lights the far views: the sun crosses them from the dawn side to the
## dusk side, a storm puts it out, the shade is the sky's own blue, and snow
## comes down the mountains in winter and goes in summer.
func _check_far_light() -> void:
	Weather._today = {"snow": 0.0, "rain": 0.0, "clouds": 0.0}
	var day := Sun.times()
	GameClock.minutes = roundi((day.x + 1.0) * 60.0)
	var early := OutdoorSky.suns_now()
	GameClock.minutes = roundi((day.y - 1.0) * 60.0)
	var late := OutdoorSky.suns_now()
	check(early.x + early.y > (early.z + early.w) * 2.0, "the morning sun comes from the east %s" % early)
	check(late.z + late.w > (late.x + late.y) * 2.0, "the evening sun from the west %s" % late)
	GameClock.minutes = 12 * 60
	var clear := OutdoorSky.suns_now()
	Weather._today = {"snow": 0.0, "rain": 0.9, "clouds": 1.0}
	var stormy := OutdoorSky.suns_now()
	check(stormy.length() < clear.length() * 0.3, "a storm takes the sun off the far views")
	var shade := OutdoorSky.shade_now(OutdoorSky.colours(12.0).mid, Color.WHITE)
	check(shade.b > shade.r + 0.1, "the shade at noon is blue")
	var was := Vector2i(GameClock.season, GameClock.day)
	GameClock.season = 1
	GameClock.day = 24
	var summer := OutdoorSky.snow_line()
	GameClock.season = 3
	GameClock.day = 20
	var winter := OutdoorSky.snow_line()
	check(summer > 0.7 and winter < 0.35, "snow lies low in winter and only on the highest peaks by late summer (%.2f, %.2f)" % [winter, summer])
	GameClock.season = was.x
	GameClock.day = was.y
