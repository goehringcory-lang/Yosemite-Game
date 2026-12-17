extends Node
## The look test's camera (docs/LOOK_TEST.md): one frame of the park, taken
## with the game's own art or with a candidate style's art laid over it for
## this run only. Nothing in the project is changed: the candidate pictures
## live outside the import (tools/look_test/out/<candidate>/, written by
## tools/look_test/build.py) and are swapped in behind the textures the game
## loads, in memory, by RenderingServer.texture_replace.
## Needs a window (not --headless):
##   LOOK=C SHOT_DIR=/tmp/look SHOT_SCENE=leidig xvfb-run -a -s "-screen 0 1920x1080x24" \
##       godot --path . res://tools/look_test/look_shot.tscn
## LOOK: current (default), A, B or C. SHOT_SCENE: leidig, tuolumne, village.
## SHOT_HOUR: hour of day (default per scene). SHOT_NAME: file name stem.

const SCENES := {
	# region, spawn, where the player stands (from the spawn), hour,
	# people [character, offset from the player, facing], deer
	"leidig": {"region": "leidig_meadow", "spawn": "meadow", "at": Vector2(560, 110), "hour": 10.5,
		"season": GameClock.Season.SPRING,
		"people": [["traveler_day_hiker", Vector2(-150, 50), Vector2i.RIGHT],
			["traveler_ranger", Vector2(120, -60), Vector2i.LEFT],
			["traveler_hotel_guest", Vector2(200, 80), Vector2i.LEFT]],
		"deer": true},
	"tuolumne": {"region": "tuolumne_meadows", "spawn": "meadow", "at": Vector2(0, 0), "hour": 11.0,
		"season": GameClock.Season.SUMMER, "from_day": 16,
		"people": [["traveler_day_hiker", Vector2(-130, 40), Vector2i.RIGHT],
			["traveler_ranger", Vector2(120, -30), Vector2i.LEFT]],
		"deer": false},
	"village": {"region": "yosemite_village", "spawn": "village_store", "at": Vector2(0, 60), "hour": 11.0,
		"season": GameClock.Season.SPRING,
		"people": [["traveler_day_hiker", Vector2(-120, 30), Vector2i.RIGHT],
			["traveler_ranger", Vector2(110, -20), Vector2i.LEFT],
			["traveler_hotel_guest", Vector2(160, 50), Vector2i.LEFT]],
		"deer": false},
}

## The candidate's HUD style (hud_theme.json), if any.
var _hud_style: Dictionary = {}

## Every texture swapped, kept alive so the cache keeps the swapped one.
var _held: Array = []


func _env(key: String, fallback: String) -> String:
	var v := OS.get_environment(key)
	return v if v != "" else fallback


## Lays every picture under [param dir] (a mirror of res://) over the
## texture the game loads from the same path.
func _swap_textures(dir: String) -> int:
	var count := 0
	var stack: Array[String] = [""]
	while not stack.is_empty():
		var rel: String = stack.pop_back()
		var d := DirAccess.open(dir.path_join(rel))
		if d == null:
			continue
		for sub in d.get_directories():
			stack.append(rel.path_join(sub))
		for f in d.get_files():
			if not f.ends_with(".png"):
				continue
			var res := "res://" + rel.path_join(f).trim_prefix("/")
			if not ResourceLoader.exists(res):
				continue
			var tex := load(res) as Texture2D
			if tex == null:
				continue
			var img := Image.load_from_file(dir.path_join(rel).path_join(f))
			if img == null:
				continue
			var fresh := ImageTexture.create_from_image(img)
			RenderingServer.texture_replace(tex.get_rid(), fresh.get_rid())
			_held.append(tex)
			count += 1
	return count


func _ready() -> void:
	seed(20261217)
	SaveManager.save_path = "user://look_shot_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	var look := _env("LOOK", "current")
	var scene_id := _env("SHOT_SCENE", "leidig")
	var spec: Dictionary = SCENES[scene_id]
	var dir := _env("SHOT_DIR", "user://")
	var out_root := ProjectSettings.globalize_path("res://tools/look_test/out")
	if look != "current":
		var n := _swap_textures(out_root.path_join(look))
		print("look %s: %d pictures swapped" % [look, n])
		_swap_shaders(out_root.path_join(look))
		var hud_theme := out_root.path_join(look).path_join("hud_theme.json")
		if FileAccess.file_exists(hud_theme):
			_restyle_theme(JSON.parse_string(FileAccess.get_file_as_string(hud_theme)))
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	var guide: FirstDay = world.get_node("FirstDay")
	for id: String in FirstDay.LESSONS:
		guide.mark(id)
	GameClock.season = spec.season
	GameClock.day = _fair_day(spec.season, spec.get("from_day", 1))
	var hour := float(_env("SHOT_HOUR", str(spec.hour)))
	GameClock.minutes = int(hour * 60.0)
	GameClock.paused = true
	await world.go_to_region(spec.region, spec.spawn)
	for i in 20:
		await get_tree().process_frame
	GameClock.minutes = int(hour * 60.0)
	var player: Player = world.player
	var marker: Marker2D = world.region.get_spawn(spec.spawn)
	var at: Vector2 = (marker.global_position if marker else player.global_position) + spec.at
	player.global_position = at
	player.facing = Vector2i.DOWN
	# the deer and bears that wander by on their own stay away: the frame is set
	for herd in world.find_children("*", "Wanderers", true, false):
		herd._clear()
	for p: Array in spec.people:
		var npc: NPC = load("res://scenes/story/npc.tscn").instantiate()
		npc.character = load("res://data/characters/visitors/%s.tres" % p[0])
		npc.stands_still = true
		npc.name = "Look_" + p[0]
		world.region.entities.add_child(npc)
		npc.global_position = at + p[1]
		npc._home = npc.global_position
		npc._target = npc._home
		npc.facing = p[2]
	if spec.deer:
		var deer: Deer = world.find_children("*", "Deer", true, false)[0]
		var doe := deer.add_group(at + Vector2(-300, -70), at + Vector2(-900, -70), 0, 1)
		var buck := deer.add_group(at + Vector2(330, -170), at + Vector2(900, -170), 3)
		for i in 6:
			await get_tree().process_frame
		deer.set_process(false)
		doe.state = "forage"
		doe.queue_redraw()
		buck.state = "watch"
		buck.facing = -1
		buck.queue_redraw()
	world._camera().reset_smoothing()
	for i in 90:
		await get_tree().process_frame
	_restyle_hud()
	# no notes of birds heard or deer spotted across the bottom of the frame
	for i in 6:
		for hud in get_tree().get_nodes_in_group("hud"):
			if hud.get("_message_tween"):
				hud._message_tween.kill()
			if hud.get("message_label"):
				hud.message_label.modulate.a = 0.0
		await get_tree().process_frame
	var stem := _env("SHOT_NAME", "%s_%s" % [scene_id, look])
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, stem])
	print("saved ", stem)
	SaveManager.delete_save()
	get_tree().quit()


## The candidate's shader texts (the river's painted colours) replace the
## cached shaders' code for this run.
func _swap_shaders(dir: String) -> void:
	var d := DirAccess.open(dir.path_join("assets/shaders"))
	if d == null:
		return
	for f in d.get_files():
		if f.ends_with(".gdshader"):
			var shader: Shader = load("res://assets/shaders/" + f)
			shader.code = FileAccess.get_file_as_string(dir.path_join("assets/shaders").path_join(f))
			_held.append(shader)


## The parts of the HUD that are styled in code (the energy slot under the
## clock) follow the candidate's card too.
func _restyle_hud() -> void:
	if not _hud_style.has("_slot"):
		return
	for hud in get_tree().get_nodes_in_group("hud"):
		var label: Label = hud.get("food_label")
		if label == null:
			continue
		label.add_theme_color_override("font_color", Color(_hud_style["_slot_text"]))
		var box := label.get_parent().get_parent() as PanelContainer
		if box:
			var st := (box.get_theme_stylebox("panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
			st.bg_color = Color(_hud_style["_slot"])
			st.border_color = Color(_hud_style["_slot_border"])
			box.add_theme_stylebox_override("panel", st)


## A day of [param season] with clear skies, so every candidate gets the same light.
func _fair_day(season: int, from_day := 1) -> int:
	for d in range(from_day, 29):
		var w := Weather.on_day(GameClock.year, season, d)
		if w.get("rain", 0.0) <= 0.0 and w.get("snow", 0.0) <= 0.0 and w.get("clouds", 1.0) < 0.25:
			return d
	return 1


## The HUD candidate's text colours, set on the shared theme for this run.
func _restyle_theme(colors: Dictionary) -> void:
	var theme: Theme = load("res://assets/ui/theme.tres")
	_hud_style = colors
	for key: String in colors:
		if key.begins_with("_"):
			continue
		var parts := key.split("/")
		theme.set_color(parts[1], parts[0], Color(colors[key]))
	_held.append(theme)
