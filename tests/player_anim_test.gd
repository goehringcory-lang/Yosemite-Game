extends Node
## The player's walking figure: the cycle turns over with the ground covered
## (no sliding feet at part speed, no walking on the spot against a wall),
## facing holds steady near a diagonal and through letting one go, the legs
## stay in step from a walk into a run, footfalls land with the feet,
## standing about breathes, your own lines move your mouth, and going to bed
## crouches before lying down.
## Run: godot --headless --path . res://tests/player_anim_test.tscn
## Exit code is the number of failed checks.

var failures := 0
var world: Node
var player: Player
var _mask := 0
var _last_flip := Vector2.ZERO


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://player_anim_test_save.json"
	SaveManager.delete_save()
	Engine.time_scale = 4.0
	world = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child.call_deferred(world)
	await get_tree().process_frame
	await get_tree().process_frame
	player = world.player
	_mask = player.collision_mask
	GameClock.paused = true
	test_facing_rules()
	var left := CharacterSheet.stride_lean(Vector2(-1, 1).normalized(), 0.5, true, false)
	var right := CharacterSheet.stride_lean(Vector2(1, 1).normalized(), 0.5, true, false)
	check(left < 0.0 and right > 0.0, "diagonal running leans into the direction of travel")
	check(CharacterSheet.stride_lean(Vector2.ZERO, 0.5, true, false) == 0.0, "standing cancels the stride lean")
	await test_cycle_follows_ground()
	await test_wall()
	await test_diagonal_let_go()
	await test_run_in_step()
	await test_footfalls()
	await test_idle()
	await test_sit()
	await test_turn_through()
	await test_talk()
	await test_bed()
	_release_all()
	player.collision_mask = _mask
	SaveManager.delete_save()
	get_tree().quit(failures)


func _release_all() -> void:
	for action in ["move_left", "move_right", "move_up", "move_down", "run"]:
		Input.action_release(action)


func _col() -> int:
	return player.sprite.frame % player.sprite.hframes


func _row() -> int:
	return player.sprite.frame / player.sprite.hframes


## Somewhere open to walk about: the home spawn, with room to the right.
func _reset() -> void:
	_release_all()
	for i in 3:
		await get_tree().physics_frame
	player.global_position = world.region.get_spawn(Park.HOME_SPAWN).global_position
	player.facing = Vector2i.DOWN
	player.can_act = true
	player.collision_mask = _mask
	for i in 3:
		await get_tree().physics_frame


## Walks through whatever's about (the cabin, a fence), for the tests of
## open ground.
func _ghost() -> void:
	player.collision_mask = 0


## Distinct frames shown (column changes) while walking right for [param ticks].
func _walk(strength: float, ticks: int) -> Dictionary:
	# (a part tilt still quick enough to be over MIN_CYCLE_FPS)
	await _reset()
	_ghost()
	var start := player.global_position
	var changes := 0
	var last := _col()
	Input.action_press("move_right", strength)
	for i in ticks:
		await get_tree().physics_frame
		if _col() != last:
			changes += 1
			last = _col()
	Input.action_release("move_right")
	return {"changes": changes, "distance": player.global_position.x - start.x}


func test_facing_rules() -> void:
	check(Player.facing_for(Vector2(1, 0), Vector2i.DOWN) == Vector2i.RIGHT, "a push to the side turns you to that side")
	check(Player.facing_for(Vector2(0.6, 0.7), Vector2i.RIGHT) == Vector2i.RIGHT, "near a diagonal you keep facing the side you were")
	check(Player.facing_for(Vector2(0.6, 0.7), Vector2i.DOWN) == Vector2i.DOWN, "either side of it")
	check(Player.facing_for(Vector2(0.3, 0.95), Vector2i.RIGHT) == Vector2i.DOWN, "until the other way clearly leads")
	check(Player.facing_for(Vector2(-1, 0), Vector2i.RIGHT) == Vector2i.LEFT, "and turning right round is at once")
	check(Player.facing_for(Vector2(0.7071, 0.7071), Vector2i.UP) == Vector2i.DOWN, "a diagonal away from you picks its downward side")


func test_cycle_follows_ground() -> void:
	var full := await _walk(1.0, 90)
	var half := await _walk(0.8, 90)
	check(full.distance > 100.0 and full.changes >= 4, "walking turns the cycle over (%d frames over %d px)" % [full.changes, full.distance])
	var per_px_full: float = full.changes / full.distance
	var per_px_half: float = half.changes / maxf(half.distance, 1.0)
	check(half.distance < full.distance * 0.9 and absf(per_px_half - per_px_full) < per_px_full * 0.35,
			"at part tilt the feet keep pace with the ground: %.3f frames a px against %.3f (%d px)" % [per_px_half, per_px_full, half.distance])


func test_wall() -> void:
	await _reset()
	var wall := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(8, 80)
	shape.shape = rect
	wall.add_child(shape)
	wall.collision_layer = 0xFFFF
	world.region.add_child(wall)
	wall.global_position = player.global_position + Vector2(20, -6)
	Input.action_press("move_right")
	for i in 40:
		await get_tree().physics_frame
	var cols := {}
	for i in 20:
		await get_tree().physics_frame
		cols[_col()] = true
	Input.action_release("move_right")
	check(player.facing == Vector2i.RIGHT and not cols.has(CharacterSheet.Col.STEP_A) and not cols.has(CharacterSheet.Col.STEP_B),
			"pressed against a wall you stand facing it, not walking on the spot (%s)" % [cols.keys()])
	wall.queue_free()


func test_diagonal_let_go() -> void:
	await _reset()
	Input.action_press("move_up")
	Input.action_press("move_right")
	for i in 20:
		await get_tree().physics_frame
	var was := player.facing
	Input.action_release("move_up")
	await get_tree().physics_frame
	Input.action_release("move_right")
	for i in 4:
		await get_tree().physics_frame
	check(player.facing == was, "letting go of a diagonal a tick apart keeps the way you faced (%s, was %s)" % [player.facing, was])
	await _reset()
	Input.action_press("move_up")
	Input.action_press("move_right")
	for i in 20:
		await get_tree().physics_frame
	Input.action_release("move_up")
	for i in 30:
		await get_tree().physics_frame
	Input.action_release("move_right")
	check(player.facing == Vector2i.RIGHT, "but walking on the one way turns you to it")


func test_run_in_step() -> void:
	await _reset()
	player.facing = Vector2i.RIGHT
	Input.action_press("move_right")
	var switched := false
	var ok := true
	for i in 60:
		await get_tree().physics_frame
		if i == 30:
			Input.action_press("run")
			switched = true
	Input.action_release("run")
	Input.action_release("move_right")
	check(switched and ok, "breaking into a run")
	# the near leg forward on the walk's STEP_B is forward on RUN_A
	player._stride = 2.2
	player._was_running = false
	player._animate(0.0, Player.SPEED * Player.RUN_BOOST, true)
	check(_col() == CharacterSheet.Col.RUN_A, "a run picks up from a side-on walk's step on the same leg (%d)" % _col())
	check(player.sprite.offset.y < Player.SPRITE_Y, "and leaves the ground on the stride")
	player._animate(1.0 / 60.0, 0.0, false)
	check(player.sprite.offset.y == Player.SPRITE_Y, "standing, the feet are back on the ground")


func test_footfalls() -> void:
	await _reset()
	_ghost()
	var feet: Footfall = player._feet
	# count the steps by the prints' side flipping
	var left := feet._left
	var start := player.global_position
	Input.action_press("move_right")
	var flips := 0
	for i in 60:
		await get_tree().physics_frame
		if feet._left != left:
			if flips == 0:
				start = player.global_position
			_last_flip = player.global_position
			flips += 1
			left = feet._left
	Input.action_release("move_right")
	var walked := _last_flip.x - start.x
	var per := walked / maxf(flips - 1, 1)
	check(per > Player.WALK_STRIDE * 1.5 and per < Player.WALK_STRIDE * 2.5, "a footfall each time a foot comes down: one every %.0f px" % per)


func test_idle() -> void:
	await _reset()
	var cols := {}
	for i in 60 * 8:
		await get_tree().physics_frame
		cols[_col()] = true
		if cols.has(CharacterSheet.Col.BREATHE) and cols.has(CharacterSheet.Col.BLINK):
			break
	check(cols.has(CharacterSheet.Col.BREATHE), "standing about, you breathe")
	check(cols.has(CharacterSheet.Col.BLINK), "and blink")
	player._idle = Player.STRETCH_AFTER - 0.001
	player._glance_left = 0.0
	player._stretched = false
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(player.action == "arms_up" and player._glance_left == 0.0, "the long stretch isn't also a look round")


## Left standing long after the stretch, you sit down on the ground (a
## crouch on the way); any move gets you straight up.
func test_sit() -> void:
	await _reset()
	player.action = ""
	player._action_left = 0.0
	player._stretched = true
	player._idle = Player.SIT_AFTER + 0.01
	var cols := {}
	for i in 60:
		await get_tree().physics_frame
		cols[_col()] = true
	check(cols.has(CharacterSheet.Col.CROUCH), "sitting down, you crouch on the way")
	check(player._sitting and _col() in [CharacterSheet.Col.SIT, CharacterSheet.Col.SIT_BLINK], "and then sit on the ground")
	Input.action_press("move_right")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("move_right")
	check(not player._sitting, "a move gets you straight up")
	await _reset()
	player._stretched = true
	player._idle = Player.SIT_AFTER + 0.01
	player.can_act = false
	for i in 10:
		await get_tree().physics_frame
	check(not player._sitting, "not while a scene has you")
	player.can_act = true


## Turning right round passes through the view between for a moment.
func test_turn_through() -> void:
	await _reset()
	_ghost()
	player.facing = Vector2i.LEFT
	player._shown_facing = Vector2i.LEFT
	Input.action_press("move_right")
	var rows := []
	for i in 12:
		await get_tree().physics_frame
		rows.append(_row())
	Input.action_release("move_right")
	check(rows.has(CharacterSheet.ROWS[Vector2i.DOWN]) and rows.back() == CharacterSheet.ROWS[Vector2i.RIGHT],
			"turning from left to right faces you for a moment on the way (%s)" % [rows])
	check(Player.TURN_THROUGH < 0.1, "only a moment")


func test_talk() -> void:
	await _reset()
	player.can_act = false
	get_tree().call_group("talkers", "on_line", "You", "I came up from the valley this morning.", "neutral")
	var cols := {}
	for i in 30:
		await get_tree().physics_frame
		cols[_col()] = true
	check(cols.has(CharacterSheet.Col.TALK), "saying your own line, your mouth moves")
	get_tree().call_group("talkers", "on_line", "Ranger", "Morning.", "neutral")
	for i in 60 * 3:
		await get_tree().physics_frame
	check(_col() != CharacterSheet.Col.TALK, "and stops when someone else talks")
	player.can_act = true


func test_bed() -> void:
	await _reset()
	player.lie_down(true)
	check(player._asleep and player.sprite.rotation == 0.0 and _col() == CharacterSheet.Col.CROUCH, "going to bed, you crouch first")
	for i in 30:
		await get_tree().physics_frame
	check(is_equal_approx(player.sprite.rotation, -PI / 2.0) and _col() == CharacterSheet.Col.BLINK, "then lie down, eyes shut")
	player.lie_down(false)
	check(player.sprite.rotation == 0.0 and player.sprite.position == Vector2.ZERO and not player._asleep, "and get up again")
