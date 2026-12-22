extends Node
## Headless test of saving and loading (scripts/autoload/save_manager.gd):
## slot files, a save and load round trip through the persist group, the
## rolling .bak backup and the fall-back to it when the main file is broken,
## saves from older versions of the game (missing parts, items that no longer
## exist, a newer version number), New Game's "fresh" flag, peeking at one
## node, restoring a region that wasn't loaded yet, and the slot helpers the
## title screen uses (latest, first empty, info, delete). It uses its own save
## files and never touches a real save. The world isn't loaded.
## Run: godot --headless --path . res://tests/save_manager_test.tscn
## Exit code is the number of failed checks.

const BASE := "user://save_manager_test.json"

var failures := 0


class Keeper:
	extends Node
	var value := 0

	func save_data() -> Dictionary:
		return {"value": value}

	func load_data(data: Dictionary) -> void:
		value = int(data.get("value", -1))


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func clean() -> void:
	for n in range(1, SaveManager.SLOTS + 1):
		SaveManager.delete_slot(n)
		var tmp := SaveManager.slot_path(n) + ".tmp"
		if FileAccess.file_exists(tmp):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))


func write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func keeper(name_: String, value: int) -> Keeper:
	var k := Keeper.new()
	k.name = name_
	k.value = value
	k.add_to_group("persist")
	add_child(k)
	return k


func drop(k: Node) -> void:
	k.remove_from_group("persist")
	k.queue_free()


func _ready() -> void:
	await get_tree().process_frame
	GameClock.paused = true
	SaveManager.save_path = BASE
	clean()
	test_paths()
	test_empty()
	await test_round_trip()
	test_backup()
	test_corrupt()
	test_old_saves()
	test_damaged()
	await test_pending()
	test_fresh()
	test_slots()
	clean()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func test_paths() -> void:
	check(SaveManager.slot_path(1) == BASE, "slot 1 is the save file itself")
	check(SaveManager.slot_path(2) == "user://save_manager_test_2.json", "slot 2 sits beside it")
	check(SaveManager.slot_path(3) == "user://save_manager_test_3.json", "slot 3 too")
	check(SaveManager.slot_path(0) == BASE, "a slot below 1 is slot 1")
	check(SaveManager.backup_path(2) == "user://save_manager_test_2.json.bak", "a backup is the slot file plus .bak")
	SaveManager.slot = 3
	SaveManager.save_path = BASE
	check(SaveManager.slot == 1, "setting save_path goes back to slot 1")


func test_empty() -> void:
	check(not SaveManager.has_save() and not SaveManager.any_save(), "a clean slate has no saves")
	check(not SaveManager.load_game(), "loading with no save says so (so a new game starts)")
	check(SaveManager.slot_info(1).is_empty(), "an empty slot has no info")
	check(SaveManager.latest_slot() == 0, "nothing to continue")
	check(SaveManager.first_empty_slot() == 1, "slot 1 is the first empty one")
	check(SaveManager.peek_node("Anything").is_empty(), "peeking with no save gives nothing")


func test_round_trip() -> void:
	GameClock.year = 2
	GameClock.season = GameClock.Season.FALL
	GameClock.day = 9
	GameClock.minutes = 15 * 60 + 20
	Inventory.start_new_game()
	Inventory.add("wild_strawberry", 3)
	var k := keeper("SaveTestKeeper", 42)
	check(SaveManager.save_game(), "save_game succeeds")
	check(SaveManager.has_save() and SaveManager.any_save(), "the slot now holds a game")
	check(not FileAccess.file_exists(BASE + ".tmp"), "no half-written temp file is left behind")
	check(not FileAccess.file_exists(SaveManager.backup_path(1)), "the first save has nothing to back up")
	var info := SaveManager.slot_info(1)
	check(info.date == "Fall 9 (Tue), Year 2", "slot info shows the date (%s)" % info.date)
	check(info.time == "3:20 PM", "slot info shows the time (%s)" % info.time)
	check(int(info.saved_at) > 0, "slot info has a save time")
	check(SaveManager.latest_slot() == 1, "Continue finds it")
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(BASE))
	check(typeof(parsed) == TYPE_DICTIONARY and int(parsed.version) == SaveManager.SAVE_VERSION, "the file is JSON with a version")
	# change everything, then load
	GameClock.year = 1
	GameClock.season = GameClock.Season.SPRING
	GameClock.day = 1
	GameClock.minutes = 6 * 60
	Inventory.start_new_game()
	k.value = 0
	check(SaveManager.load_game(), "load_game succeeds")
	check(GameClock.year == 2 and GameClock.season == GameClock.Season.FALL and GameClock.day == 9 and GameClock.minutes == 15 * 60 + 20, "the clock comes back")
	check(Inventory.count("wild_strawberry") == 3, "the inventory comes back")
	check(k.value == 42, "persist nodes get their data back by node name")
	check(SaveManager.peek_node("SaveTestKeeper").get("value") == 42, "peek_node reads one node without loading")
	check(SaveManager.peek_node("NoSuchNode").is_empty(), "peeking at an unknown node gives {}")
	drop(k)
	await get_tree().process_frame


func test_backup() -> void:
	Inventory.start_new_game()
	Inventory.add("wild_strawberry", 7)
	check(SaveManager.save_game(), "a second save succeeds")
	check(FileAccess.file_exists(SaveManager.backup_path(1)), "it keeps the first save as a backup")
	var bak = JSON.parse_string(FileAccess.get_file_as_string(SaveManager.backup_path(1)))
	check(typeof(bak) == TYPE_DICTIONARY and int(bak.inventory.items.wild_strawberry) == 3, "the backup is the previous save, not the new one")
	# the main file gets damaged (a crash or a full disk): the backup loads
	write(BASE, "{ this is not json")
	Inventory.start_new_game()
	check(SaveManager.has_save(), "a broken main file still counts as a save")
	check(not SaveManager.slot_info(1).has("broken"), "slot info reads the backup instead")
	check(SaveManager.load_game(), "loading falls back to the backup")
	check(Inventory.count("wild_strawberry") == 3, "and you get the older game back")
	# a JSON file that isn't a save at all (a bare list) is as bad as broken
	write(BASE, "[1, 2, 3]")
	check(SaveManager.load_game(), "a main file that isn't a dictionary also falls back")
	# the main file is gone but the backup is there
	DirAccess.remove_absolute(ProjectSettings.globalize_path(BASE))
	check(SaveManager.has_save() and SaveManager.slot_used(1), "a backup alone still counts as a save")
	check(SaveManager.load_game(), "and loads")
	# a good save over a broken main file must not copy the broken file over the backup
	write(BASE, "garbage")
	Inventory.start_new_game()
	Inventory.add("wild_strawberry", 9)
	check(SaveManager.save_game(), "saving over a broken main file works")
	var bak2 = JSON.parse_string(FileAccess.get_file_as_string(SaveManager.backup_path(1)))
	check(typeof(bak2) == TYPE_DICTIONARY and int(bak2.inventory.items.wild_strawberry) == 3, "the good backup survives (garbage isn't backed up)")
	check(SaveManager.load_game() and Inventory.count("wild_strawberry") == 9, "and the new save loads")


func test_corrupt() -> void:
	clean()
	write(BASE, "not json at all")
	check(SaveManager.has_save(), "a broken file is still 'a save' on disk")
	check(not SaveManager.load_game(), "with no backup, a broken save starts a new game instead of crashing")
	check(SaveManager.slot_info(1).get("broken", false), "slot info marks it broken")
	check(SaveManager.latest_slot() == 0, "Continue skips a broken save")
	check(SaveManager.peek_node("x").is_empty(), "peeking at a broken save gives {}")
	write(BASE, "")
	check(not SaveManager.load_game(), "an empty file doesn't load either")
	clean()


func test_old_saves() -> void:
	# a save from before there was a version, summary, look or inventory
	write(BASE, JSON.stringify({"clock": {"day": 5, "season": 1, "year": 1, "minutes": 480}}))
	Inventory.start_new_game()
	GameClock.day = 1
	check(SaveManager.load_game(), "a save with only a clock loads")
	check(GameClock.day == 5 and GameClock.season == 1 and GameClock.minutes == 480, "its clock comes back")
	check(Inventory.items.is_empty(), "missing inventory loads as empty")
	var info := SaveManager.slot_info(1)
	check(info.date == "Summer 5 (Fri), Year 1", "an old save's date reads right (%s)" % info.date)
	check(info.place == "" and int(info.saved_at) == 0, "and has no place or save time")
	check(SaveManager.latest_slot() == 1, "an old save is still found by Continue (file time stands in)")
	# items that no longer exist are dropped, real ones kept
	write(BASE, JSON.stringify({"version": 1, "clock": {}, "inventory": {"items": {"corn_seed_packet": 4, "wild_strawberry": 2}}}))
	check(SaveManager.load_game(), "a save with a removed item loads")
	check(Inventory.count("wild_strawberry") == 2 and not Inventory.items.has("corn_seed_packet"), "removed items are dropped, the rest kept")
	check(GameClock.day == 1 and GameClock.season == 0, "an empty clock loads as the first morning")
	# out-of-range clock values must not crash the menus
	write(BASE, JSON.stringify({"clock": {"day": 0, "season": 99, "year": 0, "minutes": 5000}}))
	var odd := SaveManager.slot_info(1)
	check(odd.date.begins_with("Winter 1 (Mon)") and odd.date.ends_with("Year 1"), "nonsense dates are clamped for the slot list (%s)" % odd.date)
	# a save from a newer game version still loads what it can
	write(BASE, JSON.stringify({"version": SaveManager.SAVE_VERSION + 5, "clock": {"day": 3}}))
	check(SaveManager.load_game() and GameClock.day == 3, "a save from a newer version loads (with a warning)")
	clean()


func test_pending() -> void:
	# a node that isn't in the tree at load (a region not visited yet) is kept
	# and handed over by restore() when it appears
	var k := keeper("SaveTestFarRegion", 7)
	SaveManager.save_game()
	drop(k)
	await get_tree().process_frame
	check(SaveManager.load_game(), "load with the node missing")
	var holder := Node.new()
	add_child(holder)
	var late := Keeper.new()
	late.name = "SaveTestFarRegion"
	late.add_to_group("persist")
	holder.add_child(late)
	check(late.value == 0, "a late node isn't loaded by load_game")
	SaveManager.restore(holder)
	check(late.value == 7, "restore() gives it its saved data")
	late.value = 99
	SaveManager.restore(holder)
	check(late.value == 99, "and only once: restoring again doesn't overwrite it")
	SaveManager.clear_pending()
	holder.queue_free()
	await get_tree().process_frame
	# data for a node that never appears is carried into the next save
	var again := keeper("SaveTestFarRegion", 7)
	SaveManager.save_game()
	drop(again)
	await get_tree().process_frame
	SaveManager.load_game()
	SaveManager.save_game()
	check(SaveManager.peek_node("SaveTestFarRegion").get("value") == 7, "saved data for a region not loaded survives another save")
	clean()


## A save that is still JSON but has a wrong value in it used to stop the load
## partway, start a new game, and then save that over the game and its backup.
func test_damaged() -> void:
	clean()
	Inventory.items = {"sar_shirt": 2}
	GameClock.day = 9
	var k := keeper("SaveTestDamaged", 3)
	SaveManager.save_game()
	var good: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(BASE))
	check(not _has_null(good), "a save holds no nulls")
	var breaks := {
		"nodes is null": func(d: Dictionary) -> void: d.nodes = null,
		"a node is a list": func(d: Dictionary) -> void: d.nodes["SaveTestDamaged"] = [],
		"the version is null": func(d: Dictionary) -> void: d.version = null,
		"the clock is a word": func(d: Dictionary) -> void: d.clock = "noon",
		"the day is a list": func(d: Dictionary) -> void: d.clock.day = [],
	}
	for what: String in breaks:
		for with_backup in [true, false]:
			clean()
			if with_backup:
				write(SaveManager.backup_path(1), JSON.stringify(good))
			var bad := good.duplicate(true)
			breaks[what].call(bad)
			write(BASE, JSON.stringify(bad))
			Inventory.items = {}
			GameClock.day = 1
			k.value = 0
			check(SaveManager.load_game() and int(Inventory.items.get("sar_shirt", 0)) == 2, "%s: the game still loads%s" % [what, " (the backup)" if with_backup else " what it can"])
			if with_backup:
				check(GameClock.day == 9 and k.value == 3, "with nothing lost")
			check(not Calendar._quiet and not Larder._loading and not Perks.resetting, "and nothing is left half-loading")
			SaveManager.save_game()
			check(JSON.parse_string(FileAccess.get_file_as_string(SaveManager.broken_path(1))) == bad, "the damaged file is put aside, not lost")
			if with_backup:
				check(JSON.parse_string(FileAccess.get_file_as_string(SaveManager.backup_path(1))) == good, "and doesn't push out the good backup")
	# one null field: only that field goes back to its default
	clean()
	var holed := good.duplicate(true)
	holed.nodes["QuestLog"] = {"completed": null, "climbed": ["nutcracker"]}
	write(BASE, JSON.stringify(holed))
	check(SaveManager.load_game() and "nutcracker" in QuestLog.climbed, "a null in one field doesn't lose the fields after it")
	# a wrong type further in: only that field is lost, or nothing with a backup
	good.nodes["QuestLog"] = {"active": {}, "completed": [], "climbed": ["nutcracker"]}
	good.nodes["Friendship"] = {"points": {"royal_robbins": 40}, "scenes": {}}
	var deeper := {
		"the quests are a word": func(d: Dictionary) -> void: d.nodes.QuestLog.active = "none",
		"a friendship list is a number": func(d: Dictionary) -> void: d.nodes.Friendship.talked = 3,
		"one count in the pack is a list": func(d: Dictionary) -> void: d.inventory.items["trail_mix"] = [],
	}
	for what: String in deeper:
		for with_backup in [true, false]:
			clean()
			NewGame.reset_all()
			if with_backup:
				write(SaveManager.backup_path(1), JSON.stringify(good))
			var bad := good.duplicate(true)
			deeper[what].call(bad)
			write(BASE, JSON.stringify(bad))
			check(SaveManager.load_game() and "nutcracker" in QuestLog.climbed and int(Friendship.points.get("royal_robbins", 0)) == 40
				and int(Inventory.items.get("sar_shirt", 0)) == 2, "%s: climbs, friends and pack all come back%s" % [what, " (the backup)" if with_backup else ""])
	drop(k)
	NewGame.reset_all()
	clean()


func _has_null(value: Variant) -> bool:
	if value is Dictionary:
		return value.values().any(_has_null)
	if value is Array:
		return value.any(_has_null)
	return value == null


func test_fresh() -> void:
	SaveManager.save_game()
	SaveManager.start_fresh()
	check(not SaveManager.load_game(), "after New Game the old save isn't loaded")
	check(SaveManager.peek_node("x").is_empty(), "or peeked at")
	check(SaveManager.has_save(), "but it stays on disk until the first night's save")
	SaveManager.cancel_fresh()
	check(SaveManager.load_game(), "backing out of New Game brings it back")
	SaveManager.start_fresh()
	SaveManager.save_game()
	check(SaveManager.load_game(), "saving ends 'fresh' (the new game is the save)")
	clean()


func test_slots() -> void:
	SaveManager.slot = 2
	check(SaveManager.save_path == SaveManager.slot_path(2), "save_path follows the slot")
	SaveManager.save_game()
	check(FileAccess.file_exists(SaveManager.slot_path(2)) and not FileAccess.file_exists(BASE), "saving in slot 2 writes slot 2 only")
	check(SaveManager.first_empty_slot() == 1, "slot 1 is still empty")
	check(SaveManager.latest_slot() == 2, "Continue finds slot 2")
	SaveManager.slot = 1
	check(not SaveManager.has_save() and SaveManager.any_save(), "slot 1 is empty though another slot isn't")
	SaveManager.save_game()
	SaveManager.slot = 3
	SaveManager.save_game()
	check(SaveManager.first_empty_slot() == 0, "with all three used there is no empty slot")
	# newest save wins Continue: rewrite saved_at by hand
	for pair in [[1, 100], [2, 300], [3, 200]]:
		var path: String = SaveManager.slot_path(pair[0])
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		d.summary.saved_at = pair[1]
		write(path, JSON.stringify(d))
	check(SaveManager.latest_slot() == 2, "Continue picks the most recently saved slot")
	write(SaveManager.slot_path(2), "broken")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveManager.backup_path(2)))
	check(SaveManager.latest_slot() == 3, "and skips a broken one")
	SaveManager.slot = 3
	SaveManager.save_game()
	SaveManager.save_game()
	check(FileAccess.file_exists(SaveManager.backup_path(3)), "slot 3 has a backup after two saves")
	SaveManager.delete_slot(3)
	check(not SaveManager.slot_used(3) and not FileAccess.file_exists(SaveManager.backup_path(3)), "delete_slot removes the file and its backup")
	check(SaveManager.slot_used(1), "and leaves other slots alone")
	SaveManager.delete_save()
	check(SaveManager.slot == 3 and not SaveManager.slot_used(3), "delete_save deletes the current slot")
	SaveManager.slot = 1
	clean()
