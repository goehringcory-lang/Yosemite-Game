extends Node2D
## Runs the game. Shows one region at a time (a hub such as Yosemite Valley,
## or a smaller area such as the Lamon Homestead), moves the player between
## them, and handles travel and the sleep / new-day sequence.
##
## Other systems reach World through the "world" group, for example:
##   get_tree().call_group("world", "go_to_region", "glacier_point", "apron_top")

signal region_changed(region: Region)
## The player walked over a seam into the region laid beside theirs: it and
## everything with it moved by [param shift] to put the new one at the
## origin, so nothing moved on screen. Anything kept in world pixels outside
## the regions (weather, birds, prints in the snow, calls) moves with it, and
## keeps what's on screen instead of starting afresh as at a door. Sent just
## before region_changed.
signal seam_crossed(shift: Vector2)

## Seen the morning after the player passes out (an Easter egg): the bears
## came by, and the pack was zipped, so nothing is lost.
const BEAR_TRACKS_MESSAGE := "Bear tracks by the fence this morning. Your pack was zipped."
## Seconds to let the "passed out" message show before the tracks message.
const BEAR_TRACKS_DELAY := 3.8
## Regions that are gone, and where a save made in one picks up instead.
## The big Valley map became separate areas joined by trail scenes.
const RETIRED_REGIONS := {"yosemite_valley": "yosemite_village"}
## A saved spot this far off its map's ground (a seam's overlap, an edge
## being walked over) still counts as on the map when the save loads.
const SAVE_SLACK := 256.0
## The next region is laid beside this one once the player is this close (in
## pixels) to a seam, and taken away again past SEAM_FAR.
const SEAM_NEAR := 720.0
const SEAM_FAR := 960.0
## The hubs down the road load ahead only while video memory for pictures
## is under this (bytes); past it they load behind the trip fade instead.
const PRELOAD_HUBS_UNDER := 768 * 1048576
## How many regions left behind keep their ground pictures (the rest give
## them back until they're next laid out): on High, and on Low.
const KEEP_PICTURES := 6
const KEEP_PICTURES_LOW := 3
## The seam laid out now counts as this much nearer than another on the same
## edge, so walking along an edge where two regions meet it doesn't flick
## between them.
const SEAM_SWAP := 160.0
## Walking into a seam whose region past it is still loading, the player
## waits at the edge this long (ms) for it before it's set up all at once.
const SEAM_WAIT_MS := 1500
## Within this many pixels of a seam, looks that differ between the two areas
## and fill the whole screen (the morning mist, the high country's air) mix
## toward the next area's, half and half at the edge itself, so they don't
## switch over as the player crosses (see seam_share).
const SEAM_BLEND := 320.0
## Arriving within this many pixels of the way back, the player faces away
## from it (see _face_away_from_way_back).
const FACE_AWAY_NEAR := 160.0
## How far a camera limit the view is up against opens a tick (see
## _fit_limits): a little over walking pace.
const LIMIT_EASE := 4
## How far short of a limit that is opening the camera's aim may be and
## still count as heading past it (see _fit_limits).
const LIMIT_LAG := 48.0
## Longest wait (seconds) for a first-visit title card to finish before the
## line greeting you after a trip (see _greet_arrival).
const ARRIVAL_LINE_WAIT := 4.0
## Seconds a seam's area takes to fade in or out when another takes its
## place walking along an edge.
const SWAP_FADE := 0.4
## In an area placed in the ValleyAtlas, the other atlas areas are laid out
## too (besides the seam's) once their ground comes this near the view
## (pixels: a few seconds' walk ahead of it showing), and taken away past
## EXTRA_FAR.
const EXTRA_NEAR := 240.0
const EXTRA_FAR := 400.0
## On a bike the ground goes by faster than on foot, so all of the areas
## above are read, set up and laid out this many pixels sooner (some two
## seconds' ride).
const BIKE_AHEAD := 720.0
## Where the player was when the limits were last fitted (see _fit_limits).
var _limits_from := Vector2.INF

## The region the player is in.
var region: Region
## Where the player last arrived, by a door, a fade, a trip or over a seam
## (see use_exit).
var _arrived_at := Vector2.INF
## The forage spawner in the current region, if it has one. Hubs give theirs
## a unique name (Forage_<hub id>), so look for it by type.
var forage: ForageSpawner:
	get:
		if region == null:
			return null
		for child in region.entities.get_children():
			if child is ForageSpawner:
				return child
		return null

## Regions visited this session, by id. They stay in memory while the player
## is elsewhere, so anything that changed in them is still there on return.
var _regions: Dictionary = {}
## Region scenes loaded in the background before the player needs them, so
## walking through a door or driving to a hub doesn't stall on reading the
## scene: paths waiting their turn, the one loading now, and the finished
## scenes (path -> PackedScene) until the region is first entered.
var _preload_queue: Array[String] = []
var _preloading := ""
var _preloaded: Dictionary = {}
## What is read with each region scene (see _extra_loads), by scene path, and
## the date it was worked out for (the snow wants other pictures by the day).
var _extra: Dictionary = {}
var _extra_date := -1
## Normal maps and snowed pictures loaded in the background, held until used
## (see _extra_loads).
var _warm: Dictionary = {}
## What World let go of, freed a piece a frame (_let_go_a_little): scenes and
## pictures loaded ahead that aren't wanted any more, and regions whose
## ground pictures are to be given back.
var _letting_go: Array = []
var _to_release: Array[Region] = []
## Tests set this to keep fewer (or more) pictures than KEEP_PICTURES.
var keep_pictures := -1
## Regions entered, the latest first (see _budget_textures).
var _recent: Array[String] = []
## A seam crossed this tick, and where the camera's smoothing had got to,
## in the new region's pixels (see _hand_camera_over).
var _crossed := false
var _crossed_view := Vector2.ZERO
## Regions part way through their first set-up (see _set_up_step).
var _setting_up: Dictionary = {}
## Where regions wait while they're set up (see _staging_viewport).
var _staging: SubViewport = null
## Set once _ready has loaded the save or set up a new game: places are only
## discovered from then on.
var _started := false
## The region laid beside this one where a road runs off the map edge, while
## the player is near that edge (see Seam), so they walk across with no fade.
var seam: Seam
## The other areas laid out around this one besides the seam's, where both
## are placed in the ValleyAtlas: by region id (see _update_extras).
var _extras: Dictionary = {}
## The frame an area was last put in the world or taken out of it, and how many
## frames apart they are, walking about (_update_extras): each is a thousand
## nodes and more.
var _areas_frame := -AREAS_APART
const AREAS_APART := 3
## The frame no set-up step is done in: an area goes in or out (_may_move_area).
var _no_step_frame := -1
## The frame areas last came or went in that the camera isn't fitted to yet, or
## -1 (_fit_to_areas).
var _fit_due := -1
## The regions whose grounds thin out over their edges now (_thin_edges).
var _edged: Array[Region] = []
## The areas whose ground is carried on past its edges now (_lay_aprons).
var _aproned: Array[Region] = []
## Seam areas fading in or out as one seam gives way to another along an
## edge (Tuolumne's two trails over its east edge): region -> Tween. The
## view looks over the edge at both, so one swapped for the other in a
## frame is a pop across the screen.
var _fading: Dictionary = {}
## The frame a region was last set up a step on while walking, so two set-up
## steps never share a frame.
var _stepped_frame := -1
## Seams found so far, by region id and then exit name: a Seam, or null where
## the exit turned out not to meet the next map edge to edge.
var _seams: Dictionary = {}
var _busy := false
## True while a transition plays out (see _reveal, _step_through, _trip).
var _transitioning := false
var _transition_count := 0
var _active_cover: CanvasLayer = null
## Behind a cover (the door's picture, the black), a new place is set up
## a few steps a frame, up to this many microseconds of steps a frame, so
## the window keeps drawing; and the cover waits at most PREPARE_WAIT
## seconds on the disk before setting the rest up at once.
const PREPARE_BUDGET_USEC := 12000
const PREPARE_WAIT := 3.0
## Walking toward a seam, the next region's sprites get their lit material
## this many microseconds' worth a frame (see _set_up_step).
const LIT_BUDGET_USEC := 3000
## Opens the place left behind away going through a door.
const DOOR_WIPE := preload("res://assets/shaders/door_wipe.gdshader")
const SeasonalDressing := preload("res://scripts/world/seasonal_dressing.gd")
var _place_check := 0.0
## The door the player last went through into a room, when it was a second
## door (see remember_door): {into, from, spawn}, or empty.
var _door_back := {}
## The clock hit the pass-out hour while World or a dialogue was busy; the
## player passes out as soon as both are done.
var _curfew_pending := false
## The camp you're about to sleep in, made with the backpacking pack
## (camp_out): {"at": Vector2, "problems": Array}, or empty.
var _camp_out := {}
## Where the wilderness ranger stands when you wake up beside them.
const RANGER_BESIDE := Vector2(34, 2)

@onready var player: Player = $Player
@onready var hud: HUD = $HUD
@onready var park_map: ParkMap = $ParkMap
## The forest past the map edges, seen only beside a seam.
var backdrop := SeamBackdrop.new()
## Which areas are streamed in, and where things are across them, for
## everything outside World (see WorldStream and docs/STREAMING.md).
var stream: WorldStream
## Tilts the camera up at the cliffs; also carries its lag over a seam.
var framing := LandmarkFraming.new()
## Today's events, for the page at bedtime.
var day_log: DayLog


func _ready() -> void:
	# Cross seams after the player's tick, not before it: a walker moved to
	# another parent mid-tick misses its move that tick, and stutters.
	process_physics_priority = 1000
	stream = WorldStream.new(self)
	add_child(stream)
	add_to_group("world")
	add_to_group("persist")
	add_to_group("persist_provider")
	GameClock.curfew_reached.connect(_on_curfew)
	park_map.travel_requested.connect(travel)
	park_map.shuttle_requested.connect(_on_shuttle_requested)
	park_map.closed.connect(_set_paused.bind(false))
	day_log = DayLog.new()
	add_child(day_log)
	add_child(Critters.new())
	# the birds overhead, and the insects, rising trout and glowworms
	add_child(SkyLife.new())
	add_child(SmallLife.new())
	add_child(Bears.new())
	add_child(Deer.new())
	add_child(Bobcats.new())
	add_child(Coyotes.new())
	add_child(GrayFoxes.new())
	add_child(Bighorns.new())
	add_child(Porcupines.new())
	add_child(Raccoons.new())
	add_child(Owls.new())
	add_child(Falcons.new())
	add_child(RescueField.new())
	# today's happenings around the park, in the area you're in
	add_child(HappeningField.new())
	# people met on the trail out in the wilderness, and trail tales' people
	add_child(TrailTaleField.new())
	# hikers, backpackers and runners passing you on the trails
	add_child(TrailPassers.new())
	# HUFF crew's secret off-trail forest party after 10 PM
	add_child(HuffPartyField.new())
	# the High Sierra Camps dressed for their summer festivals
	add_child(CampFestivalField.new())
	# ...and, early in summer, the crew putting a camp up before it opens
	add_child(CampSetupCrew.new())
	# ...and the crews' own traditions round those parties (CrewTraditions)
	add_child(CrewTraditionsField.new())
	# ...and every other day: guests coming and going, the rest of the crew
	# at work and, late, round their own fire out of camp (CampLife)
	add_child(CampLife.new())
	# people walking between the Valley's areas on days of their own
	add_child(Travelers.new())
	seam_crossed.connect(Sound.shift_calls)
	add_child(Rustle.new())
	add_child(Footprints.new())
	add_child(Breath.new())
	add_child(CanopyFall.new())
	add_child(Wind.new())
	add_child(StringLights.new())
	player.add_child(Lantern.new())
	add_child(WaterSurface.new())
	add_child(LakeIce.new())
	add_child(SunLight.new())
	add_child(OutdoorSky.new())
	add_child(RadianceGI.new())
	add_child(AirGlow.new())
	add_child(HD2DPost.new())
	add_child(AtmosphericMotes.new())
	add_child(RoomLight.new())
	add_child(RoomVignette.new())
	add_child(GraphicsWatch.new())
	add_child(framing)
	add_child(DepthLayers.new())
	add_child(backdrop)
	# The camera eases to its limits, so when a seam opens the view over the
	# edge (or closes it) it pans there instead of jumping.
	_camera().limit_smoothed = true
	LitSprites.attach_sprite(player.sprite)
	# before the save loads, so it gets back which moments were seen
	add_child(StoryMoments.new())
	# the story's chapter cards, and which chapter this game has reached
	add_child(Chapters.new())
	var first_day := FirstDay.new()
	add_child(first_day)
	var saved := SaveManager.peek_node(name)
	var saved_region := str(saved.get("region", Park.HOME_REGION))
	var start: String = RETIRED_REGIONS.get(saved_region, saved_region)
	if not ResourceLoader.exists(region_scene_path(start)):
		start = Park.HOME_REGION
	# A loaded save puts the player back where they were; this is the fallback.
	var fallback_spawn := "arrival"
	if start == Park.HOME_REGION:
		fallback_spawn = Park.HOME_SPAWN
	elif start == Cabin.ROOM_REGION:
		fallback_spawn = CabinRoom.BED_SPOT
	_enter_region(start, fallback_spawn)
	var fallback := player.global_position
	if not SaveManager.load_game():
		SaveManager.clear_pending()
		NewGame.reset()
		first_day.start_new_game()
		if forage:
			forage.respawn()
		# arriving in the Valley the evening before day one (a New Game
		# from the title screen)
		if Opening.should_play():
			add_child.call_deferred(Opening.new())
		Opening.from_title = false
	else:
		# The save put the player back where they were, off the fallback
		# spawn. Saved in an area that has since gone (or been replaced),
		# the spot means nothing here: start from the fallback. Saved on a
		# spot that is off the map now, or that something now stands on (an
		# update moved a fence or added a tent), step them clear.
		if start != saved_region:
			player.global_position = fallback
		elif not region.get_bounds().grow(SAVE_SLACK).has_point(region.to_local(player.global_position)):
			player.global_position = fallback
		_arrived_at = player.global_position
		_update_seam(true)
		_fit_camera()
		_settle_view()
		_unstick_player()
		stream.reanchor()
	Achievements.settle()
	player.apply_look() # the look saved with the game just loaded, if any
	hud.bind_player(player)
	Sound.set_ambience("world")
	add_child(Journal.new())
	add_child(PauseMenu.new())
	add_child(LookAway.new())
	add_child(AutoSave.new(self))
	add_child(ProblemReport.new())
	# the camera Ansel Adams lends you, and the album its prints go in
	add_child(CameraView.new())
	add_child(PhotoAlbum.new())
	_started = true
	_update_location()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		# Collect a background load still running, so it doesn't outlive World.
		if _preloading != "":
			ResourceLoader.load_threaded_get(_preloading)
		for cached: Region in _regions.values() + _setting_up.values():
			if is_instance_valid(cached) and cached.get_parent() == null:
				cached.free()


func _process(delta: float) -> void:
	if _crossed:
		_hand_camera_over()
	# Not under a screen that holds the player (the gear tent, the rock bar):
	# closing it mid-fade would hand the player back while asleep.
	if _curfew_pending and not _busy and not _dialogue_open() and player.can_act:
		sleep(true)
	_pump_preload()
	_let_go_a_little()
	_update_seam()
	_update_extras()
	_place_check -= delta
	if _place_check <= 0.0:
		_place_check = 0.25
		_update_location()


func _on_curfew() -> void:
	_curfew_pending = true


## True while a conversation, shop, or cooking menu is on screen.
func _dialogue_open() -> bool:
	return get_tree().get_nodes_in_group("dialogue_box").any(func(box: Node) -> bool: return not box.is_queued_for_deletion())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("map") and not _busy and player.can_act:
		open_map()
		get_viewport().set_input_as_handled()
		return
	# Debug shortcuts, only in editor/debug builds.
	if not OS.is_debug_build() or not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.keycode:
		KEY_F2:
			GameClock.advance_minutes(60)
		KEY_F3:
			sleep()
		KEY_F4:
			Park.unlock_hub("glacier_point")
			go_to_region("glacier_point", "arrival")


const REGION_DIR := "res://scenes/regions/"


static func region_scene_path(id: String) -> String:
	return REGION_DIR + "%s.tscn" % id


## Opens the map to look around. Travel starts from kiosks and road exits.
func open_map() -> void:
	if _busy:
		return
	_set_paused(true)
	park_map.open(region, player.global_position, false)


## Opens the map ready to travel, with [param preselect] highlighted.
func open_travel_map(preselect := "") -> void:
	if _busy:
		return
	_set_paused(true)
	park_map.open(region, player.global_position, true, preselect)


## Opens the park map to plan a trip from the found point [param from_id]
## (Trailheads). Returns what was picked: a point's id, "map", "read" or "".
func open_trip_map(from_id: String, with_map := false, can_read := false) -> String:
	if _busy:
		return ""
	_set_paused(true)
	park_map.open_trips(region, player.global_position, from_id, with_map, can_read)
	return await park_map.trip_picked


## Opens the Valley map to choose a shuttle stop. [param stop_name] is the
## stop the player is standing at.
func open_shuttle_map(stop_name: String) -> void:
	if _busy:
		return
	_set_paused(true)
	park_map.open_shuttle(region, player.global_position, stop_name)


func _on_shuttle_requested(stop: Dictionary) -> void:
	go_to_region(stop.region, stop.spawn, ShuttleStop.RIDE_MINUTES, {"title": "Valley shuttle", "shuttle": true})


## Called by a BuildingDoor the player is going through. A second door into
## the same room (BuildingDoor.exit_spawn) is remembered, so walking back out
## of the room comes out at that door, not the building's first one.
func remember_door(door: BuildingDoor) -> void:
	_door_back = {}
	if door.exit_spawn != "" and region:
		_door_back = {"into": door.target_region, "from": region.region_id, "spawn": door.exit_spawn}


## Called by a RegionExit the player walked into.
func use_exit(exit: RegionExit) -> void:
	if _busy or not player.can_act:
		return
	# Still standing where they arrived, and not really in it: physics still
	# sees them where they stood in the last place, at the same spot as this
	# exit (the rooms' doors all sit at the bottom middle, and Four Mile's
	# road east is where Bridalveil's road east was). Going now would carry
	# them straight on through, place after place.
	if region.is_ancestor_of(exit) and player.global_position.distance_to(_arrived_at) < 2.0 \
			and exit.overlaps_body(player) and not exit.touches(player):
		exit.watch(player)
		return
	# The next region is laid out past this edge, or this is its own exit
	# back: walk on across (see _physics_process). Called for an exit the
	# player isn't standing at (from a script), it takes them there anyway.
	if seam and (not region.is_ancestor_of(exit) or (exit.target_region == seam.neighbor.region_id \
			and (region.to_local(exit.global_position) - seam.point).length() < Seam.CORRIDOR \
			and player.global_position.distance_to(exit.global_position) < Seam.CORRIDOR)):
		return
	# An edge that is a seam, reached before the region past it was laid out
	# (it was still loading, or the player came straight off a fade beside
	# it): lay it out now and let them walk on over, rather than cutting to
	# the far side. A moment's set-up, not a jump to somewhere else.
	if region.is_ancestor_of(exit) and exit in _seam_exits(region) and _at_exit(exit):
		# not mid-physics (exits fire there), where the maps can't change
		_seam_or_exit.call_deferred(exit)
		return
	_take_exit(exit)


## Lays out the seam through [param exit], or, where the maps don't meet
## edge to edge, takes it. A region past it that isn't set up yet is loaded
## first and set up a step a frame (see _update_seam) while the player waits
## at the edge, so the game doesn't stall a frame on it; only if that takes
## too long is it set up all at once.
func _seam_or_exit(exit: RegionExit) -> void:
	var id := exit.target_region
	if not _regions.has(id):
		var path := region_scene_path(id)
		if not _region_ready(id) and _preloading != path:
			_preload_queue.erase(path)
			_preload_queue.push_front(path)
		var waited := 0
		while not _regions.has(id) and waited < SEAM_WAIT_MS and _at_exit(exit):
			var start := Time.get_ticks_msec()
			await get_tree().process_frame
			waited += Time.get_ticks_msec() - start
	if _busy or not is_instance_valid(exit) or not region.is_ancestor_of(exit) or not _at_exit(exit):
		return
	var found := _seam_for(exit)
	if found:
		if not _same_seam(found, seam):
			_lay_seam(found)
	else:
		_take_exit(exit)


## Is the player standing at [param exit] (not using it from a script)?
func _at_exit(exit: RegionExit) -> bool:
	return player.global_position.distance_to(exit.global_position) < Seam.CORRIDOR


func _take_exit(exit: RegionExit) -> void:
	if not exit.is_open_now():
		hud.show_message(exit.closed_message())
		return
	if exit.target_region != "":
		var spawn := exit.target_spawn
		if _door_back.get("into", "") == region.region_id and _door_back.get("from", "") == exit.target_region:
			spawn = str(_door_back.spawn)
		_door_back = {}
		if exit.minutes > 0:
			_drive_road(exit, spawn)
		else:
			# out of a room through its door (a cave has none)
			if region.indoors and not region.region_id.contains("cave"):
				Sound.play("door", -4.0, 0.06)
			go_to_region(exit.target_region, spawn)
	elif exit.drive_to != "":
		_drive_on(exit)
	elif exit.travel_to != "":
		open_travel_map(exit.travel_to)
	elif exit.message != "":
		hud.show_message(exit.message)


## A road some way to the next region, like Big Oak Flat Road up to Crane
## Flat: the clock moves on by the drive.
func _drive_road(exit: RegionExit, spawn: String, to_region := "") -> void:
	if GameClock.is_too_late_for(exit.minutes):
		hud.show_message("It's too late to set out on %s tonight." % exit.label)
		return
	var to := to_region if to_region != "" else exit.target_region
	await go_to_region(to, spawn, exit.minutes, {"title": exit.label, "miles": exit.miles, "drive": true})


## The Tioga Road with the snow lying on it, from one stop to the next on
## cross-country skis (SkiTouring): hours, where the drive is minutes.
func _ski_road(exit: RegionExit) -> void:
	var minutes := SkiTouring.road_minutes(exit.miles, exit.minutes)
	if GameClock.is_too_late_for(minutes):
		hud.show_message("It's %s on skis from here. It's too late to set out today." % Park.format_minutes(minutes))
		return
	await go_to_region(exit.stop_region, exit.stop_spawn, minutes, {"title": exit.label, "on_foot": true, "skis": true})


## True while you're up in the high country (HighCountry.REGIONS) and heading
## out of it (to = the place or hub you're bound for): the snow that shuts the
## Tioga Road keeps people out, never in, so the way down stays open to
## someone caught up there by the first storm of winter, but not the way on.
func snow_lets_you_out(to: String) -> bool:
	return region != null and HighCountry.snow_lets_out(region.region_id, to)


## A road that carries straight on to another hub, without the map: the
## leg's closures and locks hold as they do on the map, and the exit's
## minutes and miles are what is left of the drive from here.
func _drive_on(exit: RegionExit) -> void:
	var leg := Park.best_leg(region.hub_id, exit.drive_to, "drive")
	if exit.stop_region != "" and not leg.get("locked", false) and SkiTouring.skis_road(region.region_id, exit.stop_region):
		_ski_road(exit)
		return
	if leg.is_empty() and exit.stop_region != "":
		# A stop on a road inside this hub's own country (White Wolf east to
		# the Yosemite Creek bridge, both under Tuolumne's hub): no leg
		# between hubs to hold, so the road's own seasonal closure does.
		if exit.closure != "" and not Park.is_open(exit.closure) and not snow_lets_you_out(exit.drive_to):
			hud.show_message(SkiTouring.shut_text(exit.closure))
			return
		_drive_road(exit, exit.stop_spawn, exit.stop_region)
		return
	if leg.is_empty():
		open_travel_map(exit.drive_to)
		return
	if not leg.open and not (snow_lets_you_out(exit.drive_to) and Park.is_hub_unlocked(leg.to)):
		var on_skis: bool = exit.stop_region != "" and HighCountry.is_high(exit.stop_region) and not leg.locked
		hud.show_message(leg.closed_reason + (SkiTouring.hint() if on_skis else ""))
		return
	if exit.stop_region != "":
		_drive_road(exit, exit.stop_spawn, exit.stop_region)
		return
	if exit.minutes > 0:
		leg.minutes = exit.minutes
		leg.miles = exit.miles
	travel(leg)


## Moves the player to a spawn point in another region. Use this for doors
## between a hub and its smaller areas, and for climbs that end somewhere
## new. A way that takes no time (a door, a gate) steps straight through
## (see _step_through); one that takes [param minutes] fades, and advances
## the clock (see _trip).
##
## [param trip_info] ({title, on_foot, shuttle, drive}) says how a timed trip
## went, for the sounds of setting off and arriving and the line that greets
## you (see arrival_line). A trip without it (a climb's walk off, a story
## moment) passes quietly. Miles are taken but never shown.
func go_to_region(id: String, spawn_name := "arrival", minutes := 0, trip_info := {}) -> void:
	if _busy:
		return
	if minutes == 0:
		await _step_through(id, spawn_name)
		return
	await _trip(id, spawn_name, minutes, trip_info)


func _clear_door_cover() -> void:
	if is_instance_valid(_active_cover):
		var old := _active_cover
		_active_cover = null
		if old.get_parent():
			old.get_parent().remove_child(old)
		old.queue_free()


func _begin_transition() -> void:
	_transition_count += 1
	_transitioning = true


func _end_transition() -> void:
	_transition_count = maxi(_transition_count - 1, 0)
	_transitioning = _transition_count > 0


## A trip that takes [param minutes]: the screen fades to black, the new
## place is set up and laid out under it, the clock moves on once by the
## whole trip, and the black lifts off the new place. No map is shown.
func _trip(id: String, spawn_name: String, minutes: int, info := {}) -> void:
	_busy = true
	_clear_door_cover()
	_set_paused(true)
	var kind := trip_kind(info)
	# start reading the new place off the disk now, while the screen fades
	_want_loaded(id)
	TripSounds.set_off(kind)
	await hud.fade_to_black()
	await _prepare_region(id)
	if minutes > 0:
		GameClock.advance_minutes(minutes)
	_enter_region(id, spawn_name, true)
	await _settle_seams()
	await _unstick_player()
	TripSounds.arrive(kind)
	await _reveal()
	_set_paused(false)
	_busy = false
	if kind != "":
		_greet_arrival(arrival_line(minutes, info, GameClock.get_time_string()))


## How a trip went, from its [param info]: "drive", "shuttle", "foot", or ""
## for a trip that says nothing of itself.
static func trip_kind(info: Dictionary) -> String:
	if info.is_empty():
		return ""
	if info.get("shuttle", false):
		return "shuttle"
	if info.get("on_foot", false):
		return "foot"
	return "drive"


## The line that greets you after a trip: how you came and the time now, so
## the hours that passed under the fade are told, not just jumped
## ("A 35 min drive on Big Oak Flat Road. You got in at 3:40 PM."). Never
## the miles.
static func arrival_line(minutes: int, info: Dictionary, clock: String) -> String:
	var length := Park.format_minutes(minutes)
	var title := str(info.get("title", "")).strip_edges()
	# one road or trail by name; a string of them ("Wawona Road and Glacier
	# Point Road") is too long a line
	if title.contains(" and ") or title.contains(","):
		title = ""
	var how := ""
	match trip_kind(info):
		"shuttle":
			how = "%s on the %s" % [length, title if title != "" else "Valley shuttle"]
		"foot":
			if (title.contains("Trail") and not title.contains("Trailhead")) or title.contains("Cables"):
				how = "%s on the %s" % [length, title.trim_prefix("the ").trim_prefix("The ")]
			else:
				how = "A %s walk" % length
		"drive":
			if title.contains("Road") or title.contains("Highway") or title.contains("Drive"):
				how = "A %s drive on %s" % [length, title]
			else:
				how = "A %s drive" % length
		_:
			return ""
	return "%s. You got %s at %s." % [how, "off" if trip_kind(info) == "shuttle" else "in", clock]


## Shows [param line] once the new place is in view, after its first-visit
## title card (which says where you are) has had its moment.
func _greet_arrival(line: String) -> void:
	if line == "":
		return
	var waited := 0.0
	while hud.arrival_title != null and hud.arrival_title.is_showing() and waited < ARRIVAL_LINE_WAIT:
		await get_tree().create_timer(0.1).timeout
		waited += 0.1
	if is_inside_tree() and not _busy:
		hud.show_message(line)


## Under the cover, waits for the new place to draw evenly, then wipes the
## cover away (see Transition).
func _reveal() -> void:
	_begin_transition()
	await _settle()
	await hud.fade_from_black()
	_end_transition()


## Goes through a door, gate or short way that takes no time: the new place
## is laid out under a picture of the last frame here, which then opens away
## from where the player stands (door_wipe.gdshader). No dark screen, and
## the player walks on as soon as they're through.
func _step_through(id: String, spawn_name: String) -> void:
	_busy = true
	_clear_door_cover()
	_set_paused(true)
	var picture := await _snapshot()
	var cover: CanvasLayer = null
	if picture:
		cover = _door_cover(picture)
		_active_cover = cover
		# Under the still picture: set the new place up, lay it out, and let
		# its first slow frames pass before the picture opens away.
		await _prepare_region(id)
	_enter_region(id, spawn_name, cover != null)
	if cover:
		await _settle_seams()
	await _unstick_player()
	if cover == null:
		_set_paused(false)
		_busy = false
		return
	# The picture of the old place stays up until the new one draws evenly,
	# then opens over smooth frames (see Transition).
	_begin_transition()
	await _settle()
	_set_paused(false)
	_busy = false
	if is_instance_valid(cover) and cover.is_inside_tree():
		var wipe := (cover.get_child(0) as CanvasItem).material as ShaderMaterial
		var at := player.get_global_transform_with_canvas().origin / get_viewport().get_visible_rect().size
		wipe.set_shader_parameter("center", at.clamp(Vector2.ZERO, Vector2.ONE))
		await Transition.run(cover, Transition.DOOR_TIME, func(t: float) -> void: wipe.set_shader_parameter("progress", t))
	_end_transition()
	if _active_cover == cover:
		_active_cover = null
	if is_instance_valid(cover):
		cover.queue_free()


## The last frame drawn, as a texture, once it is drawn, or null where
## nothing is drawn (headless, in the tests).
func _snapshot() -> Texture2D:
	# Either way, wait for the frame to finish: a door is often walked into
	# during physics, where the region can't be swapped.
	if DisplayServer.get_name() == "headless":
		await get_tree().process_frame
		return null
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	return ImageTexture.create_from_image(image) if image and not image.is_empty() else null


## Lays [param picture] over the whole view, under the HUD.
func _door_cover(picture: Texture2D) -> CanvasLayer:
	var cover := CanvasLayer.new()
	cover.name = "DoorCover"
	cover.layer = hud.layer
	var rect := TextureRect.new()
	rect.texture = picture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var view := get_viewport().get_visible_rect()
	rect.position = view.position
	rect.size = view.size
	var wipe := ShaderMaterial.new()
	wipe.shader = DOOR_WIPE
	wipe.set_shader_parameter("rect_size", view.size)
	rect.material = wipe
	cover.add_child(rect)
	add_child(cover)
	move_child(cover, hud.get_index())
	return cover


## Drives along one of the routes from Park.legs_from().
func travel(leg: Dictionary) -> void:
	if _busy or not leg.open:
		return
	var hub := Park.get_hub(leg.to)
	if GameClock.is_too_late_for(int(leg.minutes)):
		hud.show_message("It's too late to set out for %s tonight." % hub.display_name)
		return
	# Some hubs greet drivers in a smaller area, like Yosemite Village.
	var arrive_in: String = hub.arrival_region if hub.arrival_region != "" else leg.to
	await _trip(arrive_in, leg.spawn, int(leg.minutes), {"title": str(leg.get("via", "")), "miles": leg.miles, "drive": true})


## Ends the day. You wake up at home in your cabin, beside the bed, unless [param camp_spawn] names a
## spot in this region where you pitched your tent for a night out in the
## backcountry (BackcountryCamp): then you wake up there, and the morning
## says what became of your food.
func sleep(passed_out := false, camp_spawn := "", extra_nights := 0) -> void:
	if _busy:
		return
	# a camp made anywhere with the backpacking pack (camp_out)
	var camp := _camp_out
	_camp_out = {}
	if passed_out:
		camp = {}
		Friendship.note_news("passout", "late")
	_busy = true
	_clear_door_cover()
	_curfew_pending = false
	_set_paused(true)
	# Down you go, eyes shut, as the screen goes dark.
	player.lie_down(true)
	Emote.pop(player, "sleep")
	Sound.play("sleep", -3.0, 0.0)
	await hud.fade_to_black()
	await show_day_summary()

	var fell_asleep_at := ""
	var message_extra := ""
	var wake_spawn := Park.HOME_SPAWN
	var night_out := ""
	if not camp.is_empty():
		wake_spawn = ""
		# a clean camp keeps its food in the canister; a bad one meets the
		# ranger in the morning, who takes it all anyway
		if camp.problems.is_empty():
			Backpacking.mark(Backpacking.CLEAN_CAMP)
			night_out = "You packed up and left no trace. " + Backcountry.night_out() + QuestSights.night(region.region_id)
	elif camp_spawn != "" and not passed_out:
		wake_spawn = camp_spawn
		# a bunk in a ski hut keeps you and your food indoors
		night_out = WinterHuts.morning(region.region_id)
		if night_out == "":
			night_out = Backcountry.night_out() + QuestSights.night(region.region_id)
	elif region.region_id == Cabin.ROOM_REGION:
		# home in your own bed: wake up beside it
		wake_spawn = CabinRoom.BED_SPOT
	else:
		# anywhere else, you wake up at home all the same: in your cabin
		if region.region_id != Park.HOME_REGION:
			fell_asleep_at = _location_name()
			if passed_out and Backcountry.is_backcountry(region.region_id):
				fell_asleep_at = "backcountry:" + fell_asleep_at
		wake_spawn = CabinRoom.BED_SPOT
		_enter_region(Cabin.ROOM_REGION, CabinRoom.BED_SPOT)
	if extra_nights > 0:
		# sleeping through the winter: every day still turns over (food spoils,
		# the seasons change), you just don't see them
		GameClock.skipping = true
		for i in extra_nights:
			GameClock.start_new_day()
		GameClock.skipping = false
	GameClock.start_new_day()
	# a night out: first-light work wants one where it is (Restoration)
	if night_out != "" or not camp.is_empty():
		Restoration.woke_out(region.region_id)
	# up all night at a High Sierra Camp's after-party: the morning comes
	# early (CrewTraditions)
	var crew_morning := CrewTraditions.take_morning()
	if not crew_morning.is_empty():
		GameClock.minutes = int(crew_morning.start)
		GameClock.time_changed.emit(GameClock.hour, GameClock.minute)
	if extra_nights > 0:
		message_extra = "You slept through to %s %d. The Tioga Road is open." % [GameClock.SEASON_NAMES[GameClock.season], GameClock.day]
	if forage:
		await forage.respawn()
	# A new season brings up different plants for the press book.
	var plants := PlantSpawner.attach(region)
	if plants:
		await plants.refresh()
	player.global_position = camp.at if not camp.is_empty() else region.get_spawn(wake_spawn).global_position
	var ranger: Sprite2D = null
	if not camp.is_empty() and not camp.problems.is_empty():
		# standing over your tent when you wake
		ranger = Backpacking.ranger_figure()
		region.entities.add_child(ranger)
		ranger.global_position = player.global_position + RANGER_BESIDE
	player.lie_down(false)
	player.facing = Vector2i.DOWN
	player.interaction_area.position = Vector2(player.facing) * 24.0
	_update_seam(true)
	_fit_camera()
	_settle_view()
	await _unstick_player()
	var saved := SaveManager.save_game()

	await _reveal()
	if ranger:
		var morning := Backpacking.ranger_morning(camp.problems)
		player.facing = Vector2i.RIGHT
		await DialogueBox.say_to(player, morning.lines)
		night_out = morning.summary
		saved = SaveManager.save_game()
		if is_instance_valid(ranger):
			ranger.frame = CharacterSheet.frame(ranger.texture, Vector2i.RIGHT, CharacterSheet.Col.STEP_A)
			var leave := ranger.create_tween()
			leave.tween_property(ranger, "global_position", ranger.global_position + Vector2(140, 0), 1.6)
			leave.parallel().tween_property(ranger, "modulate:a", 0.0, 1.6)
			leave.tween_callback(ranger.queue_free)
	# a night at a High Sierra Camp whose page you came for: it's waiting
	# at breakfast (GuardianRounds.breakfast_talk)
	var breakfast := GuardianRounds.breakfast_talk()
	if not breakfast.is_empty():
		await DialogueBox.say_to(player, breakfast)
		saved = SaveManager.save_game()
	# word of someone who passed away in the night (Memorials), once
	var passed := Memorials.take_news()
	if not passed.is_empty():
		if DisplayServer.get_name() != "headless":
			await DialogueBox.say_to(player, passed)
		saved = SaveManager.save_game()
	player.pose("arms_up", 1.0) # a morning stretch
	var save_status := "Your game was saved." if saved else "Couldn't save. Check that the game can write to its save folder."
	var message := "Good morning! " + save_status
	if night_out != "":
		message = "Good morning in %s! %s\n%s" % [region.display_name, save_status, night_out]
	elif passed_out and fell_asleep_at.begins_with("backcountry:"):
		message = "You fell asleep on the trail at %s. A ranger on patrol walked you down and drove you home to your cabin." % fell_asleep_at.trim_prefix("backcountry:")
	elif passed_out and fell_asleep_at != "":
		message = "You fell asleep at %s. A ranger drove you home to your cabin." % fell_asleep_at
	elif passed_out:
		message = "You stayed out too late and passed out..."
	if not crew_morning.is_empty():
		message = "%s %s" % [crew_morning.text, save_status]
	if GuardianFeast.morning_after:
		GuardianFeast.morning_after = false
		message = GuardianFeast.MORNING_AFTER + " " + save_status
	if message_extra != "":
		message += "\n" + message_extra
	var sky_note := Climate.forecast_note()
	if sky_note != "":
		message += "\n" + sky_note
	var cold_note := Warmth.morning_note()
	if cold_note != "":
		message += "\n" + cold_note
	if Perks.has("high_country_timing") and GameClock.season == GameClock.Season.SUMMER:
		var storm := HighCountry.storm_hour()
		if storm > 0.0:
			var sh := int(round(storm))
			var h12 := sh % 12
			message += "\nHigh-country forecast: afternoon storm expected over Tuolumne around %d %s." % [12 if h12 == 0 else h12, "AM" if sh < 12 else "PM"]
	if Larder.last_spoiled != "":
		message += "\n" + Larder.last_spoiled
	if Camp.last_spoiled != "":
		message += "\n" + Camp.last_spoiled
	hud.show_message(message)
	if passed_out:
		_show_bear_tracks() # once per pass-out, so it never repeats on later mornings
	_set_paused(false)
	_busy = false


## Sleeps the night where you stand, camped with the backpacking pack
## (CampSpot): you wake up at [param at] in this region. [param problems]
## are the Leave No Trace rules broken there (Backpacking.problems); with
## any, a wilderness ranger is waiting in the morning.
func camp_out(at: Vector2, problems: Array) -> void:
	if _busy:
		return
	_camp_out = {"at": at, "problems": problems}
	await sleep()


## The day's page (DaySummary), over the black, until the player goes on.
## Headless (the tests) it is skipped.
func show_day_summary() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var page := DaySummary.open(self, day_log)
	await page.closed


## The morning after passing out, once the first message has had its moment.
func _show_bear_tracks() -> void:
	await get_tree().create_timer(BEAR_TRACKS_DELAY).timeout
	if is_inside_tree():
		hud.show_message(BEAR_TRACKS_MESSAGE)
		await get_tree().create_timer(BEAR_TRACKS_DELAY).timeout
		if is_inside_tree():
			FieldLog.spot("black_bear", false, "tracks")


## Swaps regions right away (no fade). The player lands on [param spawn_name]
## if that spot exists, and otherwise keeps their position. With
## [param staged_seams] a region beside the spot that isn't set up yet is
## left for _settle_seams to lay out over the next frames.
func _enter_region(id: String, spawn_name := "", staged_seams := false) -> void:
	# whatever you were riding stays here
	player.end_ride()
	# the fires and falls here fade out instead of stopping dead
	Sound.let_go(region)
	var left := region.region_id if region else ""
	_drop_seam()
	_clear_fades()
	_clear_extras()
	var at := player.global_position
	if player.get_parent():
		player.get_parent().remove_child(player)
	if region:
		remove_child(region)
	region = _get_region(id)
	region.remove_meta("persist_nodes")
	RegionTextures.restore(region)
	add_child(region)
	move_child(region, 0)
	var spawn: Marker2D = region.get_spawn(spawn_name) if spawn_name != "" else null
	if spawn:
		at = spawn.global_position
	elif spawn_name != "":
		push_warning("Region %s has no spawn point named %s" % [id, spawn_name])
	# On the spot before joining the region: added where they stood in the
	# last one, an exit here at that spot (the rooms' doors all sit at the
	# bottom middle) would see them and fire as soon as they arrive.
	player.position = region.entities.to_local(at)
	region.entities.add_child(player)
	player.global_position = at
	_arrived_at = at
	if spawn:
		_face_away_from_way_back(left)
	# Beside a seam, lay the next region out now, while the screen is dark,
	# so the camera starts out looking over the edge.
	_update_seam(not staged_seams, staged_seams)
	_update_extras(not staged_seams)
	_fit_camera()
	_settle_view()
	_arrive()
	stream.sync()
	_warm_up(region)


## Frames the view where the player has just arrived, so it shows settled
## from the first frame: the drawn player on the player (no glide from the
## place left behind), the tilt for here and no lead, the camera's smoothing
## caught up, and the view moved there this frame (not on the camera's next
## turn, which a door's wipe or a fade would show as a slide).
func _settle_view() -> void:
	var camera := _camera()
	(player.get_node("SmoothMotion") as SmoothMotion).settle()
	framing.settle(region, player, camera)
	camera.reset_smoothing()
	camera.force_update_scroll()
	LandmarkFraming.set_offset_on_pixel(camera, camera.offset)


## All RegionDoor and RegionExit nodes in [param r], cached on the region.
static func _region_ways(r: Region) -> Array:
	if not r.has_meta("region_ways"):
		var ways: Array = []
		for node in r.find_children("*", "", true, false):
			if node is RegionDoor or node is RegionExit:
				ways.append(node)
		r.set_meta("region_ways", ways)
	return r.get_meta("region_ways")


## Through a door or along a way, the player arrives facing on into the new
## place, away from the way back to [param left] beside them, instead of
## however they faced when they left (often into the wall by the door).
func _face_away_from_way_back(left: String) -> void:
	if left == "" or left == region.region_id:
		return
	var at := player.global_position
	var nearest := FACE_AWAY_NEAR
	var away := Vector2.ZERO
	for node in _region_ways(region):
		if not is_instance_valid(node) or node.target_region != left:
			continue
		var gap := at - (node as Node2D).global_position
		var dist := gap.length()
		if dist < nearest and dist > 1.0:
			nearest = dist
			away = gap
	if away == Vector2.ZERO:
		return
	if absf(away.x) > absf(away.y):
		player.facing = Vector2i.RIGHT if away.x > 0.0 else Vector2i.LEFT
	else:
		player.facing = Vector2i.DOWN if away.y > 0.0 else Vector2i.UP
	player.interaction_area.position = Vector2(player.facing) * 24.0


## Everything that follows the player into a region, by a door or a fade or
## across a seam ([param walking]).
func _arrive(walking := false) -> void:
	# first, so everything below (and every region_changed listener) asks
	# about the weather and snow of where you are now
	Climate.arrive(region.region_id, region.hub_id)
	$DayNight.visible = not region.indoors
	Warmth.outdoors = not region.indoors
	if region.region_id == "mirror_lake" and GameClock.season == GameClock.Season.FALL:
		QuestLog.mark_event("saw_dry_mirror_lake", "Mirror Lake has dried back to a sandy meadow for the fall.")
	if forage:
		forage.refresh(walking)
	var plants := PlantSpawner.attach(region)
	if plants:
		plants.refresh()
	if not region.indoors:
		Chongo.visit(region)
	var windows := RoomWindows.attach(region)
	if windows:
		windows.walker = player
	GuideRack.attach(region)
	region_changed.emit(region)
	Calendar.entered_region(region.region_id)
	SkiTouring.arrived(region)
	_update_location()
	_preload_neighbors()
	_budget_textures()


## Region [param id], from those visited this session, or made now (with its
## story, saved state, sounds and lights) on the first visit.
func _get_region(id: String) -> Region:
	while not _regions.has(id):
		_set_up_step(id)
	return _regions[id]


## Sets region [param id] up for its first visit a step at a time, one step a
## call, so walking up to a seam never stalls a frame on it: makes it, then
## (in [member _staging], see SET_UP_PIECES) its dressing, story, saved
## state, sounds and lights a piece a call, then its lit material (a slice
## of its sprites a call, LIT_BUDGET_USEC long, unless [param all_at_once]),
## then what's worked out once about it. Once done it is in [member _regions].
func _set_up_step(id: String, all_at_once := true) -> void:
	_stepped_frame = Engine.get_process_frames()
	var made: Region = _setting_up.get(id)
	var step: int = made.get_meta("set_up_step", 0) if made else 0
	if step != 2 and not all_at_once:
		SpareTime.none()
	match step:
		0:
			made = _load_region_scene(id).instantiate()
			made.set_meta("dress_later", true)
			_setting_up[id] = made
		1:
			# The story and saved state need it in the tree (its Entities
			# ready): it waits in the staging viewport, out of sight, out of
			# the player's physics and not moving, while each piece goes on.
			var piece: int = made.get_meta("set_up_piece", 0)
			_set_up_piece(made, piece)
			if piece + 1 < SET_UP_PIECES.size():
				made.set_meta("set_up_piece", piece + 1)
				return
			made.remove_meta("set_up_piece")
		2:
			# the lit material and wind sway, sprite by sprite (most of the
			# sprites in a big region), a slice a call while walking
			if not made.has_meta("lit_sprites"):
				made.set_meta("lit_sprites", LitSprites.sprites_in(made))
			var sprites: Array = made.get_meta("lit_sprites")
			var from: int = made.get_meta("lit_next", 0)
			var until := SpareTime.until(LIT_BUDGET_USEC)
			while from < sprites.size() and (all_at_once or Time.get_ticks_usec() < until):
				var raw: Variant = sprites[from]
				if is_instance_valid(raw):
					var sprite := raw as Sprite2D
					LitSprites.attach_sprite(sprite)
					Wind.attach_sprite(sprite)
					OutdoorSky.attach_sprite(sprite)
				from += 1
			if from < sprites.size():
				made.set_meta("lit_next", from)
				return
			made.remove_meta("lit_sprites")
			made.remove_meta("lit_next")
		3:
			# kept on it: the frame that lays it out would have to stop for
			# them (its ways out, its peaks, the near trees)
			_seam_exits(made)
			framing.peaks_in(made)
			DepthLayers.near_things(made)
		4:
			# (and the frame you walk into it, for which way its water runs)
			WaterFlow.of(made)
		_:
			LitSprites.attach_ground(made)
			made.remove_meta("set_up_step")
			_setting_up.erase(id)
			_regions[id] = made
			return
	made.set_meta("set_up_step", step + 1)


## The pieces of a region's first set-up that need it in the tree, a
## set-up step each (see _set_up_piece). Done all in one frame they held a
## walk up to a seam for 50-230 ms.
const SET_UP_PIECES := ["enter", "wild", "flora", "scenery", "seasons", "falls", "story", "water sounds", "camp sounds", "lights", "leave"]


## Does piece [param piece] (an index in SET_UP_PIECES) of region
## [param made]'s first set-up. Its order is the order these always went
## in: the region's own dressing as it came into the tree, then its story
## and saved state, then the sounds and lights that look for what's there.
func _set_up_piece(made: Region, piece: int) -> void:
	match SET_UP_PIECES[piece]:
		"enter":
			_staging_viewport().add_child(made)
		"wild", "flora", "scenery", "seasons", "falls":
			made.dress(SET_UP_PIECES[piece])
		"story":
			StoryContent.attach(made)
			SaveManager.restore(made)
			made.set_meta("restored", true)
			_connect_tents(made)
		"water sounds":
			SoundEmitter.attach_waterfalls(made)
			SoundEmitter.attach_rivers(made)
			SoundEmitter.attach_lakes(made)
		"camp sounds":
			SoundEmitter.attach_fires(made)
			SoundEmitter.attach_camps(made)
		"lights":
			SunShadows.attach(made)
			RoomShadows.attach(made)
			RoomPools.attach(made)
			SeamBackdrop.fit_vista(made)
			LampLights.attach(made)
			# the crews' own fire ring out of camp, before its fire's lit
			CampLife.place_crew_fire(made)
			WaxBoxFire.attach(made)
			Hearths.attach(made)
		"leave":
			made.get_parent().remove_child(made)
			made.remove_meta("dress_later")
			made.remove_meta("restored")


## Where a region waits in the tree while it's set up a piece a frame: a
## viewport of its own, so it has its own physics (the player can't bump
## into it) and isn't drawn, and nothing in it moves. It sits at the
## world's origin, as a region being set up always has, so it lays itself
## out where it always did.
func _staging_viewport() -> SubViewport:
	if _staging == null:
		_staging = SubViewport.new()
		_staging.name = "Staging"
		_staging.size = Vector2i(2, 2)
		_staging.disable_3d = true
		_staging.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_staging.audio_listener_enable_2d = false
		_staging.gui_disable_input = true
		_staging.process_mode = Node.PROCESS_MODE_DISABLED
		_staging.add_to_group(Region.STAGING_GROUP)
		add_child(_staging)
	return _staging


## The regions being set up that don't have their saved state yet: what's
## in them isn't saved (it would save over theirs). See SaveManager.
func unsaved_roots() -> Array[Node]:
	var roots: Array[Node] = []
	for made: Region in _setting_up.values():
		if made.is_inside_tree() and not made.has_meta("restored"):
			roots.append(made)
	return roots


## Is region [param id] ready to show without waiting on the disk: visited
## already, or loaded in the background?
func _region_ready(id: String) -> bool:
	var path := region_scene_path(id)
	# Part way set up counts: its first step takes the background-loaded
	# scene, which then isn't cached any more, and the rest never came.
	return _regions.has(id) or _setting_up.has(id) or (_preloaded.has(path) or ResourceLoader.has_cached(path)) and not _loading(id)


## Is the disk still being read for region [param id]: its scene, or the
## normal maps and story scenes that go with it, waiting or loading now?
func _loading(id: String) -> bool:
	if _preloading == "" and _preload_queue.is_empty():
		return false
	var path := region_scene_path(id)
	if _preloading == path or path in _preload_queue:
		return true
	for extra in _extra_loads(path):
		if _preloading == extra or extra in _preload_queue:
			return true
	return false


## What else is read for the region scene at [param path] once it's loaded:
## the story scenes laid over it (StoryContent), its wild dressing scene, and
## the normal maps (LitSprites) and snowed pictures (SeasonalDressing) of the
## sprites in all of them. Worked out once, after the scene is read. Returned
## array is cached and must not be mutated.
func _extra_loads(path: String) -> Array[String]:
	if _extra.has(path):
		return _extra[path]
	var known: Array[String] = []
	if not (_preloaded.has(path) or ResourceLoader.has_cached(path)):
		return known
	var id := path.get_file().get_basename()
	var scenes: Array[String] = [path]
	scenes.append_array(StoryContent.overlay_paths(id))
	var wild_path := Region.WILD_DRESSING_DIR + id + ".tscn"
	if ResourceLoader.exists(wild_path):
		scenes.append(wild_path)
	var flora_path := Region.FLORA_DIR + id + ".tscn"
	if ResourceLoader.exists(flora_path):
		scenes.append(flora_path)
	for scene in scenes:
		if scene != path:
			known.append(scene)
		for picture in LitSprites.normals_for_scene(scene) + SeasonalDressing.snows_for_scene(scene, id):
			if not picture in known:
				known.append(picture)
	_extra[path] = known
	return known


## Puts region [param id] at the front of the background loads, if it isn't
## loaded or set up yet.
func _want_loaded(id: String) -> void:
	var path := region_scene_path(id)
	if id == "" or _regions.has(id) or _setting_up.has(id) or _preloaded.has(path) or _preloading == path \
			or ResourceLoader.has_cached(path) or not ResourceLoader.exists(path):
		return
	_preload_queue.erase(path)
	_preload_queue.push_front(path)


## Sets region [param id] up behind a cover (the door's picture or the trip
## map): waits for the background load of it (at most PREPARE_WAIT
## seconds), then sets it up a few steps a frame. Done at once if there is
## nothing to wait for.
func _prepare_region(id: String) -> void:
	if _regions.has(id) or not ResourceLoader.exists(region_scene_path(id)):
		return
	_want_loaded(id)
	var started := Time.get_ticks_msec()
	while not _regions.has(id):
		if _loading(id) and Time.get_ticks_msec() - started < PREPARE_WAIT * 1000.0:
			await get_tree().process_frame
			continue
		var until := Time.get_ticks_usec() + PREPARE_BUDGET_USEC
		while not _regions.has(id) and Time.get_ticks_usec() < until:
			_set_up_step(id)
		if not _regions.has(id):
			await get_tree().process_frame


## After _enter_region(..., true): lays out the region beside the arrival
## spot, if one is near and wasn't set up yet, setting it up a step a frame
## behind the cover; then snaps the camera to the view it gives.
func _settle_seams() -> void:
	var started := Time.get_ticks_msec()
	while Time.get_ticks_msec() - started < PREPARE_WAIT * 1000.0:
		var pending := _seam_targets_pending()
		if pending.is_empty():
			break
		for id in pending:
			_want_loaded(id)
		var until := Time.get_ticks_usec() + PREPARE_BUDGET_USEC
		for id in pending:
			if not _region_ready(id):
				continue
			while not _regions.has(id) and Time.get_ticks_usec() < until:
				_set_up_step(id)
		await get_tree().process_frame
	_update_seam(true)
	_update_extras(true)
	_fit_camera()
	_settle_view()


## The regions past the seams near the player that aren't set up yet.
func _seam_targets_pending() -> Array[String]:
	var pending: Array[String] = []
	if region == null or region.indoors:
		return pending
	var at := region.to_local(player.global_position)
	var bounds := region.get_bounds()
	for exit in _seam_exits(region):
		var id: String = exit.target_region
		if _regions.has(id) or id in pending or not ResourceLoader.exists(region_scene_path(id)):
			continue
		if Seam.edge_gap(bounds, region.to_local(exit.global_position), at) < SEAM_FAR:
			pending.append(id)
	return pending


## Waits for the frames after a new place is laid out to come quick again,
## the one settle step every transition uses (see Transition.settle).
func _settle() -> void:
	await Transition.settle(self)


## Lays the next region beside this one while the player is near a seam
## (the nearest open stretch of edge, within SEAM_NEAR; see Seam.span), and
## takes it away again once they have walked off, past SEAM_FAR. Walking
## about, a region set up for the first time waits for the next frame;
## [param now] (arriving behind a fade) does it all at once. [param busy_ok]
## lays out only regions already set up, even while World is busy.
func _update_seam(now := false, busy_ok := false) -> void:
	if region == null or (_busy and not now and not busy_ok) or region.indoors:
		return
	var at := region.to_local(player.global_position)
	var bounds := region.get_bounds()
	var best: Seam = null
	var far := SEAM_FAR + _ahead()
	var best_gap := SEAM_NEAR + _ahead()
	var made := false
	for exit in _seam_exits(region):
		# a rough guide first: is the player near that edge at all?
		if Seam.edge_gap(bounds, region.to_local(exit.global_position), at) >= far:
			continue
		if not (now or _region_ready(exit.target_region)):
			# Heading for an edge whose area hasn't loaded yet (the loads
			# queued on arriving take a while in a big hub): read it next,
			# ahead of the doors and hubs, so it's laid out before the
			# player reaches the edge rather than holding them there and
			# popping in on screen.
			_want_loaded(exit.target_region)
			continue
		# Setting up a region for the first time takes a few frames: a
		# step a frame, and it's laid out once it's ready.
		if not _regions.has(exit.target_region) and not now:
			if not made and not busy_ok and _may_step():
				made = true
				_set_up_step(exit.target_region, false)
			continue
		var found := _seam_for(exit)
		if found == null:
			continue
		var gap := found.gap_to(at)
		# The one laid out now stays until the player is well away from it
		# (SEAM_FAR), or clearly at another stretch of the same edge.
		if _same_seam(found, seam):
			gap = _sticky_gap(gap, far)
		if gap < best_gap:
			best = found
			best_gap = gap
	# Areas side by side in the atlas with no road between (a riverbank, a
	# meadow running on): the whole edge they share is a seam.
	for id: String in _atlas_beside(region):
		var neighbor: Region = _regions.get(id)
		if neighbor == null:
			if now:
				neighbor = _get_region(id)
			elif not _region_ready(id):
				_want_loaded(id)
				continue
			else:
				if not made and not busy_ok and _stepped_frame != Engine.get_process_frames() and _may_step():
					made = true
					_set_up_step(id, false)
				continue
		var found := _seam_beside(neighbor)
		if found == null:
			continue
		var gap := found.gap_to(at)
		if _same_seam(found, seam):
			gap = _sticky_gap(gap, far)
		if gap < best_gap:
			best = found
			best_gap = gap
	if _same_seam(best, seam):
		return
	# walking up to it or away, an area waits its turn to go in or out: it's
	# due well out of sight
	if not (now or busy_ok or best and best.neighbor.get_parent() == self or _may_move_area()):
		return
	_lay_seam(best, not now)


## How much sooner than on foot the next areas are wanted, in pixels.
func _ahead() -> float:
	return BIKE_AHEAD if player and player.ride is BikeRide else 0.0


## How near the seam laid out now counts as, against the others, so one
## has to be SEAM_SWAP nearer to take over. But where it stretches along
## the whole edge (Tuolumne's Lyell Canyon beside the Rafferty trail's
## exit) the player is close to it whatever they do there, and taking SEAM_SWAP
## off left it unbeatable: the player stood at the trail's exit with the
## wrong area laid out. So a seam is never counted nearer than the smaller
## of its real gap and half of SEAM_SWAP.
static func _sticky_gap(gap: float, far := SEAM_FAR) -> float:
	if gap >= far:
		return INF
	return maxf(gap - SEAM_SWAP, minf(gap, SEAM_SWAP * 0.5))


## The atlas areas lying side by side with [param r] along an edge where no
## exit of r leads to them (see Seam.beside).
func _atlas_beside(r: Region) -> Array:
	if r.has_meta("atlas_beside"):
		return r.get_meta("atlas_beside")
	var ids: Array = []
	if not r.indoors and ValleyAtlas.has(r.region_id):
		var bounds := r.get_bounds()
		for id: String in ValleyAtlas.ids():
			if id == r.region_id:
				continue
			var side := Seam.side_beside(bounds, ValleyAtlas.rect_in(r.region_id, id))
			if side == Vector2i.ZERO:
				continue
			var by_exit := false
			for exit: RegionExit in _seam_exits(r):
				if exit.target_region == id and Seam._side_of(bounds, r.to_local(exit.global_position), Seam.EXIT_SLACK) == side:
					by_exit = true
			if not by_exit:
				ids.append(id)
	r.set_meta("atlas_beside", ids)
	return ids


## The seam along the edge this region shares with atlas area [param neighbor].
func _seam_beside(neighbor: Region) -> Seam:
	var known: Dictionary = _seams.get_or_add(region.region_id, {})
	var key := "beside:" + neighbor.region_id
	if not known.has(key):
		known[key] = Seam.beside(region, neighbor)
	return known[key]


## How much of the next area's look the whole-screen effects take where the
## player stands: 0 away from any seam, rising to 0.5 at the edge itself
## (and on the far side the other area is the next one, so it is 0.5 there
## too, and nothing jumps as they cross). The area is seam.neighbor.
func seam_share() -> float:
	if seam == null or region == null or player == null:
		return 0.0
	var gap := seam.gap_to(region.to_local(player.global_position))
	return 0.5 * (1.0 - smoothstep(0.0, SEAM_BLEND, gap))


## Lays [param next] out beside this region (or none, if null), in place of
## the seam laid out now.
## [param soon] (walking up to it) works the woods past the two maps out
## over the next few frames (see SeamBackdrop.cover).
func _lay_seam(next: Seam, soon := false) -> void:
	# (the camera's limits are fitted once, for the new one: fitted to no
	# seam in between, they'd shut and then open again, easing, under a
	# view looking over the edge)
	var swapping := soon and next != null and seam != null and next.neighbor != seam.neighbor
	_drop_seam(next == null and not soon, swapping)
	if soon:
		_fit_due = Engine.get_process_frames()
	if next == null:
		return
	# (its walls go up, and the rims between open: work enough for a frame)
	SpareTime.none(1)
	seam = next
	var was_there: bool = seam.neighbor.get_parent() == self
	seam.neighbor.position = seam.offset
	RegionTextures.restore(seam.neighbor)
	# laid out already, around this one (see _update_extras): it stays
	# where it is, and only its edge opens
	if _extras.get(seam.neighbor.region_id) == seam.neighbor:
		_extras.erase(seam.neighbor.region_id)
	_set_solid(seam.neighbor, true)
	if seam.neighbor.get_parent() != self:
		add_child(seam.neighbor)
		_note_area()
	seam.open(region)
	# behind the region the player is in, which draws over its own edges
	move_child(seam.neighbor, 0)
	# one seam taking over from another along an edge: fade in, as the
	# other fades out
	if swapping and (not was_there or _fading.has(seam.neighbor)):
		_fade(seam.neighbor, 1.0, seam.neighbor.modulate.a if _fading.has(seam.neighbor) else 0.0)
	if not soon:
		_fit_camera(not _busy)
	stream.sync()
	_warm_up(seam.neighbor)


## Starts working out, a slice a frame, what region [param r] (just laid out)
## works out the first time it's needed: where its people can walk
## (WalkGrid.warm), the first time one sets off, and where its forage grows
## (ForageSpawner.warm), spawned as you walk in. Each held a frame 20-60 ms in
## a big hub. They start a frame apart, after those that laid the region out
## (heavy ones themselves).
func _warm_up(r: Region) -> void:
	WalkGrid.expect(r)
	var tree := get_tree()
	# (what's just been put in the world is there to bump into only once the
	# physics has had a turn, and frames can come quicker than that)
	await tree.physics_frame
	for kind in ["walk", "forage"]:
		await tree.process_frame
		while SpareTime.busy():
			await tree.process_frame
		if not is_instance_valid(r) or not r.is_inside_tree() or r.get_parent() != self:
			return
		if kind == "walk":
			WalkGrid.warm(r)
		else:
			for child in r.entities.get_children():
				if child is ForageSpawner:
					(child as ForageSpawner).warm()


## Do [param a] and [param b] lay out the same neighbor through the same
## exit? (The seam back after a crossing is a new Seam for the same edge.)
static func _same_seam(a: Seam, b: Seam) -> bool:
	if a == null or b == null:
		return a == b
	return a == b or (a.exit == b.exit and a.neighbor == b.neighbor)


## The walking exits on this region's edges that may be seams.
func _seam_exits(r: Region) -> Array:
	if not r.has_meta("seam_exits"):
		r.set_meta("seam_exits", Seam.candidates(r))
	return r.get_meta("seam_exits")


## The seam through [param exit], worked out once the region it leads to is
## loaded; null if the two maps don't meet edge to edge there.
func _seam_for(exit: RegionExit) -> Seam:
	var known: Dictionary = _seams.get_or_add(region.region_id, {})
	if not known.has(exit.name):
		var neighbor := _get_region(exit.target_region)
		known[exit.name] = Seam.make(region, exit, neighbor)
	return known[exit.name]


## Takes the neighbor away (it stays in memory with the other visited regions).
## [param fit]: fits the camera to what is left; walking about, the woods past
## the edges are worked out over the next few frames.
func _drop_seam(fit := true, fade := false) -> void:
	if seam == null:
		return
	seam.close()
	if fade and seam.neighbor.get_parent() == self and not _keeps_as_extra(seam.neighbor) and _fades_beside(seam.neighbor):
		# stays, fading, while the next one fades in (see _fading)
		_set_solid(seam.neighbor, false)
		_fade(seam.neighbor, 0.0, seam.neighbor.modulate.a, true)
	elif seam.neighbor.get_parent() == self:
		# still in sight in the atlas: it stays laid out, as one of those
		# around this one, so nothing goes on screen
		if _keeps_as_extra(seam.neighbor):
			_extras[seam.neighbor.region_id] = seam.neighbor
			_set_solid(seam.neighbor, false)
		else:
			remove_child(seam.neighbor)
			seam.neighbor.position = Vector2.ZERO
			_note_area()
	seam = null
	if region and fit:
		_fit_camera(not _busy, not _busy)
	stream.sync()


## Can [param r] fade out beside the player's area? (An outdoor one.)
func _fades_beside(r: Region) -> bool:
	return r != null and not r.indoors and not (region and region.indoors)


## Fades [param r]'s whole picture to [param alpha] over SWAP_FADE seconds
## from [param from]; when it has faded out ([param retire]) it is taken
## away again.
func _fade(r: Region, alpha: float, from: float, retire := false) -> void:
	if _fading.has(r):
		(_fading[r] as Tween).kill()
	r.modulate.a = from
	var tween := create_tween()
	tween.tween_property(r, "modulate:a", alpha, SWAP_FADE * absf(alpha - from) if absf(alpha - from) > 0.01 else 0.01)
	tween.tween_callback(_faded.bind(r, retire))
	_fading[r] = tween


func _faded(r: Region, retire: bool) -> void:
	_fading.erase(r)
	if not is_instance_valid(r):
		return
	r.modulate.a = 1.0
	if retire and r.get_parent() == self and r != region and not (seam and seam.neighbor == r) and not _extras.has(r.region_id):
		remove_child(r)
		r.position = Vector2.ZERO


## Ends every fade at once, areas fading out gone.
func _clear_fades() -> void:
	for r: Region in _fading.keys():
		if is_instance_valid(_fading[r]):
			(_fading[r] as Tween).kill()
		_fading.erase(r)
		if not is_instance_valid(r):
			continue
		r.modulate.a = 1.0
		if r.get_parent() == self and r != region and not (seam and seam.neighbor == r) and not _extras.has(r.region_id):
			remove_child(r)
			r.position = Vector2.ZERO


## Where the areas tile (see ValleyAtlas), lays out every other area of the
## atlas whose ground comes within EXTRA_NEAR of the view, each where the
## atlas puts it beside this one, and takes away those past EXTRA_FAR; the
## seam's own area is laid out by _update_seam as ever. So at a corner where
## three or four areas meet, all of them are there, and walking about one
## never goes from the screen for another. Walking, an area set up for the
## first time is set up a step a frame (never two set-up steps a frame), and
## they go in or out one at a time, a few frames apart (_may_move_area: they
## are due well out of view, so another can wait); [param now] (behind a fade)
## does it all at once.
func _update_extras(now := false) -> void:
	if region == null or player == null:
		return
	if region.indoors or not ValleyAtlas.has(region.region_id):
		if not _extras.is_empty():
			_clear_extras()
			_fit_camera(not _busy, not _busy)
			stream.sync()
		_fit_to_areas(now)
		return
	if _busy and not now:
		return
	var view := _view_rect()
	for id: String in _extras.keys():
		var kept: Region = _extras[id]
		if is_instance_valid(kept) and _keeps_as_extra(kept, view):
			continue
		if not (now or _may_move_area()):
			return
		_take_extra(id)
		_area_moved()
	var near := view.grow(EXTRA_NEAR + _ahead())
	for id: String in ValleyAtlas.ids():
		if id == region.region_id or _extras.has(id) or (seam and seam.neighbor.region_id == id):
			continue
		if not _extra_fits(id, near):
			continue
		if not _regions.has(id):
			if now:
				_get_region(id)
			elif not _region_ready(id):
				_want_loaded(id)
				continue
			elif _stepped_frame == Engine.get_process_frames() or _setting_up.size() > 1 or not _may_step():
				continue
			else:
				_set_up_step(id, false)
				continue
		if not (now or _may_move_area()):
			return
		_put_extra(id)
		_area_moved()
	# once all that were due are in or out
	_fit_to_areas(now)


## May an area be put in the world or taken out of it this frame, walking
## about? Each takes a good part of a frame, so they go one at a time,
## AREAS_APART frames apart, and in a frame with no set-up step in it: when
## this one had one already, the next has none, and it's the area's.
func _may_move_area() -> bool:
	var frame := Engine.get_process_frames()
	if frame - _areas_frame < AREAS_APART:
		return false
	if _stepped_frame == frame:
		_no_step_frame = frame + 1
		return false
	return true


## May a set-up step be done this frame, walking about (see _may_move_area)?
func _may_step() -> bool:
	return _no_step_frame != Engine.get_process_frames()


## Fits the camera, and the woods past the maps' edges, to the areas that went
## in or out: walking about, the frame after (that one has had enough to do,
## and none of it is in sight yet).
func _fit_to_areas(now: bool) -> void:
	if _fit_due >= 0 and (now or not _busy and _fit_due < Engine.get_process_frames()):
		_fit_camera(not _busy and not now, not now)


## An area was put in the world or taken out of it (_update_extras).
func _area_moved() -> void:
	_note_area()
	_fit_due = Engine.get_process_frames()
	stream.sync()


## An area went in or out this frame: enough for it and the next.
func _note_area() -> void:
	_areas_frame = Engine.get_process_frames()
	SpareTime.none(1)


## May atlas area [param id] be laid out around this one, its ground within
## [param rect] (this region's coordinates)? Not where it would lie over the
## seam's area, when that isn't in the atlas (two maps on one spot).
func _extra_fits(id: String, rect: Rect2) -> bool:
	var at := ValleyAtlas.rect_in(region.region_id, id)
	if not at.has_area() or not at.intersects(rect):
		return false
	if seam and not ValleyAtlas.has(seam.neighbor.region_id) and at.intersects(seam.neighbor_bounds().grow(-Seam.OVERLAP)):
		return false
	# nor where a seam near the player, to an area not in the atlas, would
	# lay that area out over it soon: it would only come and go again
	var here := region.to_local(player.global_position)
	var bounds := region.get_bounds()
	for exit: RegionExit in _seam_exits(region):
		if ValleyAtlas.has(exit.target_region) or not _regions.has(exit.target_region):
			continue
		if Seam.edge_gap(bounds, region.to_local(exit.global_position), here) >= SEAM_FAR + _ahead():
			continue
		var other := _seam_for(exit)
		if other and at.intersects(other.neighbor_bounds().grow(-Seam.OVERLAP)):
			return false
	return true


## Should [param r], laid out in the world, stay laid out around this region?
func _keeps_as_extra(r: Region, view := Rect2()) -> bool:
	if _busy or region == null or region.indoors or r.indoors:
		return false
	if ValleyAtlas.delta(region.region_id, r.region_id) == Vector2.INF:
		return false
	if not view.has_area():
		view = _view_rect()
	return _extra_fits(r.region_id, view.grow(EXTRA_FAR + _ahead()))


## What the camera sees now, in this region's coordinates.
func _view_rect() -> Rect2:
	var camera := _camera()
	var half := get_viewport().get_visible_rect().size / camera.zoom / 2.0
	var at := region.to_local(camera.get_screen_center_position() if camera.is_inside_tree() else player.global_position)
	return Rect2(at - half, half * 2.0)


func _put_extra(id: String) -> void:
	var r: Region = _regions[id]
	r.position = ValleyAtlas.delta(region.region_id, id)
	RegionTextures.restore(r)
	if r.get_parent() != self:
		if r.get_parent():
			r.get_parent().remove_child(r)
		add_child(r)
	# behind the region the player is in, like the seam's
	move_child(r, 0)
	_extras[id] = r
	_set_solid(r, false)
	_warm_up(r)


func _take_extra(id: String) -> void:
	var r: Region = _extras.get(id)
	_extras.erase(id)
	if is_instance_valid(r):
		_set_solid(r, true)
	if is_instance_valid(r) and r.get_parent() == self and r != region and not (seam and seam.neighbor == r):
		remove_child(r)
		r.position = Vector2.ZERO


## Turns [param r]'s walls and edge (its Blocker) on or off. An area only
## laid out around this one is off: the player can't reach it without its
## seam, and its closed edge (the ring round every map) would otherwise
## stand a wall in this one, over the maps' overlap.
func _set_solid(r: Region, on: bool) -> void:
	for path in ["Blocker", "Map/Blocker"]:
		var blocker := r.get_node_or_null(path) as TileMapLayer
		if blocker:
			blocker.collision_enabled = on


func _clear_extras() -> void:
	for id: String in _extras.keys():
		_take_extra(id)


## The areas laid out beside the one the player is in: the seam's, then
## those around it from the atlas.
func laid_neighbors() -> Array[Region]:
	var laid: Array[Region] = []
	if seam and is_instance_valid(seam.neighbor):
		laid.append(seam.neighbor)
	for r: Region in _extras.values():
		if is_instance_valid(r) and not r in laid:
			laid.append(r)
	return laid


## The areas still fading out after another seam took their place, with how
## much of each shows (0-1): in sight, so they count as laid out for anything
## that watches for areas coming and going.
func fading_neighbors() -> Dictionary:
	var out := {}
	for r: Region in _fading.keys():
		if is_instance_valid(r) and r.is_inside_tree():
			out[r] = r.modulate.a
	return out


func _physics_process(_delta: float) -> void:
	if seam and not _busy and seam.is_across(region.to_local(player.global_position), region.get_bounds()):
		_cross_seam()
	elif not _busy and region and not region.indoors and not _seam_exits(region).is_empty():
		_keep_on_map()
	if region and not _busy and not region.indoors:
		_fit_limits(true)


## Some map rims have gaps (where a river runs off the edge), and walking
## off the map there before the region past it is ready would leave the
## player in the void: hold them on the edge until it's laid out.
func _keep_on_map() -> void:
	var bounds := region.get_bounds()
	var at := region.to_local(player.global_position)
	if bounds.has_point(at) or (seam and seam.neighbor_bounds().has_point(at)):
		return
	player.global_position = region.to_global(at.clamp(bounds.position, bounds.end - Vector2.ONE))


## The player has walked over the seam: the neighbor becomes the region they
## are in, and this one the neighbor behind them. Both shift so the one the
## player is in sits at the origin again, and the player and camera shift
## with them, so nothing moves on screen.
func _cross_seam() -> void:
	# (all the areas laid out move, and everything that follows you takes up
	# the new one: work enough for this frame and the next)
	SpareTime.none(1)
	var behind := region
	var back := seam.reversed(behind)
	# The rims stay open; the seam back is the one that closes them later.
	back._opened = seam._opened
	back._blended_a = seam._blended_a
	back._blended_b = seam._blended_b
	seam._opened = []
	seam._blended_a = null
	seam._blended_b = null
	back._linked = seam._linked
	seam._linked = []
	back._walls = seam._walls
	seam._walls = []
	back._hung = seam._hung
	seam._hung = []
	var shift := -seam.offset
	var camera := _camera()
	# Where the view was, for _hand_camera_over to carry on from this frame.
	# The view itself (held inside the camera's limits), not the camera's
	# smoothing less its offset: up against a limit those differ, and
	# carrying the difference over threw the view sideways (Ahwahnee trail
	# into the homestead, 26-44 px in a frame).
	_crossed_view = camera.get_screen_center_position() + shift
	_crossed = true
	var at := player.global_position + shift
	region = seam.neighbor
	region.position = Vector2.ZERO
	# an area still fading out moves with everything else; the one the
	# player is in is whole
	for r: Region in _fading.keys():
		if r == region:
			(_fading[r] as Tween).kill()
			_fading.erase(r)
			r.modulate.a = 1.0
		elif is_instance_valid(r):
			r.position += shift
	# the areas laid out around move with everything else, to where the
	# atlas puts them beside the new one (or go, if it isn't in it)
	for id: String in _extras.keys():
		var placed := ValleyAtlas.delta(region.region_id, id)
		if placed == Vector2.INF:
			_take_extra(id)
		else:
			(_extras[id] as Region).position = placed
	# before the player moves in, so the exit back they land on stays quiet
	seam = back
	_known_back(behind, back)
	player.get_parent().remove_child(player)
	region.entities.add_child(player)
	player.global_position = at
	_arrived_at = at
	(player.get_node("SmoothMotion") as SmoothMotion).shift(shift)
	# the limits shift with everything else, so one still opening (see
	# _fit_limits) carries on from where it had got to
	camera.limit_left += roundi(shift.x)
	camera.limit_right += roundi(shift.x)
	camera.limit_top += roundi(shift.y)
	camera.limit_bottom += roundi(shift.y)
	_limits_from += shift
	backdrop.position += shift
	_fit_camera(true, true)
	framing.crossed(region, shift)
	seam_crossed.emit(shift)
	_arrive(true)
	stream.sync()


## Just after crossing a seam, before the camera moves this frame (and after
## SmoothMotion has placed it on the drawn player): the camera's smoothing
## was in the old region's pixels, so start it afresh here and carry its lag
## over through the offset (LandmarkFraming.carry), which eases it away as
## the camera would have. The view glides on as if nothing changed.
func _hand_camera_over() -> void:
	_crossed = false
	var camera := _camera()
	# Where the view would sit now with no lag carried over (inside the
	# limits, as the camera draws it); the lag is the gap from where it was.
	# LandmarkFraming runs after World each frame and eases the carry on by
	# this frame's step itself (easing it here too skipped the view on by a
	# frame's worth, 2-3 px, at every crossing).
	# (the framing holds its lead inside the room left before the limits
	# each frame: where the view is up against one when the crossing shifts
	# the limits, the lead goes at once, so it goes here, before the carry
	# is worked out from it, not a frame on as a step)
	for pass_no in 3:
		camera.offset = framing.base_offset()
		camera.reset_smoothing()
		camera.force_update_scroll()
		framing.carry = _crossed_view - camera.get_screen_center_position()
		camera.offset = framing.base_offset() + framing.carry
		camera.reset_smoothing()
		camera.force_update_scroll()
		if not framing.hold_in_room(camera):
			break
	LandmarkFraming.set_offset_on_pixel(camera, camera.offset)


## Remembers the seam back the way the player came, so it lines up exactly.
func _known_back(behind: Region, back: Seam) -> void:
	if back.exit:
		var known: Dictionary = _seams.get_or_add(region.region_id, {})
		var seen: Seam = known.get(back.exit.name)
		if seen == null or seen.offset != back.offset:
			known[back.exit.name] = back
	behind.position = back.offset


## The scene for region [param id]: one loaded in the background if it's ready
## (or waiting for it if it's loading now), otherwise loaded now.
func _load_region_scene(id: String) -> PackedScene:
	var path := region_scene_path(id)
	var scene: PackedScene = _preloaded.get(path)
	_preloaded.erase(path)
	_preload_queue.erase(path)
	if scene == null and _preloading == path:
		_preloading = ""
		scene = ResourceLoader.load_threaded_get(path) as PackedScene
	return scene if scene else load(path)


## Queues background loads of the regions the player can reach next from
## here: through its doors and exits first, then its hub and home (where a
## ranger takes you if you pass out), then the hubs down the road.
func _preload_neighbors() -> void:
	if not region.has_meta("exit_targets"):
		var targets: Array[String] = []
		# The areas walked into over an edge first: they are laid out
		# beside this one as the player nears them, and one still loading
		# then holds the player at the edge (see _update_seam).
		for exit in _seam_exits(region):
			if not exit.target_region in targets:
				targets.append(exit.target_region)
		for id: String in _atlas_beside(region):
			if not id in targets:
				targets.append(id)
		for node in _region_ways(region):
			if is_instance_valid(node):
				targets.append(node.target_region)
		region.set_meta("exit_targets", targets)
	var ids: Array[String] = []
	ids.append_array(region.get_meta("exit_targets"))
	ids.append(region.hub_id)
	ids.append(Park.HOME_REGION)
	# The hubs down the road arrive behind the trip fade, which waits for
	# them, so they only load ahead where there's memory to spare: a whole
	# hub's pictures are a lot of video memory for an older computer.
	if not Settings.low() and Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) < PRELOAD_HUBS_UNDER:
		for leg in Park.legs_from_region(region.region_id, region.hub_id):
			var hub := Park.get_hub(leg.to)
			ids.append(hub.arrival_region if hub.arrival_region != "" else hub.id)
	# Regions kept from earlier visits that gave back their ground pictures
	# (RegionTextures) get them loaded again ahead, like a new region.
	var pictures: Array[String] = []
	for id in ids:
		var kept: Region = _regions.get(id)
		if kept and RegionTextures.is_released(kept):
			pictures.append_array(RegionTextures.paths(kept))
	_let_go_of_preloads(ids, pictures)
	for path in pictures:
		if not (_warm.has(path) or _preloading == path or path in _preload_queue or ResourceLoader.has_cached(path)):
			_preload_queue.append(path)
	for id in ids:
		var path := region_scene_path(id)
		if id == "" or _regions.has(id) or _preloaded.has(path) or _preloading == path or path in _preload_queue \
				or ResourceLoader.has_cached(path) or not ResourceLoader.exists(path):
			continue
		_preload_queue.append(path)


## Lets go of regions loaded ahead that aren't a way on from here any more
## (and their story scenes and normal maps), and of queued loads for them.
## Without this every region ever loaded ahead stayed in memory, with all
## its pictures, though it was never set up; next time it loads again.
func _let_go_of_preloads(wanted_ids: Array[String], pictures: Array[String] = []) -> void:
	var wanted := {}
	for path in pictures:
		wanted[path] = true
	for id in wanted_ids:
		var path := region_scene_path(id)
		wanted[path] = true
		for extra in _extra.get(path, []):
			wanted[extra] = true
	# let go of them one a frame (see _let_go_a_little): freeing a whole
	# region's scene and pictures at once stalled the frame they crossed on
	for path: String in _preloaded.keys():
		if not wanted.has(path):
			_letting_go.append(_preloaded[path])
			_preloaded.erase(path)
	for path: String in _warm.keys():
		if not wanted.has(path):
			_letting_go.append(_warm[path])
			_warm.erase(path)
	_preload_queue.assign(_preload_queue.filter(func(path: String) -> bool: return wanted.has(path)))


## The regions kept from earlier visits beyond the last few give back their
## ground pictures (RegionTextures), so video memory doesn't grow with every
## area the player has been to. The one they're in, the one laid out beside
## it, and any region being set up keep theirs; the pictures come back before
## a region is laid out again.
func _budget_textures() -> void:
	_recent.erase(region.region_id)
	_recent.push_front(region.region_id)
	var keep := keep_pictures if keep_pictures >= 0 else KEEP_PICTURES_LOW if Settings.low() else KEEP_PICTURES
	var ways_on: Array = region.get_meta("exit_targets", [])
	var kept := 0
	# Regions only ever laid out beside one at a seam, never walked into, are
	# not in _recent: they count as the least recent.
	var order := _recent.duplicate()
	for id: String in _regions.keys():
		if not id in order:
			order.append(id)
	for id: String in order:
		var r: Region = _regions.get(id)
		if r == null:
			continue
		if r == region or (seam and seam.neighbor == r) or r.is_inside_tree() or r.indoors:
			continue
		# a way on from here is about to be wanted (and is loaded ahead)
		if id in ways_on:
			continue
		if kept < keep:
			kept += 1
		elif not RegionTextures.is_released(r) and not r in _to_release:
			_to_release.append(r)


## Frees what World let go of a piece a frame, not all at once on the frame
## the player crossed into a new area: one region scene loaded ahead that
## isn't a way on any more, and one region's ground pictures given back (see
## _budget_textures; not one back in the world, or a way on, by now).
func _let_go_a_little() -> void:
	if not _letting_go.is_empty():
		_letting_go.pop_back()
		return
	while not _to_release.is_empty():
		var r: Region = _to_release.pop_front()
		if not is_instance_valid(r) or r == region or r.is_inside_tree() or (seam and seam.neighbor == r) \
				or r.region_id in region.get_meta("exit_targets", []):
			continue
		RegionTextures.release(r)
		return


## Loads the queued regions one at a time on a background thread.
func _pump_preload() -> void:
	if _extra_date != SeasonalDressing._date_int():
		_extra_date = SeasonalDressing._date_int()
		_extra.clear()
		for path: String in _preloaded:
			for extra in _extra_loads(path):
				if not (_warm.has(extra) or _preloading == extra or extra in _preload_queue):
					_preload_queue.append(extra)
	if _preloading != "":
		match ResourceLoader.load_threaded_get_status(_preloading):
			ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				return
			ResourceLoader.THREAD_LOAD_LOADED:
				var loaded := ResourceLoader.load_threaded_get(_preloading)
				if loaded is PackedScene and _preloading.begins_with(REGION_DIR):
					_preloaded[_preloading] = loaded
					# its story scenes and normal maps next, ahead of the
					# other regions
					var extra := _extra_loads(_preloading).duplicate()
					extra.reverse()
					for path in extra:
						if not path in _preload_queue and not ResourceLoader.has_cached(path):
							_preload_queue.push_front(path)
				elif loaded:
					_warm[_preloading] = loaded
		_preloading = ""
	while _preloading == "" and not _preload_queue.is_empty():
		var path: String = _preload_queue.pop_front()
		if ResourceLoader.load_threaded_request(path) == OK:
			_preloading = path


## Makes sure the player isn't standing inside something solid (a spawn that
## landed in a tree, say): waits for physics, then looks outward in rings for
## the nearest free spot.
## Puts the player on [param spawn_name] in region [param id] (here, or
## another region with no trip or fade), with the view settled on them. The
## opening moves them about under its own black with it.
func place_player(id: String, spawn_name: String) -> void:
	if region.region_id != id:
		_enter_region(id, spawn_name)
	else:
		var spawn: Marker2D = region.get_spawn(spawn_name)
		if spawn:
			player.global_position = spawn.global_position
		_arrived_at = player.global_position
		_update_seam(true)
		_fit_camera()
		_settle_view()
	await _unstick_player()


## True while a door, trip or night's sleep is under way.
func is_busy() -> bool:
	return _busy


func _unstick_player() -> void:
	await get_tree().physics_frame
	if not player.test_move(player.global_transform, Vector2.ZERO):
		return
	var origin := player.global_position
	for radius in range(8, 200, 8):
		for dir in 8:
			var spot := origin + Vector2.from_angle(dir * TAU / 8.0) * radius
			if not player.test_move(Transform2D(0.0, spot), Vector2.ZERO):
				player.global_position = spot
				_arrived_at = spot
				# the seam and limits were picked for the spawn
				_update_seam(true)
				_fit_camera()
				_settle_view()
				return


func _connect_tents(root: Node) -> void:
	for node in root.find_children("*", "StaticBody2D", true, false):
		if node.has_signal("sleep_requested") and not node.is_connected("sleep_requested", sleep):
			node.connect("sleep_requested", sleep)
		if node.has_signal("rest_requested") and not node.is_connected("rest_requested", rest):
			node.connect("rest_requested", rest)


## Sleeps [param nights] nights in a row at home, waking on the last
## morning: the tent's "sleep through to the thaw" while the snow has the
## high country shut.
func rest(nights: int) -> void:
	await sleep(false, "", maxi(nights - 1, 0))


func _camera() -> Camera2D:
	return player.get_node("Camera")


## Keeps the camera on the map, or beside a seam on the map and the next
## one. Where one is wider than the other, the SeamBackdrop forest fills in.
## [param soon]: see _lay_seam.
func _fit_camera(ease := false, soon := false) -> void:
	_fit_due = -1
	var laid := laid_neighbors()
	_thin_edges(laid)
	var bounds := region.get_bounds()
	for r in laid:
		bounds = bounds.merge(_bounds_here(r))
	_fit_limits(ease)
	if not laid.is_empty():
		# The woods are laid out from one of the maps (the same one
		# whichever the player is in: the first by region id), so crossing
		# a seam, which moves them all, moves the woods with them and
		# changes nothing in them.
		var all: Array[Region] = [region]
		all.append_array(laid)
		# in the same order from any of them, too
		all.sort_custom(func(a: Region, b: Region) -> bool: return a.region_id < b.region_id)
		var frame: Vector2 = all[0].position
		# in the atlas, its own origin: one frame for all its areas, so
		# areas coming and going around the player leave the woods be
		if all.all(func(r: Region) -> bool: return ValleyAtlas.has(r.region_id)):
			frame = region.position - ValleyAtlas.pos(region.region_id)
		backdrop.move_to(frame)
		var maps: Array[Rect2] = []
		var skies := []
		var places := []
		for r in all:
			var rect := _bounds_here(r)
			rect.position -= frame
			maps.append(rect)
			skies.append(SeamBackdrop.skies_of(r, rect))
			places.append([r.region_id, r.hub_id])
		var depths := all.map(func(r: Region) -> float: return SeamBackdrop.painting_depth(r))
		var tops := all.map(func(r: Region) -> float: return SeamBackdrop.painting_top(r))
		var ends := all.map(func(r: Region) -> Vector2: return SeamBackdrop.painting_ends(r))
		# the overlooks' far views, which the woods come down over where
		# the camera sees past their maps' edges
		var drops := []
		var aprons := []
		for i in all.size():
			var art := SeamBackdrop.vista_sprite(all[i])
			var drop := SeamBackdrop.drop_of(all[i])
			var shift := maps[i].position - all[i].get_bounds().position
			var sides := SeamBackdrop.drop_sides(all[i])
			for k in 4:
				sides[k] += Vector2.ONE * shift[k % 2]
			aprons.append(SeamBackdrop.apron_sides(maps[i], depths[i], tops[i], sides))
			if art == null or not drop.has_area():
				continue
			drops.append([maps[i], Rect2(drop.position + shift, drop.size), art.texture, art.position + shift, art.texture.get_size() * art.scale, sides])
		backdrop.cover(Rect2(bounds.position - frame, bounds.size), maps, skies, places, soon, SeamBackdrop.joints_of(maps, depths, tops, ends), drops, depths, aprons)
		_lay_aprons(all, maps, aprons)
	else:
		backdrop.cover(Rect2())
		_lay_aprons([], [], [])


## Carries the ground of the maps [param all] laid out here (at [param maps])
## on past their edges under the woods, along the parts [param aprons] gives
## each (GroundApron), and puts away that of maps no longer laid out.
func _lay_aprons(all: Array[Region], maps: Array[Rect2], aprons: Array) -> void:
	for r: Region in _aproned:
		if is_instance_valid(r) and not r in all:
			(r.get_node("GroundApron") as GroundApron).visible = false
	_aproned.clear()
	for i in all.size():
		var apron := all[i].get_node_or_null("GroundApron") as GroundApron
		if apron == null:
			continue
		var others: Array[Rect2] = []
		for j in all.size():
			if j != i:
				others.append(Rect2(maps[j].position - maps[i].position, maps[j].size))
		var high := Climate.elevation(all[i].region_id, all[i].hub_id) >= SeamBackdrop.HIGH_WOODS_FT
		var open: Array[Vector2] = []
		for side in 4:
			# along the top and the bottom from the map's left, along its
			# sides from its top
			open.append(aprons[i][side] - Vector2.ONE * (maps[i].position.x if side % 2 == 0 else maps[i].position.y))
		apron.lay(open, others, GroundApron.REACH_HIGH if high else GroundApron.REACH)
		_aproned.append(all[i])


## [param r]'s map bounds in the current region's coordinates (r laid out).
## Lets the areas laid out round this one show through each other's painted
## ground over the strips their maps overlap (in torn patches, thinning out
## toward the edge as a seam's do), so no edge between two of them is a
## hard cut. Each map thins out over the maps drawn beneath it (the region
## the player is in is on top), which lie whole, so where three meet nothing
## is left uncovered. The seam's own edge blends both ways already
## (Seam.open). Maps no longer laid out lose their edges.
func _thin_edges(laid: Array[Region]) -> void:
	var all: Array[Region] = []
	if region and not region.indoors:
		all.append(region)
		all.append_array(laid)
	for r: Region in _edged:
		if is_instance_valid(r) and not r in all:
			_set_edges(r, [])
			r.remove_meta("snow_edges")
	_edged.clear()
	for r: Region in all:
		var mine := _bounds_here(r)
		var edges: Array = []
		# Each map's lying snow eases toward its neighbours' over the ground
		# near their shared edges (SeasonalDressing), both sides meeting
		# halfway: an area up high laid beside a lower one would otherwise
		# end its snow on a straight line down the edge.
		var snow_edges: Array = []
		for o: Region in all:
			if o == r or o.get_parent() != r.get_parent():
				continue
			var e := _edge_toward(mine, _bounds_here(o))
			if not e.is_empty():
				var d := mine.position - r.get_bounds().position
				var ax: int = e[0]
				snow_edges.append([ax, e[1] - d[ax], e[2] - d[ax], e[3] - d[1 - ax], e[4] - d[1 - ax], o])
		if snow_edges.is_empty():
			r.remove_meta("snow_edges")
		else:
			r.set_meta("snow_edges", snow_edges)
		for o: Region in all:
			if o == r or o.get_parent() != r.get_parent() or o.get_index() > r.get_index():
				continue
			if seam and ((r == region and o == seam.neighbor) or (o == region and r == seam.neighbor)):
				continue
			var edge := _edge_toward(mine, _bounds_here(o))
			if not edge.is_empty():
				# in r's own coordinates
				var shift := mine.position - r.get_bounds().position
				var axis: int = edge[0]
				edges.append([axis, edge[1] - shift[axis], edge[2] - shift[axis], edge[3] - shift[1 - axis], edge[4] - shift[1 - axis]])
		_set_edges(r, edges)
		if not edges.is_empty() or not snow_edges.is_empty():
			_edged.append(r)


## The strip of [param mine] that [param other] overlaps along a shared
## edge: [axis (0 for an east or west edge), edge, inner side, along from,
## along to], or [] if they don't lie side by side.
static func _edge_toward(mine: Rect2, other: Rect2) -> Array:
	var side := Seam.side_beside(mine, other)
	if side == Vector2i.ZERO:
		return []
	var axis := 0 if side.x != 0 else 1
	var along := 1 - axis
	var edge: float
	var depth: float
	match side:
		Vector2i.LEFT:
			edge = mine.position.x
			depth = other.end.x - edge
		Vector2i.RIGHT:
			edge = mine.end.x
			depth = edge - other.position.x
		Vector2i.UP:
			edge = mine.position.y
			depth = other.end.y - edge
		_:
			edge = mine.end.y
			depth = edge - other.position.y
	if depth < 8.0:
		return []
	var inward := 1.0 if side == Vector2i.LEFT or side == Vector2i.UP else -1.0
	var lo := maxf(mine.position[along], other.position[along])
	var hi := minf(mine.end[along], other.end[along])
	return [axis, edge, edge + inward * minf(depth, Seam.OVERLAP), lo, hi]


## Sets [param r]'s painted grounds to thin out over [param edges]
## ([axis, edge, inner, along from, along to] in r's coordinates).
func _set_edges(r: Region, edges: Array) -> void:
	if edges.is_empty() and not r.has_meta("thin_edges"):
		return
	for ground in Seam._grounds(r):
		var mat := ground.material as ShaderMaterial
		var bands: Array[Vector4] = []
		var axes: Array[int] = []
		for e: Array in edges.slice(0, 8):
			var axis: int = e[0]
			var a: Vector2 = ground.to_local(r.to_global(Vector2(e[1], e[3]) if axis == 0 else Vector2(e[3], e[1])))
			var b: Vector2 = ground.to_local(r.to_global(Vector2(e[2], e[4]) if axis == 0 else Vector2(e[4], e[2])))
			bands.append(Vector4(a.x, b.x, a.y, b.y) if axis == 0 else Vector4(a.y, b.y, a.x, b.x))
			axes.append(axis)
		while bands.size() < 8:
			bands.append(Vector4.ZERO)
			axes.append(0)
		mat.set_shader_parameter("edge_band", bands)
		mat.set_shader_parameter("edge_axis", axes)
		mat.set_shader_parameter("edge_count", mini(edges.size(), 8))
	if edges.is_empty():
		r.remove_meta("thin_edges")
	else:
		r.set_meta("thin_edges", edges.size())


func _bounds_here(r: Region) -> Rect2:
	var rect := r.get_bounds()
	rect.position += r.position - region.position
	return rect


## The camera's limits: the map's edges, or beside a seam, both maps' along
## the way across (so the view can look over the edge), and the other way
## the edges of the map the player is in.
##
## With [param ease] (walking about), a limit that would move the view
## moves at most LIMIT_EASE pixels a tick, so the view glides instead of
## jumping: opening as a seam is laid out with the view up against the edge
## (Leidig Meadow, if it was laid out late), or along the edge where the
## next map reaches further than this one (May Lake's road onto Tenaya Lake:
## 60 px in a frame), and closing in after crossing into a narrower map (the
## one behind is still laid out there). Never further out than both maps.
func _fit_limits(ease := false) -> void:
	var camera := _camera()
	var bounds := region.get_bounds()
	# a room can frame less than its whole floor (the cabin before its
	# kitchen opens: CabinRoom)
	if region.indoors and region.has_meta("view_bounds"):
		bounds = region.get_meta("view_bounds")
	var lo := bounds.position
	var hi := bounds.end
	# A room smaller than the screen sits in the middle of it, not pinned
	# to the top left with the black all down one side.
	if region.indoors:
		var screen := get_viewport().get_visible_rect().size / camera.zoom
		for axis in 2:
			var spare := screen[axis] - (hi[axis] - lo[axis])
			if spare > 0.0:
				lo[axis] -= spare / 2.0
				hi[axis] += spare / 2.0
	var outer_lo := lo
	var outer_hi := hi
	if seam:
		var theirs := seam.neighbor_bounds()
		outer_lo = lo.min(theirs.position)
		outer_hi = hi.max(theirs.end)
		var axis := 0 if seam.side.x != 0 else 1
		lo[axis] = outer_lo[axis]
		hi[axis] = outer_hi[axis]
	# the areas laid out around this one (ValleyAtlas) open the view the
	# same way, over the edge each lies beside
	for r: Region in _extras.values():
		if not is_instance_valid(r):
			continue
		var theirs := _bounds_here(r)
		var side := Seam.side_beside(bounds, theirs)
		if side == Vector2i.ZERO:
			continue
		outer_lo = outer_lo.min(theirs.position)
		outer_hi = outer_hi.max(theirs.end)
		var axis := 0 if side.x != 0 else 1
		if side[axis] < 0:
			lo[axis] = minf(lo[axis], theirs.position[axis])
		else:
			hi[axis] = maxf(hi[axis], theirs.end[axis])
	var want := [floori(lo.x), floori(lo.y), ceili(hi.x), ceili(hi.y)]
	# Moved somewhere by a script (a shot, a nudge out of a wall), not by
	# walking: the view jumps there anyway, so the limits do too.
	var at := player.global_position
	if _limits_from != Vector2.INF and at.distance_to(_limits_from) > SmoothMotion.TELEPORT:
		ease = false
	_limits_from = at
	if ease:
		var half := get_viewport().get_visible_rect().size / camera.zoom / 2.0
		# (just over a seam the camera hasn't caught up with the shift yet:
		# where its view was, shifted, see _cross_seam)
		var view := region.to_local(_crossed_view if _crossed else camera.get_screen_center_position())
		# where the camera is heading: on the player, with its offset
		var aim := region.to_local(player.global_position) + camera.offset
		var now := [camera.limit_left, camera.limit_top, camera.limit_right, camera.limit_bottom]
		var edges := [view.x - half.x, view.y - half.y, view.x + half.x, view.y + half.y]
		var aims := [aim.x - half.x, aim.y - half.y, aim.x + half.x, aim.y + half.y]
		var outer := [floori(outer_lo.x), floori(outer_lo.y), ceili(outer_hi.x), ceili(outer_hi.y)]
		for i in 4:
			var out := -1 if i < 2 else 1
			# never past both maps (a seam swapped for another: snap in)
			var cur: int = now[i] if (now[i] - outer[i]) * out <= 0 else outer[i]
			var gap: int = want[i] - cur
			if gap == 0:
				continue
			# Would the view move? Opening: the camera is heading past the
			# limit (it may not have reached it yet). Closing: the limit
			# comes in past the view's edge.
			# (the camera's smoothing trails its aim, so "heading past" starts
			# a little short of the limit: opening one with the aim just
			# inside it let the view catch up in a burst, 4-5 px a frame)
			var moves: bool = (aims[i] - cur) * out > -LIMIT_LAG if gap * out > 0 else (edges[i] - want[i]) * out > 0.0
			if moves:
				want[i] = cur + signi(gap) * mini(absi(gap), LIMIT_EASE)
	camera.limit_left = want[0]
	camera.limit_top = want[1]
	camera.limit_right = want[2]
	camera.limit_bottom = want[3]


func _set_paused(paused: bool) -> void:
	player.can_act = not paused
	GameClock.paused = paused


## Where the player is, for the save menus (see SaveManager.slot_info).
func location_name() -> String:
	return _location_name() if region and player else ""


## "Cook's Meadow" inside a hub, or the region's name.
func _location_name() -> String:
	var place := region.place_at(player.position)
	return place.display_name if place else region.display_name


func _update_location() -> void:
	if region == null or hud == null:
		return
	var hub := Park.get_hub(region.hub_id)
	var parts := PackedStringArray()
	if hub and hub.id != region.region_id:
		parts.append(hub.display_name)
	parts.append(region.display_name)
	var place := region.place_at(player.position)
	if place and place.display_name != region.display_name:
		parts.append(place.display_name)
	hud.set_location(" · ".join(parts), region.display_name)
	# (not before the save has loaded or the new game is set up)
	if _started:
		for found in Discoveries.visit(region, place):
			hud.show_discovery(found)
		if not region.indoors:
			for landmark in Landmarks.visit_region(region.region_id):
				hud.show_landmark(landmark)


func get_offstage_persist_nodes() -> Array[Node]:
	var nodes: Array[Node] = []
	var offstage: Array = _regions.values()
	# Part way set up and given its saved state already (step 1 of
	# _set_up_step took it out of SaveManager's pending data).
	for made: Region in _setting_up.values():
		if int(made.get_meta("set_up_step", 0)) >= 2:
			offstage.append(made)
	for cached: Region in offstage:
		if cached != region and not cached.is_inside_tree():
			var found: Array
			if cached.has_meta("persist_nodes"):
				found = cached.get_meta("persist_nodes")
			else:
				found = []
				for node in cached.find_children("*", "", true, false):
					if node.is_in_group("persist"):
						found.append(node)
				cached.set_meta("persist_nodes", found)
			for node: Node in found:
				if is_instance_valid(node) and node.is_in_group("persist"):
					nodes.append(node)
	return nodes


func save_data() -> Dictionary:
	var data := {"region": region.region_id, "warm_until": Warmth.warm_until}
	if not _door_back.is_empty():
		data["door_back"] = _door_back
	return data


func load_data(data: Dictionary) -> void:
	# (the saved region was loaded first, in _ready())
	Warmth.warm_until = int(data.get("warm_until", -1))
	var back: Variant = data.get("door_back")
	_door_back = back if back is Dictionary else {}
	# saved past the curfew, before you'd passed out: that's still to come
	_curfew_pending = GameClock.minutes >= GameClock.PASS_OUT_HOUR * 60
