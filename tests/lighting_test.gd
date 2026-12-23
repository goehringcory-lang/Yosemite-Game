extends Node
## Headless test of the outdoor light: the sun's seasonal day (long summer
## evenings, short winter days), its height and the way shadows fall, the day
## and night tint following it, things casting shadows that swing with the
## sun, the painted street lamps and fires giving real light after dark, the
## player's lantern, the morning mist burning off, and the real light on the
## sprites with normal maps (LitSprites, SunLight).
## Run: godot --headless --path . res://tests/lighting_test.tscn
## Exit code is the number of failed checks. Uses its own save file.

const SPRING := GameClock.Season.SPRING
const SUMMER := GameClock.Season.SUMMER
const FALL := GameClock.Season.FALL
const WINTER := GameClock.Season.WINTER

var failures := 0
var world: Node


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func set_date(season: int, day: int, hour := 12, minute := 0) -> void:
	GameClock.season = season
	GameClock.day = day
	GameClock.minutes = hour * 60 + minute


func _ready() -> void:
	await get_tree().process_frame
	SaveManager.save_path = "user://lighting_test_save.json"
	SaveManager.delete_save()
	GameClock.year = 2
	test_sun_times()
	test_sun_path()
	test_gradient()
	test_mist()
	test_high_country_air()
	world = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child(world)
	await get_tree().process_frame
	GameClock.paused = true
	test_dusk_colours()
	await test_shadows()
	await test_lamps()
	await test_lit_sprites()
	await test_lit_park()
	await test_high_country_grade()
	test_fire_outshines_lamps()
	await test_indoors()
	await test_room_windows()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func test_sun_times() -> void:
	var summer := Sun.times(SUMMER, 14)
	var winter := Sun.times(WINTER, 14)
	check(summer.y > 20.0 and winter.y < 17.5, "the sun sets after 8 PM in summer, before 5:30 PM in winter (%.2f, %.2f)" % [summer.y, winter.y])
	check(summer.y - summer.x > winter.y - winter.x + 3.0, "summer days are hours longer than winter days")
	# No jumps from one season into the next.
	var worst := 0.0
	for season in 4:
		var last := Sun.times(season, GameClock.DAYS_PER_SEASON)
		var first := Sun.times((season + 1) % 4, 1)
		worst = maxf(worst, (last - first).abs().x + (last - first).abs().y)
	check(worst < 0.2, "sunrise and sunset slide smoothly between seasons (worst step %.2f h)" % worst)
	# Horsetail Fall's firefall comes as the winter sun goes down.
	set_date(WINTER, 22)
	var sunset := Sun.times().y
	var fire := GameClock.HORSETAIL_HOUR + (GameClock.HORSETAIL_MINUTE + GameClock.HORSETAIL_MINUTES) / 60.0
	check(absf(sunset - fire) < 0.6, "Horsetail's firefall ends near the late-winter sunset (%.2f vs %.2f)" % [fire, sunset])


func test_sun_path() -> void:
	set_date(SUMMER, 14, 12)
	var noon := Sun.height()
	set_date(WINTER, 14, 12)
	var winter_noon := Sun.height()
	check(noon > 60.0 and winter_noon < 40.0 and winter_noon > 20.0, "the sun stands high at a summer noon, low in winter (%.0f, %.0f degrees)" % [noon, winter_noon])
	set_date(SUMMER, 14, 7)
	check(Sun.direction().x > 0.8, "the morning sun is in the east")
	set_date(SUMMER, 14, 19)
	check(Sun.direction().x < -0.8, "the evening sun is in the west")
	set_date(SUMMER, 14, 23)
	check(Sun.height() < -12.0 and Sun.night() > 0.99 and Sun.daylight() == 0.0, "it's full night at 11 PM in summer")
	var t := Sun.times()
	GameClock.minutes = int((t.y + 0.15) * 60.0)
	check(Sun.alpenglow() > 0.8, "alpenglow lights the granite just after sunset (%.2f)" % Sun.alpenglow())
	GameClock.minutes = int((t.y - 0.5) * 60.0)
	check(Sun.golden() > 0.5, "the last half hour of sun is golden (%.2f)" % Sun.golden())
	check(Sun.moon(GameClock.FULL_MOON_DAY) > 0.99 and Sun.moon(GameClock.FULL_MOON_DAY + 14) < 0.01, "the moon is full on day 14 and new two weeks on")


func test_gradient() -> void:
	# Sunrise and sunset land on the gradient's own, whatever the season.
	for season in 4:
		set_date(season, 10)
		var t := Sun.times()
		check(absf(Sun.gradient_progress(t.x) - Sun.GRADIENT_SUNRISE) < 0.001 and absf(Sun.gradient_progress(t.y) - Sun.GRADIENT_SUNSET) < 0.001,
			"%s sunrise and sunset line up with the day and night colours" % GameClock.SEASON_NAMES[season])
	# Winter evenings are dark by 7 PM, summer evenings still light.
	set_date(WINTER, 14, 19)
	var winter_evening := Sun.gradient_progress()
	set_date(SUMMER, 14, 19)
	var summer_evening := Sun.gradient_progress()
	check(winter_evening > Sun.GRADIENT_SUNSET + 0.03 and summer_evening < Sun.GRADIENT_SUNSET, "7 PM is after dark in winter, before sunset in summer")


func test_dusk_colours() -> void:
	# After sunset the light is the sky's blue, not mauve: on pale paving a
	# pink dusk tint read as a colour filter over the screen.
	var gradient: Gradient = (world.get_node("DayNight") as CanvasModulate).gradient
	var p := 0.81
	while p <= 0.9:
		var c := gradient.sample(p)
		check(c.g >= c.r - 0.01 and c.b > c.g, "dusk at %.2f is blue, not pink (%s)" % [p, c])
		p += 0.01
	# Golden light holds until sunset: half an hour before, the tint is
	# still warm gold, not a grey dusk.
	var gold := gradient.sample(Sun.GRADIENT_SUNSET - 0.012)
	check(gold.r - gold.b > 0.4, "half an hour before sunset the light is still gold (%s)" % gold)
	# Lamps wait for the sun: none burns an hour before sunset, all are
	# up by blue hour.
	var t := Sun.times()
	GameClock.minutes = int((t.y - 1.0) * 60.0)
	check(NightLight.sun_gate() < 0.01, "lamps stay off an hour before sunset")
	GameClock.minutes = int((t.y + 0.4) * 60.0)
	check(NightLight.sun_gate() > 0.99, "lamps may burn by blue hour")


func test_mist() -> void:
	var seen := 0
	for d in range(1, 29):
		set_date(FALL, d)
		var t := Sun.times()
		GameClock.minutes = int((t.x + 0.3) * 60.0)
		var dawn := ValleyAir.mist_now()
		GameClock.minutes = 13 * 60
		var afternoon := ValleyAir.mist_now()
		if dawn > 0.0:
			seen += 1
		if afternoon > 0.0:
			check(false, "the mist has burned off by 1 PM (fall day %d)" % d)
			return
	check(seen >= 6, "mist lies on many fall mornings (%d of 28)" % seen)


## Tuolumne's thin air: mist on more summer mornings than in the Valley,
## afternoon clouds that build to the storm the climbs warn of, then clear.
func test_high_country_air() -> void:
	var high := 0
	var low := 0
	var storms := 0
	for d in range(1, 29):
		set_date(SUMMER, d)
		var t := Sun.times()
		GameClock.minutes = int((t.x + 0.3) * 60.0)
		if ValleyAir.mist_now(true) > 0.0:
			high += 1
		if ValleyAir.mist_now() > 0.0:
			low += 1
		var storm := HighCountry.storm_hour()
		if storm < 0.0:
			continue
		storms += 1
		if HighCountry.cloud_build(storm - 0.25) < 0.9 or HighCountry.cloud_build(9.0) > 0.0 or HighCountry.cloud_build(storm + 3.5) > 0.5:
			check(false, "the clouds build to the %.1f storm and clear after (summer day %d)" % [storm, d])
			return
		if HighCountry.storm_gloom(storm) < 0.99 or HighCountry.storm_gloom(storm - 2.0) > 0.0:
			check(false, "the light dims only as the storm breaks (summer day %d)" % d)
			return
	check(high > low, "mist lies on more summer mornings at Tuolumne than in the Valley (%d vs %d)" % [high, low])
	check(storms > 10, "most summer afternoons storm in the high country (%d of 28)" % storms)
	set_date(SUMMER, 14, 12)


## Tuolumne gets the outdoor grade with its own high-country air.
func test_high_country_grade() -> void:
	set_date(SUMMER, 14, 12)
	var atmosphere := world.get_node("Atmosphere") as CanvasLayer
	var mat := (atmosphere.get_child(0) as ColorRect).material as ShaderMaterial
	await world.go_to_region("tuolumne_meadows", "")
	await _frames(2)
	check(atmosphere.visible, "Tuolumne gets the outdoor light grade")
	check(float(mat.get_shader_parameter("alpine")) == 1.0, "...with its high-country air")
	await world.go_to_region("wawona", "")
	await _frames(2)
	check(atmosphere.visible and float(mat.get_shader_parameter("alpine")) == 0.0, "Wawona keeps the valley air")
	# sunlit colour: full in summer, softer in winter's pale light
	var vivid: Array = atmosphere.get_script().get_script_constant_map()["SEASON_VIVID"]
	check(float(mat.get_shader_parameter("vivid")) == vivid[SUMMER], "summer daylight gets its full sunlit colour")
	check(vivid[3] < vivid[SUMMER], "winter's colour is softer than summer's")


func test_shadows() -> void:
	set_date(SUMMER, 14, 8)
	await world.go_to_region("el_capitan_meadow", "arrival")
	await _frames(3)
	var shadows := world.region.get_node_or_null("SunShadows") as SunShadows
	check(shadows != null, "an outdoor region gets cast shadows")
	if shadows == null:
		return
	check(shadows.get_index() < world.region.entities.get_index(), "the shadows lie under the people and trees")
	check(shadows._casters.size() > 200, "trees, rocks, plants and signs cast shadows (%d)" % shadows._casters.size())
	check(world.player.get_node("Sprite") in shadows._casters, "the player casts a shadow")
	check(shadows.visible and shadows._lean.x < -0.5, "morning shadows fall long to the west")
	# Here the camera looks up at El Capitan, leaving the player low in the frame.
	var grade := (world.get_node("Atmosphere").get_child(0) as ColorRect).material as ShaderMaterial
	var focus: Vector2 = grade.get_shader_parameter("player_uv")
	var feet: Vector2 = world.player.get_global_transform_with_canvas().origin / get_viewport().get_visible_rect().size
	check(focus.distance_to(feet) < 0.08, "daylight focus stays with the player as the view tilts")
	set_date(SUMMER, 14, 12)
	await _frames(2)
	check(shadows._lean.length() < 0.5 and shadows._lean.y < 0.0, "midday shadows are short and fall north")
	set_date(SUMMER, 14, 18)
	await _frames(2)
	check(shadows._lean.x > 0.5, "evening shadows fall to the east")
	set_date(SUMMER, 1, 23)
	await _frames(2)
	check(not shadows.visible, "no shadows on a dark, moonless night")
	set_date(SUMMER, GameClock.FULL_MOON_DAY, 23)
	await _frames(2)
	check(shadows.visible or Weather.today().clouds > 0.6, "the full moon casts faint shadows")


func test_lamps() -> void:
	set_date(SUMMER, 1, 12)
	await world.go_to_region("yosemite_village", "arrival")
	await _frames(3)
	var lamps := 0
	for sprite in world.region.entities.find_children("*", "Sprite2D", true, false):
		if sprite.texture and sprite.texture.resource_path.ends_with("lamp_wrought.png"):
			if not sprite.get_parent().find_children("*", "NightLight", true, false).is_empty():
				lamps += 1
	check(lamps >= 8, "the village street lamps give light (%d)" % lamps)
	var lantern := world.player.get_node_or_null("Lantern") as NightLight
	check(lantern != null, "the player carries a lantern")
	check(lantern != null and not lantern.visible, "the lantern is out at noon")
	GameClock.minutes = 23 * 60
	await _frames(4)
	check(lantern != null and lantern.energy > 0.3, "the lantern is lit at 11 PM")
	# A lamp on a timer comes up over a moment, not in one frame.
	var timed := NightLight.new()
	timed.lit_hours = Vector2i(0, 4)
	timed.halo = 0.0
	world.region.entities.add_child(timed)
	await _frames(2)
	check(timed.energy == 0.0, "a lamp lit from midnight is out at 11 PM")
	GameClock.minutes = 0
	await _frames(1)
	var first := timed.energy
	await get_tree().create_timer(NightLight.HOURS_FADE + 0.3).timeout
	check(first < timed.energy * 0.5 and timed.energy > 0.3,
			"it comes up over a moment at midnight (%.2f, then %.2f)" % [first, timed.energy])
	timed.queue_free()


## Curry Village's art has normal maps: its cabins, trees and ground are
## shaded by the sun's real light, which comes from the east in the morning
## and the west in the evening and is out at night; art without one is left
## alone.
func test_lit_sprites() -> void:
	set_date(SUMMER, 14, 8)
	await world.go_to_region("curry_village", "arrival")
	await _frames(3)
	var lit := 0
	var unlit_with_normals := 0
	for node in world.region.find_children("*", "Sprite2D", true, false):
		var sprite := node as Sprite2D
		if sprite.has_meta("lit"):
			lit += 1
			if lit == 1:
				check((sprite.light_mask & LitSprites.LIT_LAYER) != 0, "a lit sprite is on the sun's light layer")
		elif sprite.material == null and sprite.texture and LitSprites.normal_for(sprite.texture.resource_path) != null:
			unlit_with_normals += 1
	check(lit > 300, "Curry Village's cabins, trees and plants are lit by real light (%d)" % lit)
	check(unlit_with_normals == 0, "every sprite with a normal map and no other shader gets it (%d left)" % unlit_with_normals)
	var ground := world.region.get_node("GroundArt") as Sprite2D
	check((ground.material as ShaderMaterial).get_shader_parameter("normal_map") != null, "the painted ground has its normal map")
	check(world.player.sprite.has_meta("lit"), "the player is lit too")
	check(LitSprites.material_for("res://assets/sprites/curry/cabin_a.png") == LitSprites.material_for("res://assets/sprites/curry/cabin_a.png"),
		"sprites drawn from the same art share one material")
	check(LitSprites.material_for("res://assets/sprites/ahwahnee/lamp_wrought_glow.png") == null, "glows get no normal map")
	var sun := world.get_node("SunLight") as SunLight
	check(sun.enabled and sun.energy > 0.2, "the morning sun shines (%.2f)" % sun.energy)
	# The light travels away from the sun: west (left) in the morning.
	var travel := Vector2.DOWN.rotated(sun.rotation)
	check(travel.x < -0.5, "the morning sun comes from the east (%s)" % travel)
	var morning_height := sun.height
	set_date(SUMMER, 14, 13)
	await _frames(2)
	check(sun.height > morning_height + 0.3, "the noon sun stands higher (%.2f, %.2f)" % [morning_height, sun.height])
	set_date(SUMMER, 14, 19)
	await _frames(2)
	travel = Vector2.DOWN.rotated(sun.rotation)
	check(travel.x > 0.5, "the evening sun comes from the west (%s)" % travel)
	set_date(SUMMER, 14, 23)
	await _frames(2)
	check(not sun.enabled, "the sun's light is out at night")
	var glow := world.get_node("AirGlow") as AirGlow
	check(glow.intensity > 0.5 and glow.evening > 0.4, "the lamps glow in the night air (%.2f)" % glow.intensity)
	var grade := (world.get_node("Atmosphere").get_child(0) as ColorRect).material as ShaderMaterial
	check(grade.shader.resource_path.ends_with("atmosphere_glow.gdshader") and float(grade.get_shader_parameter("glow_intensity")) > 0.5,
			"...laid in by the outdoor grade, in the 2D canvas")
	check(world.get_viewport().find_children("*", "WorldEnvironment", true, false).is_empty(), "with no 3D pipeline under the 2D picture")
	var halos := 0
	for node in world.region.find_children("Halo", "Sprite2D", true, false):
		if (node as Sprite2D).visible:
			halos += 1
	check(halos == 0, "the real glow takes over from the halo sprites (%d still shown)" % halos)
	set_date(SUMMER, 14, 12)
	await _frames(2)
	check(not glow.glowing() and grade.shader.resource_path.ends_with("atmosphere.gdshader"),
			"nothing glows by day, and the grade skips the glow's blurred copies of the screen")


## Every region under the sky is lit like Curry Village.
func test_lit_park() -> void:
	set_date(SUMMER, 14, 8)
	for region_id: String in ["wawona", "glacier_point", "tuolumne_meadows", "el_capitan_meadow", "mirror_lake"]:
		await world.go_to_region(region_id, "")
		await _frames(2)
		var lit := 0
		for node in world.region.find_children("*", "Sprite2D", true, false):
			if node.has_meta("lit"):
				lit += 1
		check(lit > 20, "%s is lit by real light (%d sprites)" % [region_id, lit])
		var ground := world.region.get_node_or_null("GroundArt") as Sprite2D
		if ground and ground.material is ShaderMaterial:
			check((ground.material as ShaderMaterial).get_shader_parameter("normal_map") != null, "%s's painted ground has its normal map" % region_id)
	set_date(SUMMER, 14, 12)


## A fire is the brightest light in the night, brighter and wider than a lamp.
func test_fire_outshines_lamps() -> void:
	var fire: Dictionary = LampLights.LIGHTS["res://assets/sprites/lamon/campfire.png"]
	var lamp: Dictionary = LampLights.LIGHTS["res://assets/sprites/ahwahnee/lamp_wrought.png"]
	check(fire.strength > lamp.strength and fire.radius > lamp.radius, "a campfire outshines a street lamp")


func test_indoors() -> void:
	set_date(SUMMER, 14, 12)
	await world.go_to_region("curry_store", "door")
	await _frames(3)
	check(world.region.get_node_or_null("SunShadows") == null, "no sun shadows indoors")
	var sun := world.get_node_or_null("SunLight") as SunLight
	var lantern := world.player.get_node_or_null("Lantern") as NightLight
	check(lantern != null and lantern.energy < 0.05, "the lantern stays out indoors")
	var room := world.get_node("RoomLight") as RoomLight
	var stove: NightLight = null
	for node in world.region.find_children("NightLight", "PointLight2D", true, false):
		stove = node as NightLight
	check(stove != null, "the store's stove has a real light")
	if not LitSprites.active():
		check(sun != null and not sun.enabled and not room.visible, "on Low the room stays lit as painted")
		GameClock.minutes = 12 * 60
		return
	check(sun != null and sun.enabled, "daylight comes in through the windows")
	check(Vector2.DOWN.rotated(sun.rotation).y > 0.9, "...from the back of the room")
	check(not room.visible and RoomLight.level < 0.01, "the room isn't dimmed by day")
	set_date(SUMMER, 14, 23)
	await _frames(3)
	check(not sun.enabled, "no window light at night")
	check(room.visible and RoomLight.level > 0.9, "the room dims at night (%.2f)" % RoomLight.level)
	# With RadianceGI on, the stove's light is split: gi_energy carries the
	# full glow and the direct PointLight2D is trimmed, so check the full glow.
	check(stove != null and stove.gi_energy > 0.5, "the stove lights the room at night (%.2f)" % (stove.gi_energy if stove else 0.0))
	check(lantern.energy < 0.05, "the lantern still stays out indoors at night")
	var room_glow := world.get_node("AirGlow") as AirGlow
	check(room_glow.glowing() and room_glow.get_node("GlowRect").visible, "the firelight glows indoors at night, drawn by the glow's own layer")
	await world.go_to_region("curry_village", "store_door")
	await _frames(3)
	check(not room.visible and RoomLight.level == 0.0, "back outside, the room's dimming is gone")
	set_date(SUMMER, 14, 12)


func test_room_windows() -> void:
	var rooms := RoomWindows.data()
	check(rooms.size() >= 20, "the rooms' windows are mapped (%d rooms)" % rooms.size())
	var bad := []
	for id: String in rooms:
		var path: String = world.region_scene_path(id)
		if not ResourceLoader.exists(path):
			bad.append(id)
			continue
		var region := (load(path) as PackedScene).instantiate()
		var room := region.get_node_or_null("Room") as Sprite2D
		var size := room.texture.get_size() if room and room.texture else Vector2.ZERO
		for pane: Dictionary in rooms[id].panes:
			if not Rect2(Vector2.ZERO, size).encloses(Rect2(pane.x, pane.y, pane.w, pane.h)):
				bad.append("%s pane at %d,%d" % [id, pane.x, pane.y])
		if not region.indoors:
			bad.append(id + " is not indoors")
		region.free()
	check(bad.is_empty(), "every mapped window is in its room's picture %s" % [bad])
	set_date(SUMMER, 14, 12)
	var t := Sun.times()
	var clear := {"clouds": 0.0, "rain": 0.0, "snow": 0.0}
	var noon := RoomWindows.light_at(12.0, clear)
	check(noon.noon > 0.95 and noon.moon == 0.0, "at noon the room is as painted")
	var night := RoomWindows.light_at(23.0, clear)
	check(night.noon < 0.01 and night.golden < 0.01, "no sun on the floor at night")
	check(night.night > 0.9 and night.stained.v < noon.stained.v * 0.6, "stained glass goes dark")
	check(night.moon > 0.5, "a full moon shines in on a clear night")
	check(RoomWindows.light_at(23.0, {"clouds": 1.0, "rain": 0.8, "snow": 0.0}).moon == 0.0, "...but not through rain")
	var evening := RoomWindows.light_at(t.y - 0.4, clear)
	var morning := RoomWindows.light_at(t.x + 0.4, clear)
	check(evening.golden > 0.4 and evening.noon < 0.6, "the low evening sun takes over from the noon light")
	check(evening.sun_lean > 0.5 and morning.sun_lean < -0.5, "evening light leans east across the room, morning light west")
	check(evening.sun_reach > noon.sun_reach, "low sun reaches further across the floor")
	var cloudy := RoomWindows.light_at(12.0, {"clouds": 1.0, "rain": 1.0, "snow": 0.0})
	check(cloudy.noon < 0.2, "rain takes the sun off the floor")
	await world.go_to_region("curry_store", "door")
	await _frames(3)
	var windows := world.region.get_node_or_null("RoomWindows") as RoomWindows
	check(windows != null and windows.spec.panes.size() == 2, "the store's two windows follow the clock")
	check(windows != null and windows.z_index > (world.region.get_node("Room") as Sprite2D).z_index, "...drawn over the room's picture")
	var views: Array[VistaPicture] = windows._views if windows else [] as Array[VistaPicture]
	check(views.size() == 2 and views.all(func(v: VistaPicture) -> bool: return v.view_id == "window_curry"), "...and look out on the real view")
	if views.size() == 2:
		var pane: Dictionary = windows.spec.panes[0]
		check(views[0].position == Vector2(pane.x, pane.y) and views[0].size == Vector2(pane.w, pane.h), "...which fills the glass")
		var before: Vector2 = (views[0].material as ShaderMaterial).get_shader_parameter("origin")
		world.player.global_position.x += 200.0
		await _frames(2)
		var after: Vector2 = (views[0].material as ShaderMaterial).get_shader_parameter("origin")
		check(after.x > before.x and after.x - before.x <= RoomWindows.SWAY * 2.0 and after == after.round(), "...and slides behind the sashes as you walk (%s to %s)" % [before, after])
	await world.go_to_region("curry_village", "store_door")
	await _frames(3)
	check(world.region.get_node_or_null("RoomWindows") == null, "no room windows outdoors")


func _frames(n: int) -> void:
	for _i in n:
		await get_tree().process_frame
