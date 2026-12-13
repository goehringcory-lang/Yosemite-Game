extends Node
## Screenshots of a High Sierra Camp through its day (CampLife): guests up
## and at breakfast, off up the trail, lunch, the afternoon's arrivals,
## dinner out front of the dining tent, the evening fire and games, the
## crew's own fire out of camp late at night. Needs a window:
##   SHOT_DIR=/tmp/shots xvfb-run -a godot --path . res://tools/shots/camp_life_shot.tscn
## SHOT_CAMP picks the camp (default glen_aulin); SHOT_ONLY=a,b only those
## shots (the off-season ones, OFF_SEASON, only by name, with SHOT_SEASON);
## BEFORE=1 leaves CampLife out (for "before" pictures).
## FILM=<shot> runs the clock on that shot for SHOT_SECONDS (for
## --write-movie), FILM_PACE times as fast; FILM_TOSS=<s> tosses a wax box on
## the crew's fire that many seconds in.

## name -> [time, place to look at (CampLife place), zoom]
const SHOTS := {
	"breakfast": ["7:05", "dining", 1.0],
	"morning": ["6:40", "dining", 1.0],
	"leaving": ["8:40", "tent", 1.0],
	"lunch": ["12:20", "lunch", 1.0],
	"arrivals": ["15:00", "tent", 1.0],
	"dinner": ["17:50", "dining", 1.0],
	"supper_bell": ["17:12", "dining", 1.0],
	"evening": ["20:15", "fire", 1.0],
	"games": ["20:15", "games", 1.0],
	"crew_fire": ["22:30", "crew_fire", 1.0],
	# out of season (SHOT_SEASON=2 SHOT_DAY=12, or SHOT_SEASON=1 SHOT_DAY=3)
	"bp_morning": ["6:50", "bp", 1.0],
	"bp_lunch": ["11:40", "scenic", 1.0],
	"bp_afternoon": ["16:50", "bp", 1.0],
	"bp_evening": ["19:30", "bp", 1.0],
	"closing": ["10:00", "tent", 1.0],
}
const OFF_SEASON := ["bp_morning", "bp_lunch", "bp_afternoon", "bp_evening", "closing"]

func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _set_time(day: int, minutes: int) -> void:
	GameClock.day = day
	GameClock.minutes = minutes
	GameClock._elapsed = 0.0
	GameClock.time_changed.emit(GameClock.hour, GameClock.minute)


func _snap(path: String, frames := 40) -> void:
	for i in frames:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(path)


func _ready() -> void:
	SaveManager.save_path = "user://camp_life_shot_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	if _env("BEFORE", "0") == "1":
		CampLife.enabled = false
	var camp := _env("SHOT_CAMP", "glen_aulin")
	var day := int(_env("SHOT_DAY", "20"))
	var only := _env("SHOT_ONLY", "").split(",", false)
	var film := _env("FILM", "")
	var dir := _env("SHOT_DIR", "user://")
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	GameClock.season = int(_env("SHOT_SEASON", str(GameClock.Season.SUMMER)))
	_set_time(day, 9 * 60)
	await world.go_to_region(HighSierraCamps.region_of(camp), HighSierraCamps.marker(camp, "camp"))
	GameClock.paused = film == ""
	for cl in world.find_children("*", "CanvasLayer", true, false):
		if cl.layer > 0 and cl.name != "Fade":
			cl.visible = false
	var player: Player = world.player
	player.can_act = false
	for shot: String in SHOTS:
		if film != "" and shot != film:
			continue
		if film == "" and ((shot in ["morning", "supper_bell"] or shot in OFF_SEASON) and only.is_empty() or not only.is_empty() and shot not in only):
			continue
		var info: Array = SHOTS[shot]
		_set_time(day, CampLife._minutes(info[0]))
		for i in 20:
			await get_tree().physics_frame
		var field: CampLife = null
		for child in world.get_children():
			if child is CampLife:
				field = child
		var region: Region = world.region
		var places := CampLife.Places.new(region, camp)
		var at := places._spot(info[1], 0, 1, 1)
		if at == Vector2.INF:
			at = region.to_local(region.get_spawn(HighSierraCamps.marker(camp, "camp")).global_position)
		player.global_position = region.to_global(at + Vector2(0, 70))
		player.facing = Vector2i.UP
		player.visible = false
		var cam: Camera2D = world._camera()
		cam.reset_smoothing()
		var zoom := float(_env("ZOOM", "0"))
		if zoom > 0.0:
			cam.zoom = Vector2(zoom, zoom)
			player.global_position = region.to_global(at + Vector2(0, 10))
			cam.reset_smoothing()
		if field:
			field.refresh()
		if film != "":
			# FILM_PACE: the clock this many times its usual pace
			GameClock.seconds_per_tick = 7.0 / float(_env("FILM_PACE", "1"))
			var toss := float(_env("FILM_TOSS", "-1"))
			var seconds := float(_env("SHOT_SECONDS", "8"))
			if toss >= 0.0:
				await get_tree().create_timer(toss).timeout
				var ring := region.entities.get_node_or_null("CrewFireRing")
				var fire := ring.get_node_or_null("WaxBoxFire") as WaxBoxFire if ring else null
				if fire:
					fire.toss()
				seconds -= toss
			await get_tree().create_timer(seconds).timeout
			break
		await _snap("%s/camp_life_%s_%s%s.png" % [dir, camp, shot, "_before" if not CampLife.enabled else ""])
		print("shot ", shot, " people ", field.people.size() if field else -1)
	SaveManager.delete_save()
	get_tree().quit()
