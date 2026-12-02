class_name SoundEmitter
extends AudioStreamPlayer2D
## A looping sound placed in the world, louder the closer you are: the crackle
## of a campfire or the roar of a waterfall. AmbientFx adds one to every fire's
## sparks and every waterfall's mist; World adds one at each waterfall Place on
## the hub maps (attach_waterfalls). Plays on the Ambience bus.

## The loop to play (a sound in assets/audio/: "campfire", "waterfall").
@export var sound := "campfire"
## Level at the source, before distance and the waterfall season.
@export var level := 1.0
## A waterfall's roar rises and falls with the season (Sound.waterfall_level),
## or, for a fall you can see, with that fall's own flow: SeasonalFalls sets
## this to its Seasons.FALLS kind, so a dry fall is silent.
var flow_kind := ""
## A camp's talk (attach_camps): its kind ("campground", "village",
## "hsc") and area, which set how busy it is by the hour (Sound.camp_activity).
var camp_kind := ""
var camp_region := ""
## Optional: a sound that only plays while this returns true (a High Sierra
## Camp's fire, lit only in the evening).
var gate := Callable()

var _check := 0.0


## An emitter of [param sound] heard out to [param reach] world pixels.
static func make(sound_id: String, reach: float, level_at_source := 1.0) -> SoundEmitter:
	var emitter := SoundEmitter.new()
	emitter.name = "Sound_" + sound_id
	emitter.sound = sound_id
	emitter.level = level_at_source
	emitter.max_distance = reach
	return emitter


## Adds a waterfall's roar at each Place in [param region] that is a fall or
## a cascade ("Bridalveil Fall", "Royal Arch Cascade"; not "...Trailhead" or
## the Firefall). Hand-built areas whose waterfall mist already carries the
## sound are left as they are.
static func attach_waterfalls(region: Region) -> void:
	if not region.find_children("Sound_waterfall", "", true, false).is_empty():
		return
	for place in region.get_places():
		var label := place.display_name
		if not (label.ends_with(" Fall") or label.ends_with(" Falls") or label.ends_with(" Cascade")) or label.contains("Firefall"):
			continue
		place.add_child(make("waterfall", 720.0, 1.0))


## Rivers and creeks: the Merced, the Tuolumne, Tenaya Creek. A soft loop of
## running water at the river tile nearest the middle of each RIVER_BLOCK of
## the map that has river in it, so walking along the bank you're never out
## of earshot and the sound doesn't stack up. Done once, when a region first
## loads; regions with no river (or no tiles) get nothing.
const RIVER_BLOCK := 14
const RIVER_REACH := 460.0
const RIVER_LEVEL := 0.6
const _Terrain := preload("res://scripts/world/terrain.gd")


static func attach_rivers(region: Region) -> void:
	if region.indoors or not region.find_children("Sound_river*", "", true, false).is_empty():
		return
	var ground := region.get_ground()
	if ground == null:
		return
	# block -> [best cell, its distance to the block's middle]
	var best := {}
	for cell in ground.get_used_cells():
		if ground.get_cell_source_id(cell) != ForageSpawner.SOURCE_TERRAIN:
			continue
		var kind := ground.get_cell_atlas_coords(cell).y
		if kind != _Terrain.RIVER and kind != _Terrain.CREEK:
			continue
		var block := Vector2i(floori(cell.x / float(RIVER_BLOCK)), floori(cell.y / float(RIVER_BLOCK)))
		var middle := Vector2(block) * RIVER_BLOCK + Vector2.ONE * RIVER_BLOCK / 2.0
		var d := Vector2(cell).distance_squared_to(middle)
		if not best.has(block) or d < best[block][1]:
			best[block] = [cell, d]
	# where a river runs along a block's edge, two blocks' picks can sit side
	# by side: keep the first and drop any within half a block of it
	var placed: Array[Vector2i] = []
	for block: Vector2i in best:
		var cell: Vector2i = best[block][0]
		if placed.any(func(other: Vector2i) -> bool: return Vector2(other).distance_to(Vector2(cell)) < RIVER_BLOCK / 2.0):
			continue
		placed.append(cell)
		var emitter := make("river", RIVER_REACH, RIVER_LEVEL)
		emitter.name = "Sound_river_%d_%d" % [block.x, block.y]
		emitter.position = ground.to_global(ground.map_to_local(cell)) - region.global_position
		region.add_child(emitter)


## Lakes and still water (Tenaya Lake, May Lake, Mirror Lake, Hetch Hetchy):
## little waves lapping at the shore, at the lake tile next to dry ground
## nearest the middle of each LAKE_BLOCK of the map, so walking the shore
## you hear it lap close by and never a wall of it. Quieter and closer than a
## river, and silent when the lake is frozen over (SoundEmitter's level).
const LAKE_BLOCK := 12
const LAKE_REACH := 260.0
const LAKE_LEVEL := 0.6


static func attach_lakes(region: Region) -> void:
	if region.indoors or not region.find_children("Sound_lake*", "", true, false).is_empty():
		return
	var ground := region.get_ground()
	if ground == null:
		return
	var best := {}
	for cell in ground.get_used_cells():
		if ground.get_cell_source_id(cell) != ForageSpawner.SOURCE_TERRAIN or ground.get_cell_atlas_coords(cell).y != _Terrain.LAKE:
			continue
		# only the shore: a lake tile with walkable ground beside it
		var shore := false
		for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := cell + side
			if ground.get_cell_source_id(next) == ForageSpawner.SOURCE_TERRAIN and not _Terrain.is_solid(ground.get_cell_atlas_coords(next).y):
				shore = true
				break
		if not shore:
			continue
		var block := Vector2i(floori(cell.x / float(LAKE_BLOCK)), floori(cell.y / float(LAKE_BLOCK)))
		var middle := Vector2(block) * LAKE_BLOCK + Vector2.ONE * LAKE_BLOCK / 2.0
		var d := Vector2(cell).distance_squared_to(middle)
		if not best.has(block) or d < best[block][1]:
			best[block] = [cell, d]
	var placed: Array[Vector2i] = []
	for block: Vector2i in best:
		var cell: Vector2i = best[block][0]
		if placed.any(func(other: Vector2i) -> bool: return Vector2(other).distance_to(Vector2(cell)) < LAKE_BLOCK / 2.0):
			continue
		placed.append(cell)
		var emitter := make("lake", LAKE_REACH, LAKE_LEVEL)
		emitter.name = "Sound_lake_%d_%d" % [block.x, block.y]
		emitter.position = ground.to_global(ground.map_to_local(cell)) - region.global_position
		region.add_child(emitter)


## Fires you can see crackle: every lit campfire, fire ring and fire pit,
## and indoors every hearth, stove and forge, by its art's file name, unless
## it already has a crackle of its own within FIRE_NEAR (AmbientFx sparks)
## or it's a High Sierra Camp's evening fire (WaxBoxFire crackles that one
## while it's lit). [reach, level, pitch] for each kind.
const FIRE_KINDS := {
	"campfire": [220.0, 0.5, 1.0], "fire_pit": [220.0, 0.5, 1.0], "fire_ring": [220.0, 0.5, 1.0],
	"hearth": [300.0, 0.7, 0.9], "stove": [200.0, 0.4, 0.8], "forge": [260.0, 0.55, 0.75],
}
const FIRE_NEAR := 96.0


static func attach_fires(region: Region) -> void:
	if not region.find_children("Sound_fire_*", "", true, false).is_empty():
		return
	var placed: Array[Vector2] = []
	for node in region.find_children("Sound_campfire", "", true, false):
		placed.append(region.to_local((node as Node2D).global_position))
	for item in _fire_sprites(region):
		var sprite: Sprite2D = item[0]
		var kind: String = item[1]
		var at := region.to_local(sprite.global_position)
		if placed.any(func(p: Vector2) -> bool: return p.distance_to(at) < FIRE_NEAR):
			continue
		placed.append(at)
		var spec: Array = FIRE_KINDS[kind]
		var emitter := make("campfire", float(spec[0]), float(spec[1]))
		emitter.name = "Sound_fire_%d" % placed.size()
		emitter.pitch_scale = float(spec[2])
		emitter.position = at
		region.add_child(emitter)


## Fires in [param region] you could see but not hear, for the survey and
## the test: each is a lit fire's sprite with no crackle within FIRE_NEAR.
static func silent_fires(region: Region) -> Array[Sprite2D]:
	var out: Array[Sprite2D] = []
	var heard: Array[Vector2] = []
	for node in region.find_children("Sound_*", "", true, false):
		if node is SoundEmitter and (node as SoundEmitter).sound == "campfire":
			heard.append((node as Node2D).global_position)
	for item in _fire_sprites(region):
		var sprite: Sprite2D = item[0]
		if not heard.any(func(p: Vector2) -> bool: return p.distance_to(sprite.global_position) < FIRE_NEAR):
			out.append(sprite)
	return out


## [sprite, kind] for every lit fire's art in [param region].
static func _fire_sprites(region: Region) -> Array:
	var out := []
	var evening: Array = WaxBoxFire.FIRES.get(region.region_id, [])
	for node in region.find_children("*", "Sprite2D", true, false):
		var sprite := node as Sprite2D
		if sprite.texture == null or not sprite.is_visible_in_tree():
			continue
		var file := sprite.texture.resource_path.get_file().get_basename()
		if file.contains("cold") or file.contains("board") or file.contains("wood"):
			continue
		var holder := sprite.get_parent()
		if holder and String(holder.name) in evening and not holder is Station:
			continue
		for kind: String in FIRE_KINDS:
			if file == kind or file.begins_with(kind + "_") or file.ends_with("_" + kind):
				out.append([sprite, kind])
				break
	return out


## Camps you can hear before you see them: people talking round the tables
## and fires, at each Place that is a campground, a village or a High Sierra
## Camp, by its name. Heard out to CAMP_REACH, busiest at breakfast and
## round the evening fires (Sound.camp_activity), and the odd laugh, clink,
## axe or car door from it (Sound._update_camp_life).
const CAMP_PLACES := {
	"Camp 4": "campground", "Upper Pines": "campground", "Lower Pines": "campground",
	"North Pines": "campground", "Housekeeping Camp": "campground",
	"Tuolumne Meadows Campground": "campground", "White Wolf Campground": "campground",
	"Crane Flat Campground": "campground", "Bridalveil Creek Campground": "campground",
	"Sunrise Backpackers' Camp": "backpackers", "Merced Lake Backpackers Camp": "backpackers",
	"Curry Village": "village", "Camp Curry Plaza": "village", "Yosemite Village": "village",
	"Yosemite Valley Lodge": "village", "Wawona Hotel": "village", "Tuolumne Meadows Lodge": "village",
	"Glen Aulin High Sierra Camp": "hsc", "May Lake High Sierra Camp": "hsc",
	"Sunrise High Sierra Camp": "hsc", "Vogelsang High Sierra Camp": "hsc",
	"Merced Lake High Sierra Camp": "hsc",
}
## Camps named on a map that only looks down on them from far off (Curry
## Village from Glacier Point's rail): seen, not heard.
const CAMP_SEEN_FROM := {"glacier_point": ["Curry Village"]}
const CAMP_REACH := 900.0
const CAMP_LEVEL := 0.6
## Two camp Places closer than this share one voice (Curry Village and its
## plaza).
const CAMP_NEAR := 600.0


static func attach_camps(region: Region) -> void:
	if region.indoors or not region.find_children("Sound_talk_*", "", true, false).is_empty():
		return
	var placed: Array[Vector2] = []
	for place in region.get_places():
		var kind: String = CAMP_PLACES.get(place.display_name, "")
		if kind == "" or place.display_name in CAMP_SEEN_FROM.get(region.region_id, []):
			continue
		var at := region.to_local(place.global_position)
		if placed.any(func(p: Vector2) -> bool: return p.distance_to(at) < CAMP_NEAR):
			continue
		placed.append(at)
		var emitter := make("camp", CAMP_REACH * (0.6 if kind == "backpackers" else 1.0), CAMP_LEVEL * (0.5 if kind == "backpackers" else 1.0))
		emitter.name = "Sound_talk_%d" % placed.size()
		emitter.camp_kind = kind
		emitter.camp_region = region.region_id
		emitter.position = at
		region.add_child(emitter)


## Seconds to fade in when it starts (its place laid out, or you come back
## through a door), so a fire or a fall never starts at full roar.
const FADE_IN := 0.6

## How far it has faded in, 0 to 1, and its level from the season (set
## every couple of seconds, eased toward each frame).
var _fade := 0.0
var _target := 0.0


func _ready() -> void:
	bus = Sound.BUS_AMBIENCE
	stream = Sound.loop_stream(sound)
	# a camp's talk carries and fades slowly; a fire or a fall is close by
	attenuation = 1.0 if camp_kind != "" else 1.6
	if camp_kind != "":
		add_to_group("camp_sound")
	panning_strength = 0.6
	_refresh_level()


func _notification(what: int) -> void:
	# A region the player left keeps its nodes but leaves the tree, which
	# stops the sound (Sound.let_go fades out a copy); start it again, fading
	# in, on the way back in.
	if what == NOTIFICATION_ENTER_TREE and stream:
		_fade = 0.0
		volume_linear = 0.0
		_resume.call_deferred()


func _process(delta: float) -> void:
	_check -= delta
	if _check <= 0.0:
		_check = 2.0
		_refresh_level()
	_fade = minf(_fade + delta / FADE_IN, 1.0)
	var want := _target * _fade
	# the season's level eases too, instead of stepping every two seconds
	volume_linear = want if _fade < 1.0 else move_toward(volume_linear, want, delta / FADE_IN)


## Its level now from the season and the fall's flow (0 to [member level]),
## before fading in.
func target_volume() -> float:
	return _target


func _refresh_level() -> void:
	var season := 1.0
	if sound == "waterfall":
		season = Seasons.waterfall_flow(flow_kind) if flow_kind != "" else Sound.waterfall_level()
	elif sound == "lake":
		season = lake_level()
	elif camp_kind != "":
		season = Sound.camp_activity(camp_kind, camp_region)
	if gate.is_valid() and not gate.call():
		season = 0.0
	_target = level * season
	_resume()


## How much a lake laps now, 0 to 1: still under winter's ice and snow,
## and choppier when a storm blows over it.
static func lake_level() -> float:
	if GameClock.season == GameClock.Season.WINTER or Seasons.snow_cover() > 0.5:
		return 0.0
	return lerpf(0.8, 1.0, clampf(Weather.rain_now() + Weather.today().snow, 0.0, 1.0))


## Starts the loop at a random point (so two fires don't crackle in step).
func _resume() -> void:
	if stream and not playing and is_inside_tree():
		play(randf() * stream.get_length())
