extends Node
## Rock notes (RockNotes, data/park/rock_notes.json): the list is sound (ids,
## areas, kinds, text), every note lies where the player can walk to it from
## the area's arrival and is laid out there, noting one goes in once, knowing
## a kind changes what the next one of that kind is called, it saves, and
## the Logbook shows it.
## Run: godot --headless --path . res://tests/rock_notes_test.tscn
## Exit code is the number of failed checks.

const WalkCheck := preload("res://scripts/story/find_walk.gd")

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	NewGame.reset()
	_check_list()
	await _check_spots()
	_check_noting()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func _check_list() -> void:
	check(RockNotes.total() >= 40, "there are %d rock notes (40 or more)" % RockNotes.total())
	var ids := {}
	var regions := {}
	var kinds := {}
	for note: Dictionary in RockNotes.all():
		var id := str(note.get("id", ""))
		check(id.begins_with("rock_") and not ids.has(id), "%s: has an id of its own" % id)
		ids[id] = true
		regions[note.region] = int(regions.get(note.region, 0)) + 1
		kinds[note.kind] = true
		check(ResourceLoader.exists("res://scenes/regions/%s.tscn" % note.region), "%s: lies in a region that exists" % id)
		check(RockNotes.KINDS.has(str(note.get("kind", ""))), "%s: is a known kind (%s)" % [id, note.get("kind", "")])
		check(note.has("pos") and (note.pos as Array).size() == 2, "%s: has a spot" % id)
		check(str(note.get("title", "")) != "" and str(note.get("text", "")).length() > 80, "%s: has a title and a real note" % id)
		check(not note.has("reward"), "%s: gives nothing to carry off (it's a national park)" % id)
	check(regions.size() >= 25, "rock notes lie in %d areas (25 or more)" % regions.size())
	for region_id: String in regions:
		check(int(regions[region_id]) <= 3, "%s: holds no more than three rock notes" % region_id)
	check(kinds.size() >= 12, "%d kinds of feature to learn (12 or more)" % kinds.size())


## Every note can be walked up to from its area's arrival, and is laid out.
func _check_spots() -> void:
	var walker := WalkCheck.new()
	var by_region := {}
	for note: Dictionary in RockNotes.all():
		(by_region.get_or_add(note.region, []) as Array).append(note)
	for region_id: String in by_region:
		var region: Region = (load("res://scenes/regions/%s.tscn" % region_id) as PackedScene).instantiate()
		add_child(region)
		StoryContent.attach(region)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var start := WalkCheck.start_of(region)
		var walked := walker.walk(region, start.global_position)
		for note: Dictionary in by_region[region_id]:
			var pos := Vector2(note.pos[0], note.pos[1])
			check(region.get_bounds().has_point(pos), "%s: lies inside %s" % [note.id, region_id])
			check(WalkCheck.reaches(walked, pos), "%s: can be walked to from %s's arrival, at %s" % [note.id, region_id, pos])
			var spot := region.entities.get_node_or_null("Rock_" + str(note.id))
			check(spot is RockSpot and spot.position == pos, "%s: is laid out in the area" % note.id)
			for find: Dictionary in Finds.in_region(region_id):
				if find.has("pos"):
					check(pos.distance_to(Vector2(find.pos[0], find.pos[1])) >= 96.0, "%s: isn't on top of the find %s" % [note.id, find.id])
		remove_child(region)
		region.free()


## Noting goes in once, teaches the kind, saves, and shows in the Logbook.
func _check_noting() -> void:
	NewGame.reset()
	var polish := RockNotes.get_note("rock_tenaya_polish")
	var other := RockNotes.get_note("rock_lyell_polish")
	check(not polish.is_empty() and not other.is_empty(), "Tenaya's and Lyell's polish are rock notes")
	check(RockNotes.seen_as(other) == RockNotes.KINDS.polish.seen, "before you know polish, it's '%s'" % RockNotes.seen_as(other))
	check(RockNotes.note("rock_tenaya_polish"), "noting Tenaya's polish works")
	check(not RockNotes.note("rock_tenaya_polish"), "and only once")
	check(RockNotes.count() == 1 and RockNotes.knows_kind("polish"), "one note, and polish is known")
	check(RockNotes.seen_as(other) == "Glacial polish", "after that, you know polish when you see it: '%s'" % RockNotes.seen_as(other))
	check(RockNotes.seen_as(polish) == str(polish.title), "a noted one goes by its own name")
	var saved := RockNotes.save_data()
	NewGame.reset()
	check(RockNotes.count() == 0, "a new game starts with no rock notes")
	RockNotes.load_data(saved)
	check(RockNotes.is_noted("rock_tenaya_polish"), "rock notes save and load")
	var region: Region = (load("res://scenes/regions/tenaya_lake.tscn") as PackedScene).instantiate()
	add_child(region)
	StoryContent.attach(region)
	var spot := region.entities.get_node_or_null("Rock_rock_tenaya_polish") as RockSpot
	check(spot != null, "a noted rock is still there to look at")
	check(spot != null and spot.get_prompt().contains(str(polish.title)), "its prompt names it: %s" % (spot.get_prompt() if spot else ""))
	remove_child(region)
	region.free()
