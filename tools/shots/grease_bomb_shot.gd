extends Node
## Screenshots, or a film, of a grease bomb going up on a High Sierra Camp's
## fire (GreaseBomb): the fire going at night, then the throw, the spit, the
## pillar, the fireball and the smoke, frame by frame. Needs a window (not
## --headless):
##   SHOT_DIR=/tmp/shots SHOT_REGION=may_lake xvfb-run -a godot --path . res://tools/shots/grease_bomb_shot.tscn
## A film with sound instead of stills (SHOT_FILM=1): add
##   --resolution 960x540 --write-movie /tmp/grease.avi --fixed-fps 30
## SHOT_RING picks a ring by name (CrewFireRing for the crew's fire).

## Seconds after the throw to snap, and each shot's name.
const MOMENTS := [[0.25, "1_throw"], [0.75, "2_spit"], [1.1, "3_catch"], [1.35, "4_pillar"], [1.7, "5_fireball"],
	[2.3, "6_rolling"], [3.0, "7_climbing"], [4.0, "8_smoke"], [6.0, "9_embers"]]


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _ready() -> void:
	SaveManager.save_path = "user://grease_bomb_shot_save.json"
	SaveManager.delete_save()
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	var dir := _env("SHOT_DIR", "user://")
	var region_id := _env("SHOT_REGION", "may_lake")
	var film := _env("SHOT_FILM", "") != ""
	var guide: FirstDay = world.get_node("FirstDay")
	for id: String in FirstDay.LESSONS:
		guide.mark(id)
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 20
	GameClock.paused = true
	await world.go_to_region(region_id, "arrival")
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 20
	GameClock.minutes = int(_env("SHOT_HOUR", "22")) * 60
	GameClock.time_changed.emit(GameClock.hour, GameClock.minute)
	var fires: Array = world.region.find_children("WaxBoxFire", "", true, false)
	var fire: WaxBoxFire = fires[0]
	for f: WaxBoxFire in fires:
		if f.get_parent().name == _env("SHOT_RING", ""):
			fire = f
	var bomb: GreaseBomb = fire.grease
	var player: Player = world.player
	player.global_position = fire.global_position + fire.hearth + Vector2(-46, 36)
	world._settle_view()
	world.hud.visible = false
	for i in 60 if film else 90:
		await get_tree().process_frame
	_fire = fire
	if not film:
		_save(dir, region_id, "0_lit")
	bomb.throw(player)
	if film:
		while bomb.is_going():
			await get_tree().process_frame
		for i in 30:
			await get_tree().process_frame
	else:
		for moment: Array in MOMENTS:
			while bomb._t < float(moment[0]) and bomb._t >= 0.0:
				await get_tree().process_frame
			_save(dir, region_id, moment[1])
	print("done")
	get_tree().quit()


var _fire: WaxBoxFire


## The whole screen, and a close crop round the fire and the sky over it.
func _save(dir: String, region_id: String, shot: String) -> void:
	var image := get_viewport().get_texture().get_image()
	image.save_png("%s/grease_%s_%s.png" % [dir, region_id, shot])
	var scale: Vector2 = Vector2(image.get_size()) / get_viewport().get_visible_rect().size
	var at := (_fire.get_global_transform_with_canvas() * _fire.hearth) * scale
	var size := Vector2(320, 340) * scale
	var rect := Rect2i(Vector2i(at - Vector2(size.x / 2.0, size.y * 0.85)), Vector2i(size)).intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	image.get_region(rect).save_png("%s/grease_%s_%s_close.png" % [dir, region_id, shot])
	print("saved ", shot)
