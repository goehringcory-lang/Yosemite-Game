extends Node
## Headless test of the seasons you can see: snow building up on the ground
## and on rooftops through the winter and melting in spring, boot prints in
## the snow, waterfalls that shrink through the summer and run dry in fall,
## Yosemite Creek and Mirror Lake drying with them, and Horsetail Fall's
## February firefall on El Capitan.
## Run: godot --headless --path . res://tests/seasons_test.tscn
## Exit code is the number of failed checks. Uses its own save file.

const SeasonalDressing = preload("res://scripts/world/seasonal_dressing.gd")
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
	SaveManager.save_path = "user://seasons_test_save.json"
	SaveManager.delete_save()
	GameClock.year = 2
	test_snow_cover()
	test_flow()
	test_lake_ice()
	test_looks_follow_snow()
	test_rock_under_snow()
	test_seasons_turn_slowly()
	test_storms_come_and_go()
	world = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child(world)
	await get_tree().process_frame
	GameClock.paused = true
	await test_snow_in_the_village()
	await test_prints()
	await test_falls()
	await test_new_falls()
	await test_mirror_lake()
	await test_horsetail()
	await test_rainbow_and_water()
	await test_running_river()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


## The evergreens hold snow and the flowers lie under it by the snow on
## the ground, not by the calendar.
func test_looks_follow_snow() -> void:
	var fir_snow: Texture2D = SeasonalDressing._look_for("tree_red_fir_a")[3]
	var fir: Texture2D = load(SeasonalDressing.SPRITE_DIR + "tree_red_fir_a.png")
	check(SeasonalDressing.kind_of("tree_red_fir_a") == SeasonalDressing.Kind.EVERGREEN and SeasonalDressing.kind_of("tree_black_oak_a") == SeasonalDressing.Kind.DECIDUOUS
			and SeasonalDressing.kind_of("plant_lupine") == SeasonalDressing.Kind.FLOWER, "firs are evergreen, oaks turn, lupine is a flower")
	check(SeasonalDressing.pick("tree_red_fir_a", SPRING, 1.0) == fir_snow, "a fir under deep spring snow holds snow")
	check(SeasonalDressing.pick("tree_red_fir_a", WINTER, 0.0) == fir, "a fir in a winter with no snow yet stands green")
	check(SeasonalDressing.pick("tree_red_fir_a", SUMMER, 0.0) == fir, "and in summer")
	check(SeasonalDressing.pick("plant_lupine", SPRING, 1.0) == null and SeasonalDressing.pick("plant_lupine", SPRING, 0.0) != null,
			"lupine waits under deep snow and blooms once it's gone")
	for i in 4:
		var tub := "%s%d.png" % [SeasonalDressing.TUBS, i]
		check(SeasonalDressing.tub_art(tub, SUMMER, 0.0) == load(tub) and SeasonalDressing.tub_art(tub, FALL, 0.0) != load(tub), "flower barrel %d blooms in summer and turns in fall" % i)
		check(SeasonalDressing.tub_art(tub, WINTER, 0.0) == SeasonalDressing.tub_art(tub, SPRING, 0.3) and SeasonalDressing.tub_art(tub, SPRING, 0.3) != load(tub),
				"and is cut back in winter and under late snow")
	check(SeasonalDressing.pick("tree_black_oak_a", SPRING, 1.0) == SeasonalDressing._look_for("tree_black_oak_a")[3], "an oak stays bare under late snow")
	set_date(SUMMER, 10)
	check(SeasonalDressing.snow_on_branches(0.3, "may_lake", "") == 0.0 and SeasonalDressing.snow_on_branches(1.0, "may_lake", "") > 0.9,
			"old summer drifts don't load the trees, a deep snowpack still does")


## The cliffs, peaks and domes: bare, with patches of snow left while it
## melts, and deep in it, by the snow lying on their map.
func test_rock_under_snow() -> void:
	var rocks: Array = SeamBackdrop.wall_skies().keys()
	rocks.erase("res://assets/sprites/valley/el_portal_wall.png")  # it never snows there
	for id: String in LandmarkFraming.PEAKS:
		rocks.append("res://assets/sprites/%s.png" % id)
	var over_tunnel := "res://assets/sprites/valley/hetch_hetchy_tunnel_roof.png"
	rocks.append(over_tunnel)
	var wrong := []
	for path: String in rocks:
		var size := (load(path) as Texture2D).get_size()
		var thaw := SeasonalDressing.snowed(path, 0.8, 0.6)
		var deep := SeasonalDressing.snowed(path, 1.0, 1.0)
		var good := SeasonalDressing.snowed(path, 0.0, 0.0) == path and thaw.ends_with("_thaw.png") and deep.ends_with("_snow.png")
		for look: String in [thaw, deep]:
			good = good and SeamBackdrop.bare_path(look) == path and (load(look) as Texture2D).get_size() == size \
					and LitSprites.normal_for(look) != null and LitSprites.normal_for(look) == LitSprites.normal_for(path)
		if not good:
			wrong.append(path.get_file())
	check(wrong.is_empty(), "%d walls and peaks have a thawing and a snowy picture of the same rock, lit the same way %s" % [rocks.size(), wrong])
	# the rock over the Wapama tunnel is the foot of what the wall behind it shows
	set_date(SUMMER, 28)
	var tunnel: Node = load("res://scenes/story/dressing/hetch_hetchy.tscn").instantiate()
	add_child(tunnel)
	var foot: TunnelRoof = tunnel.get_node("WapamaTunnelRoof")
	check(foot.texture.resource_path == over_tunnel, "the rock over the Wapama tunnel is bare in summer")
	set_date(WINTER, 28)
	foot._dress()
	check(foot.texture.resource_path.ends_with("tunnel_roof_snow.png"), "and deep in snow in winter, like the wall it goes on from")
	tunnel.queue_free()
	# below the north rim it is the Valley floor's snow you see
	var drop := "res://assets/sprites/north_rim/eagle_peak_drop.png"
	set_date(SPRING, 14)
	check(Seasons.snow_cover(-1, -1, -1, "eagle_peak") > SeasonalDressing.ROOF_SNOW and SeasonalDressing.snowed(drop, 0.9, 0.9) == drop, "in spring the drop below Eagle Peak is bare, whatever lies on the rim")
	set_date(WINTER, 28)
	check(SeasonalDressing.snowed(drop, 0.9, 0.9).ends_with("eagle_peak_drop_snow.png"), "in a snowy winter it is white too")
	var tioga := "res://scenes/regions/tioga_pass.tscn"
	for date: Array in [[WINTER, 20, "mount_dana_snow.png"], [SUMMER, 3, "mount_dana_thaw.png"]]:
		set_date(date[0], date[1])
		check(SeasonalDressing.snows_for_scene(tioga, "tioga_pass").any(func(path: String) -> bool: return path.ends_with(date[2])),
				"%s is loaded ahead with its area" % date[2])
	set_date(SUMMER, 28)
	check(SeasonalDressing.snows_for_scene(tioga, "tioga_pass").is_empty(), "and nothing is once it has melted")


## A season comes in over its last week: a few trees turn early, the rest
## follow, and the ground's grade eases with no step at the new season.
func test_seasons_turn_slowly() -> void:
	set_date(SUMMER, 14)
	var turned := 0
	for i in 100:
		if SeasonalDressing.season_for(i / 100.0) == FALL:
			turned += 1
	check(turned == 0, "mid-summer nothing has turned")
	set_date(SUMMER, 25)
	turned = 0
	for i in 100:
		if SeasonalDressing.season_for(i / 100.0) == FALL:
			turned += 1
	check(turned > 20 and turned < 80, "by summer day 25 some trees have turned (%d of 100)" % turned)
	set_date(SUMMER, 28, 25, 59)
	var late: Dictionary = SeasonalDressing.ground_look()
	set_date(FALL, 1, 6)
	var first: Dictionary = SeasonalDressing.ground_look()
	check(absf(float(late.amount) - float(first.amount)) < 0.03, "the ground's grade doesn't jump on the first of fall (%.2f, %.2f)" % [late.amount, first.amount])
	set_date(SUMMER, 10)


## A storm moves in the morning after a dry day and clears through the
## afternoon before one; a stormy run of days rains through.
func test_storms_come_and_go() -> void:
	var found := false
	for day in range(2, GameClock.DAYS_PER_SEASON):
		var w := Weather.on_day(GameClock.year, SPRING, day)
		var y := Weather.on_day(GameClock.year, SPRING, day - 1)
		var t := Weather.on_day(GameClock.year, SPRING, day + 1)
		if w.rain > 0.0 and y.rain <= 0.0 and t.rain <= 0.0:
			found = true
			set_date(SPRING, day, 12)
			var noon := Weather.storm_shape()
			var dawn := Weather.storm_shape(4.0)
			var night := Weather.storm_shape(22.0)
			check(noon > 0.99 and dawn == 0.0 and night == 0.0, "spring day %d: dry before dawn, raining at noon, clear by night" % day)
			check(Weather.clouds_now() > 0.99, "and the sky is overcast while it rains")
			set_date(SPRING, day, 23)
			check(Weather.clouds_now() < 0.6 and Weather.rain_now() == 0.0, "and broken up after it clears")
			break
	check(found, "a lone rainy spring day to look at")
	set_date(SUMMER, 10)


func test_snow_cover() -> void:
	for season in [SPRING, SUMMER, FALL]:
		check(Seasons.snow_cover(2, season, 20) == 0.0, "no snow on the ground on day 20 of %s" % GameClock.SEASON_NAMES[season])
	var early := Seasons.snow_cover(2, WINTER, 2)
	var late := Seasons.snow_cover(2, WINTER, 26)
	check(late > early and late >= 0.5, "the snow builds up over the winter (%.2f on day 2, %.2f on day 26)" % [early, late])
	var any_snow := false
	for d in range(1, 29):
		var cover := Seasons.snow_cover(2, WINTER, d)
		if cover < 0.0 or cover > 1.0:
			check(false, "snow cover stays between 0 and 1 (winter %d)" % d)
		if Weather.on_day(2, WINTER, d).snow > 0.0:
			any_snow = true
			if d > 1:
				check(cover > Seasons.snow_cover(2, WINTER, d - 1) or cover == 1.0, "a snowy day adds to the snow (winter %d)" % d)
	check(any_snow, "it snows some days in winter")
	var thaw := Seasons.snow_cover(3, SPRING, 1)
	check(thaw > 0.0 and thaw < Seasons.snow_cover(2, WINTER, 28), "the winter's snow is melting on the first day of spring")
	check(Seasons.snow_cover(3, SPRING, 10) == 0.0, "and it's gone by day 10")
	check(Seasons.snow_cover(1, SPRING, 1) == 0.0, "a new game starts with no snow")
	check(Seasons.snow_cover(2, WINTER, 9) == Seasons.snow_cover(2, WINTER, 9), "the same date gives the same snow")


func test_flow() -> void:
	check(Seasons.waterfall_flow("yosemite", SPRING, 28) == 1.0, "Yosemite Falls roars at the end of spring")
	check(Seasons.waterfall_flow("yosemite", SUMMER, 14) < Seasons.waterfall_flow("yosemite", SUMMER, 1), "and shrinks through the summer")
	check(Seasons.waterfall_flow("yosemite", SUMMER, 28) == 0.0, "it's dry by the end of summer (September)")
	check(Seasons.waterfall_flow("yosemite", FALL, 10) == 0.0, "and through most of fall")
	check(Seasons.waterfall_flow("yosemite", FALL, 28) > 0.0, "until the first storms of November")
	check(Seasons.waterfall_flow("yosemite", WINTER, 10) > 0.3, "it runs again in winter")
	check(Seasons.waterfall_flow("ephemeral", SUMMER, 20) == 0.0 and Seasons.waterfall_flow("yosemite", SUMMER, 20) > 0.0, "the small falls off the rim dry up weeks before Yosemite Falls")
	for season in 4:
		for d in [1, 14, 28]:
			if Seasons.waterfall_flow("steady", season, d) <= 0.0:
				check(false, "Bridalveil never runs dry (%s %d)" % [GameClock.SEASON_NAMES[season], d])
	check(Seasons.waterfall_flow("steady", FALL, 10) < 0.3, "Bridalveil is thin in fall")
	check(Seasons.horsetail_running(WINTER, 3) and Seasons.horsetail_running(SPRING, 10), "Horsetail Fall runs in winter and early spring")
	check(not Seasons.horsetail_running(SPRING, 20) and not Seasons.horsetail_running(SUMMER, 10) and not Seasons.horsetail_running(FALL, 10), "and is dry the rest of the year")
	set_date(SPRING, 28)
	var roar := Sound.waterfall_level()
	set_date(FALL, 10)
	check(roar == 1.0 and Sound.waterfall_level() < 0.3, "the far-off falls are loud at the end of spring and quiet in fall")


func test_snow_in_the_village() -> void:
	set_date(WINTER, 26)
	world._enter_region("yosemite_village", "arrival")
	await get_tree().process_frame
	var region: Region = world.region
	var ground := region.get_node("GroundArt") as CanvasItem
	var snow: float = (ground.material as ShaderMaterial).get_shader_parameter("snow")
	check(is_equal_approx(snow, Seasons.snow_now()) and snow > 0.0, "the painted ground holds the winter's snow")
	var capped := _capped(region)
	check(capped.size() > 10, "roofs, cars and rocks take a snow cap (%d)" % capped.size())
	var names := capped.map(func(s: Sprite2D) -> String: return s.texture.resource_path.get_file())
	check(names.any(func(n: String) -> bool: return n.begins_with("car_")), "the parked cars hold snow")
	check(not names.any(func(n: String) -> bool: return n.begins_with("tree_") or n.contains("glow")), "trees (drawn with their own snow) and lit windows don't")
	set_date(SUMMER, 10)
	await get_tree().process_frame
	await get_tree().process_frame
	check((ground.material as ShaderMaterial).get_shader_parameter("snow") == 0.0, "no snow on the ground in summer")
	check(_capped(region).is_empty(), "and the snow caps come off")


## The sprites wearing the snow cap material.
func _capped(region: Region) -> Array:
	return region.find_children("*", "Sprite2D", true, false).filter(func(s: Sprite2D) -> bool:
		return s.material is ShaderMaterial and (s.material as ShaderMaterial).shader == preload("res://assets/shaders/snow_cap.gdshader"))


func test_prints() -> void:
	# Tracks in the snow are Footprints' (weather_fx_test); the feet kick up
	# powder where it lies.
	set_date(WINTER, 26)
	var steps: Footfall
	for child in world.player.get_children():
		if child is Footfall:
			steps = child
	check(steps != null, "the player has footfalls")
	if steps == null:
		return
	check(world.get_node_or_null("Footprints") != null, "World keeps the tracks in the snow")
	if Seasons.snow_cover() >= Footfall.PRINT_SNOW:
		check(steps._ground_color("step_dirt").b > 0.9, "steps in the snow kick up powder")



## Falls that used to be painted on the ground or started in the sky, the
## rivers' cascades, and winter's ice.
func test_new_falls() -> void:
	check(Seasons.fall_ice(WINTER, 14) == 1.0 and Seasons.fall_ice(SPRING, 12) == 0.0 and Seasons.fall_ice(SUMMER, 10) == 0.0, "ice hangs by the falls in winter only")
	GameClock.season = WINTER
	GameClock.day = 14
	check(Seasons.shore_ice("el_capitan_meadow") > 0.5, "and reaches out from the Merced's banks")
	GameClock.season = SPRING
	GameClock.day = 26
	world._enter_region("four_mile_trailhead", "arrival")
	await get_tree().process_frame
	await get_tree().process_frame
	var sentinel := _sprite("SentinelFall")
	check(sentinel != null and sentinel.material is ShaderMaterial and not (sentinel.material as ShaderMaterial).get_shader_parameter("dry"), "Sentinel Fall runs in spring")
	GameClock.season = SUMMER
	GameClock.day = 24
	await get_tree().process_frame
	await get_tree().process_frame
	check(sentinel != null and (sentinel.material as ShaderMaterial).get_shader_parameter("dry"), "and is dry by late summer")
	world._enter_region("hetch_hetchy", "arrival")
	await get_tree().process_frame
	await get_tree().process_frame
	var wapama := _sprite("WapamaFall")
	check(wapama != null and float((wapama.material as ShaderMaterial).get_shader_parameter("lip")) > 0.0, "Wapama Falls starts at the rim, not in the sky")
	world._enter_region("glen_aulin", "arrival")
	await get_tree().process_frame
	await get_tree().process_frame
	var cascade := _sprite("WhiteCascade")
	check(cascade != null and cascade.material is ShaderMaterial and (cascade.material as ShaderMaterial).shader == SeasonalFalls.CASCADE_SHADER, "the White Cascade's water runs")
	check(cascade != null and float((cascade.material as ShaderMaterial).get_shader_parameter("flow")) >= 0.3, "and never stops")


func test_falls() -> void:
	set_date(SPRING, 28)
	world._enter_region("yosemite_village", "arrival")
	await get_tree().process_frame
	var fall := _sprite("LowerYosemiteFall")
	var mist := _sprite("FallMist")
	check(fall != null and fall.material is ShaderMaterial, "Lower Yosemite Fall is dressed for its flow")
	if fall == null:
		return
	var mat := fall.material as ShaderMaterial
	check(mat.get_shader_parameter("flow") == 1.0 and not mat.get_shader_parameter("dry") and mist.visible, "full and misty at the end of spring")
	var ground := world.region.get_node("GroundArt").material as ShaderMaterial
	check(ground.get_shader_parameter("dry_amount") == 0.0, "the creek below runs full")
	set_date(SUMMER, 14)
	await get_tree().process_frame
	await get_tree().process_frame
	var mid: float = mat.get_shader_parameter("flow")
	check(mid > 0.0 and mid < 1.0, "thinner in midsummer (%.2f)" % mid)
	set_date(FALL, 10)
	await get_tree().process_frame
	await get_tree().process_frame
	check(mat.get_shader_parameter("dry") and not mist.visible and not fall.is_playing(), "a still, dry stain in fall")
	check(ground.get_shader_parameter("dry_amount") == 1.0, "and the creek bed is dry cobbles")
	var spray: AmbientFx
	for node in world.region.find_children("*", "CPUParticles2D", true, false):
		if node is AmbientFx and node.effect == "mist":
			spray = node
	check(spray != null and not spray.emitting, "no spray at the foot of a dry fall")
	var roar: SoundEmitter = spray.find_child("Sound_waterfall", false, false) if spray else null
	if roar:
		roar._refresh_level()
	check(roar != null and roar.target_volume() == 0.0, "and no roar")
	world._enter_region("bridalveil_fall", "arrival")
	await get_tree().process_frame
	var bridalveil := _sprite("BridalveilFall")
	check(bridalveil != null and not (bridalveil.material as ShaderMaterial).get_shader_parameter("dry"), "Bridalveil still runs in fall")
	set_date(SUMMER, 20)
	world._enter_region("curry_village", "arrival")
	await get_tree().process_frame
	var staircase := _sprite("StaircaseFalls")
	check(staircase != null and (staircase.material as ShaderMaterial).get_shader_parameter("dry"), "Staircase Falls is dry by late summer")


## The animated drawing called [param node_name] (a Place can share its name).
func _sprite(node_name: String) -> AnimatedSprite2D:
	var found: Array[Node] = world.region.find_children(node_name, "AnimatedSprite2D", true, false)
	return found[0] if not found.is_empty() else null


func test_mirror_lake() -> void:
	set_date(SPRING, 20)
	world._enter_region("mirror_lake", "arrival")
	await get_tree().process_frame
	var ground := world.region.get_node("GroundArt").material as ShaderMaterial
	check(ground.get_shader_parameter("dry_amount") == 0.0, "Mirror Lake is full in spring")
	var lake := Vector2(1200, 760)
	check(not SeasonalFalls.dried_up(world.region, lake), "there's water to fish in")
	set_date(FALL, 10)
	await get_tree().process_frame
	await get_tree().process_frame
	check(ground.get_shader_parameter("dry_amount") == 1.0 and ground.get_shader_parameter("dry_kind") == 1, "by fall it's a meadow")
	check(SeasonalFalls.dried_up(world.region, lake), "with nothing to fish in")


func test_horsetail() -> void:
	# A clear late-winter evening, and a snowy one.
	var clear := -1
	var snowy := -1
	for d in range(GameClock.HORSETAIL_DAYS.x, GameClock.HORSETAIL_DAYS.y + 1):
		var weather := Weather.on_day(GameClock.year, WINTER, d)
		if weather.snow == 0.0 and clear < 0:
			clear = d
		elif weather.snow > 0.0 and snowy < 0:
			snowy = d
	check(clear > 0, "there's a clear evening in late winter")
	set_date(WINTER, clear, 17, 30)
	check(GameClock.is_horsetail_time(), "Horsetail Fall is lit at 5:30 PM on a clear late-winter evening")
	set_date(WINTER, clear, 17, 0)
	check(not GameClock.is_horsetail_time(), "not before sunset")
	set_date(WINTER, clear, 18, 0)
	check(not GameClock.is_horsetail_time(), "and not after")
	if snowy > 0:
		set_date(WINTER, snowy, 17, 30)
		check(not GameClock.is_horsetail_time(), "not when it's snowing")
	set_date(WINTER, 5, 17, 30)
	check(not GameClock.is_horsetail_time(), "not in early winter")
	set_date(SUMMER, clear, 17, 30)
	check(not GameClock.is_horsetail_time(), "not in summer")
	set_date(WINTER, clear, 13)
	world._enter_region("el_capitan_meadow", "arrival")
	await get_tree().process_frame
	var fall := world.region.find_child("HorsetailFall", true, false) as HorsetailFall
	check(fall != null, "the El Capitan Meadow overlay places Horsetail Fall")
	if fall == null:
		return
	fall._process(0.0)
	check(fall.visible and fall.level == 0.0, "it runs (unlit) on a winter afternoon")
	set_date(WINTER, clear, 17, 20)
	world.hud.message_label.text = ""
	fall._process(0.1)
	check(world.hud.message_label.text == HorsetailFall.MESSAGE, "the sun finds the fall")
	fall._process(5.0)
	check(fall.level == 1.0, "and lights it up")
	set_date(WINTER, clear, 18, 0)
	fall._process(6.0)
	check(fall.level == 0.0, "then the light goes off it")
	set_date(SUMMER, 10, 17, 30)
	fall._process(0.0)
	check(not fall.visible, "nothing on the wall in summer")
	var sign := world.region.find_child("ElCapitanSign", true, false) as InfoSign
	check(sign != null and not sign.extra_active(), "the El Capitan sign reads as usual in summer")
	set_date(WINTER, 3, 12)
	check(sign != null and "Horsetail Fall" in sign.current_text(), "and tells you about Horsetail Fall in winter")


func test_rainbow_and_water() -> void:
	set_date(SPRING, 28, 16, 30)
	world._enter_region("bridalveil_fall", "arrival")
	await get_tree().process_frame
	await get_tree().process_frame
	var bows: Array[Node] = world.region.find_children("*", "FallSpray", true, false)
	check(not bows.is_empty(), "Bridalveil's spray gets droplets and a rainbow")
	if bows.is_empty():
		return
	var bow: FallSpray = bows[0]
	Weather.today()
	Weather._today = {"snow": 0.0, "rain": 0.0, "clouds": 0.2}
	check(bow.rainbow_time(), "a rainbow on a clear spring afternoon")
	GameClock.minutes = 10 * 60
	check(not bow.rainbow_time(), "not in the morning at Bridalveil")
	GameClock.minutes = 16 * 60 + 30
	Weather._today = {"snow": 0.0, "rain": 0.7, "clouds": 1.0}
	check(not bow.rainbow_time(), "not in the rain")
	Weather._today_key = ""
	var surface: WaterSurface
	for node in world.get_children():
		if node is WaterSurface:
			surface = node
	check(surface != null and surface.visible, "the water's surface is drawn outdoors")
	if surface:
		var ground := WaterSurface._find_ground(world.region)
		var grade := (ground.material as ShaderMaterial) if ground else null
		var shader: ShaderMaterial = surface.material
		check(grade != null and grade.get_shader_parameter("tint_amount") != null
				and is_equal_approx(float(shader.get_shader_parameter("season_amount")), float(grade.get_shader_parameter("tint_amount"))),
				"and it knows the season's grade on the ground, so it mirrors what stands on the bank and not the bank")
		check(shader.shader.code.contains("void light()"), "and no lamp or sun is added to it a second time")


## Tuolumne's river runs (WaterFlow): west through the meadow, quicker where
## the forks tumble in to meet, while the pond in the corner lies still.
func test_running_river() -> void:
	set_date(SUMMER, 10, 12)
	world._enter_region("tuolumne_meadows", "meadow")
	for i in 5:
		await get_tree().process_frame
	var surface: WaterSurface
	for node in world.get_children():
		if node is WaterSurface:
			surface = node
	check(surface != null and surface._flow != null, "the Tuolumne runs")
	if surface == null or surface._flow == null:
		return
	check(bool((surface.material as ShaderMaterial).get_shader_parameter("has_flow")), "and the water's surface knows it")
	var terrain := preload("res://scripts/world/terrain.gd")
	var flow: Image = (surface._flow.tex as Texture2D).get_image()
	var ground: TileMapLayer = world.region.get_ground()
	var river := 0
	var west := 0
	var still := 0
	var moving := 0
	for cell in ground.get_used_cells():
		if ground.get_cell_source_id(cell) != ForageSpawner.SOURCE_TERRAIN:
			continue
		var kind := ground.get_cell_atlas_coords(cell).y
		var on := cell.x >= 0 and cell.y >= 0 and cell.x < flow.get_width() and cell.y < flow.get_height()
		var way := flow.get_pixelv(cell) if on else Color(0.5, 0.5, 0.0, 0.0)
		if kind == terrain.RIVER:
			river += 1
			west += int(way.a > 0.9 and way.r < 0.5)
		elif kind == terrain.LAKE:
			still += int(way.a < 0.1)
			moving += int(way.a >= 0.1)
	check(river > 200 and west > river * 0.8, "it runs west through the meadow (%d of %d cells)" % [west, river])
	check(still > 10 and moving == 0, "its pond lies still (%d cells, %d moving)" % [still, moving])
	var forks := 0
	var quick := 0
	for stretch: Rect2i in WaterFlow.QUICK["tuolumne_meadows"]:
		for y in range(stretch.position.y, stretch.end.y):
			for x in range(stretch.position.x, stretch.end.x):
				var cell := Vector2i(x, y)
				if ground.get_cell_source_id(cell) == ForageSpawner.SOURCE_TERRAIN and ground.get_cell_atlas_coords(cell).y == terrain.RIVER:
					forks += 1
					quick += int(flow.get_pixelv(cell).b >= 0.79)
	check(forks > 20 and quick == forks, "and white water where the forks meet (%d of %d cells)" % [quick, forks])


## How much lake ice a view of the park shows in [param season], counting one
## texel in four, as vista_picture.gdshader tells it: still water that lies high.
func iced(view_id: String, season: int) -> int:
	var land := Image.load_from_file(ProjectSettings.globalize_path("%s%s/terrain.webp" % [VistaPicture.DIR, view_id]))
	var water := Image.load_from_file(ProjectSettings.globalize_path("%s%s/water.webp" % [VistaPicture.DIR, view_id]))
	var n := 0
	for y in range(0, land.get_height(), 2):
		for x in range(0, land.get_width(), 2):
			var at := land.get_pixel(x, y)
			if roundi(at.a8 / 32.0) - 1 == 3 and at.b > VistaPicture.ICE_LINE[season] and water.get_pixel(x, y).g > 0.9:
				n += 1
	return n


## Mountain lakes freeze over (Seasons.ice_cover): open in summer, locked
## and snowed over in deep winter, thawing late (later the higher the lake),
## and the Valley's pools and the running rivers never freeze.
func test_lake_ice() -> void:
	var may := Climate.elevation("may_lake", "")
	check(Seasons.ice_cover(SUMMER, 10, "may_lake", "") == 0.0, "May Lake is open water in summer")
	check(Seasons.ice_cover(3, 14, "may_lake", "") >= 0.9, "and frozen over in deep winter")
	var freezing := Seasons.ice_cover(2, 24, "may_lake", "")
	check(freezing > 0.0 and freezing < 0.9, "skinning over in late fall (%.2f)" % freezing)
	check(Seasons.ice_cover(0, 28, "may_lake", "") < Seasons.ice_cover(0, 2, "may_lake", ""), "and thawing through spring")
	check(Seasons.ice_cover(0, 20, "gaylor_lakes", "") > Seasons.ice_cover(0, 20, "merced_lake", ""), "the higher lake keeps its ice longer (%d ft)" % may)
	check(Seasons.ice_cover(3, 14, "yosemite_valley", "") == 0.0 and Seasons.ice_cover(3, 14, "mirror_lake", "") == 0.0, "the Valley floor never freezes")
	check(iced("cathedral_pass", 3) > 500 and iced("cathedral_pass", 1) == 0, "Cathedral Lake is ice in the winter view from the pass, and open in summer's")
	check(iced("hetch_hetchy", 3) == 0 and iced("vista_tunnel_view", 3) == 0, "while Hetch Hetchy and the Valley's river stay open in theirs")
