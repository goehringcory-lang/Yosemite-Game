extends Node
## Screenshots of the main cast keeping their days (Routines): noon at
## Degnan's, the evening fire at Camp 4, Galen Clark and James Lamon at the
## homestead fire, and a rainy evening with the fire left empty. Needs a
## window (not --headless):
##   SHOT_DIR=/tmp/shots xvfb-run -a godot --path . res://tools/shots/routines_shot.tscn
## Writes routines_<name>.png.

var world: Node


func _snap(dir: String, shot_name: String, frames := 30) -> void:
	for i in frames:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("%s/routines_%s.png" % [dir, shot_name])


## Everyone in the region at the stop the hour has them at, as if the day
## had gone by.
func _settle() -> void:
	for node in world.region.find_children("*", "NPC", true, false):
		var npc := node as NPC
		if npc._stops.is_empty() or npc.character == null:
			continue
		if npc._routine_region != "":
			npc._pick_day()
		npc._stop = npc.stop_index(GameClock.minutes)
		var at: Variant = npc._spot_position(npc._stops[npc._stop][1])
		if at == null:
			continue
		npc.global_position = at
		npc._home = at
		npc._target = at
		npc._route = PackedVector2Array()
		npc._checked_minutes = GameClock.minutes
		npc._routine_check = 0.5


func _at(region_id: String, spot: String, season: int, day: int, minutes: int, nudge := Vector2.ZERO) -> void:
	GameClock.season = season
	GameClock.day = day
	GameClock.minutes = minutes
	await world.go_to_region(region_id, spot)
	GameClock.paused = true
	GameClock.season = season
	GameClock.day = day
	GameClock.minutes = minutes
	GameClock.time_changed.emit(minutes / 60, minutes % 60)
	await get_tree().process_frame
	_settle()
	world.player.global_position = world.region.get_spawn(spot).global_position + nudge
	world._camera().reset_smoothing()


## A day of [param season] with the weather [param test] wants, from day 2.
func _day(season: int, test: Callable) -> int:
	for day in range(2, 29):
		GameClock.season = season
		GameClock.day = day
		if Festivals.today().is_empty() and test.call(Weather.on_day(GameClock.year, season, day)):
			return day
	return 2


func _ready() -> void:
	SaveManager.save_path = "user://routines_shot_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	world = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	var dir := OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	var dry := func(w: Dictionary) -> bool: return float(w.rain) == 0.0 and float(w.snow) == 0.0
	var wet := func(w: Dictionary) -> bool: return float(w.rain) > 0.5
	var summer := _day(GameClock.Season.SUMMER, dry)
	await _at("yosemite_village", "degnans_bakery", GameClock.Season.SUMMER, summer, 12 * 60 + 20, Vector2(0, 90))
	await _snap(dir, "noon_meal")
	await _at("yosemite_village", "camp_4_fire", GameClock.Season.SUMMER, summer, 20 * 60 + 15, Vector2(0, 70))
	await _snap(dir, "camp4_fire")
	await _at("lamon_homestead", "galen_fire", GameClock.Season.SUMMER, summer, 19 * 60 + 30, Vector2(0, 60))
	await _snap(dir, "homestead_fire")
	var rainy := _day(GameClock.Season.SPRING, wet)
	await _at("yosemite_village", "camp_4_fire", GameClock.Season.SPRING, rainy, 20 * 60 + 15, Vector2(0, 70))
	await _snap(dir, "camp4_rain")
	await _at("yosemite_village", "bests_studio", GameClock.Season.SPRING, rainy, 19 * 60, Vector2(0, 80))
	await _snap(dir, "studio_rain")
	SaveManager.delete_save()
	get_tree().quit()
