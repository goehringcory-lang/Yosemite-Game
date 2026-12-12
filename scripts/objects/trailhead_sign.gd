class_name TrailheadSign
extends StaticBody2D
## A trailhead sign Trailheads puts down beside a spot in its region
## (data/park/trailheads.json). Walking up to it finds it; interact to plan a
## trip to any other trailhead, campground or parking area you've found.
##
## It is the park's one rust-steel trail sign (TrailSignArt) with the
## trailhead's name and a small hiker on top, and the ways that leave near it
## below (Fingerposts lends it those). Where a trail sign already stands
## close by, it puts up nothing of its own: it rides on that sign, so the
## trip planner is there and only one sign stands at the spot.

## A sign standing this near (pixels) carries the trailhead instead.
const RIDE_REACH := 128.0

@export var point_id := ""
@export var label := ""

var _lines := PackedStringArray()
var _ride: Node2D
var _sprite: Sprite2D
var _hitbox: Area2D


func _ready() -> void:
	add_to_group("trail_signs")
	collision_layer = 1
	collision_mask = 0
	_hitbox = Area2D.new()
	_hitbox.name = "Hitbox"
	_hitbox.collision_layer = 4
	_hitbox.collision_mask = 0
	_hitbox.monitoring = false
	var reach := CollisionShape2D.new()
	reach.name = "Shape"
	var reach_shape := RectangleShape2D.new()
	reach_shape.size = Vector2(32, 44)
	reach.shape = reach_shape
	reach.position = Vector2(0, -20)
	_hitbox.add_child(reach)
	add_child(_hitbox)
	_ride = _sign_beside()
	if _ride:
		_ride_on(_ride)
		return
	_sprite = Sprite2D.new()
	_sprite.name = "Sprite"
	add_child(_sprite)
	var post := CollisionShape2D.new()
	post.name = "Collision"
	var post_shape := RectangleShape2D.new()
	post_shape.size = Vector2(6, 4)
	post.shape = post_shape
	post.position = Vector2(0, -2)
	add_child(post)
	_paint()
	_take_over_posts()


## True when this trailhead rides on a sign already standing here.
func riding() -> bool:
	return _ride != null


## The sign this trailhead rides on, or null.
func ridden_sign() -> Node2D:
	return _ride


## The ways that leave near the sign (Fingerpost arms), listed under its name.
func set_arms(arms: Array) -> void:
	_lines = PackedStringArray()
	for arm: Dictionary in arms.slice(0, TrailSignArt.MAX_LINES):
		_lines.append(TrailSignArt.line(str(arm.name), float(arm.miles), arm.dir))
	_paint()


func _paint() -> void:
	if _sprite == null:
		return
	var tex := TrailSignArt.texture(_lines, TrailSignArt.sign_words(_short_label(), TrailSignArt.MAX_CHARS))
	_sprite.texture = tex
	_sprite.offset = Vector2(0, -tex.get_height() / 2.0)


## The trailhead's name without what's in brackets ("Happy Isles Trailhead
## (Mist Trail, John Muir Trail)" reads "Happy Isles").
func _short_label() -> String:
	var name := label.get_slice("(", 0).strip_edges()
	for tail in [" Trailhead", " Parking"]:
		name = name.trim_suffix(tail)
	return name


## A trail sign baked into the area close by, or null.
func _sign_beside() -> Node2D:
	var parent := get_parent()
	if parent == null:
		return null
	var best: Node2D = null
	var best_d := RIDE_REACH
	for node in parent.get_children():
		if node == self or not node is Node2D or node is TrailheadSign or not TrailSignArt.is_trail_sign(node):
			continue
		var d := (node as Node2D).position.distance_to(position)
		if d < best_d:
			best_d = d
			best = node as Node2D
	return best


## A trail post (Fingerpost) already standing close by becomes part of this
## sign: it stops drawing and its ways are listed here.
func _take_over_posts() -> void:
	for node in get_tree().get_nodes_in_group("fingerposts"):
		var post := node as Fingerpost
		if post == null or post.borrowed or Region.staged(post) or post.global_position.distance_to(global_position) >= RIDE_REACH:
			continue
		post.borrowed = true
		post.lender = self
		post.global_position = global_position
		set_arms(post.arms)
		if _sprite and _sprite.texture:
			post.lend_height = _sprite.texture.get_height()
		post.queue_redraw()
		return


## Stands where [param sign] is and plans trips from it. A sign you can read
## (InfoSign) offers the trip planner when read, with its words one choice
## away; a plain one lends its spot to this sign's reach.
func _ride_on(sign: Node2D) -> void:
	position = sign.position
	if sign is InfoSign:
		_hitbox.queue_free()
		_hitbox = null
		var info := sign as InfoSign
		if not info.read_instead.is_valid():
			info.read_instead = func(_s: Node) -> bool:
				var world := get_tree().get_first_node_in_group("world")
				var player := world.get("player") as Player if world else null
				if player == null:
					return false
				Trailheads.plan_trip(player, point_id, false, info)
				return true
			info.prompt_instead = get_prompt


func get_prompt() -> String:
	return "Plan a trip from %s" % label if label != "" else "Plan a trip"


func interact(player: Player) -> void:
	Trailheads.plan_trip(player, point_id)
