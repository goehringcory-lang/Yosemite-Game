class_name StoryContent
extends RefCounted
## Story overlays: the people, climbs, and cooking spots placed in a region.
##
## Each region can have an overlay at res://scenes/story/content/<region_id>.tscn.
## Its children are moved into the region's Entities node on first visit, so
## they y-sort with the player. Keeping them out of scenes/regions/ means
## tools/mapgen can regenerate a hub without touching the story.

const DIR := "res://scenes/story/content/%s.tscn"
const DOORS_DIR := "res://scenes/story/doors/%s.tscn"
## Hand-placed scenery a region's builder doesn't make (young trees, props,
## lamps), written by tools such as tools/hubs/tuolumne_dressing.py.
const DRESSING_DIR := "res://scenes/story/dressing/%s.tscn"


static func path_for(region_id: String) -> String:
	return DIR % region_id


## Adds the overlay for [param region], if there is one. Safe to call again:
## it only adds the overlay once.
static func attach(region: Region) -> void:
	if region.has_meta("story_attached"):
		return
	region.set_meta("story_attached", true)
	EasterEggs.dress(region)
	# Places a quest sends you to stand and look (the Lost Arrow, the Maclure
	# ice, the old glaciers' work round Tioga Pass).
	QuestSights.attach(region)
	# HUFF: the employee tent community behind Curry Village.
	HuffCamp.dress(region)
	BeachedBoats.dress(region)
	# The Bike Share's hubs and racks, and any bike standing here.
	Bikes.dress(region)
	# The Guardian's Year's work spots, and what the work leaves behind.
	Stewardship.dress(region)
	# Places brought back from old damage, drawn as they look today.
	Restoration.dress(region)
	# Your camp at the homestead, and what the story has given it.
	Camp.dress(region)
	# Hidden finds off the paths (data/park/finds.json).
	Finds.dress(region)
	# Vistas to take in, and registers and sketch spots (Vistas, Challenges).
	Vistas.dress(region)
	Challenges.dress(region)
	# Geology to kneel and look at (RockNotes).
	RockNotes.dress(region)
	# Old marks on the high country's trees: the Army's T blazes and the
	# herders' carvings (Blazes).
	Blazes.dress(region)
	# The deep snow across a trail over the edge, while it's shut.
	SnowBank.dress(region)
	# Wren's slackline can be rigged between trees in any outdoor region.
	if not region.indoors:
		region.add_child(TravelSlackline.new())
	var added: Array[Node] = []
	for path in overlay_paths(region.region_id):
		var overlay: Node = load(path).instantiate()
		for child in overlay.get_children():
			overlay.remove_child(child)
			child.owner = null
			region.entities.add_child(child)
			added.append(child)
		overlay.free()
	if not region.indoors:
		Region.SeasonalDressing.take_in_roofs(region, added)
	# The Merced for the summer rafts: what stands in it, the stand they rent
	# from and the beach they come out on.
	RiverDressing.dress(region)
	# The stones of people who have passed away (Memorials).
	Gravestone.dress(region)
	# Everyday visitors about the busy places that had nobody (Extras).
	Extras.dress(region)
	# A room's dressing, and the hearths, windows and pianos you can use
	# (after the overlays, so a sign or a person set there keeps the prompt).
	RoomFixtures.attach(region)
	# The Yosemite Museum's signs open their exhibits (Museum).
	Museum.dress(region)
	# The pack station the High Sierra Camps' mule strings leave from (after
	# the dressing, so it can clear its yard of trees).
	PackTrains.dress(region)


## The scenes laid over region [param region_id] that exist: its story, the
## doors into its buildings, its dressing. (World reads them in the
## background with the region.)
static func overlay_paths(region_id: String) -> Array[String]:
	var paths: Array[String] = []
	for path in [path_for(region_id), doors_path_for(region_id), DRESSING_DIR % region_id]:
		if ResourceLoader.exists(path):
			paths.append(path)
	return paths


## The doors into a region's buildings, and the spots outside them, written by
## tools/hubs/build_interiors.gd.
static func doors_path_for(region_id: String) -> String:
	return DOORS_DIR % region_id
