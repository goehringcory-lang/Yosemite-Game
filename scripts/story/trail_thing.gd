class_name TrailThing
extends HappeningThing
## Something a trail tale's person lost nearby (TrailTales "find" chapter),
## lying where it ended up once they've told you about it. Shown and picked
## up like a Happening's lost thing.

var tale_id := ""


func setup_for_tale(id: String, found: Dictionary) -> void:
	tale_id = id
	# HappeningThing reads the name, icon and lines from a happening-shaped entry
	setup({"id": "tale_" + id, "thing": found.thing, "who": found.who, "found_lines": found.found_lines})


func interact(player: Player) -> void:
	TrailTales.pick_up(tale_id)
	var lines: Array[Dictionary] = []
	for text in happening.get("found_lines", []):
		lines.append({"speaker": "", "text": str(text)})
	lines.append({"speaker": "", "text": "Take it back to %s." % happening.who})
	Sound.play("pickup", 0.0, 0.08)
	queue_free()
	DialogueBox.say_to(player, lines)
