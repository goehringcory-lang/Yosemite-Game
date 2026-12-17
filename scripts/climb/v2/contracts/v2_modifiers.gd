class_name V2Modifiers
extends RefCounted
## Everything outside the wall that changes how a climb plays: kit, perks,
## food boosts, weather, assists and what mentors have taught you. The
## director fills it once per pitch (and after eating), so no system reads
## autoloads during play. Defaults are neutral.

var has_shoes := true
var has_chalk := true
var has_device := true
## Multipliers effort (thread 4) applies: 1 = normal.
var pump_mult := 1.0
var gas_mult := 1.0
## The rock and weather right now (WallWeather): 0..1.
var wet := 0.0
var sun := 0.0
var cold := 0.0
var wind := 0.0
## Perk id -> value (Perks.bonus), for the perks a system cares about.
var perks := {}
## What mentors have taught (information, not verbs): e.g. "lobes" (cam lobes
## read clearly), "constrictions" (nut spots glint), "kneebars", "rests".
var knowledge := PackedStringArray()
## Assists (Settings): "auto_gear" picks the right size for you, "relaxed"
## lowers costs, "simple_moves" lets body pick the hold.
var assists := PackedStringArray()
## A story route: no ground falls, at most two pieces pop.
var story := true
## Runout fear (ClimbFear): 1 full, 0.5 light, 0 off (Settings.runout_fear).
var fear := 1.0


func knows(what: String) -> bool:
	return knowledge.has(what)


func assisted(what: String) -> bool:
	return assists.has(what)


## Reads the game for [param route], [param minutes_in] minutes into the
## climb (the weather part follows the hour). Missing autoloads leave
## defaults, so tests run without the world.
static func from_world(route: RouteData, minutes_in := 0) -> V2Modifiers:
	var m := V2Modifiers.new()
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or route == null:
		return m
	var gear := tree.root.get_node_or_null("/root/Gear")
	var has_puffy := false
	if gear and gear.has_method("carried"):
		m.has_shoes = int(gear.carried("climbing_shoes")) > 0
		m.has_chalk = int(gear.carried("chalk_bag")) > 0
		m.has_device = int(gear.carried("belay_device")) > 0
		has_puffy = int(gear.carried("puffy_jacket")) > 0
	var clock := tree.root.get_node_or_null("/root/GameClock")
	if clock != null:
		var w := WallWeather.today(route.id)
		var hour := fposmod(float(int(clock.minutes) + minutes_in) / 60.0, 24.0)
		var profile := ClimbProfiles.get_profile(route.id)
		var alpine: bool = profile.get("weather", "valley") == "alpine"
		var rain := float(w.get("rain", 0.0))
		var snow := float(w.get("snow", 0.0))
		var storm := float(w.get("storm_hour", -1.0))
		var stormy := rain > 0.0 or snow > 0.0 or (alpine and storm >= 0.0 and hour >= storm and hour < 20.0)
		if rain > 0.0:
			m.wet = clampf(maxf(rain, 0.7), 0.0, 1.0)
		elif snow > 0.0:
			m.wet = clampf(maxf(snow * 0.7, 0.5), 0.0, 1.0)
		elif stormy:
			m.wet = 0.85
		elif hour < float(w.get("dry_hour", 0.0)):
			m.wet = 0.55
		var sun_span: Array = profile.get("sun", [10, 16])
		var in_sun := sun_span.size() >= 2 and hour >= float(sun_span[0]) and hour < float(sun_span[1])
		if in_sun and not stormy:
			m.sun = 1.0 if bool(w.get("hot", false)) and hour >= ClimbState.HEAT_FROM and hour < ClimbState.HEAT_TO else 0.5
		if bool(w.get("wind", false)) and not route.boulder:
			if alpine or route.pitches.size() >= ClimbState.WIND_MIN_PITCHES:
				m.wind = 0.8 if alpine else 0.6
			else:
				m.wind = 0.25
		if int(clock.season) == GameClock.Season.WINTER or snow > 0.0:
			m.cold = 0.35 if has_puffy else 0.8
		elif alpine and (hour < 9.0 or hour >= 17.0):
			m.cold = 0.15 if has_puffy else 0.4
	var perks_node := tree.root.get_node_or_null("/root/Perks")
	if perks_node and perks_node.has_method("bonus") and "earned" in perks_node:
		for perk_id: String in perks_node.earned:
			m.perks[perk_id] = float(perks_node.bonus(perk_id))
	var quests := tree.root.get_node_or_null("/root/QuestLog")
	var known := PackedStringArray()
	if quests:
		if quests.has_method("has_climbed") and quests.has_climbed(route.id):
			known.append("route:" + route.id)
		if quests.has_method("is_completed"):
			if quests.is_completed("robbins_clean") or quests.is_completed("robbins_roof"):
				known.append("constrictions")
				known.append("lobes")
			if quests.is_completed("leonard_belay"):
				known.append("rests")
			if quests.is_completed("matthes_glacial_erratic") or quests.is_completed("wren_long_way"):
				known.append("beta")
				known.append("kneebars")
			if quests.is_completed("wren_apron") or quests.is_completed("wren_slackline"):
				if not known.has("kneebars"):
					known.append("kneebars")
		if "climbed" in quests and (quests.climbed as Array).size() >= 3:
			if not known.has("lobes"):
				known.append("lobes")
			if not known.has("constrictions"):
				known.append("constrictions")
	if m.perks.has("granite_reader") and not known.has("beta"):
		known.append("beta")
	if m.perks.has("leonards_belay") and not known.has("rests"):
		known.append("rests")
	if m.perks.has("slackliners_feet") and not known.has("kneebars"):
		known.append("kneebars")
	m.knowledge = known
	if Settings.climb_moves == Settings.ClimbMoves.SIMPLE:
		m.assists.append("simple_moves")
	if Settings.timing != Settings.Timing.STANDARD:
		m.assists.append("relaxed")
	if Settings.climb_moves == Settings.ClimbMoves.SIMPLE or Settings.timing == Settings.Timing.GENTLE:
		m.assists.append("auto_gear")
	m.fear = Settings.fear_scale()
	return m


func to_dict() -> Dictionary:
	return {"has_shoes": has_shoes, "has_chalk": has_chalk, "has_device": has_device,
		"pump_mult": pump_mult, "gas_mult": gas_mult, "wet": wet, "sun": sun, "cold": cold,
		"wind": wind, "perks": perks.duplicate(), "knowledge": Array(knowledge),
		"assists": Array(assists), "story": story, "fear": fear}


static func from_dict(d: Dictionary) -> V2Modifiers:
	var m := V2Modifiers.new()
	for key in ["has_shoes", "has_chalk", "has_device", "story"]:
		m.set(key, bool(d.get(key, m.get(key))))
	for key in ["pump_mult", "gas_mult", "wet", "sun", "cold", "wind", "fear"]:
		m.set(key, float(d.get(key, m.get(key))))
	m.perks = (d.get("perks", {}) as Dictionary).duplicate()
	m.knowledge = PackedStringArray(d.get("knowledge", []))
	m.assists = PackedStringArray(d.get("assists", []))
	return m
