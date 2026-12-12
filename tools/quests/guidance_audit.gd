extends Node
## Prints where the map's quest pin goes for every step of every quest
## (QuestTarget.for_quest), so a writer can read the list against today's
## maps, and what the giver says about the way there (Directions), standing
## where they stand. Each step is looked at fresh: nothing carried, nothing
## done yet.
## Run: godot --headless --path . res://tools/quests/guidance_audit.tscn


func _ready() -> void:
	await get_tree().process_frame
	TravelNet.warm()
	TravelNet.settle(true)
	# SHOT_SEASON-style override: AUDIT_SEASON 0 spring .. 3 winter
	if OS.get_environment("AUDIT_SEASON") != "":
		GameClock.season = int(OS.get_environment("AUDIT_SEASON"))
		GameClock.day = 10
	for quest: QuestData in QuestLog.QUESTS:
		for i in quest.steps.size():
			QuestLog.active = {quest.id: i}
			var step: Dictionary = quest.steps[i]
			var target := QuestTarget.for_quest(quest)
			var region := str(target.get("region", ""))
			print("%s:%d | %s | %s | %s (%s) | %s" % [quest.id, i, step.get("type", ""), target.get("where", "-"),
					region, MapFog.region_name(region) if region != "" else "NONE", str(step.get("objective", "")).left(80)])
			var giver_at := QuestTarget.region_of(quest.giver)
			if str(target.get("where", "")) == "step" and region != giver_at:
				print("      %s says: %s" % [quest.giver, Directions.way_text(giver_at, region)])
	get_tree().quit()
