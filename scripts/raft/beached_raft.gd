class_name BeachedRaft
extends StaticBody2D
## Your rental raft pulled up on a beach, with whoever came along sitting in
## it minding the paddles while you look round (Rafting). Use it to get back
## in. The trees that would hide it or your towel go faint. At the take-out it's
## empty, and the crew's.

## In the Valley's one frame.
var at := Vector2.ZERO
var raft := RaftSprite.new()
## False once it's been handed back.
var yours := true


func _init(where: Vector2, heading: float, riders: Array[RaftSprite.Rider]) -> void:
	name = "BeachedRaft"
	at = where
	collision_mask = 0
	raft.step = posmod(roundi(heading / TAU * RaftSprite.HEADINGS), RaftSprite.HEADINGS)
	raft.riders = riders
	add_child(raft)
	var way := Vector2.from_angle(heading)
	for i in 3:
		var round_part := CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = RaftBody.HULL_R - 1.0
		round_part.shape = circle
		round_part.position = Vector2(way.x, way.y * RaftBody.FLAT) * RaftBody.HULL_AHEAD * (i - 1)
		add_child(round_part)
	var use := Area2D.new()
	use.name = "Hitbox"
	use.collision_layer = 4
	use.collision_mask = 0
	use.monitoring = false
	var reach := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	# (wide enough to reach over the rocks that lie at the bow on some beaches)
	box.size = Vector2(lerpf(54.0, 92.0, absf(way.x)), lerpf(80.0, 50.0, absf(way.x))) + Vector2(28, 28)
	reach.shape = box
	use.add_child(reach)
	add_child(use)


func _ready() -> void:
	if not yours:
		(get_node("Hitbox") as Area2D).monitorable = false


func _physics_process(delta: float) -> void:
	if yours and not Rafting.aboard and not Rafting.swimming():
		Rafting.look_past(delta)


## (Its area can go while you're off on foot.)
func _exit_tree() -> void:
	if not Rafting.aboard:
		Rafting.view.clear()


func get_prompt() -> String:
	return "Get back in the raft"


func interact(player: Player) -> void:
	if yours:
		await Rafting.get_in(player)
