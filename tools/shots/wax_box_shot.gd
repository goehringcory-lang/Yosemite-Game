extends Node
## Screenshots of a wax box going up on a High Sierra Camp's fire
## (WaxBoxFire): the fire going at night, then the flare frame by frame.
## Needs a window (not --headless):
##   SHOT_DIR=/tmp/shots SHOT_REGION=may_lake xvfb-run -a godot --path . res://tools/shots/wax_box_shot.tscn

## Seconds after the toss to snap, and each shot's name.
const MOMENTS := [[0.25, "1_toss"], [0.9, "2_smoulder"], [1.55, "3_roar"], [1.85, "4_fireball"], [2.15, "5_rising"],
	[2.55, "6_cap"], [3.3, "7_smoke"], [5.0, "8_settle"]]


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _ready() -> void:
	SaveManager.save_path = "user://wax_box_shot_save.json"
	SaveManager.delete_save()
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	var dir := _env("SHOT_DIR", "user://")
	var region_id := _env("SHOT_REGION", "may_lake")
	var guide: FirstDay = world.get_node("FirstDay")
	for id: String in FirstDay.LESSONS:
		guide.mark(id)
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 9
	GameClock.paused = true
	await world.go_to_region(region_id, "arrival")
	GameClock.season = GameClock.Season.SUMMER
	GameClock.minutes = 21 * 60 + 30
	GameClock.time_changed.emit(GameClock.hour, GameClock.minute)
	var fire: WaxBoxFire = world.region.find_children("WaxBoxFire", "", true, false)[0]
	var player: Player = world.player
	player.global_position = fire.global_position + fire.hearth + Vector2(-40, 34)
	world._settle_view()
	for i in 90:
		await get_tree().process_frame
	_fire = fire
	_save(dir, region_id, "0_lit")
	fire.toss(player)
	for moment: Array in MOMENTS:
		while fire._t < float(moment[0]) and fire._t >= 0.0:
			await get_tree().process_frame
		_save(dir, region_id, moment[1])
	print("done")
	get_tree().quit()


var _fire: WaxBoxFire


## The whole screen, and a close crop round the fire and the sky over it.
func _save(dir: String, region_id: String, shot: String) -> void:
	var image := get_viewport().get_texture().get_image()
	image.save_png("%s/wax_%s_%s.png" % [dir, region_id, shot])
	var scale: Vector2 = Vector2(image.get_size()) / get_viewport().get_visible_rect().size
	var at := (_fire.get_global_transform_with_canvas() * _fire.hearth) * scale
	var size := Vector2(240, 300) * scale
	var rect := Rect2i(Vector2i(at - Vector2(size.x / 2.0, size.y * 0.8)), Vector2i(size)).intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	image.get_region(rect).save_png("%s/wax_%s_%s_close.png" % [dir, region_id, shot])
	print("saved ", shot)
