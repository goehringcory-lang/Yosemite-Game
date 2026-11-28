extends "res://tools/shots/travelers_shot.gd"
## Screenshots of the High Sierra Camps' mule strings and crews (PackTrains,
## CampCrews): the packers loading at the Tuolumne Meadows Stables, a string
## on the way out across the meadow, the string unloading at a camp with the
## crew about, and a word with the lead packer.
## Needs a window (not --headless):
##   SHOT_DIR=/tmp/shots xvfb-run -a godot --path . res://tools/shots/pack_trains_shot.tscn

const LEAD := "tuolumne_packer_lead"
const SECOND := "tuolumne_packer"


func _snap_as(dir: String, shot_name: String, frames := 20, walking := false) -> void:
	Engine.time_scale = 1.0
	for i in frames:
		GameClock.paused = not (walking and i >= frames - 6)
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("%s/pack_%s.png" % [dir, shot_name])
	GameClock.paused = true
	Engine.time_scale = 4.0


func _ready() -> void:
	SaveManager.save_path = "user://pack_trains_shot_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	var dir := _env("SHOT_DIR", "user://")
	Engine.time_scale = 4.0
	Park.unlock_hub("tuolumne_meadows")

	# Loading at the stables before six.
	await _go(world, "tuolumne_meadows", PackTrains.STABLES_SPOT, 6 * 60)
	_frame(world, [LEAD, SECOND], Vector2(0, 110))
	await _snap_as(dir, "stables")

	# Out across the meadow, a string on its way.
	await _go(world, "tuolumne_meadows", "soda_springs", 7 * 60 + 25)
	_frame(world, [LEAD], Vector2(-40, 90))
	await _snap_as(dir, "trail", 24, true)

	# At the camp, unloading, with the crew about.
	var camp: String = HighSierraCamps.all()[0] if not HighSierraCamps.all().is_empty() else ""
	if camp != "":
		await _go(world, HighSierraCamps.region_of(camp), HighSierraCamps.marker(camp, "camp"), 11 * 60 + 15)
		var ids := [LEAD, SECOND]
		for role in CampCrews.ROLES:
			ids.append("hsc_%s_%s" % [camp, role])
		_frame(world, ids, Vector2(0, 100))
		await _snap_as(dir, "camp")

	# A word with the lead packer.
	await _go(world, "tuolumne_meadows", PackTrains.STABLES_SPOT, 6 * 60)
	var packer := _walker(world, LEAD)
	if packer:
		_frame(world, [LEAD], Vector2(0, 44))
		await get_tree().process_frame
		packer.interact(world.player)
		for i in 30:
			await get_tree().process_frame
			for child in get_tree().root.get_children():
				if child is DialogueBox:
					child.reveal_all()
		await _snap_as(dir, "talk", 4)
	SaveManager.delete_save()
	get_tree().quit()
