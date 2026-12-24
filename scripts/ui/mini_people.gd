class_name MiniPeople
extends Node
## The other people on a mini-game screen (the slackline crowd, the volleyball
## and ultimate players), as the same posed, painted figures the slackliner is
## (SlackFigure, one game pixel to the texel), each in their own colours.
## Make one per screen, add it to the tree, [method add] the cast, then each
## frame [method show] a pose and [method draw] them.

var _cast := {}


func add(key: Variant, look: Dictionary) -> void:
	if _cast.has(key):
		return
	var fig := SlackFigure.new()
	fig.painter.style = ClimberStyle.for_person(look)
	_cast[key] = fig
	add_child(fig)


func has(key: Variant) -> bool:
	return _cast.has(key)


func figure(key: Variant) -> SlackFigure:
	return _cast[key]


func figures() -> Array:
	return _cast.values()


func show_pose(key: Variant, pose: Dictionary) -> void:
	(_cast[key] as SlackFigure).show_pose(pose)


## Draws [param key] with their feet at [param at] (menu units).
func draw(ci: CanvasItem, key: Variant, at: Vector2, tint := Color.WHITE) -> void:
	(_cast[key] as SlackFigure).draw_at(ci, at, tint)


# ---------------------------------------------------------------- the poses

## [param mode] is one of "stand", "sit", "cheer", "look_up", "ready", "bump",
## "spot", "spike", "run", "throw" or "catch". [param t] is the clock (seconds),
## [param facing] -1 left, 0 toward you, 1 right.
static func pose(mode: String, t: float, facing := 0.0) -> Dictionary:
	var breathe := sin(t * 2.1) * 0.35
	match mode:
		"sit":
			return SlackPose.make({"yaw": facing * 0.6, "drop": 11.0 + breathe * 0.3, "torso": facing * 0.08,
				"foot_l": Vector2(-3.5 + facing * 8.0, 0.0), "foot_r": Vector2(3.5 + facing * 7.0, 0.0),
				"knee_l": 0.3, "knee_r": 0.3, "arm_l": 0.35, "arm_r": 0.35, "fore_l": 1.1, "fore_r": 1.1,
				"head": breathe * 0.06, "gaze": Vector2(facing * 0.5, -0.4)})
		"cheer":
			var pump := sin(t * 11.0)
			return SlackPose.make({"yaw": facing * 0.3, "drop": 1.5 - absf(pump) * 1.5,
				"arm_l": 2.5 + pump * 0.3, "arm_r": 2.5 - pump * 0.3, "fore_l": 0.5, "fore_r": 0.5,
				"foot_l": Vector2(-3.0, 0.0), "foot_r": Vector2(3.0, 0.0), "gaze": Vector2(0.0, -0.3)})
		"look_up":
			return SlackPose.make({"yaw": facing * 0.4, "drop": breathe, "head": facing * 0.12, "gaze": Vector2(facing * 0.6, -0.9),
				"arm_l": 0.25, "arm_r": 0.25, "fore_l": 0.3, "fore_r": 0.3})
		"ready":
			return SlackPose.make({"yaw": facing * 0.7, "drop": 3.5 + breathe, "torso": facing * 0.16,
				"foot_l": Vector2(-5.0, 0.0), "foot_r": Vector2(5.0, 0.0), "knee_l": 0.5, "knee_r": 0.5,
				"arm_l": 0.75, "arm_r": 0.75, "fore_l": 0.9, "fore_r": 0.9, "gaze": Vector2(facing, -0.3)})
		"bump":
			return SlackPose.make({"yaw": facing * 0.85, "drop": 5.0, "torso": facing * 0.2,
				"foot_l": Vector2(-5.0, 0.0), "foot_r": Vector2(5.0, 0.0), "knee_l": 0.5, "knee_r": 0.5,
				"hand_l": Vector2(facing * 11.0 - 1.0, -19.0), "hand_r": Vector2(facing * 11.0 + 1.0, -19.0),
				"gaze": Vector2(facing, -0.8)})
		"spike":
			return SlackPose.make({"yaw": facing * 0.8, "drop": 0.0, "torso": -facing * 0.1,
				"foot_l": Vector2(-3.0, -2.0), "foot_r": Vector2(3.0, -4.0),
				"hand_r": Vector2(facing * 8.0, -46.0), "arm_l": 1.5, "fore_l": 0.8, "gaze": Vector2(facing, -0.6)})
		"spot":
			return SlackPose.make({"yaw": facing * 0.5, "drop": 2.0,
				"foot_l": Vector2(-4.0, 0.0), "foot_r": Vector2(4.0, 0.0),
				"arm_l": 2.7, "arm_r": 2.7, "fore_l": 0.7, "fore_r": 0.7, "gaze": Vector2(facing * 0.4, -1.0)})
		"run":
			var s := sin(t * 12.0)
			return SlackPose.make({"yaw": facing, "drop": 1.5 - absf(s), "torso": facing * 0.18,
				"foot_l": Vector2(s * 7.0, minf(0.0, -cos(t * 12.0) * 4.0)), "foot_r": Vector2(-s * 7.0, minf(0.0, cos(t * 12.0) * 4.0)),
				"arm_l": 0.5 - s * 0.6, "arm_r": 0.5 + s * 0.6, "fore_l": 1.5, "fore_r": 1.5, "gaze": Vector2(facing, 0.0)})
		"throw":
			return SlackPose.make({"yaw": facing * 0.8, "drop": 2.0, "torso": facing * 0.12,
				"foot_l": Vector2(-5.0, 0.0), "foot_r": Vector2(5.0, 0.0),
				"hand_r": Vector2(facing * 14.0, -24.0), "arm_l": 0.9, "fore_l": 0.6, "gaze": Vector2(facing, 0.0)})
		"catch":
			return SlackPose.make({"yaw": facing * 0.8, "drop": 1.0,
				"hand_l": Vector2(facing * 11.0, -27.0), "hand_r": Vector2(facing * 11.0, -22.0), "gaze": Vector2(facing, -0.3)})
	return SlackPose.make({"yaw": facing * 0.5, "drop": breathe, "head": breathe * 0.05, "gaze": Vector2(facing * 0.5, 0.0)})
