extends Node
## Saves and loads the game as JSON in user://.
##
## Any node in the "persist" group that implements save_data() -> Dictionary
## and load_data(data: Dictionary) is saved automatically, keyed by node name.
## That includes nodes in regions the player has left (World keeps them in
## memory) and saved data for regions not visited yet this session, so give
## persist nodes names that are unique across regions.
## On Linux the file lives in ~/.local/share/godot/app_userdata/Valley Days/
## (a save from when the game was called Yosemite Game is copied over; see
## OldUserDir).

## How many save slots there are. Each slot is its own game.
const SLOTS := 3
const SAVE_VERSION := 1

## Slot 1's file. Slots 2 and 3 sit beside it (save_2.json, save_3.json), so a
## save from before there were slots is slot 1.
var base_path := "user://save.json"
## The slot the game saves to and loads from (1 to SLOTS). The title screen
## picks it; saving into another slot from the pause menu moves the game there.
var slot := 1
## The current slot's file. Tests point this at a separate file so they never
## touch a real save; setting it picks slot 1 of that file.
var save_path: String:
	get:
		return slot_path(slot)
	set(value):
		base_path = value
		slot = 1


func _init() -> void:
	OldUserDir.migrate()

## Saved data for persist nodes that weren't in the tree when the game
## loaded, by node name. World hands it over with restore() once they appear.
var _pending: Dictionary = {}
## True after New Game on the title screen: World starts fresh and ignores the
## old save, which stays on disk until the first night's sleep replaces it.
var _fresh := false


## True when the current slot holds a game, counting a backup copy left
## without its main file.
func has_save() -> bool:
	return slot_used(slot)


## The file for save slot [param n] (1 to SLOTS).
func slot_path(n: int) -> String:
	if n <= 1:
		return base_path
	return "%s_%d.%s" % [base_path.get_basename(), n, base_path.get_extension()]


## The backup copy of slot [param n] (the last known-good save before overwrite).
func backup_path(n: int) -> String:
	return slot_path(n) + ".bak"


## Where a save of slot [param n] that couldn't be read whole is kept when
## the next save takes its place, so nothing is lost for good.
func broken_path(n: int) -> String:
	return slot_path(n) + ".corrupt"


func slot_used(n: int) -> bool:
	return FileAccess.file_exists(slot_path(n)) or FileAccess.file_exists(backup_path(n))


## True when any slot holds a game.
func any_save() -> bool:
	for n in range(1, SLOTS + 1):
		if slot_used(n):
			return true
	return false


## The slot saved most recently, for Continue (0 when there is no save that
## can be read).
func latest_slot() -> int:
	var best := 0
	var best_time := -1
	for n in range(1, SLOTS + 1):
		var info := slot_info(n)
		if info.is_empty() or info.get("broken", false):
			continue
		var at := int(info.get("saved_at", 0))
		if at <= 0:
			var path := slot_path(n) if FileAccess.file_exists(slot_path(n)) else backup_path(n)
			at = FileAccess.get_modified_time(path)
		if at > best_time:
			best = n
			best_time = at
	return best


## The first slot with no game in it (0 when all are used).
func first_empty_slot() -> int:
	for n in range(1, SLOTS + 1):
		if not slot_used(n):
			return n
	return 0


## What the save menus show about slot [param n]: {} when it's empty, else
## "date" ("Spring 4 (Thu), Year 1"), "time" ("2:15 PM"), "place", and
## "saved_at" (Unix time; 0 for a save from before slots). A save file that
## can't be read gives {"broken": true}.
func slot_info(n: int) -> Dictionary:
	if not slot_used(n):
		return {}
	var loaded := _read_slot_data(n)
	if loaded.is_empty():
		return {"broken": true}
	var data: Dictionary = loaded.data
	var clock: Dictionary = data.get("clock", {}) if typeof(data.get("clock")) == TYPE_DICTIONARY else {}
	var season := clampi(int(clock.get("season", 0)), 0, GameClock.SEASON_NAMES.size() - 1)
	var day := maxi(int(clock.get("day", 1)), 1)
	var minutes := int(clock.get("minutes", GameClock.DAY_START_HOUR * 60))
	var hour := (minutes / 60) % 24
	var h12 := 12 if hour % 12 == 0 else hour % 12
	var summary: Dictionary = data.get("summary", {}) if typeof(data.get("summary")) == TYPE_DICTIONARY else {}
	return {
		"date": "%s %d (%s), Year %d" % [GameClock.SEASON_NAMES[season], day, GameClock.WEEKDAY_NAMES[(day - 1) % 7], maxi(int(clock.get("year", 1)), 1)],
		"time": "%d:%02d %s" % [h12, minutes % 60, "AM" if hour < 12 else "PM"],
		"place": str(summary.get("place", "")),
		"name": str(summary.get("name", "")),
		"saved_at": int(summary.get("saved_at", 0)),
		# the raw clock, for pictures lit as the game was left (LoadingCard)
		"season": season,
		"day": day,
		"hour": minutes / 60.0,
	}


## Removes the game (and any backup copy) in slot [param n].
func delete_slot(n: int) -> void:
	for path in [slot_path(n), backup_path(n), broken_path(n)]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## Makes the next World start a new game even though a save exists.
func start_fresh() -> void:
	_fresh = true


## Takes start_fresh() back (New Game was backed out of before it began).
func cancel_fresh() -> void:
	_fresh = false


## Returns false if the file couldn't be written.
func save_game() -> bool:
	var nodes := _pending.duplicate()
	for node in _persist_nodes():
		nodes[node.name] = node.save_data()
	var data := {
		"version": SAVE_VERSION,
		"clock": GameClock.save_data(),
		"inventory": Inventory.save_data(),
		"player": PlayerLook.save_data(),
		"nodes": nodes,
		"summary": _summary(),
	}
	# Written beside the save first and only then moved over it, so a crash,
	# a quit or a full disk part way through leaves the last good save as it
	# was (a broken save starts a new game, which the next sleep saves over).
	var text := JSON.stringify(data, "\t")
	var temp := save_path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		push_error("Could not write save file: %s" % error_string(FileAccess.get_open_error()))
		return false
	file.store_string(text)
	file.close()
	if FileAccess.get_file_as_string(temp) != text:
		push_error("Could not write save file: the copy on disk is incomplete (is the disk full?)")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp))
		return false
	# Keep a rolling backup of the previous valid save before replacing it. A
	# damaged one is put aside instead, so it can't push out the good backup.
	if FileAccess.file_exists(save_path):
		var keep_as := backup_path(slot) if _is_whole(_parse(save_path)) else broken_path(slot)
		DirAccess.copy_absolute(ProjectSettings.globalize_path(save_path), ProjectSettings.globalize_path(keep_as))
	var moved := DirAccess.rename_absolute(ProjectSettings.globalize_path(temp), ProjectSettings.globalize_path(save_path))
	if moved != OK:
		push_error("Could not write save file: %s" % error_string(moved))
		return false
	_fresh = false
	return true


## Returns false if there is no valid save, so the caller can start a new game.
func load_game() -> bool:
	if _fresh or not has_save():
		return false
	var loaded := _read_slot_data(slot)
	if loaded.is_empty():
		push_warning("Save file is corrupt; starting a new game.")
		return false
	if loaded.from_backup:
		push_warning("Save file is corrupt; loaded backup save instead.")
	elif loaded.get("mended", false):
		push_warning("Save file is damaged; loaded what could be read of it.")
	var data: Dictionary = loaded.data
	var version := int(data.get("version", 1))
	if version > SAVE_VERSION:
		push_warning("Save file version %d is newer than supported version %d." % [version, SAVE_VERSION])
	GameClock.load_data(data.get("clock", {}))
	Calendar._quiet = true
	Larder._loading = true
	Inventory.load_data(data.get("inventory", {}))
	# a game saved before you could choose a look loads as the look it had
	PlayerLook.load_data(data.get("player", {}) if typeof(data.get("player")) == TYPE_DICTIONARY else {})
	var nodes: Dictionary = data.get("nodes", {})
	_pending = nodes.duplicate()
	Perks.resetting = true
	for node in get_tree().get_nodes_in_group("persist"):
		if nodes.has(node.name):
			node.load_data(nodes[node.name])
			_pending.erase(node.name)
	Perks.resetting = false
	Calendar._quiet = false
	Larder._loading = false
	Larder.reconcile_after_load()
	Perks.check(false)
	# a volunteer from before the team shirt was a thing you carry gets it now
	if QuestLog.is_completed(Rescues.JOIN_QUEST) and Inventory.count("sar_shirt") == 0 and Camp.chest_count("sar_shirt") == 0:
		Inventory.items["sar_shirt"] = 1
	# and the clothes a finished quest hands out now, from before it did
	Wardrobe.grant_missing()
	# and a friend's gift, if the game closed before they'd handed it over
	HeartScenes.give_owed()
	return true


## Reads one node's saved data without loading the game. World uses it to
## load the saved region before anything else.
func peek_node(node_name: String) -> Dictionary:
	if _fresh or not has_save():
		return {}
	var loaded := _read_slot_data(slot)
	if loaded.is_empty():
		return {}
	var nodes: Dictionary = loaded.data.get("nodes", {})
	var node_data = nodes.get(node_name, {})
	return node_data if typeof(node_data) == TYPE_DICTIONARY else {}


## Loads saved data into persist nodes under [param root] that weren't in
## the tree at load time (for example a region entered for the first time).
func restore(root: Node) -> void:
	if _pending.is_empty():
		return
	for node in root.find_children("*", "", true, false):
		if node.is_in_group("persist") and _pending.has(node.name):
			node.load_data(_pending[node.name])
			_pending.erase(node.name)


## Forgets saved data that hasn't been restored yet, for a new game.
func clear_pending() -> void:
	_pending.clear()


## Reads the save Dictionary for slot [param n], falling back to its backup
## copy if the primary file is missing or corrupt. When neither is whole, the
## parts of one that can be read are better than a new game. Returns {} when
## neither can be parsed.
func _read_slot_data(n: int) -> Dictionary:
	var damaged := {}
	for attempt in [[slot_path(n), false], [backup_path(n), true]]:
		var data: Variant = _parse(attempt[0])
		if _is_whole(data):
			return {"data": _without_nulls(data), "from_backup": attempt[1]}
		if data is Dictionary and damaged.is_empty():
			damaged = {"data": _mended(data), "from_backup": attempt[1], "mended": true}
	return damaged


## What the JSON file at [param path] holds, or null.
func _parse(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	# JSON.new().parse() fails quietly; parse_string() prints an engine
	# error for every corrupt file, which is a normal case here.
	var json := JSON.new()
	return json.data if json.parse(FileAccess.get_file_as_string(path)) == OK else null


## The parts of a save that must be a Dictionary when they're there at all.
const SECTIONS := ["clock", "inventory", "player", "nodes", "summary"]


## What the parts a game is mostly made of must be, where they're there: node ->
## key -> type. One of these of the wrong type stops that node's load_data
## halfway, and everything after it (the climbs, the friendships) is lost. The
## smaller nodes aren't checked key by key.
const NODE_TYPES := {
	"QuestLog": {"active": TYPE_DICTIONARY, "completed": TYPE_ARRAY, "climbed": TYPE_ARRAY, "unlocks": TYPE_ARRAY,
		"final_entry": TYPE_FLOAT, "heard_beats": TYPE_ARRAY, "done_year": TYPE_DICTIONARY},
	"Friendship": {"points": TYPE_DICTIONARY, "talked": TYPE_DICTIONARY, "gifted": TYPE_DICTIONARY, "scenes": TYPE_DICTIONARY,
		"saved_for_you": TYPE_DICTIONARY, "answers": TYPE_DICTIONARY, "recalled": TYPE_DICTIONARY, "news": TYPE_ARRAY,
		"news_count": TYPE_FLOAT, "told": TYPE_DICTIONARY, "said": TYPE_DICTIONARY, "known_loves": TYPE_DICTIONARY, "owed": TYPE_DICTIONARY},
	"Herbarium": {"pressed": TYPE_DICTIONARY},
}


## The [node, key] pairs of [param nodes] that aren't what NODE_TYPES says.
func _wrong_types(nodes: Dictionary) -> Array:
	var wrong := []
	for node: String in NODE_TYPES:
		if not nodes.get(node) is Dictionary:
			continue
		for key: String in NODE_TYPES[node]:
			var value: Variant = nodes[node].get(key)
			var type := TYPE_FLOAT if value is int else typeof(value)
			if value != null and type != NODE_TYPES[node][key]:
				wrong.append([node, key])
	return wrong


## The ids in the pack whose count isn't a number (or the pack itself, "").
func _wrong_items(inventory: Dictionary) -> Array:
	var items: Variant = inventory.get("items")
	if items == null:
		return []
	if not items is Dictionary:
		return [""]
	return items.keys().filter(func(id: Variant) -> bool: return items[id] != null and not (items[id] is float or items[id] is int))


## True if [param data] is a save every part of which can be handed to the
## load_data it's for. (A part left out is fine: older saves have fewer.)
func _is_whole(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	if not (data.get("version", 1) is float or data.get("version", 1) is int):
		return false
	for key: String in SECTIONS:
		if data.has(key) and not data[key] is Dictionary:
			return false
	for key in data.get("clock", {}):
		if not (data.clock[key] is float or data.clock[key] is int):
			return false
	if not _wrong_items(data.get("inventory", {})).is_empty() or not _wrong_types(data.get("nodes", {})).is_empty():
		return false
	return (data.get("nodes", {}) as Dictionary).values().all(func(part: Variant) -> bool: return part is Dictionary)


## [param data] without the parts [method _is_whole] turns down.
func _mended(data: Dictionary) -> Dictionary:
	var out: Dictionary = _without_nulls(data)
	if not (out.get("version", 1) is float or out.get("version", 1) is int):
		out.erase("version")
	for key: String in SECTIONS:
		if out.has(key) and not out[key] is Dictionary:
			out.erase(key)
	for key in (out.get("clock", {}) as Dictionary).keys():
		if not (out.clock[key] is float or out.clock[key] is int):
			out.clock.erase(key)
	for key in (out.get("nodes", {}) as Dictionary).keys():
		if not out.nodes[key] is Dictionary:
			out.nodes.erase(key)
	for pair: Array in _wrong_types(out.get("nodes", {})):
		out.nodes[pair[0]].erase(pair[1])
	for id: Variant in _wrong_items(out.get("inventory", {})):
		if id is String and id == "":
			out.inventory.erase("items")
		else:
			out.inventory["items"].erase(id)
	return out


## [param value] with every null entry of its Dictionaries left out. A
## load_data asks for each entry with a default for when it's missing, and a
## null in its place would stop the load halfway through.
func _without_nulls(value: Variant) -> Variant:
	if value is Dictionary:
		var out := {}
		for key in value:
			if value[key] != null:
				out[key] = _without_nulls(value[key])
		return out
	if value is Array:
		return value.map(_without_nulls)
	return value


## A little about the game for the save menus, so they needn't load it.
func _summary() -> Dictionary:
	var summary := {"saved_at": int(Time.get_unix_time_from_system()), "name": PlayerLook.player_name}
	var world := get_tree().get_first_node_in_group("world")
	if world and world.has_method("location_name"):
		summary["place"] = world.location_name()
	return summary


func _persist_nodes() -> Array[Node]:
	var result: Array[Node] = get_tree().get_nodes_in_group("persist")
	# a region part way through its first set-up, in the tree before its
	# saved state is given back: what's in it would save over that
	for provider in get_tree().get_nodes_in_group("persist_provider"):
		if provider.has_method("unsaved_roots"):
			for root: Node in provider.unsaved_roots():
				result = result.filter(func(node: Node) -> bool: return node != root and not root.is_ancestor_of(node))
	for provider in get_tree().get_nodes_in_group("persist_provider"):
		result.append_array(provider.get_offstage_persist_nodes())
	return result


func delete_save() -> void:
	delete_slot(slot)
