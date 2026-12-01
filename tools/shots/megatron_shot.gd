extends Node
## Screenshots of Cobble at Glen Aulin and of you lighting Megatron with his
## torch (Festivals._light_megatron, MegatronBurn): Cobble by the camp,
## asking for his twelve cans and a bottle; Megatron night with the torch in
## your hand and the choice; the flames climbing him; the blaze; the embers.
## Needs a window (not --headless):
##   SHOT_DIR=/tmp/shots xvfb-run -a godot --path . res://tools/shots/megatron_shot.tscn

## Seconds after the torch to snap, and each shot's name.
const MOMENTS := [[0.45, "3_torch"], [1.6, "4_catching"], [3.0, "5_climbing"], [7.0, "6_blaze"]]


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _snap(dir: String, shot_name: String, frames := 20) -> void:
	for i in frames:
		await get_tree().process_frame
	var world := get_tree().get_first_node_in_group("world")
	if world:
		world.hud.message_label.modulate.a = 0.0
	get_viewport().get_texture().get_image().save_png("%s/megatron_%s.png" % [dir, shot_name])
	print("saved ", shot_name)


func _at(world: Node, season: int, day: int, hour: float) -> void:
	GameClock.year = 1
	GameClock.season = season
	GameClock.day = day
	GameClock.minutes = int(hour * 60.0)
	await world.go_to_region("glen_aulin", HighSierraCamps.marker("glen_aulin", "camp"))
	GameClock.paused = true
	GameClock.minutes = int(hour * 60.0)
	GameClock._elapsed = 0.0
	GameClock.time_changed.emit(GameClock.hour, GameClock.minute)
	for i in 30:
		await get_tree().physics_frame
	world.hud.message_label.modulate.a = 0.0


func _field(world: Node) -> CampFestivalField:
	for child in world.get_children():
		if child is CampFestivalField:
			return child
	return null


func _ready() -> void:
	SaveManager.save_path = "user://megatron_shot_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	var dir := _env("SHOT_DIR", "user://")
	Park.unlock_hub("tuolumne_meadows")
	var player: Player = world.player

	# Cobble at Glen Aulin on a summer evening, asking for the cans
	await _at(world, GameClock.Season.SUMMER, 20, 17.5)
	var cobble: NPC = world.region.find_child("Cobble", true, false)
	player.global_position = cobble.global_position + Vector2(40, 20)
	player.facing = Vector2i.LEFT
	cobble.set("_home", cobble.global_position)
	world._camera().reset_smoothing()
	await _snap(dir, "1_cobble", 40)
	var quest := QuestLog.get_quest("cobble_megatron_match")
	var box := DialogueBox.open(player)
	box.say([{"speaker": "Cobble", "text": quest.intro[2], "mood": "happy"}])
	for i in 90:
		await get_tree().process_frame
	box.reveal_all()
	await _snap(dir, "1_cobble_asks", 10)
	box.close()

	# Megatron night: his head on, the torch yours
	QuestLog.unlocks.append(Festivals.get_festival("megatron").ready)
	QuestLog.unlocks.append(Festivals.LIGHTER)
	await _at(world, GameClock.Season.FALL, 9, 19.8)
	var field := _field(world)
	field.refresh()
	var site := field.site
	player.global_position = site.global_position + Vector2(-78, 20)
	player.facing = Vector2i.RIGHT
	world._camera().reset_smoothing()
	await _snap(dir, "2_night", 40)
	box = DialogueBox.open(player)
	box.choose("Megatron waits, eleven feet of cardboard and pie tins. The whole camp is watching you.",
		["Light his feet", "Wait for the countdown"], "Cobble")
	for i in 90:
		await get_tree().process_frame
	box.reveal_all()
	await _snap(dir, "2_torch_choice", 10)
	box.close()
	await get_tree().process_frame

	# you light him
	Festivals._burn()
	Festivals._reach_for_megatron(player)
	var start := Time.get_ticks_msec()
	for moment: Array in MOMENTS:
		if moment[0] < 1.0:
			player.pose("reach", 1.2)
		while (Time.get_ticks_msec() - start) / 1000.0 < float(moment[0]):
			await get_tree().process_frame
		await _snap(dir, moment[1], 1)

	# after the party: embers
	GameClock.minutes = 22 * 60
	GameClock.time_changed.emit(GameClock.hour, GameClock.minute)
	field.refresh()
	await _snap(dir, "7_embers", 40)
	print("done")
	get_tree().quit()
