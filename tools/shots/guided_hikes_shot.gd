extends Node
## Screenshots of Ranger Dick Ewart's guided group on the High Sierra Camp
## loop (GuidedHikes): the morning talk at Tuolumne Lodge, on the trail
## north of Soda Springs, crossing the Tioga Road at Tenaya Lake, coming
## into Merced Lake, and a word with Dick.
## Needs a window (not --headless):
##   SHOT_DIR=/tmp/shots xvfb-run -a godot --path . res://tools/shots/guided_hikes_shot.tscn

const GROUP := ["ranger_dick_ewart", "loop_hiker_fran", "loop_hiker_walt", "loop_hiker_doris", "loop_hiker_kenji"]


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _snap(dir: String, shot_name: String, frames := 20, walking := false) -> void:
	Engine.time_scale = 1.0
	for i in frames:
		GameClock.paused = not (walking and i >= frames - 4)
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("%s/guided_%s.png" % [dir, shot_name])
	GameClock.paused = true
	Engine.time_scale = 4.0


func _walker(world: Node, id: String) -> Traveler:
	for node in world.get_children():
		if node is Travelers:
			for walker: Traveler in node.walkers():
				if is_instance_valid(walker) and walker.plan_id == id:
					return walker
	return null


## The day of summer that is day [param n] (from 0) of the loop.
func _loop_day(n: int) -> int:
	for d in range(1, GameClock.DAYS_PER_SEASON + 1):
		GameClock.season = GameClock.Season.SUMMER
		GameClock.day = d
		if posmod(Travelers.day_number(), GuidedHikes.DAYS.size()) == n:
			return d
	return 1


## The middle of Dick's walk across [param region] on loop day [param n],
## in minutes.
func _mid_walk(n: int, region: String, part := 0.5) -> float:
	var day := Travelers.day_of(GuidedHikes.LEADER, GameClock.Season.SUMMER, false, 1, n)
	for seg: Dictionary in day:
		if seg.kind == "walk" and seg.region == region:
			return lerpf(seg.from, seg.to, part)
	return 9 * 60.0


func _go(world: Node, n: int, id: String, spawn: String, minutes: float) -> void:
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = _loop_day(n)
	GameClock.minutes = floori(minutes)
	await world.go_to_region(id, spawn)
	GameClock.paused = true
	GameClock.minutes = floori(minutes)
	GameClock._elapsed = 0.0
	GameClock.time_changed.emit(GameClock.hour, GameClock.minute)
	Travelers.forget()
	for i in 30:
		await get_tree().physics_frame


func _frame(world: Node, from := Vector2(0, 80)) -> void:
	var middle := Vector2.ZERO
	var count := 0
	for id: String in GROUP:
		var walker := _walker(world, id)
		if walker:
			middle += walker.global_position
			count += 1
			print("  %s at %s, %s %s" % [id, walker.global_position.round(), walker.segment.kind, walker.segment.get("b", walker.segment.get("point"))])
		else:
			print("  %s not here" % id)
	if count == 0:
		push_warning("nobody to frame")
		return
	var player: Player = world.player
	player.global_position = middle / count + from
	player.facing = Vector2i.UP
	world._camera().reset_smoothing()


func _ready() -> void:
	SaveManager.save_path = "user://guided_hikes_shot_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	var dir := _env("SHOT_DIR", "user://")
	Engine.time_scale = 4.0

	await _go(world, 0, "tuolumne_meadows", "tuolumne_lodge", 7 * 60 + 50)
	_frame(world, Vector2(0, 110))
	await _snap(dir, "1_briefing")

	await _go(world, 0, "tuolumne_meadows", "soda_springs", _mid_walk(0, "tuolumne_meadows", 0.85))
	_frame(world, Vector2(60, 60))
	await _snap(dir, "2_glen_aulin_trail", 20, true)

	await _go(world, 2, "tenaya_lake", "may_lake_road", _mid_walk(2, "tenaya_lake", 0.6))
	_frame(world, Vector2(60, 60))
	await _snap(dir, "3_tioga_road", 20, true)

	await _go(world, 3, "merced_lake", "camp", _mid_walk(3, "merced_lake", 0.9))
	_frame(world, Vector2(60, 60))
	await _snap(dir, "4_merced_lake", 20, true)

	await _go(world, 4, "vogelsang", "camp", 16 * 60)
	_frame(world, Vector2(0, 110))
	await _snap(dir, "5_fletcher_lake")

	var dick := _walker(world, GuidedHikes.LEADER)
	if dick:
		var player: Player = world.player
		player.global_position = dick.global_position + Vector2(0, 30)
		world._camera().reset_smoothing()
		await get_tree().process_frame
		dick.interact(player)
		for i in 30:
			await get_tree().process_frame
			for child in get_tree().root.get_children():
				if child is DialogueBox:
					child.reveal_all()
		await _snap(dir, "6_talk", 4)
	SaveManager.delete_save()
	get_tree().quit()
