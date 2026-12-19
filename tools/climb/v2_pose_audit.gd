extends Node
## Plays every roped route on the new climbing (v2) with the careful bot and
## counts the body positions that read badly on screen: both feet up at the
## hips (sitting in the air), feet crossed past each other, and a hand folded
## in against its own shoulder. Used to keep the climber looking like a
## climber while the body rules change.
##
##   godot --headless --path . res://tools/climb/v2_pose_audit.tscn
##   AUDIT_ROUTES=nutcracker,astroman AUDIT_STEPS=600 AUDIT_PRINT=5 ...
##
## AUDIT_PRINT prints the first few of each kind (pitch, phase, hips, limbs).

const Bot := preload("res://tests/climb_v2_integration_test.gd")

## Both feet higher than this far below the hips reads as sitting.
const SIT_M := 0.3
## A hand this close to its own shoulder reads as folded behind the head.
const FOLD_M := 0.22


## What reads badly in [param pose]: any of "sit", "crossed", "folded".
static func faults(pose: V2Pose) -> PackedStringArray:
	var out := PackedStringArray()
	if pose == null or pose.tags.has("hang"):
		return out
	var lf: V2Limb = pose.limb(&"lf")
	var rf: V2Limb = pose.limb(&"rf")
	if lf.on_rock() and rf.on_rock():
		if lf.pos.y > pose.hip.y - SIT_M and rf.pos.y > pose.hip.y - SIT_M:
			out.append("sit")
		if lf.pos.x > rf.pos.x + 0.08:
			out.append("crossed")
	for hand: StringName in [&"lh", &"rh"]:
		var h: V2Limb = pose.limb(hand)
		var side := -1.0 if hand == &"lh" else 1.0
		var shoulder := pose.hip + Vector2(side * ClimberRig.SHOULDER_HALF, ClimbV2.TORSO_M)
		if h.on_rock() and h.pos.distance_to(shoulder) < FOLD_M:
			out.append("folded")
			break
	return out


func _ready() -> void:
	await get_tree().process_frame
	ClimbSystems.pins.clear()
	var only := OS.get_environment("AUDIT_ROUTES").split(",", false)
	var max_steps := int(OS.get_environment("AUDIT_STEPS")) if OS.get_environment("AUDIT_STEPS") != "" else 700
	var show := int(OS.get_environment("AUDIT_PRINT"))
	var ids: Array[String] = []
	for file in DirAccess.get_files_at("res://data/routes"):
		if file.ends_with(".tres"):
			ids.append(file.get_basename())
	ids.sort()
	var all := {"poses": 0, "sit": 0, "crossed": 0, "folded": 0}
	for id in ids:
		if not only.is_empty() and not id in only:
			continue
		var route := load("res://data/routes/%s.tres" % id) as RouteData
		if route == null or route.boulder:
			continue
		ClimbV2LeaderBot.kit_up(route)
		var director := ClimbDirector.new()
		director.setup(route, 1, ClimbV2LeaderBot.day_for(route))
		director.start()
		var bot := ClimbV2LeaderBot.new(director)
		var s := director.session
		var n := {"poses": 0, "sit": 0, "crossed": 0, "folded": 0}
		var shown := {}
		while not director.done and bot.steps < max_steps:
			bot.step()
			if director.done or s.pose == null or not s.phase in [&"climb", &"clip", &"place"]:
				continue
			n.poses += 1
			for f in faults(s.pose):
				n[f] += 1
				if int(shown.get(f, 0)) < show:
					shown[f] = int(shown.get(f, 0)) + 1
					print("   %s p%d %s hip %s lh %s rh %s lf %s rf %s tags %s" % [f, s.pitch + 1, s.phase, s.pose.hip,
						s.pose.limb(&"lh").pos - s.pose.hip, s.pose.limb(&"rh").pos - s.pose.hip,
						s.pose.limb(&"lf").pos - s.pose.hip, s.pose.limb(&"rf").pos - s.pose.hip, s.pose.tags])
		for k: String in n:
			all[k] += n[k]
		print("%-24s poses %4d  sit %4d  crossed %4d  folded %4d" % [id, n.poses, n.sit, n.crossed, n.folded])
	print("AUDIT: %d poses, sit %d (%.1f%%), crossed %d (%.1f%%), folded %d (%.1f%%)" % [all.poses, all.sit, 100.0 * all.sit / maxf(1, all.poses),
		all.crossed, 100.0 * all.crossed / maxf(1, all.poses), all.folded, 100.0 * all.folded / maxf(1, all.poses)])
	get_tree().quit()
