extends Node
## Stills of protection and rope on a real route (v2), on the kit the game
## gives you: the piece held up beside the crack, how each kind of sit looks
## once offered, the clip (natural gate, back-clip, long sling), and the line
## of gear and rope below you. Needs a window (xvfb-run, not --headless).
##   PROTECT_ROUTE  route id (default nutcracker)   PROTECT_SEED  wall seed (1)
##   PROTECT_AT     which placement to stop at (default 3, counting from 1)
##   PROTECT_HOUR   light it at this hour (default 10)
##   PROTECT_KNOW   comma list of mentor knowledge ("lobes,constrictions")
##   PROTECT_NUTS   1 = rack nuts too
##   PROTECT_OUT    folder (default user://climb_v2_protect)
## Run: xvfb-run godot --path . res://tools/shots/climb_v2_protect_shot.tscn

var _out := ""
var _screen: ClimbScreenV2


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _ready() -> void:
	ClimbSystems.pins.clear()
	var route := load("res://data/routes/%s.tres" % _env("PROTECT_ROUTE", "nutcracker")) as RouteData
	_out = _env("PROTECT_OUT", "user://climb_v2_protect")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	ClimbLookLive.force_hour = float(_env("PROTECT_HOUR", "10"))
	ClimbV2LeaderBot.kit_up(route)
	if _env("PROTECT_NUTS", "") == "1":
		for nut: String in ["nut_small", "nut_mid", "nut_big"]:
			Gear.add(nut, 1)
		Gear.pack_all()
	_screen = load("res://scenes/climb/climb_screen_v2.tscn").instantiate()
	var mods := ClimbV2LeaderBot.day_for(route)
	mods.knowledge = PackedStringArray(_env("PROTECT_KNOW", "").split(",", false))
	_screen.setup(route, int(_env("PROTECT_SEED", "1")), mods)
	_screen.auto_close = false
	add_child(_screen)
	if _screen.look is ClimbLookLive:
		(_screen.look as ClimbLookLive).sound.mute = true
	await get_tree().process_frame
	var d := _screen.director
	var s := _screen.session
	var bot := ClimbV2LeaderBot.new(d)
	var want := int(_env("PROTECT_AT", "3"))
	var opened := 0
	for i in 900:
		var was := s.phase
		if d.done:
			break
		bot.step()
		if s.phase == &"place" and was != &"place":
			opened += 1
			if opened >= want:
				break
	if s.phase != &"place":
		print("no placement ", want, " (", opened, " opened, phase ", s.phase, ")")
		get_tree().quit(1)
		return
	s.effort.pump = 0.25
	await _still("beside", 100)
	await _sits(d, s)
	# The spot the bot would pick, set and clipped.
	var guard := 0
	while s.phase == &"place" and guard < 40:
		guard += 1
		bot.step()
	if s.phase == &"clip":
		await _still("clip_start", 50)
		var rope := s.sys.rope as ClimbRope
		var p := s.piece(s.rope.pulling_for)
		var line := rope.line_dir(p)
		rope.set_gate(line if line != 0 else 1)
		await _still("clip_gate_turned", 20)
		if line != 0:
			rope.set_gate(-line)
		if d.handle_verb(&"aim_up", true):
			await _still("clip_sling", 20)
			d.handle_verb(&"aim_down", true)
		s.effort.pump = 0.25
		d.handle_verb(&"rope", true)
		await _still("clip_pulling", 45)
	guard = 0
	while s.phase != &"climb" and guard < 20 and not d.done:
		guard += 1
		bot.step()
	await _still("clipped", 50)
	await _take_back(d, s)
	for i in 5:
		if s.phase == &"climb" and not d.done:
			bot.step()
	await _still("above", 70)
	ClimbLookLive.force_hour = -1.0
	get_tree().quit()


## Your own piece looked at again: as it sits, then as if the rope had pulled
## it round.
func _take_back(d: ClimbDirector, s: ClimbSession) -> void:
	var gear := s.sys.gear as TradGear
	if s.phase != &"climb" or gear.own_in_reach().is_empty() or not d.handle_verb(&"rack", true):
		return
	var ph := gear.place_phase
	for i in ph.entries.size():
		if ph.entries[i].type == "own":
			ph.index = i
			break
	await _still("own", 50)
	var p := s.piece(str(ph.entries[ph.index].id))
	if p != null:
		p.tags.append("tugged")
		await _still("own_tugged", 30)
		p.tags.erase("tugged")
	d.handle_verb(&"cancel", true)


## Offers pieces until each kind of sit ("sweet", "tipped"...) has been seen.
func _sits(d: ClimbDirector, s: ClimbSession) -> void:
	var gear := s.sys.gear as TradGear
	var ph := gear.place_phase
	var home := ph.at
	var seen := {}
	for slide in 9:
		var spot: Vector2 = s.wall.crack(ph.crack_id).nearest(home + Vector2(0, 0.1 * (slide - 4))).pos
		if not gear.in_reach(spot):
			continue
		for i in ph.entries.size():
			var e: Dictionary = ph.entries[i]
			if e.type != "item":
				continue
			var r := gear.offer(str(e.id), ph.crack_id, spot)
			var tag := "%s_%s" % [r.kind, r.state]
			if seen.has(tag):
				continue
			seen[tag] = true
			ph.index = i
			ph.at = spot
			ph.reading = {}
			s.effort.pump = 0.25
			s.note(&"gear")["tries"] = 0
			d.handle_verb(&"commit", true)
			await _still(tag, 50)
	ph.at = home
	ph.reading = {}


func _still(tag: String, frames: int) -> void:
	for i in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var path := "%s/%s.png" % [_out, tag]
	get_viewport().get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))
