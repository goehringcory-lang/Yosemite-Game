class_name Extras
extends RefCounted
## Everyday visitors about the places people go that had nobody in them: a
## painter at Tunnel View, a couple under Bridalveil Fall, a family at the
## Grizzly Giant, a camper reading by Tenaya Lake (data/park/extras.json).
## Each keeps hours and seasons, goes in when it rains, and does one thing
## while out (Extra). The wilderness stays quiet: only roadside places,
## groves, campgrounds and a couple of lakes the trail crowds reach. One
## more keeps a camp's evenings: Zach Jones at his decks outside Vogelsang
## after dark, until ten ("after_dark", "camp": only while the camp's open).
##
## StoryContent.attach calls [method dress] when a region is first set up.

const PATH := "res://data/park/extras.json"
const SCENE := preload("res://scenes/story/extra.tscn")
const VISITOR_DIR := "res://data/characters/visitors/%s.tres"
const SEASONS := {"spring": GameClock.Season.SPRING, "summer": GameClock.Season.SUMMER,
	"fall": GameClock.Season.FALL, "winter": GameClock.Season.WINTER}
const FACES := {"up": Vector2i.UP, "down": Vector2i.DOWN, "left": Vector2i.LEFT, "right": Vector2i.RIGHT}

## Off for a "before" picture (tools/shots/activity_props_shot).
static var enabled := true
static var _data: Dictionary = {}
static var _loaded := false


static func data() -> Dictionary:
	if not _loaded:
		_loaded = true
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_data = parsed if parsed is Dictionary else {}
	return _data


## The entries for [param region_id].
static func for_region(region_id: String) -> Array:
	return data().get(region_id, [])


## "9:30-17:00" as [570, 1020].
static func hours(text: String) -> Array:
	var out := []
	for part in text.split("-"):
		var clock := part.strip_edges().split(":")
		out.append(int(clock[0]) * 60 + int(clock[1]))
	return out


## Adds the region's extras to its Entities.
static func dress(region: Region) -> void:
	if region.indoors or region.entities == null or not enabled:
		return
	for entry: Dictionary in for_region(region.region_id):
		var path := VISITOR_DIR % entry.who
		if not ResourceLoader.exists(path) or region.get_spawn(entry.near) == null:
			push_warning("Extras: can't place %s at %s in %s" % [entry.who, entry.near, region.region_id])
			continue
		var extra: Extra = SCENE.instantiate()
		extra.name = "Extra_%s_%s" % [entry.who, entry.near]
		extra.character = load(path)
		extra.spot = entry.near
		extra.offset = Vector2(entry.offset[0], entry.offset[1])
		extra.wander_radius = float(entry.get("roam", 0.0))
		extra.doing = entry.get("doing", "")
		var span := hours(entry.get("hours", "9:00-18:00"))
		extra.out_from = span[0]
		extra.out_until = span[1]
		if entry.has("seasons"):
			extra.seasons = entry.seasons.map(func(s: String) -> int: return SEASONS[s])
		extra.after_dark = bool(entry.get("after_dark", false))
		extra.camp = str(entry.get("camp", ""))
		extra.facing = FACES.get(entry.get("face", "down"), Vector2i.DOWN)
		region.entities.add_child(extra)
