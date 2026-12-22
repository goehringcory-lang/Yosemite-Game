class_name HeartStage
extends Node
## A heart scene (HeartScenes) acted out instead of read in place: your friend
## walks you somewhere and you follow, thin bars frame the view, the camera
## drifts to what they're talking about, and they reach, wave, sit and hand
## things over as they speak. The words, the question and the gift are the
## scene's own (HeartScenes.SCENES); STAGES says what happens around them.
##
## The friend on screen is a stand-in (StageActor) while the real one is
## hidden, so their daily routine can't walk them off mid-sentence, and it
## lives through a change of area. When it's over you're back where you began.
##
## Added to the World for the length of one scene.

## Each acted scene by person and hearts. "invite" is said before setting
## off, "wait" when it's too late in the day to go, and "beats" run in order
## (see _beat). "react" holds a list of beats for each answer. "walk" goes by
## a way to a point, "cut" fades to another area.
const STAGES := {
	"james_lamon": {
		3: {
			"invite": "Got a minute? Come see my orchard. It's only a step.",
			"wait": "Come by while it's light. I've something to show you.",
			"beats": [
				["walk", Vector2(-84, 0)],
				["cut", "curry_village", Vector2(3112, 1300)],
				["walk_to", Vector2(2822, 1198)],
				["beside"],
				["face", Vector2.UP],
				["pan", Vector2(-10, -40)],
				["pose", CharacterSheet.Col.REACH, 1.4],
				["say", 0],
				["face", Vector2.LEFT],
				["pan", Vector2(-60, -30)],
				["say", 1],
				["pan", Vector2.ZERO],
				["face_you"],
				["say", 2],
				["ask"],
				["react"],
				["reply"],
				["face", Vector2.UP],
				["pose", CharacterSheet.Col.REACH, 0.8],
				["pose", CharacterSheet.Col.ARMS_UP, 0.5],
				["pose", CharacterSheet.Col.REACH, 0.6],
				["hand_over"],
				["end"],
			],
			"react": [
				# every day: the two of you say hello to a tree
				[["face", Vector2.UP], ["you_face", Vector2.UP], ["wave", 1.4], ["you_wave", 1.2], ["emote", "glad"], ["face_you"]],
				# only when nobody's looking: he checks that nobody is
				[["face", Vector2.LEFT], ["wait", 0.5], ["face", Vector2.RIGHT], ["wait", 0.5], ["face", Vector2.LEFT], ["wait", 0.35], ["face_you"], ["emote", "glad"]],
				# not yet: he shows you how it's done
				[["face", Vector2.UP], ["pose", CharacterSheet.Col.REACH, 1.2], ["emote", "question"], ["face_you"]],
			],
		},
		5: {
			"invite": "Walk with me. There's a thing I can only show you where it's quiet.",
			"wait": "Come by while it's light. I've something to show you.",
			"beats": [
				["recall"],
				["walk_to_spot", "north_gate", Vector2(0, 40)],
				["beside"],
				["face", Vector2.UP],
				["you_face", Vector2.UP],
				["wait", 0.4],
				["sit"],
				["pan", Vector2(0, -86)],
				["wait", 2.6],
				["pan", Vector2(0, -40)],
				["say", 0],
				["say", 1],
				["say", 2],
				["wait", 1.4],
				["ask"],
				["react"],
				["reply"],
				["wait", 1.0],
				["pan", Vector2.ZERO],
				["stand"],
				["hand_over"],
				["end"],
			],
			"react": [
				# in a heartbeat: he shows you the woodpile's worth of work
				[["emote", "surprised"], ["wait", 0.6]],
				# with enough apples: a laugh
				[["emote", "glad"], ["wait", 0.6]],
				# you'd miss people: a quiet moment
				[["emote", "thinking"], ["wait", 1.2]],
			],
		},
	},
}
## The hours a scene that goes somewhere can set off.
const FROM_HOUR := 7
const UNTIL_HOUR := 18
## Walking pace (px/s), and how far behind them you keep.
const PACE := 44.0
const FOLLOW := 26.0
## How far to their side you stand.
const BESIDE := 24.0
## The bars' height at full, in art pixels (CameraBeat's).
const BAR := 24.0
## How close the view comes in (whole steps keep the pixels square), and how
## far it sits below the two of you, so the words don't cover you.
const ZOOM := 2.0
const VIEW := Vector2(0, 30)
const FADE_TIME := 0.45

## True while a scene is playing.
static var playing := false

var _world: Node
var _player: Player
var _id := ""
var _level := 0
var _speaker := ""
var _scene: Dictionary
var _stage: Dictionary
var _actor: StageActor
var _box: DialogueBox
var _pick := -1
var _bars: CanvasLayer
var _cover: ColorRect
var _bar_height := 0.0
var _skip := false
var _walking := false


static func has(character_id: String, level: int) -> bool:
	return STAGES.get(character_id, {}).has(level)


static func wait_line(character_id: String, level: int) -> String:
	return STAGES[character_id][level].wait


## Whether [param npc]'s scene can be acted now: in the real world, outdoors,
## in daylight.
static func can_start(npc: NPC, _level: int) -> bool:
	var world := npc.get_tree().get_first_node_in_group("world")
	return world != null and not playing and world.region != null and world.region.get("indoors") != true \
			and GameClock.hour >= FROM_HOUR and GameClock.hour < UNTIL_HOUR


## Plays [param npc]'s waiting scene. Don't await it from [param npc]: the
## area they're in may be left behind partway.
static func start(npc: NPC, level: int) -> HeartStage:
	var world := npc.get_tree().get_first_node_in_group("world")
	var stage := HeartStage.new()
	stage.name = "HeartStage"
	stage._world = world
	stage._player = world.player
	stage._id = npc.character.id
	stage._level = level
	stage._speaker = npc.character.display_name
	stage._scene = HeartScenes.scene_now(HeartScenes.SCENES[stage._id][level])
	stage._stage = STAGES[stage._id][level]
	playing = true
	stage._player.can_act = false
	stage.process_physics_priority = -1
	HeartScenes.mark_seen(stage._id, level)
	world.add_child(stage)
	stage._run(npc)
	return stage


func _run(npc: NPC) -> void:
	var home_region: String = _world.region.region_id
	var home_at: Vector2 = _world.region.to_local(_player.global_position)
	var clock_was := GameClock.paused
	var hud: Node = _world.hud
	var hud_was: float = hud.opacity
	_make_overlay()
	# the interact press that began this is still being handled
	await get_tree().process_frame
	_actor = StageActor.new(npc.character, _speaker)
	_world.region.entities.add_child(_actor)
	_actor.global_position = npc.global_position
	_actor.face(_player.global_position - _actor.global_position)
	_hide_real()
	await _say([_stage.invite])
	# the stand-in is the only one you can bump into or walk up to
	GameClock.paused = true
	create_tween().tween_property(hud, "opacity", 0.0, 0.3)
	create_tween().tween_method(_set_bars, 0.0, BAR, 0.5).set_trans(Tween.TRANS_SINE)
	var camera := _player.get_node("Camera") as Camera2D
	var zoom_was := camera.zoom
	create_tween().tween_property(camera, "zoom", zoom_was * ZOOM, 1.2).set_trans(Tween.TRANS_SINE)
	_world.framing.stage_want = VIEW
	for beat: Array in _stage.beats:
		await _beat(beat)
	_world.framing.stage_want = Vector2.ZERO
	var back := create_tween()
	back.tween_property(camera, "zoom", zoom_was, 0.8).set_trans(Tween.TRANS_SINE)
	# and back to where you were
	if _world.region.region_id != home_region:
		await _cut(home_region, home_at, Vector2.INF)
	_close_box()
	_actor.queue_free()
	_show_real()
	create_tween().tween_property(hud, "opacity", hud_was, 0.3)
	var out := create_tween()
	out.tween_method(_set_bars, _bar_height, 0.0, 0.4)
	await out.finished
	set_physics_process(false)
	GameClock.paused = clock_was
	_player.clear_pose()
	_player.steer = Vector2.ZERO
	_player.can_act = true
	playing = false
	queue_free()


## A door or a new area hands you your legs back; the scene keeps them.
func _physics_process(_delta: float) -> void:
	_player.can_act = false


func _beat(beat: Array) -> void:
	match beat[0]:
		"say":
			await _say([_scene.lines[beat[1]]])
		"recall":
			await _say([HeartScenes.recall_line(_id)])
		"ask":
			_open_box()
			_pick = await _box.choose(_scene.ask, _scene.options, _speaker)
			HeartScenes.remember(_id, _level, _pick)
			_close_box()
		"react":
			if _pick >= 0 and _pick < _stage.react.size():
				for step: Array in _stage.react[_pick]:
					await _beat(step)
		"reply":
			if _pick >= 0 and _pick < _scene.replies.size():
				await _say([_scene.replies[_pick]])
		"walk":
			await _walk(_actor.global_position + beat[1])
		"walk_to":
			await _walk(_world.region.to_global(beat[1]))
		"walk_to_spot":
			await _walk(_world.region.get_spawn(beat[1]).global_position + beat[2])
		"cut":
			await _cut(beat[1], beat[2] + Vector2(30, 6), beat[2])
		"beside":
			await _step_beside()
		"face":
			_actor.face(beat[1])
		"face_you":
			_actor.face(_player.global_position - _actor.global_position)
			_player.facing = StageActor.toward(_actor.global_position - _player.global_position)
		"you_face":
			_player.facing = StageActor.toward(beat[1])
		"pose":
			_actor.pose([beat[1]], beat[2])
			await _wait(beat[2])
		"wave":
			_actor.pose([CharacterSheet.Col.WAVE_A, CharacterSheet.Col.WAVE_B], beat[1])
		"you_wave":
			_player.pose("wave", beat[1])
			await _wait(beat[1])
		"sit":
			_actor.pose([CharacterSheet.Col.SIT], -1.0)
			await _wait(0.3)
			_player.pose("sit")
		"stand":
			_actor.pose([CharacterSheet.Col.CROUCH], 0.16)
			_player.clear_pose()
			await _wait(0.3)
		"emote":
			Emote.pop(_actor, beat[1])
			await _wait(0.8)
		"pan":
			_world.framing.stage_want = VIEW + beat[1]
		"wait":
			await _wait(beat[1])
		"hand_over":
			# they bring it over to you in their arms
			_actor.carrying = true
			var beside := _player.global_position + (_actor.global_position - _player.global_position).normalized() * 18.0
			await _walk(beside, false)
			_actor.carrying = false
			_actor.face(_player.global_position - _actor.global_position)
			_player.facing = StageActor.toward(_actor.global_position - _player.global_position)
			_actor.pose([CharacterSheet.Col.REACH], 0.7)
			_player.pose("reach", 0.7)
			await _wait(0.7)
		"end":
			var lines: Array = [_scene.end]
			var got := HeartScenes.give(_scene)
			Hearts.pop(_actor)
			Sound.play("heart", 0.0, 0.0)
			await _say(lines, got)


func _open_box() -> void:
	if _box == null:
		_box = DialogueBox.open(_player)


func _close_box() -> void:
	if _box:
		_box.close()
		_box = null


func _say(texts: Array, after := "") -> void:
	var lines: Array = []
	for text: String in texts:
		if text != "":
			lines.append({"speaker": _speaker, "text": text})
	if after != "":
		lines.append({"speaker": "", "text": after})
	if lines.is_empty():
		return
	_open_box()
	await _box.say(lines)
	_close_box()


func _wait(seconds: float) -> void:
	var left := seconds
	while left > 0.0:
		await get_tree().physics_frame
		if not get_tree().paused:
			left -= get_physics_process_delta_time()


## They walk to [param goal] by the open ground, and you come along behind
## ([param follow]). Cancel hurries to the end of it.
func _walk(goal: Vector2, follow := true) -> void:
	var region: Region = _world.region
	var route := WalkGrid.of(region).route(_actor.global_position, goal)
	if route.is_empty():
		route = PackedVector2Array([goal])
	var trail := PackedVector2Array()
	var stuck := 0.0
	var last := _player.global_position
	_skip = false
	_walking = true
	while true:
		await get_tree().physics_frame
		if get_tree().paused:
			continue
		var delta := get_physics_process_delta_time()
		if _skip:
			if not route.is_empty():
				_actor.global_position = route[route.size() - 1]
				route = PackedVector2Array()
			if follow:
				_player.global_position = _actor.global_position + Vector2(FOLLOW, 4)
			break
		var moved := false
		if not route.is_empty():
			var to := route[0] - _actor.global_position
			var step := PACE * delta
			if to.length() <= step:
				_actor.global_position = route[0]
				route.remove_at(0)
			else:
				_actor.global_position += to.normalized() * step
			if to.length_squared() > 1.0:
				_actor.face(to)
			moved = true
		_actor.walking = moved
		if not follow:
			if route.is_empty():
				break
			continue
		if trail.is_empty() or trail[trail.size() - 1].distance_to(_actor.global_position) > 6.0:
			trail.append(_actor.global_position)
		var gap := _player.global_position.distance_to(_actor.global_position)
		var covered := _player.global_position.distance_to(last)
		last = _player.global_position
		if gap > FOLLOW + 4.0 and not trail.is_empty():
			while trail.size() > 1 and _player.global_position.distance_to(trail[0]) < 5.0:
				trail.remove_at(0)
			var pace := PACE * (1.0 if gap < FOLLOW * 2.0 else 1.4)
			_player.steer = (trail[0] - _player.global_position).normalized() * pace / Player.SPEED
		else:
			_player.steer = Vector2.ZERO
			if route.is_empty():
				break
		# never left behind a tree for good
		stuck = stuck + delta if _player.steer != Vector2.ZERO and covered < 0.1 else 0.0
		if stuck > 1.0 or gap > 140.0:
			_player.global_position = _actor.global_position + Vector2(FOLLOW, 4)
			trail.clear()
			stuck = 0.0
	_walking = false
	_actor.walking = false
	_player.steer = Vector2.ZERO


## You come up level with them, on their right, so you're side by side
## rather than one hiding the other.
func _step_beside() -> void:
	var goal := _actor.global_position + Vector2(BESIDE, 0)
	var left := 1.5
	while left > 0.0 and _player.global_position.distance_to(goal) > 2.0:
		await get_tree().physics_frame
		if get_tree().paused:
			continue
		left -= get_physics_process_delta_time()
		_player.steer = (goal - _player.global_position).limit_length(PACE) / Player.SPEED
	_player.steer = Vector2.ZERO
	# (never mind a root in the way: you end up there)
	_player.global_position = goal


## Fades out, goes to [param region_id] with you at [param at] (in the area's
## own coordinates) and them at [param theirs], and fades back in.
func _cut(region_id: String, at: Vector2, theirs: Vector2) -> void:
	await _fade(1.0)
	if _actor.get_parent():
		_actor.get_parent().remove_child(_actor)
	await _world.go_to_region(region_id, "")
	_world.hud.opacity = 0.0
	_player.global_position = _world.region.to_global(at)
	_player.clear_pose()
	if theirs != Vector2.INF:
		_world.region.entities.add_child(_actor)
		_actor.global_position = _world.region.to_global(theirs)
		_actor.face(Vector2.LEFT)
		_player.facing = Vector2i.LEFT
	else:
		add_child(_actor)
		_actor.visible = false
	_hide_real()
	_world._settle_view()
	await _wait(0.2)
	await _fade(0.0)


func _fade(alpha: float) -> void:
	var tween := create_tween()
	tween.tween_property(_cover, "color:a", alpha, FADE_TIME)
	await tween.finished


func _real() -> Array:
	return get_tree().get_nodes_in_group("talkers").filter(func(node: Node) -> bool:
		return node is NPC and node.character != null and node.character.id == _id)


func _hide_real() -> void:
	for npc: NPC in _real():
		if not npc.has_meta("staged_layer"):
			npc.set_meta("staged_layer", npc.collision_layer)
		npc.collision_layer = 0
		npc.visible = false


func _show_real() -> void:
	for npc: NPC in _real():
		if npc.has_meta("staged_layer"):
			npc.collision_layer = npc.get_meta("staged_layer")
			npc.remove_meta("staged_layer")
		npc.visible = npc.is_here()


func _make_overlay() -> void:
	_bars = CanvasLayer.new()
	_bars.layer = 20
	add_child(_bars)
	for i in 2:
		var bar := ColorRect.new()
		bar.color = Color(0.02, 0.02, 0.03)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_bars.add_child(bar)
	_cover = ColorRect.new()
	_cover.color = Color(0.02, 0.02, 0.03, 0.0)
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bars.add_child(_cover)
	_set_bars(0.0)


func _set_bars(height: float) -> void:
	_bar_height = height
	var size := get_viewport().get_visible_rect().size
	for i in 2:
		var bar := _bars.get_child(i) as ColorRect
		bar.size = Vector2(size.x, roundf(height))
		bar.position = Vector2(0.0, 0.0 if i == 0 else size.y - roundf(height))


func _input(event: InputEvent) -> void:
	if _walking and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_skip = true


func _exit_tree() -> void:
	# quit to the title partway
	playing = false
	_close_box()
