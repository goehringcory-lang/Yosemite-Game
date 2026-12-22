class_name PartnerRack
extends RefCounted
## What your partner clips to your harness at the base: you rack up
## together, so a size the route's cracks call for that you don't own comes
## off their sling, one of each and no more. Your own rack is still what lets
## you sew a pitch up; the loan only means no crack on the route is one you
## can't protect at all. Pure but for reading the gear list.

## The most pieces a partner hands over.
const MAX_LOAN := 5
## A size isn't worth lending for fewer placements than this on the route.
const MIN_SPOTS := 2


## Each route's [method widths], once worked out (they never change).
static var _widths := {}
static var _lock := Mutex.new()


## Every crack width on [param route]'s line a piece could go in (Camalot
## scale), all pitches. Safe to call from a thread (ClimbWarm does).
static func widths(route: RouteData) -> Array[float]:
	var out: Array[float] = []
	if route == null:
		return out
	# Held while it works, so a climb started meanwhile waits for this answer
	# instead of working it out as well.
	_lock.lock()
	if not _widths.has(route.id):
		_widths[route.id] = _read_widths(route)
	out.assign(_widths[route.id])
	_lock.unlock()
	return out


static func _read_widths(route: RouteData) -> Array[float]:
	var out: Array[float] = []
	var plan := WallPlan.for_route(route)
	var n := maxi(1, (plan.get("pitches", []) as Array).size())
	for i in n:
		var wall := RouteWall.build(route, i)
		if wall == null:
			continue
		for c: Dictionary in WallCheck.protection_chances(wall):
			if str(c.kind) == "crack":
				out.append(float(c.width))
	return out


## The pieces (rack items, count 1 each) to lend so [param rack] covers
## [param need] (crack widths), from [param catalog] (rack items). Pure.
static func pick(rack: V2Rack, need: Array[float], catalog: Array[Dictionary]) -> Array[Dictionary]:
	var open: Array[float] = []
	for w in need:
		if not TradGear.rack_fits(rack, w):
			open.append(w)
	var lent: Array[Dictionary] = []
	while lent.size() < MAX_LOAN and not open.is_empty():
		var best := {}
		var best_n := MIN_SPOTS - 1
		for item in catalog:
			var one := V2Rack.new()
			one.items.append(item)
			var covers := 0
			for w in open:
				if TradGear.rack_fits(one, w):
					covers += 1
			if covers > best_n:
				best_n = covers
				best = item
		if best.is_empty():
			break
		lent.append(best.duplicate())
		var one := V2Rack.new()
		one.items.append(best)
		var still: Array[float] = []
		for w in open:
			if not TradGear.rack_fits(one, w):
				still.append(w)
		open = still
	return lent


## Adds the loan for [param route] to [param rack] (in harness order: nuts,
## then cams, small to big) and returns what was lent, as rack items.
static func lend(route: RouteData, rack: V2Rack) -> Array[Dictionary]:
	if rack == null or route == null or route.boulder or route.top_rope:
		return []
	var lent := pick(rack, widths(route), _catalog())
	for item in lent:
		var mine := rack.item(str(item.id))
		if mine.is_empty():
			var d := item.duplicate()
			d["lent"] = 1
			rack.items.append(d)
		else:
			mine.count = int(mine.count) + 1
			mine["lent"] = int(mine.get("lent", 0)) + 1
	if not lent.is_empty():
		var order := {"nut": 0, "offset": 1, "cam": 2}
		rack.items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var ka := int(order.get(str(a.kind), 9))
			var kb := int(order.get(str(b.kind), 9))
			if ka != kb:
				return ka < kb
			if ka == 9:
				return false
			return float(a.width_min) < float(b.width_min))
	return lent


## "the small nuts and a #2", for the partner's line.
static func words(lent: Array[Dictionary]) -> String:
	var names := PackedStringArray()
	for item in lent:
		var n := str(item.name)
		names.append(("the " + n.to_lower()) if str(item.kind) == "nut" else ("a " + n.replace("Cam ", "")))
	if names.size() <= 1:
		return "".join(names)
	return ", ".join(names.slice(0, names.size() - 1)) + " and " + names[names.size() - 1]


static func _catalog() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var gear: Node = Engine.get_main_loop().root.get_node_or_null("/root/Gear") if Engine.get_main_loop() is SceneTree else null
	if gear == null:
		return out
	for g: GearData in gear.GEAR:
		if g.generic or g.width_min < 0 or not g.kind in ["cam", "nut"]:
			continue
		out.append({"id": g.id, "kind": g.kind, "width_min": g.width_min, "width_max": g.width_max,
			"color": g.color, "count": 1, "name": g.display_name})
	return out
