extends Node
## Saves a screenshot of the Journal's Climbing history section (ClimbHistory)
## partway up the tick list: the eras told so far, with their routes.
## Needs a window (not --headless). Environment:
##   SHOT_DIR    folder for the PNGs (default user://)
##   SHOT_SCALE  integer upscale (default 2)
## Run: SHOT_DIR=/tmp/shots xvfb-run -a godot --path . res://tools/shots/climb_history_shot.tscn

const DONE := ["clark_register", "shop_guidebook", "shop_outfit", "partner_apron", "leonard_belay", "eichorn_apron",
	"eichorn_spires", "bestor_arches", "salathe_steel", "robbins_clean", "johnson_astroman"]
const CLIMBS := ["firefall_slab", "swan_slab", "glacier_point_apron", "higher_cathedral_spire", "royal_arches",
	"steck_salathe", "nutcracker", "astroman"]


func _snap(dir: String, scale: int, shot_name: String) -> void:
	for i in 8:
		await get_tree().process_frame
	var image := get_viewport().get_texture().get_image()
	if scale > 1:
		image.resize(image.get_width() * scale, image.get_height() * scale, Image.INTERPOLATE_NEAREST)
	image.save_png("%s/climb_history_%s.png" % [dir, shot_name])


func _ready() -> void:
	SaveManager.save_path = "user://climb_history_shot_save.json"
	SaveManager.delete_save()
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	GameClock.minutes = 11 * 60
	GameClock.paused = true
	var dir := OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	var scale := int(OS.get_environment("SHOT_SCALE")) if OS.get_environment("SHOT_SCALE") != "" else 2
	await world.go_to_region("curry_village", "arrival")
	for i in 12:
		await get_tree().process_frame
	QuestLog.unlocks.append(Guidebook.ABILITY)
	QuestLog.completed.append_array(DONE)
	for route_id: String in CLIMBS:
		QuestLog.record_climb(route_id)
	Achievements.pending_toasts().clear()
	Perks.pending_toasts().clear()
	world.hud.message_label.modulate.a = 0.0
	var journal: Journal = get_tree().get_first_node_in_group("journal")
	journal.open(Journal.Tab.JOURNAL)
	for i in 4:
		await get_tree().process_frame
	for child: Node in journal._body.get_children():
		if child is Label and (child as Label).text.begins_with("Climbing history"):
			journal._scroll.scroll_vertical = int((child as Control).position.y) - 8
	await _snap(dir, scale, "eras")
	journal.scroll_by(200)
	await _snap(dir, scale, "eras_more")
	get_tree().quit()
