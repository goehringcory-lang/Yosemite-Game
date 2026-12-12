extends Node
## Shoots a spot on the Valley floor and walks from it, to see an edge
## between two areas (tools/valley/valley_links.tscn finds them):
##   LINK_AT="region,x,y" LINK_WALK=move_right LINK_FRAMES=120 SHOT_DIR=/tmp/shots \
##   xvfb-run -a godot --path . res://tools/shots/valley_links_shot.tscn
## Prints where the walk ended (region and spot), and saves before/after.


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _ready() -> void:
	SaveManager.save_path = "user://valley_links_shot_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	var dir := _env("SHOT_DIR", "user://")
	var name := _env("SHOT_NAME", "link")
	var at := _env("LINK_AT", "the_ahwahnee,2900,1200").split(",")
	GameClock.season = GameClock.Season.SUMMER
	GameClock.minutes = 12 * 60
	await world.go_to_region(at[0], "arrival")
	GameClock.paused = true
	GameClock.minutes = 12 * 60
	GameClock.time_changed.emit(GameClock.hour, GameClock.minute)
	world.player.global_position = world.region.to_global(Vector2(float(at[1]), float(at[2])))
	(world.player.get_node("Camera") as Camera2D).reset_smoothing()
	for i in 120:
		await get_tree().physics_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s_before.png" % [dir, name])
	print("LINKSHOT before: in %s at %s" % [world.region.region_id, world.region.to_local(world.player.global_position)])
	var action := _env("LINK_WALK", "move_right")
	Input.action_press(action)
	for i in int(_env("LINK_FRAMES", "120")):
		await get_tree().physics_frame
	Input.action_release(action)
	for i in 30:
		await get_tree().physics_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s_after.png" % [dir, name])
	print("LINKSHOT after: in %s at %s" % [world.region.region_id, world.region.to_local(world.player.global_position)])
	SaveManager.delete_save()
	get_tree().quit()
