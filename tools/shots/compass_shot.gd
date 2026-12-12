extends Node
## Screenshots of the Compass across the top of the screen: walking through
## an area with a tracked pin, signposts, found places, "?" and landmarks on
## the strip; the pin behind you held at the strip's end; and the same spot
## with the Compass setting off (the old edge signs and tracker card).
## Needs a window (not --headless). Environment:
##   SHOT_DIR    folder for the PNGs (default user://)
##   SHOT_SCALE  integer upscale (default 2)
##   SHOT_ONLY   comma-separated shot names to take (default all)
## Run: SHOT_DIR=/tmp/shots godot --path . res://tools/shots/compass_shot.tscn

## [name, area, tracked area, heading (screen degrees: 0 east, 90 down),
## compass on, player nudge from the arrival spot]
const SHOTS := [
	["valley", "yosemite_village", "glacier_point", 0.0, true, Vector2(0, 0)],
	["valley_off", "yosemite_village", "glacier_point", 0.0, false, Vector2(0, 0)],
	["east", "curry_village", "half_dome", -90.0, true, Vector2(0, 0)],
	["behind", "tuolumne_meadows", "glen_aulin", 90.0, true, Vector2(0, 0)],
	["glacier", "glacier_point", "illilouette", 180.0, true, Vector2(0, 0)],
]

var _dir := "user://"
var _scale := 2
var _only: PackedStringArray = []


func _snap(shot_name: String) -> void:
	for i in 12:
		await get_tree().process_frame
	var image := get_viewport().get_texture().get_image()
	if _scale > 1:
		image.resize(image.get_width() * _scale, image.get_height() * _scale, Image.INTERPOLATE_NEAREST)
	image.save_png("%s/compass_%s.png" % [_dir, shot_name])
	print("saved ", shot_name)


func _ready() -> void:
	SaveManager.save_path = "user://compass_shot_save.json"
	SaveManager.delete_save()
	_dir = OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	_scale = int(OS.get_environment("SHOT_SCALE")) if OS.get_environment("SHOT_SCALE") != "" else 2
	if OS.get_environment("SHOT_ONLY") != "":
		_only = OS.get_environment("SHOT_ONLY").split(",")
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	GameClock.minutes = 11 * 60
	GameClock.season = GameClock.Season.SUMMER
	GameClock.paused = true
	for node in world.find_children("*", "FirstDay", false, false):
		node.set("done", PackedStringArray(FirstDay.LESSONS))
	var hud: HUD = get_tree().get_first_node_in_group("hud")
	for shot: Array in SHOTS:
		if not _only.is_empty() and not _only.has(shot[0]):
			continue
		Settings.compass = shot[4]
		await world.go_to_region(shot[1], "arrival")
		for i in 6:
			await get_tree().physics_frame
		world.player.global_position += shot[5]
		# every named place in the area found, so they get marks
		for place in world.region.get_places():
			Discoveries.found[Discoveries.key_for(world.region.region_id, place.display_name)] = true
		Fingerposts.place(world.region)
		var to: String = shot[2]
		MapFog.track({"kind": "area", "id": to, "label": MapFog.region_name(to), "lonlat": MapFog.region_lonlat(to), "region": to})
		hud.location_panel.modulate.a = 0.0
		hud.compass.heading = deg_to_rad(shot[3])
		hud.compass._want = hud.compass.heading
		await get_tree().create_timer(1.6).timeout
		hud.location_panel.modulate.a = 0.0
		hud.compass.heading = deg_to_rad(shot[3])
		hud.compass._want = hud.compass.heading
		for mark: Dictionary in hud.compass.marks:
			print("   %s %s (%s) %.0f deg" % [mark.kind, mark.text, mark.detail, hud.compass.ahead_of(mark.dir)])
		await _snap(shot[0])
	Settings.compass = true
	get_tree().quit()
