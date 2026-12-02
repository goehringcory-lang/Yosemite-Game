extends Node
## Films each kind of trip between places as the player sees it: a building
## door in and out, a trail door, a drive along a road, a trailhead trip and
## the Valley shuttle. Saves every FILM_EVERY-th frame from just before the
## trip until the new place has settled, so a trip can be looked over frame by
## frame (or made into a contact sheet or clip).
## Needs a window (not --headless):
##   VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -s "-screen 0 960x540x24" \
##     godot --path . res://tools/travel/trip_film.tscn
## Environment: FILM_DIR (where the frames go, default user://trip_film),
## FILM_ONLY (comma list of kinds: door, door_out, trail, drive, trailhead,
## shuttle), FILM_EVERY (default 2), FILM_AFTER (frames after, default 150).

const KINDS := ["door", "door_out", "trail", "drive", "trailhead", "shuttle"]

var _world: Node
var _dir := ""
var _kind := ""
var _frame := 0
var _filming := false
var _every := 2


func _ready() -> void:
	process_priority = 1 << 30
	get_tree().create_timer(600.0, true, false, true).timeout.connect(get_tree().quit.bind(1))
	Transition.hold_long_frames = false
	SaveManager.save_path = "user://trip_film_save.json"
	SaveManager.delete_save()
	_dir = OS.get_environment("FILM_DIR")
	if _dir == "":
		_dir = ProjectSettings.globalize_path("user://trip_film")
	_every = maxi(1, int(OS.get_environment("FILM_EVERY"))) if OS.get_environment("FILM_EVERY") != "" else 2
	DirAccess.make_dir_recursive_absolute(_dir)
	_world = load("res://scenes/world/world.tscn").instantiate()
	add_child(_world)
	for i in 3:
		await get_tree().process_frame
	Park.open_world = true
	for hub in ParkAtlas.HUBS:
		Park.unlock_hub(hub.id)
	for point in Trailheads.all():
		Trailheads.register(point.id, false)
	var only := OS.get_environment("FILM_ONLY").split(",", false)
	for kind: String in KINDS:
		if not only.is_empty() and not only.has(kind):
			continue
		await _film(kind)
	get_tree().quit()


func _film(kind: String) -> void:
	GameClock.minutes = 10 * 60
	match kind:
		"door", "door_out":
			await _world.go_to_region("curry_village", "arrival")
		"trail":
			await _world.go_to_region("curry_village", "arrival")
		"drive":
			await _world.go_to_region("yosemite_village", "arrival")
		"trailhead":
			await _world.go_to_region("happy_isles", "arrival")
		"shuttle":
			await _world.go_to_region("yosemite_village", "arrival")
	if kind == "door_out":
		await _world.go_to_region("curry_store", "door")
	for i in 40:
		await get_tree().process_frame
	_kind = kind
	_frame = 0
	_filming = true
	for i in 10:
		await get_tree().process_frame
	match kind:
		"door":
			await _world.go_to_region("curry_store", "door")
		"door_out":
			await _world.go_to_region("curry_village", "arrival")
		"trail":
			await _world.go_to_region("glacier_point", "ledge_trail_top", 180, {"title": "Four Mile Trail", "on_foot": true})
		"drive":
			for leg in Park.legs_from(_world.region.hub_id):
				if leg.open:
					print("FILM drive to ", leg.to)
					await _world.travel(leg)
					break
		"trailhead":
			var target := ""
			for point in Trailheads.all():
				if point.region != _world.region.region_id and not Trailheads.trip_to(point.id).is_empty():
					target = point.id
					break
			print("FILM trailhead to ", target)
			await Trailheads.travel_to(target)
		"shuttle":
			_world._on_shuttle_requested({"region": "happy_isles", "spawn": "shuttle"})
			while _world._busy:
				await get_tree().process_frame
	var after := int(OS.get_environment("FILM_AFTER")) if OS.get_environment("FILM_AFTER") != "" else 150
	for i in after:
		await get_tree().process_frame
	_filming = false
	print("FILM %s frames=%d" % [kind, _frame])


func _process(_delta: float) -> void:
	if not _filming:
		return
	if _frame % _every == 0:
		var image := get_viewport().get_texture().get_image()
		if image:
			image.save_png("%s/%s_%04d.png" % [_dir, _kind, _frame])
	_frame += 1
