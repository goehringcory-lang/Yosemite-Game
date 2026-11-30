extends Node
## Headless test of the storm look (Storm): a fair day has none; rain and
## snow darken the light, snow less than rain; the grade (Atmosphere) and the
## air (ValleyAir) take it up in the world; rain puts rings on the water and
## the overcast takes the clouds out of it (WaterSurface); the water turns
## gold by the sun, not the clock; lightning comes only with a thunderstorm
## and is one soft flicker; steam rises after a high-country shower; and the
## water's screen copy is in screen pixels.
## Run: godot --headless --path . res://tests/storm_test.tscn
## Exit code is the number of failed checks. Uses its own settings and save.

const TEST_PATH := "user://storm_test.cfg"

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
	SaveManager.save_path = "user://storm_test_save.json"
	SaveManager.delete_save()
	world = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	GameClock.paused = true
	GameClock.year = 1
	GameClock.season = GameClock.Season.SPRING
	GameClock.day = 20
	GameClock.minutes = 12 * 60
	test_strike()
	await test_levels()
	await test_world()
	await test_water()
	await test_steam()
	world.queue_free()
	Weather._today_key = ""
	Climate.arrive("", "")
	SaveManager.delete_save()
	Settings.reset_defaults()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


## Makes today's weather [param w] in the Valley, whatever the date rolled.
func _force(w: Dictionary) -> void:
	Weather.park_today()
	Weather._today = w


func _num(v: Variant) -> float:
	return float(v) if v != null else 0.0


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _atmosphere() -> Node:
	return world.get_node("Atmosphere")


func _air() -> ValleyAir:
	return world.get_node("ValleyAir")


func _water() -> WaterSurface:
	for node in world.get_children():
		if node is WaterSurface:
			return node
	return null


func test_strike() -> void:
	var atmosphere := load("res://scripts/world/atmosphere.gd") as GDScript
	var peak := 0.0
	var rises := 0
	var last := 0.0
	var going_up := false
	for i in 141:
		var v: float = atmosphere.strike_light(i * 0.005)
		peak = maxf(peak, v)
		if v > last + 0.0001 and not going_up:
			going_up = true
			rises += 1
		elif v < last - 0.0001:
			going_up = false
		last = v
	check(is_equal_approx(peak, 1.0), "a lightning stroke reaches full light")
	check(rises == 2, "in two pulses and no more (%d)" % rises)
	check(atmosphere.strike_light(0.0) == 0.0 and atmosphere.strike_light(atmosphere.STRIKE_SECONDS) == 0.0, "from dark and back to dark")
	check(atmosphere.STRIKE_GAP.x >= 3.0 and atmosphere.STRIKE_LIGHT <= 0.75, "strokes are seconds apart and never full white")


func test_levels() -> void:
	world._enter_region("el_capitan_meadow", "arrival")
	await _frames(3)
	_force({"snow": 0.0, "rain": 0.0, "clouds": 0.3})
	check(Storm.dark() == 0.0 and Storm.murk() == 0.0 and not Storm.electric(), "a fair day has no storm in it")
	_force({"snow": 0.0, "rain": 0.5, "clouds": 1.0})
	var light_rain := Storm.dark()
	check(light_rain > 0.5, "any rain reads as a rainy day (%.2f)" % light_rain)
	check(not Storm.electric(), "ordinary rain throws no lightning")
	_force({"snow": 0.0, "rain": 0.95, "clouds": 1.0})
	check(Storm.dark() > light_rain and Storm.electric(), "a downpour is darker and thunders")
	check(Storm.snowy() == 0.0, "and is not a snowstorm")
	GameClock.season = GameClock.Season.WINTER
	_force({"snow": 0.95, "rain": 0.0, "clouds": 1.0})
	check(Storm.snowy() == 1.0 and Storm.rain() == 0.0, "snow is a snowstorm")
	check(Storm.dark() > 0.3 and Storm.dark() < 0.8, "paler than the rain (%.2f)" % Storm.dark())
	check(not Storm.electric(), "with no lightning")
	GameClock.season = GameClock.Season.SPRING


func test_world() -> void:
	var atmosphere := _atmosphere()
	var mat: ShaderMaterial = atmosphere._mat
	_force({"snow": 0.0, "rain": 0.0, "clouds": 0.3})
	atmosphere._storm = -1.0
	_air()._murk = -1.0
	await _frames(3)
	check(is_zero_approx(_num(mat.get_shader_parameter("storm"))), "fair weather leaves the grade alone")
	check(is_zero_approx(_num(_air()._mat.get_shader_parameter("veil"))) or not _air().visible, "and the air clear")
	_force({"snow": 0.0, "rain": 0.8, "clouds": 1.0})
	atmosphere._storm = -1.0
	_air()._murk = -1.0
	for i in 3:
		_force({"snow": 0.0, "rain": 0.8, "clouds": 1.0})
		await get_tree().process_frame
	check(_num(mat.get_shader_parameter("storm")) > 0.6, "rain turns the light grey")
	check(is_zero_approx(_num(mat.get_shader_parameter("snowy"))), "as rain, not snow")
	check(_air().visible and _num(_air()._mat.get_shader_parameter("veil")) > 0.6, "sheets of rain hang in the air")
	check(_num(_air()._mat.get_shader_parameter("mist")) > 0.15, "with low cloud on the ground")
	check(is_zero_approx(_num(mat.get_shader_parameter("flash"))), "and no lightning while the clock is stopped")
	# rain eases in after the first frame rather than switching
	_force({"snow": 0.0, "rain": 0.0, "clouds": 0.3})
	await get_tree().process_frame
	check(_num(mat.get_shader_parameter("storm")) > 0.3, "the grey lifts slowly when the rain stops")
	# indoors there is no storm light
	world._enter_region("yosemite_chapel", "door")
	await _frames(3)
	check(not atmosphere.visible, "indoors the storm light is off")
	world._enter_region("el_capitan_meadow", "arrival")
	await _frames(3)


func test_water() -> void:
	world._enter_region("mirror_lake", "arrival")
	world.player.global_position = (world.region as Node2D).to_global(Vector2(1200, 760))
	world._camera().reset_smoothing()
	var water := _water()
	var mat: ShaderMaterial = water._mat
	_force({"snow": 0.0, "rain": 0.0, "clouds": 0.5})
	GameClock.minutes = 12 * 60 + 10
	for i in 4:
		_force({"snow": 0.0, "rain": 0.0, "clouds": 0.5})
		await get_tree().process_frame
	check(water.visible, "the lake is in view")
	check(_num(mat.get_shader_parameter("cloud_amount")) > 0.3, "fair-weather clouds show in the lake")
	check(is_equal_approx(_num(mat.get_shader_parameter("cloud_cover")), 0.5), "as much of them as shade the ground")
	check(is_zero_approx(_num(mat.get_shader_parameter("rain"))), "with no rain rings")
	check(is_zero_approx(_num(mat.get_shader_parameter("moon"))), "and no moonlight at noon")
	# the copy the shader reads is in screen pixels: it lies within the
	# picture, and covers the lake wherever the camera stands
	var screen := Rect2(Vector2.ZERO, world.get_viewport().get_visible_rect().size * world.get_viewport().get_final_transform().get_scale()).grow(24.0)
	check(water._copy.rect.has_area() and screen.encloses(water._copy.rect), "the water's screen copy is in screen pixels (%s in %s)" % [water._copy.rect, screen])
	var xf: Transform2D = world.get_viewport().get_final_transform() * world.get_viewport().get_canvas_transform()
	var lake_on_screen := xf * Rect2((world.region as Node2D).to_global(Vector2(1000, 720)), Vector2(300, 100))
	check(water._copy.rect.encloses(lake_on_screen.intersection(screen)), "and covers the lake under the camera")
	# rain
	GameClock.minutes = 12 * 60 + 20
	for i in 4:
		_force({"snow": 0.0, "rain": 0.8, "clouds": 1.0})
		await get_tree().process_frame
	check(_num(mat.get_shader_parameter("rain")) > 0.7, "rain rings the water")
	check(is_zero_approx(_num(mat.get_shader_parameter("cloud_amount"))), "and the overcast shows no separate clouds")
	# the water turns gold with the sun: winter's sunset is about 5 PM
	GameClock.season = GameClock.Season.WINTER
	GameClock.day = 14
	var sunset := Sun.times().y
	GameClock.minutes = int((sunset - 0.4) * 60.0)
	for i in 4:
		_force({"snow": 0.0, "rain": 0.0, "clouds": 0.3})
		await get_tree().process_frame
	var winter_glow := _num(mat.get_shader_parameter("glow"))
	check(winter_glow > 0.5, "winter water is gold before its early sunset (%.2f at %.1f h)" % [winter_glow, sunset - 0.4])
	GameClock.season = GameClock.Season.SUMMER
	GameClock.minutes = int((sunset - 0.4) * 60.0)
	for i in 4:
		_force({"snow": 0.0, "rain": 0.0, "clouds": 0.3})
		await get_tree().process_frame
	check(_num(mat.get_shader_parameter("glow")) < 0.2, "and summer water is still blue at that hour")
	# a full moon silvers the ripples, a new moon doesn't
	GameClock.day = GameClock.FULL_MOON_DAY
	GameClock.minutes = 23 * 60
	for i in 4:
		_force({"snow": 0.0, "rain": 0.0, "clouds": 0.1})
		await get_tree().process_frame
	check(_num(mat.get_shader_parameter("moon")) > 0.7, "a full moon lights the ripples")
	GameClock.day = posmod(GameClock.FULL_MOON_DAY + 14 - 1, 28) + 1
	GameClock.minutes = 23 * 60 + 10
	for i in 4:
		_force({"snow": 0.0, "rain": 0.0, "clouds": 0.1})
		await get_tree().process_frame
	check(_num(mat.get_shader_parameter("moon")) < 0.1, "a new moon doesn't")


func test_steam() -> void:
	GameClock.year = 2
	GameClock.season = GameClock.Season.SUMMER
	var found := false
	for d in range(1, 29):
		GameClock.day = d
		if HighCountry.storm_hour() > 0.0 and HighCountry.storm_hour() < 17.0 and Climate.shower_strength() >= 0.45 and Weather.park_today().rain == 0.0:
			found = true
			break
	check(found, "found a summer day with a wet afternoon storm")
	if not found:
		return
	var storm := HighCountry.storm_hour()
	GameClock.minutes = int((storm + 0.3) * 60.0)
	world._enter_region("tuolumne_meadows", "arrival")
	await _frames(3)
	check(Storm.rain() > 0.3 and Storm.electric(), "the high country's afternoon storm rains and thunders")
	check(ValleyAir.steam() == 0.0, "no steam while it rains")
	GameClock.minutes = int((storm + Climate.SHOWER_HOURS + 0.35) * 60.0)
	check(Storm.rain() == 0.0 and ValleyAir.steam() > 0.3, "when it has passed the wet ground steams (%.2f)" % ValleyAir.steam())
	GameClock.minutes = int((storm + Climate.SHOWER_WET + 0.2) * 60.0)
	check(ValleyAir.steam() == 0.0, "and the steam is gone when the ground has dried")
	world._enter_region("curry_village", "arrival")
	await _frames(3)
	GameClock.minutes = int((storm + Climate.SHOWER_HOURS + 0.35) * 60.0)
	check(ValleyAir.steam() == 0.0 and Storm.rain() == 0.0, "none of it reaches the Valley floor")
