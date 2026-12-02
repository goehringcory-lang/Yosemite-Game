class_name Hearths
extends RefCounted
## Smoke from every fire and chimney. Many campfires and cabins were painted
## before AmbientFx existed, or placed by builders that never gave them
## smoke, so a lit fire ring sat smokeless at dusk and a row of tent cabins
## had cold stovepipes all winter. World calls [method attach] on each
## region's first visit, after WaxBoxFire: every campfire, fire pit and lit
## fire ring gets a thin column of smoke and a few sparks, and every
## building whose art has a chimney (data/park/chimneys.json, made by
## tools/fx/find_chimneys.py) gets chimney smoke from its stovepipe, unless
## the thing already has smoke of its own nearby.

const CHIMNEYS_FILE := "res://data/park/chimneys.json"
## Smoke or sparks this near (region pixels) means the thing has its own.
const OWN_NEAR := 40.0
## The share of days each chimney smokes.
const CHIMNEY_CHANCE := 0.5
## Art narrower than this (texture px) is a cabin or tent with a stovepipe:
## its smoke is thinner.
const SMALL_BUILDING := 120
## Fire art: a campfire, a fire pit, a fire ring (not a cold one).
const FIRE_WORDS := ["campfire", "fire_pit", "fire_ring"]

static var _chimneys := {}
static var _loaded := false


## Texture path -> [x, y] of its chimney's mouth in texture pixels.
static func chimneys() -> Dictionary:
	if not _loaded:
		_loaded = true
		var file := FileAccess.open(CHIMNEYS_FILE, FileAccess.READ)
		if file:
			var parsed: Variant = JSON.parse_string(file.get_as_text())
			if parsed is Dictionary:
				_chimneys = parsed
	return _chimneys


## True when [param file] (a texture's file name) is a fire that is going.
static func is_fire_art(file: String) -> bool:
	if file.contains("cold"):
		return false
	for word: String in FIRE_WORDS:
		if file.contains(word):
			return true
	return false


## Adds the smoke and sparks [param region] is missing. Returns how many
## emitters it added (for tests).
static func attach(region: Node) -> int:
	var entities: Node = region.get_node_or_null("Entities") if region else null
	if entities == null:
		return 0
	var root := region as Node2D
	# what already smokes or sparks, in region pixels
	var smoke_at: Array[Vector2] = []
	var sparks_at: Array[Vector2] = []
	# chimney-style smoke a builder put beside a fire ring: it goes, and the
	# fire gets smoke that burns with it
	var chimney_smoke: Array[AmbientFx] = []
	for node in region.find_children("*", "CPUParticles2D", true, false):
		if node is AmbientFx:
			var fx := node as AmbientFx
			var at := root.to_local(fx.global_position)
			if fx.effect == "smoke" or fx.effect == "campfire":
				smoke_at.append(at)
				if fx.effect == "smoke":
					chimney_smoke.append(fx)
			elif fx.effect == "sparks":
				sparks_at.append(at)
	var camp := ""
	var camps := region.get_node_or_null("/root/HighSierraCamps")
	if camps and "region_id" in region:
		camp = camps.camp_in(str(region.region_id))
	var table := chimneys()
	var added := 0
	for node in entities.find_children("*", "Sprite2D", true, false):
		var sprite := node as Sprite2D
		if sprite.texture == null or not sprite.is_visible_in_tree():
			continue
		var path := sprite.texture.resource_path
		var holder := sprite.get_parent() as Node2D
		if holder == null:
			continue
		var fire: Node = holder.get_node_or_null("WaxBoxFire")
		if is_fire_art(path.get_file()) and (fire != null or _painted_burning(sprite)):
			var top := _texture_point(sprite, Vector2(sprite.texture.get_width() / float(sprite.hframes) * 0.5, sprite.texture.get_height() / float(sprite.vframes) * 0.35))
			var at := root.to_local(top)
			for old in chimney_smoke:
				if is_instance_valid(old) and root.to_local(old.global_position).distance_to(at) < OWN_NEAR:
					smoke_at.erase(root.to_local(old.global_position))
					old.get_parent().remove_child(old)
					old.queue_free()
			if not _near(smoke_at, at):
				_add(holder, "campfire", top + Vector2(0, -6), Vector2(2, 1), fire)
				smoke_at.append(at)
				added += 1
			if not _near(sparks_at, at):
				_add(holder, "sparks", top, Vector2(3, 1), fire)
				sparks_at.append(at)
				added += 1
		elif table.has(path):
			var mouth: Array = table[path]
			var top := _texture_point(sprite, Vector2(float(mouth[0]), float(mouth[1])))
			var at := root.to_local(top)
			if _near(smoke_at, at):
				continue
			var small := sprite.texture.get_width() / float(sprite.hframes) < SMALL_BUILDING
			_add(holder, "smoke", top + Vector2(0, -4), Vector2(1, 1), null, small, CHIMNEY_CHANCE, camp)
			smoke_at.append(at)
			added += 1
	# cooking fires (Station "campfire", drawn by hand)
	for node in entities.find_children("*", "Station", true, false):
		var station := node as Node2D
		if station.get("station") != "campfire" or not station.is_visible_in_tree():
			continue
		var top := station.to_global(Vector2(0, -22))
		var at := root.to_local(top)
		if not _near(smoke_at, at):
			_add(station, "campfire", top, Vector2(2, 1), null)
			smoke_at.append(at)
			added += 1
	return added


## Whether [param sprite]'s art has flames painted in it (a ring painted cold
## only burns when a WaxBoxFire lights it). Cached by texture.
static var _burning := {}
static func _painted_burning(sprite: Sprite2D) -> bool:
	var path := sprite.texture.resource_path
	if not _burning.has(path):
		var flames := 0
		var image := sprite.texture.get_image()
		if image:
			if image.is_compressed():
				image.decompress()
			for y in range(0, image.get_height(), 1):
				for x in range(0, image.get_width(), 1):
					var c := image.get_pixel(x, y)
					# orange-yellow flame pixels
					if c.a > 0.5 and c.r > 0.85 and c.g > 0.45 and c.b < 0.35 and c.r - c.b > 0.6:
						flames += 1
		_burning[path] = flames >= 6
	return _burning[path]


static func _near(points: Array[Vector2], at: Vector2) -> bool:
	for p in points:
		if p.distance_squared_to(at) < OWN_NEAR * OWN_NEAR:
			return true
	return false


## Where the texture pixel [param px] of [param sprite]'s frame is drawn, in
## global coordinates.
static func _texture_point(sprite: Sprite2D, px: Vector2) -> Vector2:
	var size := sprite.texture.get_size() / Vector2(sprite.hframes, sprite.vframes)
	var local := px
	if sprite.flip_h:
		local.x = size.x - local.x
	if sprite.flip_v:
		local.y = size.y - local.y
	if sprite.centered:
		local -= size * 0.5
	local += sprite.offset
	return sprite.to_global(local)


static func _add(holder: Node2D, effect: String, global_at: Vector2, area: Vector2, fire: Node, thin := false, chance := 1.0, camp := "") -> AmbientFx:
	var fx := AmbientFx.new()
	fx.thin = thin
	fx.chance = chance
	fx.camp = camp
	fx.name = "Hearth_" + effect
	fx.effect = effect
	fx.area = area
	fx.fire = fire
	fx.position = holder.to_local(global_at).round()
	holder.add_child(fx)
	return fx
