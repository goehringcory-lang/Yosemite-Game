class_name RaftHand
extends Extra
## One of the raft crew: Wade at the counter, Rory at the landing. The talk
## there is Rafting's, so it turns them to you while it lasts.

## The one with the rope is there in the rain and the evening too, for as long
## as your raft's still on the river, because somebody has to throw it. And
## talking to them gets you the shuttle.
var has_rope := false


func is_out() -> bool:
	return has_rope and Rafting.out and GameClock.season in seasons or super.is_out()


## Turned to [param you] and talking.
func attend(you: Node2D) -> void:
	_end_chat()
	_beats.clear()
	_pose_left = 0.0
	if not _noticing:
		_rest_facing = _glance_back if _glance_back != Vector2i.ZERO else facing
	_glance_back = Vector2i.ZERO
	_noticing = true
	_talking = true
	_face(you.global_position - global_position)
	_update_frame(false)


## Done talking, and back to what they were doing.
func at_ease() -> void:
	_talking = false


func interact(player: Player) -> void:
	await super.interact(player)
	if has_rope and RaftLanding.shuttle_running():
		await Rafting.offer_shuttle(player)
