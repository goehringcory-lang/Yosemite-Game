extends Node
## Walks every area and lists what you would hear there: its height band
## (Climate.zone) or room kind (Sound.room_kind), its placed sounds (rivers,
## lakes, falls, fires, camps) and any fire you can see but not hear.
## Run: godot --headless --path . res://tools/audio/sound_survey.tscn
## Prints one line an area and a summary of the gaps at the end.

const REGIONS_DIR := "res://scenes/regions/"


func _ready() -> void:
	var gaps := PackedStringArray()
	var lines := PackedStringArray()
	for file in DirAccess.get_files_at(REGIONS_DIR):
		if not file.ends_with(".tscn"):
			continue
		var region: Region = (load(REGIONS_DIR + file) as PackedScene).instantiate()
		add_child(region)
		StoryContent.attach(region)
		SoundEmitter.attach_waterfalls(region)
		SoundEmitter.attach_rivers(region)
		SoundEmitter.attach_lakes(region)
		SoundEmitter.attach_fires(region)
		SoundEmitter.attach_camps(region)
		await get_tree().process_frame
		var counts := {}
		for node in region.find_children("Sound_*", "", true, false):
			var emitter := node as SoundEmitter
			if emitter:
				counts[emitter.sound] = int(counts.get(emitter.sound, 0)) + 1
		var silent := SoundEmitter.silent_fires(region)
		var id := region.region_id
		var zone := Sound.room_kind(region) if region.indoors else Climate.zone(id, region.hub_id)
		lines.append("%-28s %-10s %s%s" % [id, zone, JSON.stringify(counts),
			("  SILENT FIRES: %d" % silent.size()) if not silent.is_empty() else ""])
		if not silent.is_empty():
			gaps.append("%s: %d fire(s) with no crackle" % [id, silent.size()])
		region.queue_free()
		await get_tree().process_frame
	for line in lines:
		print(line)
	print("\n%d gap(s)" % gaps.size())
	for gap in gaps:
		print("  " + gap)
	get_tree().quit()
