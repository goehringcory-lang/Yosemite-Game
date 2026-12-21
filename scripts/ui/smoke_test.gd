extends Node
## A check that a packaged game works, run by the Build workflow on each
## system's own build (tools/build/smoke.sh):
##
##   <game> --headless -- --smoke-test=new    # New Game, save, quit
##   <game> --headless -- --smoke-test=load   # Continue, compare with the save
##
## It goes through the title screen as a player does, and keeps to its own
## save file, so it never touches a real game. Exit code 0 is a pass. It has
## no class_name and is only loaded when asked for (title_screen.gd).

const SAVE := "user://smoke_test.json"
const EXPECTED := "user://smoke_test_expected.json"
const TIME_LIMIT := 180.0
const ITEM := "hazelnut"

var mode := ""
var _failures := 0
var _time := 0.0


## The mode asked for on the command line ("new" or "load"), or "".
static func asked() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--smoke-test="):
			return arg.get_slice("=", 1)
	return ""


func _ready() -> void:
	name = "SmokeTest"
	process_mode = Node.PROCESS_MODE_ALWAYS
	mode = asked()
	SaveManager.save_path = SAVE
	_run()


func _process(delta: float) -> void:
	_time += delta
	if _time > TIME_LIMIT:
		_check(false, "finished within %d seconds" % TIME_LIMIT)
		get_tree().quit(1)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _run() -> void:
	var title := get_tree().current_scene
	var app_name := str(ProjectSettings.get_setting("application/config/name"))
	var version := str(ProjectSettings.get_setting("application/config/version", ""))
	print("SMOKE %s: %s %s on %s" % [mode, app_name, version, OS.get_name()])
	_check(app_name == "Valley Days", "the game is called Valley Days")
	_check(version != "" and title.version_text() == "v" + version, "the title shows the version")
	_check_data()
	if mode == "new":
		for file in [SAVE, SAVE + ".bak"]:
			if FileAccess.file_exists(file):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
		SaveManager.start_fresh()
		title._start_new()
		var world := await _world()
		var opening := get_tree().get_first_node_in_group("opening")
		for child in world.get_children():
			if child is Opening:
				opening = child
		if opening:
			opening.skip()
		await _settle(5.0)
		Inventory.add(ITEM, 3)
		_check(SaveManager.save_game(), "the game saves")
		var file := FileAccess.open(EXPECTED, FileAccess.WRITE)
		file.store_string(JSON.stringify(_state(world)))
		file.close()
	elif mode == "load":
		var expected = JSON.parse_string(FileAccess.get_file_as_string(EXPECTED))
		_check(expected is Dictionary and SaveManager.has_save(), "the save from the last run is there")
		if expected is Dictionary:
			title._start()
			var world := await _world()
			await _settle(3.0)
			var now := _state(world)
			for key: String in expected:
				_check(str(now.get(key)) == _text(expected[key]), "loads with the same %s (%s, saved %s)" % [key, now.get(key), _text(expected[key])])
	else:
		_check(false, "--smoke-test is new or load")
	print("SMOKE %s: %d failure(s)" % [mode, _failures])
	get_tree().quit(mini(_failures, 1))


## The things the game finds by listing or reading its own files, which is
## where a packaged game can differ from one run from the project.
func _check_data() -> void:
	TravelNet.settle(true)
	var areas := TravelNet.graph().size()
	_check(areas > 100, "the travel map reads the areas (%d)" % areas)
	var routes := Guidebook.routes().size()
	_check(routes > 10, "the guidebook finds the routes (%d)" % routes)
	var camps := HighSierraCamps.all().size()
	_check(camps == 5, "all five High Sierra Camps are there (%d)" % camps)
	Portraits._ensure_index()
	_check(Portraits._names.size() > 30, "the cast's portraits are listed (%d)" % Portraits._names.size())
	QuestTarget._read_overlays()
	_check(QuestTarget._people.size() > 30, "quest targets read the story overlays (%d)" % QuestTarget._people.size())
	_check(FileAccess.file_exists("res://assets/fonts/NotoSans-OFL.txt"), "the font licence is packed")


func _world() -> Node:
	while true:
		var scene := get_tree().current_scene
		if scene and scene.get("region") != null and scene.get("player") != null \
				and get_tree().get_first_node_in_group("loading_card") == null:
			return scene
		await get_tree().process_frame
	return null


## A value back from JSON, where every number is a float, written as saved.
func _text(value: Variant) -> String:
	return str(int(value)) if value is float else str(value)


func _settle(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _state(world: Node) -> Dictionary:
	return {
		"area": world.location_name(),
		"day": str(int(GameClock.save_data().get("day", 0))),
		"hazelnuts": Inventory.count(ITEM),
		"position": Vector2i(world.player.global_position.round()),
	}
