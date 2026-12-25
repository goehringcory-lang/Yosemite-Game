extends Node
## Plays every acted heart scene where its person is, quickly, and reports
## how each went: how far you walked, and anything left wrong. For stills of
## each (the first line, the question and the answer):
##   SWEEP_DIR=/tmp/sweep xvfb-run -a godot --path . res://tools/shots/heart_stage_sweep.tscn
## Environment:
##   SWEEP_WHO    comma-separated ids (default: everyone)
##   SWEEP_DIR    write stills there (only those frames are drawn)

const WHERE := {
	"galen_clark": ["lamon_homestead"], "james_lamon": ["lamon_homestead"],
	"bridget_degnan": ["yosemite_village"], "dick_leonard": ["yosemite_village"],
	"jules_eichorn": ["curry_village"], "bestor_robinson": ["curry_village"],
	"jennie_curry": ["curry_village"], "george_anderson": ["happy_isles"],
	"clare_hodges": ["yosemite_village"], "ansel_adams": ["yosemite_village"],
	"james_mccauley": ["glacier_point"], "enid_michael": ["glacier_point", "yosemite_village"],
	"royal_robbins": ["the_ahwahnee"], "john_salathe": ["yosemite_village"],
	"warren_harding": ["el_capitan_meadow"], "beverly_johnson": ["el_capitan_meadow"],
	"john_muir": ["tuolumne_meadows"], "wren_alvarez": ["curry_village"],
	"ahwahnee_chef": ["ahwahnee_dining_room", "the_ahwahnee"], "mountain_shop": ["curry_mountain_shop"],
	"greg": ["curry_village"], "jo_tolliver": ["yosemite_village"], "mateo_reyes": ["yosemite_village"],
	"michael_kochakji": ["tuolumne_store"], "thomas_hill": ["hill_studio"],
	"francois_matthes": ["geology_hut", "taft_point"], "tie_sing": ["ostrander_lake"],
	"arthur_bellamy": ["el_portal_post_office"], "marit_solberg": ["badger_pass"],
	"nic_fiore": ["badger_pass"], "cobble": ["glen_aulin"], "dara_whitlow": ["yosemite_village"],
	"joseph_grinnell": ["tuolumne_meadows", "yosemite_village"], "tina": ["curry_village"],
}

## Where someone stands in their other area, when the calendar has them
## elsewhere: a stand-in is put there.
const STAND_INS := {
	"enid_michael@glacier_point": ["sentinel_dome", Vector2(32, -16)],
	"francois_matthes@taft_point": ["plane_table", Vector2(0, 24)],
	"joseph_grinnell@tuolumne_meadows": ["soda_springs", Vector2(-56, -20)],
	"ahwahnee_chef@the_ahwahnee": ["tea_lawn", Vector2(0, 0)],
}

var problems: Array[String] = []


func _ready() -> void:
	SaveManager.save_path = "user://heart_stage_sweep_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	var dir := OS.get_environment("SWEEP_DIR")
	if dir != "":
		_draw(false)
	Engine.time_scale = float(OS.get_environment("SWEEP_SPEED")) if OS.get_environment("SWEEP_SPEED") != "" else 6.0
	var who := OS.get_environment("SWEEP_WHO")
	var ids: Array = who.split(",") if who != "" else WHERE.keys()
	for id: String in ids:
		for region_id: String in WHERE[id]:
			for level: int in HeartScenes.LEVELS:
				await _play(world, id, region_id, level, dir)
	print("problems: ", problems.size())
	for line in problems:
		print("  ", line)
	SaveManager.delete_save()
	get_tree().quit(problems.size())


func _play(world: Node, id: String, region_id: String, level: int, dir: String) -> void:
	var tag := "%s_%d_%s" % [id, level, region_id]
	var friend: Node2D = null
	for season: int in [GameClock.Season.SUMMER, GameClock.Season.FALL, GameClock.Season.WINTER, GameClock.Season.SPRING]:
		GameClock.season = season
		GameClock.day = 20
		GameClock.minutes = (14 if id == "dara_whitlow" else 10) * 60
		await world.go_to_region(region_id, "")
		await _wait(40)
		friend = _find(region_id, id)
		if friend:
			break
	var character: CharacterData = null
	if friend == null and STAND_INS.has(id + "@" + region_id):
		var spot: Array = STAND_INS[id + "@" + region_id]
		friend = Node2D.new()
		world.region.entities.add_child(friend)
		friend.global_position = world.region.get_spawn(spot[0]).global_position + spot[1]
		for path in ["res://data/characters/%s.tres", "res://data/characters/staff/%s.tres"]:
			if ResourceLoader.exists(path % id):
				character = load(path % id)
	elif friend is NPC:
		character = friend.character
	if friend == null:
		problems.append(tag + ": not found there")
		return
	var player: Player = world.player
	player.global_position = friend.global_position + Vector2(0, 30)
	player.facing = Vector2i.UP
	world._settle_view()
	await _wait(20)
	var from: Vector2 = friend.global_position
	var far := 0.0
	var spot_note := ""
	var zoom_was: Vector2 = (player.get_node("Camera") as Camera2D).zoom
	var level_data: Dictionary = HeartScenes.scene_now(HeartScenes.SCENES[id][level])
	if level >= 5:
		HeartScenes.remember(id, 3, 0)
	var speaker: String = friend.shop.keeper if friend is Vendor else character.display_name
	var sheet: Texture2D = friend.sprite_sheet if friend is Vendor else character.sprite_sheet
	var stage := HeartStage.start(friend, id, speaker, sheet, level)
	var heard: Array[String] = []
	var began := Time.get_ticks_msec()
	while HeartStage.playing:
		await get_tree().process_frame
		if Time.get_ticks_msec() - began > 60000:
			problems.append(tag + ": never ended at " + str(stage._actor.global_position if is_instance_valid(stage) else "?"))
			HeartStage.playing = false
			stage.queue_free()
			break
		if is_instance_valid(stage) and stage._actor and is_instance_valid(stage._actor):
			far = maxf(far, stage._actor.global_position.distance_to(from))
		var box: DialogueBox = null
		for node in get_tree().get_nodes_in_group("dialogue_box"):
			if not node.is_queued_for_deletion():
				box = node
		if box == null:
			continue
		box.reveal_all()
		var text: String = box._text_label.text
		var want := ""
		if text == level_data.lines[0]:
			want = "a_first"
		elif not box._options.is_empty():
			want = "b_ask"
		elif text in level_data.replies:
			want = "c_reply"
		if want == "a_first" and not want in heard:
			var at: Vector2 = stage._actor.global_position
			var hidden := HeartStage.covered(HeartStage.drawn_pictures(world.region), at)
			if hidden > HeartStage.COVERED:
				spot_note += "  HIDDEN %.2f" % hidden
			var ground := RoadClear.ground_of(world.region)
			if not ground.is_empty() and RoadClear.share(ground, world.region.to_local(at), 6) > 0.3:
				spot_note += "  ON ROAD"
		if want != "" and not want in heard:
			heard.append(want)
			if dir != "":
				await _still("%s/%s_%s.png" % [dir, tag, want])
		if is_instance_valid(box) and not box.is_queued_for_deletion():
			box.press()
	await _wait(20)
	if not friend is NPC and not friend is Vendor:
		friend.queue_free()
	print("%s  walked %d  heard %d%s" % [tag, int(far), heard.size(), spot_note])
	if heard.size() != 3:
		problems.append("%s: heard only %s" % [tag, heard])
	if (player.get_node("Camera") as Camera2D).zoom != zoom_was:
		problems.append(tag + ": view left zoomed")
	if not player.can_act:
		problems.append(tag + ": you can't move after")
	if world.region.region_id != region_id:
		problems.append("%s: left in %s" % [tag, world.region.region_id])


func _still(path: String) -> void:
	var speed := Engine.time_scale
	Engine.time_scale = 0.05
	_draw(true)
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.resize(640, 360, Image.INTERPOLATE_NEAREST)
	image.save_png(path)
	_draw(false)
	Engine.time_scale = speed


## Drawing only for the stills. (The frame loop stays on: doors wait for it.)
func _draw(on: bool) -> void:
	RenderingServer.viewport_set_update_mode(get_viewport().get_viewport_rid(),
			RenderingServer.VIEWPORT_UPDATE_ALWAYS if on else RenderingServer.VIEWPORT_UPDATE_DISABLED)


func _find(_region_id: String, id: String) -> Node2D:
	for node in get_tree().get_nodes_in_group("talkers"):
		if node is Vendor and node.shop and node.shop.talk_target == id:
			return node
		if node is NPC and node.character and node.character.id == id and node.is_visible_in_tree() and node.is_here():
			return node
	return null


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().physics_frame
