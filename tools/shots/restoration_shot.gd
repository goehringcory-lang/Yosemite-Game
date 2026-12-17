extends Node
## Renders a restoration site (Restoration) at each of its stages, for
## before-and-after pictures: the region with its story overlay, the site's
## patch and photo point, and its work spots, without the player or the
## day/night tint. Needs a window.
## Environment:
##   SHOT_SITE   site id (default cathedral_meadow)
##   SHOT_RECT   "x,y,w,h" of the region to shoot (default the site's rect, padded)
##   SHOT_SCALE  pixel scale of the saved pictures (default 2)
##   SHOT_DIR    folder for the PNGs (default user://)
## Writes <site>_<n>_<stage>.png for: damaged (as found), todo (the work
## asked for), worked, wetting, sedges, wildflowers, thriving, and thriving
## the summer after (thriving_next_summer).
## Run: xvfb-run godot --path . res://tools/shots/restoration_shot.tscn

## The date each picture is taken on, [season, day, year], with the work
## finished on Summer 20 of year 2; each falls inside its stage, with the
## high country's snow gone.
const WORK_DONE := [GameClock.Season.SUMMER, 20, 2]
const SHOTS := [
	["damaged", GameClock.Season.SUMMER, 24, 2],
	["todo", GameClock.Season.SUMMER, 24, 2],
	["worked", GameClock.Season.SUMMER, 24, 2],
	["wetting", GameClock.Season.FALL, 8, 2],
	["sedges", GameClock.Season.SUMMER, 21, 3],
	["wildflowers", GameClock.Season.SUMMER, 26, 3],
	["thriving", GameClock.Season.FALL, 8, 3],
	["thriving_next_summer", GameClock.Season.SUMMER, 26, 4],
]


func _ready() -> void:
	var dir := OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	var site_id := OS.get_environment("SHOT_SITE") if OS.get_environment("SHOT_SITE") != "" else "cathedral_meadow"
	var scale := int(OS.get_environment("SHOT_SCALE")) if OS.get_environment("SHOT_SCALE") != "" else 2
	Settings.tips = false
	var site := Restoration.get_site(site_id)
	var rect: Rect2 = site.rect.grow(60)
	if OS.get_environment("SHOT_RECT") != "":
		var r := OS.get_environment("SHOT_RECT").split(",")
		rect = Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))
	NewGame.reset()
	GameClock.paused = true
	var viewport := SubViewport.new()
	viewport.size = Vector2i(rect.size)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	var region: Region = load("res://scenes/regions/%s.tscn" % site.region).instantiate()
	viewport.add_child(region)
	StoryContent.attach(region)
	var camera := Camera2D.new()
	camera.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	camera.position = rect.position
	viewport.add_child(camera)
	var n := 0
	for shot: Array in SHOTS:
		var stage: String = shot[0]
		GameClock.season = shot[1]
		GameClock.day = shot[2]
		GameClock.year = shot[3]
		GameClock.minutes = 11 * 60
		if stage == "todo":
			# every task of the site asked for, nothing done yet
			for task: String in site.tasks:
				for quest: QuestData in QuestLog.QUESTS:
					for i in quest.steps.size():
						if quest.steps[i].get("task") == task:
							QuestLog.active[quest.id] = i
			QuestLog.changed.emit()
		elif stage != "damaged" and not Restoration.finished.has(site_id):
			for task: String in site.tasks:
				for spot: Dictionary in Stewardship.spots_for(task):
					Stewardship.done[spot.id] = {"season": WORK_DONE[0], "year": WORK_DONE[2]}
			Restoration.finished[site_id] = Restoration.day_index(WORK_DONE[1], WORK_DONE[0], WORK_DONE[2])
			QuestLog.active.clear()
			Stewardship.changed.emit()
		Restoration.changed.emit()
		for i in 10:
			await get_tree().process_frame
		var image := viewport.get_texture().get_image()
		if scale > 1:
			image.resize(image.get_width() * scale, image.get_height() * scale, Image.INTERPOLATE_NEAREST)
		var path := "%s/%s_%d_%s.png" % [dir, site_id, n, stage]
		image.save_png(path)
		print("%s: %s %d, year %d, stage %s, snow %.2f -> %s" % [stage, GameClock.SEASON_NAMES[GameClock.season], GameClock.day,
			GameClock.year, Restoration.stage_id(site_id), Seasons.snow_cover(-1, -1, -1, site.region, region.hub_id), path])
		n += 1
	get_tree().quit()
