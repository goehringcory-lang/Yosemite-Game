extends Node
## Plays routes on the new climbing (v2) with the careful bot and measures how
## smoothly the drawn climber moves between poses (ClimberArt's skeleton,
## 60 frames a second, no window needed):
##   jolt   how much a part's speed changes from one frame to the next (m/s).
##          A body with weight speeds up and slows down over several frames, so
##          big one-frame changes read as snapping. Reported as the worst one
##          frame in a hundred (p99), and the share of frames over JOLT_M.
##   slip   how far a planted hand or foot is drawn from its hold (m), because
##          the hips went somewhere the arm or leg can't follow.
##
##   godot --headless --path . res://tools/climb/v2_motion_audit.tscn
##   MOTION_ROUTES=nutcracker,astroman MOTION_STEPS=150 MOTION_PACE=45 ...
##
## MOTION_PACE is the frames between the bot's actions: 45 is a player who
## watches each move, 15 one who hurries and interrupts every move.

## MOTION_PRINT=20 lists the worst jolts and what the body was doing.

## A one-frame change of speed that reads as a snap (m/s).
const JOLT_M := 1.2
## A planted limb drawn this far off its hold is visible (m; about 2 pixels).
const SLIP_M := 0.02

const PARTS := ["hip", "chest", "head", "hands", "feet", "elbows", "knees"]


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


## Where every drawn part is now: name -> [points].
static func parts(rig: ClimberRig) -> Dictionary:
	return {"hip": [rig.hip], "chest": [rig.chest], "head": [rig.head],
		"hands": [rig.tip[&"lh"], rig.tip[&"rh"]], "feet": [rig.tip[&"lf"], rig.tip[&"rf"]],
		"elbows": [rig.joint[&"lh"], rig.joint[&"rh"]], "knees": [rig.joint[&"lf"], rig.joint[&"rf"]]}


func _ready() -> void:
	await get_tree().process_frame
	ClimbSystems.pins.clear()
	var routes := _env("MOTION_ROUTES", "nutcracker,astroman,the_nose,royal_arches,separate_reality,steck_salathe").split(",", false)
	var steps := int(_env("MOTION_STEPS", "90"))
	var pace := int(_env("MOTION_PACE", "45"))
	var jolts := {}
	for part: String in PARTS:
		jolts[part] = []
	var slips := PackedFloat32Array()
	var show := int(_env("MOTION_PRINT", "0"))
	var worst: Array = []
	for id in routes:
		var route := load("res://data/routes/%s.tres" % id) as RouteData
		if route == null:
			print("no route ", id)
			continue
		ClimbV2LeaderBot.kit_up(route)
		var director := ClimbDirector.new()
		director.setup(route, 1, ClimbV2LeaderBot.day_for(route))
		director.start()
		var bot := ClimbV2LeaderBot.new(director)
		var art := ClimberArt.new()
		art.bind(director.session)
		add_child(art)
		art.set_process(false)
		var before := {}
		var speed := {}
		for step in steps:
			if director.done:
				break
			bot.step()
			if director.done or director.session.pose == null:
				continue
			for f in pace:
				art.show_pose(director.session.pose)
				art._step(1.0 / 60.0)
				if art.motion.falling() or director.session.phase == &"special" or director.session.phase == &"belay":
					before = {}
					continue
				var now := parts(art.rig)
				if not before.is_empty():
					var next := {}
					for part: String in PARTS:
						next[part] = []
						for i in (now[part] as Array).size():
							var v: Vector2 = ((now[part][i] as Vector2) - (before[part][i] as Vector2)) * 60.0
							next[part].append(v)
							if speed.has(part) and maxf(v.length(), (speed[part][i] as Vector2).length()) < 40.0:
								(jolts[part] as Array).append(v.distance_to(speed[part][i]))
								if show > 0 and v.distance_to(speed[part][i]) > JOLT_M:
									worst.append([v.distance_to(speed[part][i]), "%s step %d frame %d %s %d %s tags %s moving %s" % [id, step, f, part, i, director.session.phase, director.session.pose.tags, art.motion._tracks.keys() + art.motion._gestures.keys()]])
					speed = next
				else:
					speed = {}
				before = now
				for l in V2Pose.LIMBS:
					if not art.motion.moving(l) and (director.session.pose.limb(l) as V2Limb).on_rock():
						slips.append((art.rig.tip[l] as Vector2).distance_to((director.session.pose.limb(l) as V2Limb).pos))
		print("%s: pitch %d, %d steps" % [id, director.session.pitch + 1, bot.steps])
		art.free()
	print("part      typical   p99    worst   snaps (%% frames over %.1f m/s)" % JOLT_M)
	for part: String in PARTS:
		var a: Array = jolts[part]
		if a.is_empty():
			continue
		a.sort()
		var over := 0
		for v in a:
			if v > JOLT_M:
				over += 1
		print("%-8s  %.3f   %.3f   %.3f   %.2f%%" % [part, a[a.size() / 2], a[int(a.size() * 0.99)], a[a.size() - 1], 100.0 * over / a.size()])
	worst.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for i in mini(show, worst.size()):
		print("%.2f  %s" % worst[i * maxi(1, worst.size() / (show * 3))])
	slips.sort()
	var off := 0
	for v in slips:
		if v > SLIP_M:
			off += 1
	print("MOTION: planted limbs off their holds %.2f%% of the time, worst %.3f m" % [100.0 * off / maxf(1, slips.size()), slips[slips.size() - 1]])
	get_tree().quit()
