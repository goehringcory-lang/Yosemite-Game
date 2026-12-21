class_name ClimbInput
extends RefCounted
## The verbs of the v2 climbing screen and the input actions that make them.
## The screen turns input events into verbs and hands them to the director;
## phases and bots speak in verbs only. Keys are the project's input map
## (project.godot), so the Controls page can rebind them.

const VERBS := {
	&"aim_up": &"move_up", &"aim_down": &"move_down", &"aim_left": &"move_left", &"aim_right": &"move_right",
	## Take the move / clip / offer and place / get back on.
	&"commit": &"use_tool",
	## Held: the arrows shift the hips instead of aiming.
	&"body": &"run",
	## The other hand moves next.
	&"swap": &"climb_swap",
	## Pull up an arm-length of rope (starts clipping the nearest piece).
	&"rope": &"climb_rope",
	## Open the rack at a crack.
	&"rack": &"climb_rack",
	## Shake out on a jug, stance or kneebar.
	&"rest": &"climb_rest",
	&"eat": &"interact",
	## Back out of clipping or placing; twice on the wall to retreat.
	&"cancel": &"ui_cancel",
}


## Tracks held state for analog JoypadMotion verbs ("device:verb" -> true) so
## holding a stick or trigger emits edge transitions instead of 60Hz spam.
static var _motion_held := {}
const MOTION_PRESS := 0.5
const MOTION_LET_GO := 0.35


static func reset_motion() -> void:
	_motion_held.clear()


## The verbs [param event] presses or releases: [[verb, pressed], ...].
## [param phase] is the screen's phase: gamepad B shifts the hips while
## climbing and backs out of every card (clip, place, fall, special, belay).
static func verbs_for(event: InputEvent, phase: StringName = &"climb") -> Array:
	var out := []
	if event is InputEventKey and (event as InputEventKey).echo:
		return out
	# The mouse only aims (motion) and takes the move (left button): a right
	# click must not eat a meal or open the rack.
	if event is InputEventMouseButton:
		if event.is_action_pressed(VERBS[&"commit"]):
			out.append([&"commit", true])
		elif event.is_action_released(VERBS[&"commit"]):
			out.append([&"commit", false])
		return out
	if event is InputEventJoypadMotion:
		var motion := event as InputEventJoypadMotion
		for verb: StringName in VERBS:
			var action: StringName = VERBS[verb]
			if not InputMap.has_action(action) or not _action_uses_axis(action, motion.axis):
				continue
			var key := "%d:%s" % [motion.device, verb]
			var was_held: bool = _motion_held.get(key, false)
			# A push has to mean it, and must fall well back before it counts
			# again: a worn stick or a shaky thumb near the line doesn't chatter.
			var now_held := motion.is_action_pressed(action) and absf(motion.axis_value) >= (MOTION_LET_GO if was_held else MOTION_PRESS)
			if now_held and not was_held:
				_motion_held[key] = true
				out.append([verb, true])
			elif was_held and not now_held:
				_motion_held.erase(key)
				out.append([verb, false])
		return out
	var has_body := false
	var has_cancel := false
	for verb: StringName in VERBS:
		var action: StringName = VERBS[verb]
		if not InputMap.has_action(action):
			continue
		if event.is_action_pressed(action):
			out.append([verb, true])
			if verb == &"body":
				has_body = true
			elif verb == &"cancel":
				has_cancel = true
		elif event.is_action_released(action):
			out.append([verb, false])
			if verb == &"body":
				has_body = true
			elif verb == &"cancel":
				has_cancel = true
	# Gamepad B is bound to both "run" (&"body") and "ui_cancel" (&"cancel").
	# On the wall B is the body button, so holding it shifts hips without ever
	# arming retreat; in a card (clip, place, fall...) it backs out. Gamepad
	# Start (&"pause") acts as &"cancel" on the climbing screen.
	if event is InputEventJoypadButton:
		if has_body and has_cancel:
			if phase == &"climb":
				out = out.filter(func(pair: Array) -> bool: return pair[0] != &"cancel")
				has_cancel = false
			else:
				out = out.filter(func(pair: Array) -> bool: return pair[0] != &"body")
		if not has_cancel and InputMap.has_action(&"pause"):
			if event.is_action_pressed(&"pause"):
				out.append([&"cancel", true])
			elif event.is_action_released(&"pause"):
				out.append([&"cancel", false])
	return out


static func _action_uses_axis(action: StringName, axis: JoyAxis) -> bool:
	for bound: InputEvent in InputMap.action_get_events(action):
		if bound is InputEventJoypadMotion and (bound as InputEventJoypadMotion).axis == axis:
			return true
	return false
