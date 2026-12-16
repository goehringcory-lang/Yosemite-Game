class_name Fingerposts
## Puts a Fingerpost beside an area's ways out onto trails and roads, so
## every junction is signed (see Fingerpost). Ways close together share one
## post with an arm for each. Inside Yosemite Valley the floor is one open
## map, so only its named trails and roads get posts, not every edge.
##
## SignPlate calls place() for the area you're in and the one across the
## seam; an area is only done once.

const VALLEY := "yosemite_valley"
## A sign already this near a way (a kiosk, an interpretive sign) carries
## its plate instead of a new post.
const NEAR_SIGN := 72.0
## A trail or trailhead sign this near a way, or near where its post would
## stand, carries its plate instead: one sign at a spot, never two.
const NEAR_TRAIL_SIGN := 128.0
## Ways whose posts would stand this near each other share one.
const MERGE := 140.0
## How far in from an edge way the post stands, and the sideways steps tried
## to keep it off the tread and out of walls and water.
const INSET := 36.0
const SIDE_STEPS := [30.0, -30.0, 46.0, -46.0, 62.0, -62.0, 0.0, 80.0, -80.0, 100.0, -100.0]
const DEPTH_STEPS := [0.0, 20.0, 40.0, 64.0, 96.0, -16.0]
const WORDS := ["Trail", "trail", "Road", "Drive", "path", "Route", "Cutoff"]


## Puts down [param region]'s posts, unless it has them already.
static func place(region: Region) -> void:
	if region == null or not is_instance_valid(region) or region.entities == null or region.has_meta("fingerposts"):
		return
	if region.is_inside_tree() == false:
		return
	region.set_meta("fingerposts", true)
	var posts: Array[Fingerpost] = []
	var lenders := {}
	# the signs standing about are looked for once, not once per way (a big
	# area's whole tree walked per way was a 15-75 ms frame)
	var about := {}
	for way: Node in ways(region):
		var center := center_of(way)
		var arm := arm_of(region, way)
		if arm.is_empty():
			continue
		var spot := _spot(region, way, center)
		var lend: Node2D = _sign_near(region, center, spot, about)
		if lend:
			spot = region.to_local(lend.global_position)
		var post: Fingerpost = null
		for other: Fingerpost in posts:
			if other.position.distance_to(spot) < MERGE or (lend and other.borrowed and other.position.distance_to(spot) < 1.0):
				post = other
				break
		if post == null:
			post = Fingerpost.new()
			post.name = "Fingerpost_%s" % way.name
			post.position = spot
			post.borrowed = lend != null
			posts.append(post)
			if lend:
				lenders[post] = lend
		arm.dir = (center - post.position).normalized() if center != post.position else Vector2.UP
		_add_arm(post, arm)
	for post in posts:
		post.arms.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.dir.angle() < b.dir.angle())
		region.entities.add_child(post)
		var lender: Node2D = lenders.get(post)
		if lender == null or not is_instance_valid(lender):
			continue
		post.lender = lender
		if lender is Fingerpost:
			# the post across the seam: its sign lists this area's ways too
			var across := lender as Fingerpost
			for arm: Dictionary in post.arms:
				_add_arm(across, arm)
			across.arms.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.dir.angle() < b.dir.angle())
			across.queue_redraw()
		elif lender is TrailheadSign:
			(lender as TrailheadSign).set_arms(post.arms)
		var sprite := lender.get_node_or_null("Sprite") as Sprite2D
		if sprite and sprite.texture:
			post.lend_height = sprite.texture.get_height()
		elif lender is Fingerpost:
			post.lend_height = (lender as Fingerpost).sign_height()


static func _add_arm(post: Fingerpost, arm: Dictionary) -> void:
	for other: Dictionary in post.arms:
		if other.to == arm.to:
			return
	post.arms.append(arm)


## The area's ways out that a post should sign.
static func ways(region: Region) -> Array:
	var out: Array = []
	for node: Node in region.find_children("*", "", true, false):
		if node is BuildingDoor:
			continue
		if node is RegionExit or node is RegionDoor:
			if signed(region, node):
				out.append(node)
	return out


## Does [param way] get a post: a trail or road out (a timed way, a drive,
## anything named a trail or road), or any way out of an area beyond the
## Valley floor, but never a doorway indoors.
static func signed(region: Region, way: Node) -> bool:
	var to := str(way.get("target_region"))
	var drive := way is RegionExit and ((way as RegionExit).drive_to != "" or (way as RegionExit).travel_to != "")
	if to == "" and not drive:
		return false
	if to != "" and bool(TravelNet.graph().get(to, {}).get("indoors", false)):
		return false
	if not TravelNet.has_region(to) and not drive:
		return false
	var label := str(way.get("label")).get_slice(",", 0)
	if int(way.get("minutes")) > 0 or drive:
		return true
	for word: String in WORDS:
		if word in label:
			return true
	return not (region.hub_id == VALLEY and TravelNet.region_hub(to) == VALLEY)


## The middle of a way's trigger, in the area's own pixels.
static func center_of(way: Node) -> Vector2:
	var node := way as Node2D
	for child in node.get_children():
		if child is CollisionShape2D:
			return (child as CollisionShape2D).global_position - _origin(node)
	return node.global_position - _origin(node)


static func _origin(node: Node) -> Vector2:
	var at := node.get_parent()
	while at and not at is Region:
		at = at.get_parent()
	return (at as Node2D).global_position if at else Vector2.ZERO


## The arm for [param way]: {to, name, trail, miles, closed, drive}, or {}.
static func arm_of(region: Region, way: Node) -> Dictionary:
	var to := str(way.get("target_region"))
	var drive := false
	if way is RegionExit:
		var exit := way as RegionExit
		if exit.stop_region != "":
			to = exit.stop_region
			drive = true
		elif to == "" and (exit.drive_to != "" or exit.travel_to != ""):
			var hub := Park.get_hub(exit.drive_to if exit.drive_to != "" else exit.travel_to)
			if hub == null:
				return {}
			to = hub.arrival_region if hub.arrival_region != "" else hub.id
			drive = true
	var name := place_name(to)
	if name == "":
		return {}
	var label := str(way.get("label"))
	var trail := Tracker.short_label(label).strip_edges()
	if trail == name or trail == "" or name.begins_with(trail) or trail.begins_with(name):
		trail = ""
	var miles := float(way.get("miles")) if way.get("miles") != null else 0.0
	if miles <= 0.0:
		for step: Dictionary in TravelNet.ways_from(region.region_id):
			if step.to == to and float(step.miles) > 0.0 and (step.mode == "drive") == drive \
					and str(step.label).get_slice(",", 0).strip_edges() == label.get_slice(",", 0).strip_edges():
				miles = float(step.miles)
				break
	var closure := str(way.get("closure")) if way.get("closure") != null else ""
	# a way the snow has shut still lets you out of the high country
	var closed := closure != "" and not Park.is_open(closure) and not HighCountry.snow_lets_out(region.region_id, to)
	if way is RegionDoor and not (way as RegionDoor).is_unlocked():
		closed = true
	return {"to": to, "name": name, "trail": trail, "miles": miles, "closed": closed, "drive": drive, "dir": Vector2.UP}


## What a sign calls [param region_id]: the area's name, or its hub's.
static func place_name(region_id: String) -> String:
	var name := MapFog.region_name(region_id)
	if name == "":
		name = str(TravelNet.graph().get(region_id, {}).get("name", ""))
	if name == "":
		var hub := Park.get_hub(region_id)
		name = hub.display_name if hub else ""
	return name


## A sign already standing near the way at [param at] or the post's
## [param spot] (area pixels), or null: a trail or trailhead sign first, in
## this area or across the seam (a post the next area put down), then a kiosk
## or an interpretive sign right by the way.
static func _sign_near(region: Region, at: Vector2, spot: Vector2, about: Dictionary = {}) -> Node2D:
	var best: Node2D = null
	var best_d := NEAR_TRAIL_SIGN
	if not about.has("near"):
		var found: Array[Node] = []
		var infos: Array[Node] = []
		for n: Node in region.find_children("*", "", true, false):
			if TrailSignArt.is_trail_sign(n):
				found.append(n)
			if n is InfoSign or n is TravelPoint:
				infos.append(n)
		if region.is_inside_tree():
			for node in region.get_tree().get_nodes_in_group("trail_signs"):
				if not region.is_ancestor_of(node) and not Region.staged(node) and TrailSignArt.is_trail_sign(node):
					found.append(node)
			for node in region.get_tree().get_nodes_in_group("fingerposts"):
				if not region.is_ancestor_of(node) and not Region.staged(node) and not (node as Fingerpost).borrowed and is_instance_valid(node):
					found.append(node)
		about["near"] = found
		about["infos"] = infos
	var near: Array = about["near"]
	for node: Node in near:
		var local := region.to_local((node as Node2D).global_position)
		var d := minf(local.distance_to(at), local.distance_to(spot))
		if d < best_d:
			best_d = d
			best = node as Node2D
	if best:
		return best
	for node: Node in about["infos"]:
		var local := region.to_local((node as Node2D).global_position)
		if local.distance_to(at) < NEAR_SIGN:
			return node as Node2D
	return null


## Where a post for [param way] stands: in from the edge it leaves by (or
## beside a door), off to one side, on open ground.
static func _spot(region: Region, way: Node, center: Vector2) -> Vector2:
	var bounds := region.get_bounds()
	var inward := Vector2.ZERO
	var side := Vector2.RIGHT
	if way is RegionExit:
		var gaps := [center.x - bounds.position.x, bounds.end.x - center.x, center.y - bounds.position.y, bounds.end.y - center.y]
		var near := gaps.find(gaps.min())
		inward = [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP][near]
		if gaps.min() > 96.0:
			inward = (bounds.get_center() - center).normalized()
		side = Vector2(-inward.y, inward.x)
	var space := region.get_world_2d().direct_space_state
	for depth: float in DEPTH_STEPS:
		for step: float in SIDE_STEPS:
			var at: Vector2 = center + inward * (INSET + depth) + side * step
			if way is RegionDoor:
				at = center + Vector2(step, 10.0 + depth)
			if not bounds.grow(-12.0).has_point(at):
				continue
			if _clear(region, space, at):
				return at.round()
	# nowhere open near (a narrow trail between cliffs): on the tread
	# itself, just inside the area
	return (center + inward * 16.0).clamp(bounds.position + Vector2(12, 12), bounds.end - Vector2(12, 12)).round()


## No wall, water or solid thing at [param at] or just around it.
static func _clear(region: Region, space: PhysicsDirectSpaceState2D, at: Vector2) -> bool:
	for offset: Vector2 in [Vector2.ZERO, Vector2(-6, 0), Vector2(6, 0), Vector2(0, -6), Vector2(0, 4)]:
		var query := PhysicsPointQueryParameters2D.new()
		query.position = region.to_global(at + offset)
		query.collision_mask = 1
		query.collide_with_areas = false
		if not space.intersect_point(query, 1).is_empty():
			return false
	return true
