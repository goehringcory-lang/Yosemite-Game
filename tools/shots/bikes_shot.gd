extends Node
## Takes pictures of the Bike Share and of riding (Bikes), or films a ride.
## Needs a window (not --headless). Environment:
##   SHOT_ONLY   comma-separated (default all): tips, ride, path, bridge,
##               rack, home, paint, snow, map, tina
##   SHOT_DIR    folder for the PNGs (default user://)
##   SHOT_SCALE  integer upscale (default 2)
##   SHOT_FILM   1 to play FILM through instead, for --write-movie (SHOT_ONLY
##               then picks its scenes: hello, borrow, river, bridge, home)
## Run: SHOT_DIR=/tmp/shots xvfb-run -a godot --path . --resolution 960x540
##        res://tools/shots/bikes_shot.tscn
##      SHOT_FILM=1 xvfb-run -a godot --path . --resolution 960x540
##        --fixed-fps 30 --write-movie /tmp/bikes.avi res://tools/shots/bikes_shot.tscn

const SHOTS := ["tips", "ride", "path", "bridge", "rack", "home", "paint", "snow", "map", "tina"]
const KEYS := {"up": "move_up", "down": "move_down", "left": "move_left", "right": "move_right",
	"run": "run", "use": "interact", "bell": "gift"}
## The film, scene by scene: where ("region", "at" in its pixels, or "with"
## to stand talking distance from somebody), when ("hour"), what you're on
## ("kind", "" for on foot, and the heading it stands on), and what you press
## for how long ("up+run:2.5", ":1" is nothing for a second). It prints the
## frames each scene runs between ("CUT 120 300"), to cut the rest out with:
##   ffmpeg -i bikes.avi -vf "select='between(n,120,300)+...',setpts=N/30/TB" ...
const FILM := [
	{"id": "hello", "region": "curry_village", "at": Vector2(2380, 1230), "with": "tina", "hour": 9.5, "kind": "",
		"keys": ":0.6;use:0.1;:5.6;use:0.1;:5.4"},
	{"id": "borrow", "region": "curry_village", "at": Vector2(2322, 1196), "hour": 9.5, "kind": "", "facing": Vector2i.UP,
		"keys": ":0.8;use:0.1;:1.0;right:1.2;bell:0.1;right+run:1.45;right+down+run:0.3;down+run:0.9;:0.6"},
	{"id": "river", "region": "curry_village", "at": Vector2(1600, 800), "hour": 11.0, "kind": "share", "way": Vector2i(0, -1),
		"keys": "up:0.6;up+run:3.4;:1.8"},
	{"id": "bridge", "region": "yosemite_village", "at": Vector2(704, 1290), "hour": 16.0, "kind": "share", "way": Vector2i(0, 1),
		"keys": "down:0.6;down+run:0.8;bell:0.1;:0.35;up:0.55;:0.9"},
	{"id": "home", "region": "lamon_homestead", "at": Vector2(60, 372), "hour": 18.6, "kind": "own", "way": Vector2i(1, 0),
		"keys": "right:1.9;:0.3;use:0.1;:2.2"},
]

var _world: Node
var _player: Player


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _ready() -> void:
	SaveManager.save_path = "user://bikes_shot_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	Settings.prompts = Settings.Prompts.KEYBOARD
	_world = load("res://scenes/world/world.tscn").instantiate()
	add_child(_world)
	await _frames(3)
	_player = _world.player
	# (nor its "Saved" in the corner)
	get_tree().get_first_node_in_group("auto_save").process_mode = Node.PROCESS_MODE_DISABLED
	Park.open_world = true
	GameClock.paused = true
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 6
	# (a fair day, or a cloud's shadow may sit on the picture)
	Weather.shape_off = true
	Weather.park_today()
	Weather._today = {"snow": 0.0, "rain": 0.0, "clouds": 0.12}
	QuestLog.mark_event(Bikes.ABILITY)
	for quest in ["tina_borrowed_wheels", "tina_strays"]:
		QuestLog.completed.append(quest)
	Bikes.repaint("poppy")
	QuestLog.changed.emit()
	Bikes._on_day_started()
	if _env("SHOT_FILM", "") == "1":
		Settings.wayfinding = false
		Settings.compass = false
		Settings.arrival_titles = false
		var only := _env("SHOT_ONLY", "").split(",", false)
		for scene: Dictionary in FILM:
			if only.is_empty() or scene.id in only:
				await _play(scene)
	else:
		for shot in _env("SHOT_ONLY", ",".join(SHOTS)).split(","):
			await call("_shoot_" + shot)
	SaveManager.delete_save()
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(shot: String) -> void:
	await _frames(2)
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var scale := int(_env("SHOT_SCALE", "2"))
	image.resize(image.get_width() * scale, image.get_height() * scale, Image.INTERPOLATE_NEAREST)
	image.save_png("%s/bikes_%s.png" % [_env("SHOT_DIR", "user://"), shot])
	print("bikes_%s.png" % shot)


## Puts you at [param at] in area [param id], at [param hour], on a bike of
## [param kind] heading [param way] or (with "") on foot.
func _go(id: String, at: Vector2, hour: float, kind := "", way := Vector2i(1, 0)) -> void:
	if _player.ride:
		_player.end_ride()
	Bikes.parked.erase("share")
	GameClock.minutes = roundi(hour * 60.0)
	await _world.go_to_region(id, "")
	while _world._busy:
		await get_tree().process_frame
	_player.global_position = _world.region.to_global(at)
	_world._arrived_at = Vector2.INF
	_world._settle_view()
	GameClock.time_changed.emit(GameClock.minutes / 60, GameClock.minutes % 60)
	# (the place's name comes up, and goes)
	await _frames(170 if Settings.arrival_titles else 45)
	_player.can_act = true
	if kind != "":
		Bikes.get_on(kind, _player, _player.global_position, way)
		while Bikes._busy:
			await get_tree().process_frame


## Presses keys by a script: "up+run:2.5;:1" holds both for 2.5 seconds, then
## nothing for one.
func _press(script: String) -> void:
	for part in script.split(";"):
		var bits := part.split(":")
		var held: Array = Array(bits[0].split("+", false)).map(func(key: String) -> String: return KEYS[key])
		for action: String in held:
			_send(action, true)
		await get_tree().create_timer(float(bits[1])).timeout
		for action: String in held:
			_send(action, false)


func _send(action: String, pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	Input.parse_input_event(event)


func _play(scene: Dictionary) -> void:
	await _go(scene.region, scene.at, scene.hour, scene.kind, scene.get("way", Vector2i(1, 0)))
	if scene.has("facing"):
		_face(scene.facing)
	if scene.has("with"):
		await _meet(scene.with)
	var from := Engine.get_frames_drawn()
	await _press(scene.keys)
	print("CUT %d %d" % [from, Engine.get_frames_drawn()])
	# (read on to the end of a talk)
	while get_tree().get_first_node_in_group("dialogue_box") as DialogueBox:
		(get_tree().get_first_node_in_group("dialogue_box") as DialogueBox).press()
		await _frames(2)


## Stands you talking distance from [param id], who hasn't met you yet.
func _meet(id: String) -> void:
	for quest in ["tina_borrowed_wheels", "tina_strays"]:
		QuestLog.completed.erase(quest)
	QuestLog.changed.emit()
	_player.global_position = _npc(id).global_position + Vector2(0, 34)
	_face(Vector2i.UP)
	await _frames(20)


## Turns you, and what you can reach with you.
func _face(way: Vector2i) -> void:
	_player.facing = way
	_player.interaction_area.position = Vector2(way) * 24.0


func _npc(id: String) -> NPC:
	for node in _world.region.find_children("*", "NPC", true, false):
		if (node as NPC).character and node.character.id == id:
			return node
	return null


func _shoot_tina() -> void:
	await _go("curry_village", Vector2(2380, 1230), 10.0)
	await _meet("tina")
	_npc("tina").interact(_player)
	await _frames(40)
	var box: DialogueBox = get_tree().get_first_node_in_group("dialogue_box") as DialogueBox
	if box:
		box.reveal_all()
	await _snap("tina")
	if box:
		box.close() # (or it's in the next picture)
		_player.can_act = true
		await _frames(20)


func _shoot_tips() -> void:
	Lessons.start_new_game()
	Settings.tips = true
	await _go("curry_village", Vector2(2480, 1254), 10.0, "share")
	await _press("right:1.6")
	await _snap("tips")
	Settings.tips = false


func _shoot_ride() -> void:
	_world.hud.visible = false
	await _go("curry_village", Vector2(2480, 1254), 10.0, "share")
	await _press("right:1.7")
	await _snap("ride")
	_world.hud.visible = true


func _shoot_path() -> void:
	_world.hud.visible = false
	await _go("curry_village", Vector2(1600, 790), 11.0, "share", Vector2i(0, -1))
	_press("up+run:3.0")
	await get_tree().create_timer(1.6).timeout
	await _snap("path")
	await get_tree().create_timer(1.6).timeout
	_world.hud.visible = true


func _shoot_bridge() -> void:
	_world.hud.visible = false
	await _go("yosemite_village", Vector2(704, 1290), 16.0, "share", Vector2i(0, 1))
	_press("down+run:2.0")
	await get_tree().create_timer(1.3).timeout
	await _snap("bridge")
	await get_tree().create_timer(1.0).timeout
	_world.hud.visible = true


func _shoot_rack() -> void:
	await _go("yosemite_village", Vector2(3540, 1362), 13.0)
	_face(Vector2i.UP)
	await _frames(20)
	await _snap("rack")


func _shoot_home() -> void:
	await _go("lamon_homestead", Vector2(816, 386), 18.0)
	_face(Vector2i.UP)
	await _frames(20)
	await _snap("home")


func _shoot_paint() -> void:
	await _go("lamon_homestead", Vector2(862, 382), 16.0)
	(_world.region.find_child(CampPiece.node_name(Bikes.OWN_PIECE), true, false) as CampPiece).open_paints(_player)
	await _frames(60)
	await _snap("paint")
	(get_tree().get_first_node_in_group("dialogue_box") as DialogueBox).press(false)
	await _frames(30)


func _shoot_snow() -> void:
	GameClock.season = GameClock.Season.WINTER
	GameClock.day = 14
	Bikes._on_day_started()
	await _go("curry_village", Vector2(2380, 1236), 10.0)
	await _snap("snow")
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 6
	Bikes._on_day_started()


func _shoot_map() -> void:
	await _go("curry_village", Vector2(2380, 1236), 10.0)
	MapFog.start_new_game()
	for id: String in ["yosemite_village", "curry_village", "the_ahwahnee", "happy_isles", "upper_pines", "housekeeping_camp",
			"leidig_meadow", "ahwahnee_meadow", "tenaya_creek", "mirror_lake", "lamon_homestead"]:
		var at := MapFog.region_lonlat(id)
		MapFog.visited[id] = {"name": MapFog.region_name(id), "hub": QuestTarget.hub_of(id), "lonlat": [at.x, at.y]}
		MapFog.reveal(at, 1200.0)
	_world.open_map()
	var map: ParkMap = _world.park_map
	for tab: String in ["AREA", "LOCAL", "PARK"]:
		map._tab = ParkMap.Tab[tab]
		if tab == "PARK":
			# only the racks, as close as the park map gets
			for entry: Dictionary in MapMarkers.KINDS:
				MapMarkers.shown[entry.kind] = entry.kind == "bikes"
			map._on_filters_changed()
			map._cursor_at = ParkAtlas.geo_to_map(Vector2(-119.578, 37.744), ParkMap.PARK_MAP.get_size())
			map._set_zoom(ParkMap.ZOOM_MAX)
			map._open_legend()
			map._legend.row = MapMarkers.rank_of("bikes")
			map._legend.queue_redraw()
		map._refresh()
		await _frames(20)
		await _snap("map_" + tab.to_lower())
	MapMarkers.shown = {}
	map._legend.close()
	map.close()
