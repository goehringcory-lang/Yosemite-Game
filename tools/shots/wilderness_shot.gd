extends Node
## Takes the pictures of the two branches past the trailheads: every one of
## Ansel's Wilderness riddles photographed for real where it stands (each
## print says which line of the list it answered), Ansel's plate box on the
## bench at Glen Aulin, and the riddles on the album's list page.
## Needs a window (not --headless). Environment:
##   SHOT_DIR  folder for the PNGs (default user://)
##   ONLY      one shot-list id, to take just that riddle
## Run: SHOT_DIR=/tmp/shots xvfb-run -a godot --path . res://tools/shots/wilderness_shot.tscn

## Shot-list id -> [area, place to stand under, minutes past midnight].
const SHOTS := [
	["liberty_cap", "little_yosemite_valley", "Liberty Cap", 7 * 60],
	["clouds_rest", "clouds_rest", "The Knife-Edge", 18 * 60 + 40],
	["tenaya_lake", "tenaya_lake", "Tenaya Lake", 7 * 60],
	["white_cascade", "glen_aulin", "White Cascade", 17 * 60],
	["mount_hoffmann", "may_lake", "Mount Hoffmann", 18 * 60 + 40],
	["long_meadow", "sunrise_camp", "Long Meadow", 6 * 60 + 40],
	["cathedral_lakes", "cathedral_lakes", "Upper Cathedral Lake", 18 * 60 + 30],
	["merced_lake", "merced_lake", "Merced Lake", 8 * 60],
	["fletcher_peak", "vogelsang", "Fletcher Lake", 18 * 60 + 40],
	["lyell_fork", "lyell_canyon", "Lyell Fork", 9 * 60],
	["donohue_pass", "donohue_pass", "Donohue Pass", 12 * 60],
]

var world: Node
var dir := "user://"


func _ready() -> void:
	SaveManager.save_path = "user://wilderness_shot_save.json"
	SaveManager.delete_save()
	if OS.get_environment("SHOT_DIR") != "":
		dir = OS.get_environment("SHOT_DIR")
	world = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await _frames(2)
	GameClock.paused = true
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 6
	Weather.today()
	Weather._today = {"snow": 0.0, "rain": 0.0, "clouds": 0.2}
	QuestLog.unlocks.append(Photos.ABILITY)
	Gear.add(Photos.GEAR)
	Gear.add(Photos.LENSES_GEAR)
	var camera := get_tree().get_first_node_in_group("camera_view") as CameraView
	var album := get_tree().get_first_node_in_group("photo_album") as PhotoAlbum

	# The plate box on the bench by Glen Aulin's kitchen, with the quest open.
	QuestLog.active["ansel_high_trip"] = 0
	QuestLog.changed.emit()
	GameClock.minutes = 10 * 60
	await world.go_to_region("glen_aulin", "arrival")
	await _frames(6)
	GameClock.paused = true
	var box := world.region.find_child("AnselPlateBox", true, false) as Node2D
	if box:
		var grid := WalkGrid.of(world.region)
		world.player.global_position = grid.nearest_open(box.global_position + Vector2(40, 30))
		world.player.get_node("Camera").reset_smoothing()
		await _frames(30)
		await _snap("wilderness_plate_box")
	else:
		print("no plate box at Glen Aulin")

	# Every riddle, where it stands. Half are left out of the album page shot
	# below so the list shows riddles still to find.
	var made := 0
	var only := OS.get_environment("ONLY")
	for shot: Array in SHOTS:
		if only != "" and shot[0] != only:
			continue
		await _stand_under(shot[1], shot[2], shot[3])
		Photos.lens = "wide"
		Photos.film = "silver" if shot[0] in ["liberty_cap", "donohue_pass", "mount_hoffmann"] else "color"
		camera.open()
		await _aim(camera, shot[2], Vector2(0, 40))
		await _shoot(camera, "wilderness_" + shot[0])
		camera.close()
		print("%s answered: %s" % [shot[0], Photos.is_listed(shot[0])])
		made += int(Photos.is_listed(shot[0]))
	print("wilderness riddles answered: %d of %d" % [made, SHOTS.size()])

	# The list page, with some still riddles.
	for id in ["mount_hoffmann", "merced_lake", "fletcher_peak", "clouds_rest", "white_cascade"]:
		Photos.listed.erase(id)
	GameClock.minutes = 12 * 60
	camera.open()
	album.open()
	await _frames(12)
	album.show_page(PhotoAlbum.Page.LIST)
	await _frames(12)
	album._list_scroll.scroll_vertical = 100000
	await _frames(6)
	await _snap("wilderness_album_list")
	album.close()
	camera.close()
	SaveManager.delete_save()
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Goes to [param region_id] at [param minutes] past midnight and stands at
## the nearest spot below the place called [param place_name] that can be
## walked to from the way in.
func _stand_under(region_id: String, place_name: String, minutes: int) -> void:
	GameClock.minutes = minutes
	await world.go_to_region(region_id, "arrival")
	await _frames(6)
	GameClock.paused = true
	var place := _place(place_name)
	var grid := WalkGrid.of(world.region)
	var start: Vector2 = grid.nearest_open(world.region.get_spawn("arrival").global_position)
	for down in [60, 120, 180, 240, 300, 360, 440, 520, 600]:
		var spot: Vector2 = grid.nearest_open(place.global_position + Vector2(0, down), 3)
		if grid.is_open(spot) and spot.y >= place.global_position.y and not grid.route(start, spot).is_empty():
			world.player.global_position = spot
			break
	print("%s: standing at %s under %s at %s" % [region_id, world.player.global_position, place_name, place.global_position])
	world.player.get_node("Camera").reset_smoothing()
	await _frames(30)
	world.player.get_node("Camera").reset_smoothing()
	await _frames(10)


func _place(place_name: String) -> Place:
	for place in world.region.get_places():
		if place.display_name == place_name:
			return place
	return null


## Puts the middle of the frame on the place called [param place_name],
## [param below] UI pixels under its marker.
func _aim(camera: CameraView, place_name: String, below := Vector2.ZERO) -> void:
	var on_screen: Vector2 = get_viewport().get_canvas_transform() * _place(place_name).global_position / UiScale.FACTOR
	camera.nudge(on_screen + below - camera.frame_rect().get_center())
	await _frames(4)


func _shoot(camera: CameraView, shot_name: String) -> void:
	var photo: Dictionary = await camera.shoot()
	await _frames(4)
	if photo.is_empty():
		print("no photograph for %s" % shot_name)
		return
	print("%s: %s, %d stars, new for the list: %s" % [shot_name, photo.title, photo.stars, str(photo.new.map(func(e: Dictionary) -> String: return e.id))])
	var image := Image.load_from_file(Photos.path_of(photo.id))
	image.resize(image.get_width() * 2, image.get_height() * 2, Image.INTERPOLATE_NEAREST)
	image.save_png("%s/%s.png" % [dir, shot_name])


func _snap(shot_name: String) -> void:
	await _frames(8)
	var image := get_viewport().get_texture().get_image()
	print("window %s" % str(image.get_size()))
	image.save_png("%s/%s.png" % [dir, shot_name])
