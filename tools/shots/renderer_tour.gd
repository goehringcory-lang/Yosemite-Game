extends Node
## Screenshots of a tour of the park for comparing renderers: each region at
## a morning hour, at sunset and at night. The same tour run under two
## renderers (see tools/shots/renderer_compare.sh) should look the same.
## Needs a window (not --headless). Environment:
##   SHOT_DIR       folder for the PNGs (default user://)
##   SHOT_REGIONS   comma-separated region ids (default: the tour below)
##   SHOT_HOURS     comma-separated game hours (default 10,19.5,22)
##   SHOT_SEASON    0 spring, 1 summer, 2 fall, 3 winter (default 1)
##   SHOT_DAY       the day of the season (default: the clock's)
##   SHOT_SPAWNS    comma-separated spawns to shoot from in each region
##                  (default: the region's arrival); names get the spawn
##   SHOT_UNLIT     1 to leave the sprites unlit (LitSprites off), as on
##                  the Compatibility renderer
##   SHOT_WIND      1 to let the wind blow (default: still air, so two
##                  runs match)
##   SHOT_POINTS    "name:x,y;..." spots (region pixels) to stand the player
##                  on instead of spawns, for views no spawn looks at
##   SHOT_AT        the same, but in world pixels; names go in the file name
##   SHOT_PREFIX    put before every file name (default none)
##   SHOT_RENDERER  if set, quit with an error unless this renderer is the
##                  one running (forward_plus, mobile or gl_compatibility)
## Run: SHOT_DIR=/tmp/shots xvfb-run -a godot --fixed-fps 60 --path . --rendering-method forward_plus res://tools/shots/renderer_tour.tscn

const TOUR := [
	"curry_village", "yosemite_village", "lamon_homestead", "el_capitan_meadow",
	"mirror_lake", "bridalveil_fall", "tunnel_view", "glacier_point", "wawona",
	"tuolumne_meadows", "el_portal", "little_yosemite_valley", "the_ahwahnee",
	"ahwahnee_great_lounge",
]

## Frames allowed for going to an area and settling, and between two hours
## of one area, before a picture (see the wait in _ready).
const LOAD_FRAMES := 150
const HOUR_FRAMES := 20


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _ready() -> void:
	var running := RenderingServer.get_current_rendering_method()
	print("Renderer: %s on %s (%s)" % [running, RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_driver_name()])
	var expected := OS.get_environment("SHOT_RENDERER")
	if expected != "" and expected != running:
		push_error("Expected the %s renderer but %s is running" % [expected, running])
		get_tree().quit(1)
		return
	ForageSpawner.fixed_seed = 20261201
	LitSprites.enabled = OS.get_environment("SHOT_UNLIT") != "1"
	# a wipe takes the same real time under both renderers, however slow
	Transition.hold_long_frames = false
	# still air, so two runs of the tour give the same picture
	Wind.enabled = OS.get_environment("SHOT_WIND") == "1"
	SaveManager.save_path = "user://renderer_tour_save.json"
	SaveManager.delete_save()
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	# The woods past the map edges are worked out a few rows a frame, for so
	# many microseconds each (SeamBackdrop.layout_budget_usec): how far they
	# get in the frames before a picture depends on how fast the machine is,
	# so a faster run showed a square of bare ground where a slower one had
	# trees (the Ahwahnee at 10 and 19:30 in CI). Here they're all laid out
	# in the frame they start, the same on every machine and renderer.
	world.backdrop.layout_budget_usec = 1 << 40
	# So is everything else that waits for a frame's spare time: people set off
	# once it's worked out where they can walk, and Curry Village's stood
	# somewhere else in each run.
	SpareTime.unlimited = true
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	# No birds, squirrels, butterflies or deer: Critters and Wanderers seed
	# themselves from the clock, so a butterfly over the Bridalveil Fall in
	# one run and none in the next differed by more than the noise between two
	# runs of one renderer. The forage is placed from a fixed seed instead.
	if OS.get_environment("SHOT_CRITTERS") != "1":
		for child in world.get_children():
			if child is Critters or child is Wanderers or child is TrailPassers:
				child.process_mode = Node.PROCESS_MODE_DISABLED
				child.visible = false
	GameClock.season = int(_env("SHOT_SEASON", "1"))
	if OS.get_environment("SHOT_DAY") != "":
		GameClock.day = int(OS.get_environment("SHOT_DAY"))
	GameClock.paused = true
	var dir := _env("SHOT_DIR", "user://")
	var regions: PackedStringArray = _env("SHOT_REGIONS", ",".join(TOUR)).split(",", false)
	var hours: PackedStringArray = _env("SHOT_HOURS", "10,19.5,22").split(",", false)
	var spawns: PackedStringArray = OS.get_environment("SHOT_SPAWNS").split(",", false)
	# name -> [position, true when it is in region pixels]
	var points := {}
	for pair in [["SHOT_POINTS", true], ["SHOT_AT", false]]:
		for spec in OS.get_environment(pair[0]).split(";", false):
			var parts := spec.split(":")
			var xy := parts[1].split(",")
			points[parts[0]] = [Vector2(float(xy[0]), float(xy[1])), pair[1]]
	if not points.is_empty():
		spawns = PackedStringArray(points.keys())
	var prefix := OS.get_environment("SHOT_PREFIX")
	var shot_frame := Engine.get_process_frames()
	for region_id in regions:
		for spawn in (spawns if not spawns.is_empty() else PackedStringArray(["arrival"])):
			await world.go_to_region(region_id, "arrival" if points.has(spawn) else spawn)
			# the trip runs the clock: stop it again, on a whole tick (see below)
			GameClock.paused = true
			GameClock._elapsed = 0.0
			if points.has(spawn):
				var at: Vector2 = points[spawn][0]
				world.player.global_position = (world.region as Node2D).to_global(at) if points[spawn][1] else at
				world._camera().reset_smoothing()
			elif world.region.get_spawn(spawn) == null:
				# a room or an area without one: where the first spawn puts you
				var first: Marker2D = null
				for parent_path in ["Markers", "Map/Spawns", "Spawns"]:
					var parent: Node = world.region.get_node_or_null(parent_path)
					if first == null and parent and parent.get_child_count() > 0 and parent.get_child(0) is Marker2D:
						first = parent.get_child(0)
				if first:
					world.player.global_position = first.global_position
					world._camera().reset_smoothing()
			world.hud.visible = false
			var place := region_id if spawns.is_empty() else "%s_%s" % [region_id, spawn]
			for hour in hours:
				# Shaders animate from TIME (the water's waves and glints),
				# which can't be reset, and it counts frames (1/60 s each with
				# --fixed-fps). Loading an area takes a few frames more or
				# less from run to run, so each picture waits for a set frame
				# number instead: every run then catches the water at the same
				# point of its waves.
				shot_frame += LOAD_FRAMES if hour == hours[0] else HOUR_FRAMES
				if Engine.get_process_frames() > shot_frame:
					push_warning("renderer tour: %s took past frame %d; its water may differ between runs" % [place, shot_frame])
					shot_frame = Engine.get_process_frames()
				while Engine.get_process_frames() < shot_frame:
					await get_tree().process_frame
				GameClock.minutes = roundi(float(hour) * 60.0)
				GameClock.paused = true
				# The part of a tick gone by (GameClock._elapsed) is left from
				# whenever the clock last ran (the trip there): smooth_minutes()
				# adds it, and the sun, the high-country cloud build and people
				# walking to time read that. It differed from run to run, so
				# Tuolumne's cloud shadows and a walker moved between renderers.
				GameClock._elapsed = 0.0
				_restart_animations(world)
				# The cloud shadows drift from a random start (CloudShadows
				# calls randf()), and jump with the world over each seam: by
				# Tuolumne they lay apart under Forward+ and Compatibility
				# (PR #368). Every picture puts them in one place.
				for cs in world.find_children("*", "CloudShadows", true, false):
					cs.set("_drift", Vector2(2000, 2000))
				for i in 12:
					await get_tree().process_frame
				var image := get_viewport().get_texture().get_image()
				image.save_png("%s/%s%s_%s.png" % [dir, prefix, place, hour.replace(".", "_")])
	get_tree().quit()


## Starts everything that animates from its own random numbers or its own
## clock the same way, so two runs of the tour see it at the same point:
## particles (waterfall spray) get a fixed seed and start over, animated
## sprites (waterfalls, flags) go back to their first frame, and the global
## random numbers start from a fixed seed. Frames run at a fixed 1/60 s, so
## the 12 frames before a picture then give the same picture every run.
func _restart_animations(root: Node) -> void:
	seed(20261201)
	var pending: Array[Node] = [root]
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		pending.append_array(node.get_children())
		if node is CPUParticles2D or node is GPUParticles2D:
			node.use_fixed_seed = true
			node.seed = 1
			node.restart()
		elif node is AnimatedSprite2D:
			var was_playing: bool = node.is_playing()
			node.frame = 0
			node.frame_progress = 0.0
			if was_playing:
				node.play()
		elif node is NightLight or node is Station:
			# A fire's light and flame flicker from a random start
			# (NightLight._phase) or from when the area loaded
			# (Station._flicker): Little Yosemite Valley's fire ring at 22:00
			# was bright in one run and dim in the next, over 1% of the picture.
			node.set("_phase", 0.0)
			node.set("_flicker", 0.0)
		elif node is FrameCycle:
			node.set("_time", 0.0)
