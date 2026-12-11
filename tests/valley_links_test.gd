extends "res://tools/valley/valley_links.gd"
## Walks the Valley floor as one map (tools/valley/valley_links.gd) and checks
## every edge two ValleyAtlas areas share: World lays a seam over it from
## both sides, the player can walk over it somewhere, there is no stretch of
## open ground on both sides with an invisible wall between (the Ahwahnee's
## east woods once stopped 64 px short of Tenaya Creek's), and nothing
## crosses one way only (each side's seam opens the same stretch).
## Run: godot --headless --path . res://tests/valley_links_test.tscn
## Exit code is the number of failed checks.

var checks_failed := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		checks_failed += 1


func _ready() -> void:
	pockets = false
	await run()
	check(edges.size() >= 40, "found the edges between Valley areas (%d)" % edges.size())
	for e: Dictionary in edges:
		var got: Dictionary = summary.get("%s>%s" % [e.a, e.b], {})
		check(got.get("open", 0.0) >= 64.0, "%s > %s: the player can walk over (%d px open)" % [e.a, e.b, got.get("open", 0.0)])
	check(failures == 0, "no invisible walls or one-way stretches on any Valley edge (%d; see EDGE lines)" % failures)
	var hotel: Dictionary = summary.get("the_ahwahnee>tenaya_creek", {})
	check(hotel.get("open", 0.0) >= 512.0, "the Ahwahnee's east woods walk on into Tenaya Creek (%d px)" % hotel.get("open", 0.0))
	var creek: Dictionary = summary.get("tenaya_creek>the_ahwahnee", {})
	check(creek.get("open", 0.0) >= 512.0, "and Tenaya Creek's west woods back to the Ahwahnee (%d px)" % creek.get("open", 0.0))
	print("%d checks failed" % checks_failed)
	get_tree().quit(checks_failed)
