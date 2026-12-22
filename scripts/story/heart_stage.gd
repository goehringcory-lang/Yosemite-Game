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

## What each word of a gesture does (HeartStages): theirs, and yours
## ("you_"). Poses hold a moment; a few turn them or pop an emote.
const GESTURES := {
	"reach": CharacterSheet.Col.REACH, "crouch": CharacterSheet.Col.CROUCH,
	"arms": CharacterSheet.Col.ARMS_UP, "haul": CharacterSheet.Col.HAUL,
}
## Gestures that alternate two frames.
const WORKING := {
	"chop": [CharacterSheet.Col.CHOP_UP, CharacterSheet.Col.CHOP_DOWN],
	"stir": [CharacterSheet.Col.STIR_A, CharacterSheet.Col.STIR_B],
	"coil": [CharacterSheet.Col.COIL_A, CharacterSheet.Col.COIL_B],
	"wave": [CharacterSheet.Col.WAVE_A, CharacterSheet.Col.WAVE_B],
}
const EMOTES := ["glad", "surprised", "thinking", "question", "sparkle", "sad"]
const YOUR_POSES := {"you_reach": "reach", "you_crouch": "crouch", "you_arms": "arms_up", "you_wave": "wave",
	"you_chop": "arms_up", "you_coil": "reach"}
## A walk longer than this (px) fades to near the end of it.
const LONG_WALK := 340.0
## Spots to try around the one asked for, nearest first.
const NUDGES: Array[Vector2] = [Vector2.ZERO, Vector2(-32, 0), Vector2(32, 0), Vector2(0, 32), Vector2(0, -32),
	Vector2(-56, 40), Vector2(56, 40), Vector2(-64, -24), Vector2(64, -24), Vector2(0, 72)]
## The most of either of you something may be drawn over.
const COVERED := 0.25
## The end of a long walk that's still walked.
const LAST_STEPS := 120.0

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
var _friend: Node2D


static func has(character_id: String, level: int) -> bool:
	return HeartStages.STAGES.get(character_id, {}).has(level)


static func wait_line(character_id: String, level: int) -> String:
	return HeartStages.STAGES[character_id][level].get("wait", HeartStages.WAIT.get(character_id, ""))


## Whether [param friend]'s scene can be acted now: in the real world, by
## day (the night sky's Dara after dark too).
static func can_start(friend: Node2D, character_id: String, _level: int) -> bool:
	var world := friend.get_tree().get_first_node_in_group("world")
	if world == null or playing or world.region == null:
		return false
	if character_id == "dara_whitlow" and GameClock.hour >= 20:
		return true
	return GameClock.hour >= FROM_HOUR and GameClock.hour < UNTIL_HOUR


## Plays the waiting scene of [param friend] (their NPC, Traveler or shop
## counter). Don't await it from them: their area may be left partway.
static func start(friend: Node2D, character_id: String, speaker: String, sheet: Texture2D, level: int) -> HeartStage:
	var world := friend.get_tree().get_first_node_in_group("world")
	var stage := HeartStage.new()
	stage.name = "HeartStage"
	stage._world = world
	stage._player = world.player
	stage._friend = friend
	stage._id = character_id
	stage._level = level
	stage._speaker = speaker
	stage._scene = HeartScenes.scene_now(HeartScenes.SCENES[character_id][level])
	stage._stage = HeartStages.STAGES[character_id][level]
	playing = true
	stage._player.can_act = false
	stage.process_physics_priority = -1
	HeartScenes.mark_seen(character_id, level)
	world.add_child(stage)
	stage._run(sheet)
	return stage


## The beats of a scene built from [param stage]'s choices (HeartStages),
## unless it's written out beat by beat.
static func beats_of(stage: Dictionary, level: int) -> Array:
	if stage.has("beats"):
		return stage.beats
	var deep: bool = level == HeartScenes.LEVELS.back()
	var look: Vector2 = stage.get("look", Vector2.UP)
	var does: Array = stage.get("do", ["", "", ""])
	var beats: Array = [["recall"]] if deep else []
	beats.append_array([["go", stage.get("go", Vector2(-96, 0))], ["beside"], ["face", look], ["you_face", look]])
	if stage.get("sit", false):
		beats.append_array([["wait", 0.3], ["sit"]])
	beats.append(["pan", look * 40.0])
	if deep:
		beats.append(["wait", 1.6])
	beats.append(["pan", look * 20.0])
	for i in 3:
		if i == 2:
			beats.append_array([["pan", Vector2.ZERO], ["face_you"]])
		beats.append_array([["do", does[i]], ["say", i]])
	beats.append_array([["ask"], ["react"], ["reply"]])
	if stage.get("sit", false):
		beats.append(["stand"])
	beats.append_array([["hand_over"], ["end"]])
	return beats


func _run(sheet: Texture2D) -> void:
	var home_region: String = _world.region.region_id
	var home_at: Vector2 = _world.region.to_local(_player.global_position)
	var clock_was := GameClock.paused
	var hud: Node = _world.hud
	var hud_was: float = hud.opacity
	_make_overlay()
	# the interact press that began this is still being handled
	await get_tree().process_frame
	_actor = StageActor.new(sheet, _speaker)
	_world.region.entities.add_child(_actor)
	_actor.global_position = _friend.global_position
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
	for beat: Array in beats_of(_stage, _level):
		await _beat(beat)
	_world.framing.stage_want = Vector2.ZERO
	var back := create_tween()
	back.tween_property(camera, "zoom", zoom_was, 0.8).set_trans(Tween.TRANS_SINE)
	# and back to where you were
	if _world.region.region_id != home_region:
		await _cut(home_region, home_at, Vector2.INF)
	_close_box()
	_actor.queue_free()
	set_physics_process(false)
	_show_real()
	create_tween().tween_property(hud, "opacity", hud_was, 0.3)
	var out := create_tween()
	out.tween_method(_set_bars, _bar_height, 0.0, 0.4)
	await out.finished
	# (this node's tweens die with it: the view must be all the way back)
	if back.is_running():
		await back.finished
	GameClock.paused = clock_was
	_player.clear_pose()
	_player.steer = Vector2.ZERO
	_player.can_act = true
	playing = false
	queue_free()


## A door or a new area hands you your legs back; the scene keeps them.
func _physics_process(_delta: float) -> void:
	_player.can_act = false
	# (a Traveler shows itself again on its own schedule)
	_hide_real()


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
				var reaction: Variant = _stage.react[_pick]
				if reaction is String:
					await _gesture(reaction)
				else:
					for step: Array in reaction:
						await _beat(step)
		"reply":
			if _pick >= 0 and _pick < _scene.replies.size():
				await _say([_scene.replies[_pick]])
		"do":
			await _gesture(beat[1])
		"go":
			await _go(beat[1])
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
			Friendship.owed.erase(_id)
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


## Plays [param words] (see GESTURES), one after another.
func _gesture(words: String) -> void:
	for word: String in words.split(",", false):
		if GESTURES.has(word):
			_actor.pose([GESTURES[word]], 1.0)
			await _wait(1.0)
		elif WORKING.has(word):
			_actor.pose(WORKING[word], 1.4)
			await _wait(1.4)
		elif word in EMOTES:
			Emote.pop(_actor, word)
			await _wait(0.8)
		elif YOUR_POSES.has(word):
			_player.pose(YOUR_POSES[word], 1.0)
			await _wait(1.0)
		match word:
			"up":
				_actor.face(Vector2.UP)
				await _wait(0.5)
			"you_up":
				_player.facing = Vector2i.UP
				await _wait(0.5)
			"glance":
				for way: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.DOWN]:
					_actor.face(way)
					await _wait(0.45)
			"pause":
				await _wait(1.2)
			"sit":
				await _beat(["sit"])
				await _wait(0.6)
			"stand":
				await _beat(["stand"])
			"you_sit":
				_player.pose("sit")
				await _wait(0.8)


## Where [param spec] (see HeartStages "go") is from here: open ground, by a
## way that doesn't leave the area, where nothing is drawn over the two of
## you if such a spot is near; or where they stand, if there's none.
func _destination(spec: Variant) -> Vector2:
	var region: Region = _world.region
	if spec is Dictionary:
		spec = spec.get(region.region_id, spec.get("", Vector2(-96, 0)))
	var from := _actor.global_position
	var aim: Vector2 = from + spec if spec is Vector2 else from
	if spec is Array:
		var marker: Marker2D = region.get_spawn(spec[0])
		if marker:
			aim = marker.global_position + spec[1]
	var tries: Array[Vector2] = []
	for nudge: Vector2 in NUDGES:
		tries.append(aim + nudge)
	for step: Vector2 in [Vector2(-96, 0), Vector2(96, 0), Vector2(0, 80), Vector2(0, -80)]:
		tries.append(from + step)
	var grid := WalkGrid.of(region)
	var scenery := drawn_pictures(region)
	var second := Vector2.INF
	for goal in tries:
		var open := grid.nearest_open(goal)
		if not grid.is_open(open) or open.distance_to(from) < 24.0:
			continue
		var route := grid.route(from, open)
		if route.is_empty() or route[route.size() - 1].distance_to(open) >= 40.0 or not _stays_in(from, route):
			continue
		var end := route[route.size() - 1]
		if maxf(covered(scenery, end), covered(scenery, end + Vector2(BESIDE, 0))) <= COVERED:
			return end
		if second == Vector2.INF:
			second = end
	return from if second == Vector2.INF else second


## Every picture standing in [param region] that could be drawn over someone:
## [sprite, the y it's sorted by, its rect].
static func drawn_pictures(region: Node2D) -> Array:
	var out := []
	for node: Node in region.find_children("*", "Sprite2D", true, false):
		var sprite := node as Sprite2D
		if sprite.texture == null or not sprite.is_visible_in_tree():
			continue
		# (the picture's sorted by its nearest ancestor under a sorting parent)
		var item: Node = sprite
		while item != region and not (item.get_parent() is CanvasItem and item.get_parent().y_sort_enabled):
			item = item.get_parent()
		if item == region or not item is Node2D or item is StageActor or item is Player or item is NPC:
			continue
		out.append([sprite, (item as Node2D).global_position.y, sprite.global_transform * sprite.get_rect()])
	return out


## How much of someone standing at [param foot] the [param pictures] (from
## drawn_pictures) cover, 0..1.
static func covered(pictures: Array, foot: Vector2) -> float:
	var face := Rect2(foot.x - 8.0, foot.y - 28.0, 16.0, 28.0)
	var hits := PackedByteArray()
	hits.resize(4 * 7)
	for picture: Array in pictures:
		var sprite: Sprite2D = picture[0]
		if picture[1] <= foot.y or not (picture[2] as Rect2).intersects(face):
			continue
		var to_local := sprite.global_transform.affine_inverse()
		for i in hits.size():
			var point := face.position + Vector2(i % 4 * 4 + 2, i / 4 * 4 + 2)
			if sprite.is_pixel_opaque(to_local * point):
				hits[i] = 1
	return float(hits.count(1)) / hits.size()


## True if walking [param route] from [param from] goes through no door or
## way out of the area.
func _stays_in(from: Vector2, route: PackedVector2Array) -> bool:
	var exits: Array[Rect2] = []
	for way: Node in _world._region_ways(_world.region):
		for child in way.get_children():
			var shape := child as CollisionShape2D
			if shape and shape.shape:
				var box := shape.shape.get_rect()
				exits.append(Rect2(shape.global_position + box.position, box.size).grow(20.0))
	var at := from
	for point in route:
		var steps := maxi(ceili(at.distance_to(point) / 12.0), 1)
		for i in range(1, steps + 1):
			var here := at.lerp(point, float(i) / steps)
			for exit in exits:
				# (starting beside a door is fine; walking into it isn't)
				if exit.has_point(here) and not exit.has_point(from):
					return false
		at = point
	return true


## Walks there; a long way fades to its last few steps.
func _go(spec: Variant) -> void:
	var goal := _destination(spec)
	if goal.distance_to(_actor.global_position) < 8.0:
		return
	var route := WalkGrid.of(_world.region).route(_actor.global_position, goal)
	var length := 0.0
	var at := _actor.global_position
	for point in route:
		length += at.distance_to(point)
		at = point
	if length > LONG_WALK:
		await _walk(_actor.global_position.move_toward(route[0], 64.0))
		await _fade(1.0)
		var near := from_end(_actor.global_position, route, LAST_STEPS)
		_actor.global_position = near
		_player.global_position = near + Vector2(FOLLOW, 4)
		_world._settle_view()
		await _wait(0.15)
		await _fade(0.0)
	await _walk(goal)


## The point [param back] px short of the end of [param route].
static func from_end(from: Vector2, route: PackedVector2Array, back: float) -> Vector2:
	var points := PackedVector2Array([from])
	points.append_array(route)
	var left := back
	for i in range(points.size() - 1, 0, -1):
		var span := points[i].distance_to(points[i - 1])
		if span >= left:
			return points[i].move_toward(points[i - 1], left)
		left -= span
	return from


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
	var grid := WalkGrid.of(_world.region)
	if not grid.is_open(goal):
		goal = _actor.global_position - Vector2(BESIDE, 0)
		if not grid.is_open(goal):
			return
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
		if node is Vendor:
			return node.shop != null and node.shop.talk_target == _id
		return node is NPC and node.character != null and node.character.id == _id)


func _hide_real() -> void:
	for npc: CollisionObject2D in _real():
		if not npc.has_meta("staged_layer"):
			npc.set_meta("staged_layer", npc.collision_layer)
		npc.collision_layer = 0
		npc.visible = false


func _show_real() -> void:
	for npc: CollisionObject2D in _real():
		if npc.has_meta("staged_layer"):
			npc.collision_layer = npc.get_meta("staged_layer")
			npc.remove_meta("staged_layer")
		npc.visible = npc.is_here() if npc is NPC else true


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
