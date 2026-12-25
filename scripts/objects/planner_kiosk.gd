class_name PlannerKiosk
extends StaticBody2D
## The map screen on its stand in the Valley Welcome Center: use it to look
## over the park's hikes yourself (HikePlanner).


var _busy := false


func get_prompt() -> String:
	return "Plan a hike"


func interact(player: Player) -> void:
	if _busy:
		return
	_busy = true
	var view := HikePlanner.open(player)
	await view.closed
	_busy = false
	if not view.marked.is_empty():
		get_tree().call_group("hud", "show_message", "Marked on your map: %s." % view.marked.name)
