extends Node
## Checks how walking about feels (Player): getting going and pulling up
## (quick, but not a snap), turning back the way you came, breaking into a
## run, facing that holds steady on a diagonal, sliding round a corner that
## only catches the edge of your feet (but not round a person, or a post
## you're square on to), and feet that keep pace with the ground (and stop
## against a wall).
## Run: godot --headless --path . res://tests/movement_test.tscn
## Exit code is the number of failed checks.

const TICK := 1.0 / 60.0

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	test_ramp()
	test_facing()
	await test_corners()
	await test_run_and_stride()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


## Ticks for _ramp to bring [param from] to [param to] (or 99).
func _ticks(from: Vector2, to: Vector2) -> int:
	var v := from
	for i in 99:
		if v.is_equal_approx(to):
			return i
		v = Player._ramp(v, to, Player.SPEED, TICK)
	return 99


func test_ramp() -> void:
	var right := Vector2(Player.SPEED, 0)
	var start := _ticks(Vector2.ZERO, right)
	check(start >= 3 and start <= 6, "up to walking pace in a few ticks, not one (%d)" % start)
	var first := Player._ramp(Vector2.ZERO, right, Player.SPEED, TICK).x
	check(first > Player.SPEED * 0.15, "the first tick is already a real step (%.0f px/s)" % first)
	var stop := _ticks(right, Vector2.ZERO)
	check(stop >= 2 and stop <= start, "pulls up no slower than it gets going (%d ticks)" % stop)
	var back := _ticks(right, -right)
	check(back <= start * 2 - 1, "turning back takes less than stopping and starting again (%d ticks)" % back)
	# a quarter turn: the new way comes in while the old dies away, per axis
	var turned := Player._ramp(right, Vector2(0, Player.SPEED), Player.SPEED, TICK)
	check(turned.x < Player.SPEED and turned.y > 0.0, "a quarter turn eases one way out and the other in (%s)" % turned)


func test_facing() -> void:
	var diag := Vector2(1, 1).normalized()
	check(Player.facing_for(diag, Vector2i.RIGHT) == Vector2i.RIGHT, "holding two keys keeps facing right")
	check(Player.facing_for(diag, Vector2i.DOWN) == Vector2i.DOWN, "and keeps facing down")
	check(Player.facing_for(Vector2(0.62, 0.78), Vector2i.RIGHT) == Vector2i.RIGHT, "a stick wobbling past the diagonal doesn't flip you")
	check(Player.facing_for(Vector2(0.4, 0.92), Vector2i.RIGHT) == Vector2i.DOWN, "pushed well past it, you turn")
	check(Player.facing_for(Vector2(-1, 0), Vector2i.RIGHT) == Vector2i.LEFT, "turning round turns you at once")
	check(Player.facing_for(diag, Vector2i.UP) == Vector2i.RIGHT or Player.facing_for(diag, Vector2i.UP) == Vector2i.DOWN, "facing away from both, you take one of them")


## A box of wall [param size] centred at [param at], or a person standing there.
func _block(parent: Node, at: Vector2, size: Vector2, person := false) -> Node2D:
	var body: PhysicsBody2D = CharacterBody2D.new() if person else StaticBody2D.new()
	body.collision_layer = 1
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	body.add_child(shape)
	body.position = at
	parent.add_child(body)
	return body


## Puts a fresh player at [param at] (feet) beside a 32 px wall tile whose
## left edge is [param edge_x], above it; holds up; returns where they got to.
func _walk_up_past(edge_x: float, person := false, post := false) -> Vector2:
	var room := Node2D.new()
	add_child(room)
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	player.collision_mask = 1
	room.add_child(player)
	if post:
		# narrow, and centred on you: no side to pick
		_block(room, Vector2(0, -40), Vector2(12, 32))
	else:
		_block(room, Vector2(edge_x + 16.0, -40), Vector2(32, 32), person)
	player.global_position = Vector2(0, 0)
	await get_tree().physics_frame
	Input.action_press("move_up")
	for i in 60:
		await get_tree().physics_frame
	Input.action_release("move_up")
	await get_tree().physics_frame
	var at := player.global_position
	room.queue_free()
	await get_tree().process_frame
	return at


func test_corners() -> void:
	# the player's feet are 20 px wide (x -10..10): a wall starting at x=5
	# catches 5 px of them, one at x=-4 catches 14
	var clipped := await _walk_up_past(5.0)
	check(clipped.y < -80.0, "a corner catching the edge of your feet slides you round it (got to y %.0f)" % clipped.y)
	check(clipped.x < 0.0 and clipped.x > -12.0, "by a few pixels, toward the open side (x %.1f)" % clipped.x)
	var square := await _walk_up_past(-4.0)
	check(square.y > -40.0, "a wall square in front of you still stops you (y %.0f)" % square.y)
	var person := await _walk_up_past(5.0, true)
	check(person.y > -40.0 and is_equal_approx(person.x, 0.0), "you don't get steered round a person (%s)" % person)
	var post := await _walk_up_past(0.0, false, true)
	check(post.y > -40.0 and absf(post.x) < 0.5, "nor round a post you're square on to (%s)" % post)


func test_run_and_stride() -> void:
	var room := Node2D.new()
	add_child(room)
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	player.collision_mask = 1
	room.add_child(player)
	await get_tree().physics_frame
	Input.action_press("move_right")
	for i in 20:
		await get_tree().physics_frame
	var walk := player.velocity.length()
	Input.action_press("run")
	await get_tree().physics_frame
	var first_run := player.velocity.length()
	for i in 20:
		await get_tree().physics_frame
	var run := player.velocity.length()
	check(is_equal_approx(walk, Player.SPEED), "walking pace (%.0f)" % walk)
	check(first_run > walk and first_run < run * 0.9, "breaking into a run eases in (%.0f, then %.0f)" % [first_run, run])
	check(is_equal_approx(run, Player.SPEED * Player.RUN_BOOST), "up to running pace (%.0f)" % run)
	Input.action_release("run")
	# feet keep pace: strides in a second of open walking vs pushing at a wall
	for i in 20:
		await get_tree().physics_frame
	var s0: float = player._stride
	for i in 60:
		await get_tree().physics_frame
	var open_strides: float = player._stride - s0
	_block(room, player.global_position + Vector2(30, -6), Vector2(32, 64))
	for i in 20:
		await get_tree().physics_frame
	s0 = player._stride
	for i in 60:
		await get_tree().physics_frame
	var push_strides: float = player._stride - s0
	Input.action_release("move_right")
	check(absf(open_strides - Player.WALK_FPS) < 0.6, "walking: about %d frames of the cycle a second (%.1f)" % [Player.WALK_FPS, open_strides])
	# (Player anim: pressed against a wall you stand facing it, not walking
	# on the spot, so the cycle stops rather than marching on)
	check(push_strides < open_strides * 0.6, "pushing at a wall the feet don't march on (%.1f)" % push_strides)
	for i in 10:
		await get_tree().physics_frame
	check(player.velocity == Vector2.ZERO, "and letting go you stand still")
	room.queue_free()
