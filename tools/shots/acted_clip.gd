extends Node
## Short clips (and a still from each) of people acting rather than parked:
## the Camp 4 fire ring sat down round the fire, James Lamon splitting
## rounds at his homestead, a High Sierra Camp cook stirring the pot, the
## postmaster carrying a box between stops, a friend waving you over, and
## you sitting down after a long stand. Only reaches into the game through
## things every version has (world, regions, spawns, NPCs), so the same
## clips can be filmed on an older checkout for a before/after. Needs a
## window (not --headless):
##   SHOT_DIR=/tmp/acted xvfb-run -a godot --path . res://tools/shots/acted_clip.tscn
##   ONLY=fire,lamon ...                      # just these clips
## Writes <SHOT_DIR>/<clip>/frame_NNN.png (every FRAME_EVERY physics ticks)
## and <SHOT_DIR>/<clip>.png (the middle frame); make the movies with
## ffmpeg -framerate 15 -i <clip>/frame_%03d.png.

const FRAME_EVERY := 4
const CLIPS := [
	# name, region, spot to frame (or "@id" for a person), hour, minute, seconds, offset of the view
	["fire", "yosemite_village", "camp_4_fire", 19, 50, 5.0, Vector2(0, -10)],
	["lamon", "lamon_homestead", "@james_lamon", 10, 0, 8.0, Vector2(0, 10)],
	["camp_cook", "may_lake", "@hsc_may_lake_cook", 10, 30, 7.0, Vector2(0, 10)],
	["postmaster", "yosemite_village", "@visitor_postmaster", 10, 58, 7.0, Vector2(0, 10)],
	["wave", "yosemite_village", "@bridget_degnan", 12, 30, 3.0, Vector2(0, 10)],
	["player_sit", "yosemite_village", "cooks_meadow", 11, 0, 4.0, Vector2(0, 0)],
]


func _npc(region: Node, id: String) -> Node2D:
	for node in region.find_children("*", "NPC", true, false):
		if node.character and node.character.id == id and node.visible:
			return node
	return null


func _ready() -> void:
	SaveManager.save_path = "user://acted_clip_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	var dir := OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else OS.get_user_data_dir()
	var only := OS.get_environment("ONLY")
	for clip in CLIPS:
		if only != "" and not clip[0] in only.split(","):
			continue
		GameClock.season = GameClock.Season.SUMMER
		GameClock.day = 12
		if world.region == null or world.region.name != clip[1]:
			await world.go_to_region(clip[1])
		GameClock.paused = true
		var minutes: int = clip[3] * 60 + clip[4]
		GameClock.minutes = minutes
		GameClock.time_changed.emit(clip[3], clip[4])
		var player: Player = world.player
		var spot: String = clip[2]
		var marker: Marker2D = null if spot.begins_with("@") else world.region.get_spawn(spot)
		player.global_position = (marker.global_position if marker else player.global_position) + Vector2(0, 400)
		# let everyone get to their stop first
		for i in 150:
			await get_tree().physics_frame
			GameClock.minutes = minutes
		var target: Node2D = _npc(world.region, spot.substr(1)) if spot.begins_with("@") else marker
		if target == null:
			print("no ", spot, " in ", clip[1])
			continue
		var at: Vector2 = target.global_position + clip[6]
		if clip[0] == "wave":
			Friendship.points[spot.substr(1)] = Friendship.POINTS_PER_HEART * 2
			target.set("_greeted_day", -1)
			player.global_position = at + Vector2(140, 0)
		elif clip[0] == "player_sit":
			player.global_position = at
			player.facing = Vector2i.DOWN
			player.set("_stretched", true)
			player.set("_idle", 60.0)
		else:
			player.global_position = at + Vector2(0, 90)
		world._camera().reset_smoothing()
		DirAccess.make_dir_recursive_absolute(dir + "/" + clip[0])
		var ticks := int(clip[5] * 60.0)
		var frame := 0
		for i in ticks:
			await get_tree().physics_frame
			GameClock.minutes = minutes + (i / 300 if clip[0] == "postmaster" else 0)
			if clip[0] == "wave" and i == 40:
				# walk up to them
				player.global_position = at + Vector2(60, 0)
			if clip[0] == "postmaster":
				# follow them along
				player.global_position = target.global_position + Vector2(0, 90)
			if i % FRAME_EVERY == 0:
				await RenderingServer.frame_post_draw
				var img := get_viewport().get_texture().get_image()
				img.save_png("%s/%s/frame_%03d.png" % [dir, clip[0], frame])
				if frame == int(ticks / FRAME_EVERY / 2):
					img.save_png("%s/%s.png" % [dir, clip[0]])
					# where the one filmed is on the picture, for cropping
					var scale := float(img.get_width()) / get_viewport().get_visible_rect().size.x
					var on_screen: Vector2 = get_viewport().get_canvas_transform() * target.global_position * scale
					var file := FileAccess.open("%s/%s.json" % [dir, clip[0]], FileAccess.WRITE)
					file.store_string(JSON.stringify({"x": on_screen.x, "y": on_screen.y}))
				frame += 1
		print("filmed ", clip[0], " (", frame, " frames)")
	get_tree().quit()
