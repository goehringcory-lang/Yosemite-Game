class_name RiverLife
extends Node
## The animals along the river while a raft's yours: a merganser and her
## ducklings, a heron that stays put only for a raft that drifts by, a
## kingfisher that keeps flying on ahead of you, trout holding in the pools, a
## deer down for a drink and, now and then, a bear having a swim. RiverCompany
## runs it. The birds and deer of every other day (Critters, Deer) are about
## as well.

const SHEET := preload("res://assets/sprites/raft/river_life.png")
const CELL := Vector2(48, 32)
## Rows of SHEET (tools/raft/river_life_art.py).
enum Row { HEN, DUCKLING, HAT, PERCH, LOST }
## Where each is met: x in the Valley's one frame.
const DUCKS_AT := [3500.0, 330.0]
const HERONS_AT := [[3880.0, true], [1650.0, false]]
const PERCHES_AT := [[5380.0, true], [4960.0, false], [4540.0, true], [4090.0, false]]
const TROUT_AT := [5120.0, 3180.0, 640.0]
const DEER_AT := 40.0
const DEER_CHANCE := 0.6
const BEAR_AT := -470.0
const BEAR_CHANCE := 0.12
## Animals further from you than this wait where they are.
const AWAKE := 900.0

var company: RiverCompany
var _beasts: Array[Beast] = []
var _deer_due := false


## One of them.
class Beast extends RiverThing:
	var life: RiverLife
	var age := randf() * 5.0
	var facing := -1

	## [param you] is where you are, and [param paddling] whether you're
	## splashing about there.
	func tick(_delta: float, _you: Vector2, _paddling: bool) -> void:
		pass

	func paint(row: Row, frame: int, where: Vector2, way: int) -> void:
		draw_set_transform(where.round(), 0.0, Vector2(way, 1))
		draw_texture_rect_region(SHEET, Rect2(-24, -30, CELL.x, CELL.y), Rect2(Vector2(frame, row) * CELL, CELL))
		draw_set_transform(Vector2.ZERO)


## A hen merganser with her ducklings in line behind her. Come close and they
## run across the water, all together: on ahead of you the first time, and
## back past you the next.
class Brood extends Beast:
	var little := PackedVector2Array()
	var velocity := Vector2.ZERO
	var side := 1.0
	var hurry := 0.0
	var dashes := 0

	func _init(x: float) -> void:
		name = "Brood"
		at = Vector2(x, River.lane(x) + 24.0)
		for i in randi_range(4, 6):
			little.append(at + Vector2(16.0 + i * 10.0, i % 2 * 3))

	func tick(delta: float, you: Vector2, paddling: bool) -> void:
		var gap := at - you
		if gap.length() < 240.0:
			life.see("common_merganser")
		if hurry <= 0.0 and gap.length() < (120.0 if paddling else 84.0) and dashes < 3:
			dashes += 1
			hurry = 1.6
			side = 1.0 if gap.y > 0.0 else -1.0
			Sound.play_at("splash_1", global_position, -14.0)
		hurry = maxf(hurry - delta, 0.0)
		var lane := River.lane(at.x - 30.0)
		var want := Vector2(-15.0, clampf(lane + side * 28.0 - at.y, -14.0, 14.0))
		if hurry > 0.0:
			want = Vector2(-122.0, clampf(lane + side * 20.0 - at.y, -30.0, 30.0)) if dashes < 2 else Vector2(96.0, side * 34.0)
		velocity = velocity.move_toward(want, delta * 260.0)
		var room := RiverChart.to_bank(at)
		if room < 15.0:
			velocity += RiverChart.off_bank(at) * (15.0 - room) * 14.0 * delta
		at += velocity * delta
		if absf(velocity.x) > 5.0:
			facing = 1 if velocity.x > 0.0 else -1
		var lead := at - Vector2(facing * 14.0, 0.0)
		for i in little.size():
			var to := lead - little[i]
			var far := to.length()
			if far > 9.0:
				little[i] += to / far * minf(far - 9.0, (170.0 if hurry > 0.0 or far > 34.0 else 36.0) * delta)
			lead = little[i]
		if hurry > 0.0 and company_wake() and randf() < delta * 26.0:
			company_wake().splash(little[randi() % little.size()], 0.0)

	func company_wake() -> RaftWake:
		return life.company.wake

	func _draw() -> void:
		var order: Array = [[at.y, Vector2.ZERO, -1]]
		for i in little.size():
			order.append([little[i].y, little[i] - at, i])
		order.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for one: Array in order:
			var i: int = one[2]
			var spot: Vector2 = one[1]
			var way := facing
			if i >= 0:
				var ahead := (little[i - 1] if i > 0 else at) - little[i]
				way = 1 if ahead.x > 0.0 else -1
			# a little light where each one parts the water
			draw_rect(Rect2((spot + Vector2(-13 if i < 0 else -7, 1)).round(), Vector2(26 if i < 0 else 14, 1)), Color(0.86, 0.96, 0.95, 0.45))
			if i < 0:
				paint(Row.HEN, int(age * 1.7) % 2, spot, way)
			elif hurry > 0.0:
				paint(Row.DUCKLING, 2 + (int(age * 13.0) + i) % 2, spot, way)
			else:
				paint(Row.DUCKLING, int(age * 2.3 + i * 0.7) % 2, spot, way)


## A great blue heron fishing the edge. It looks up at a raft being paddled its
## way, and leaves if that keeps coming; one that only drifts might be a log.
class Heron extends Beast:
	var velocity := Vector2.ZERO
	var flown := false
	var wary := 0.0
	var next_strike := 4.0
	var strike := 0.0
	var passed := false

	func _init(x: float, south: bool) -> void:
		name = "Heron"
		at = RiverLife.shore(x, south, 5.0)

	func tick(delta: float, you: Vector2, paddling: bool) -> void:
		if flown:
			velocity = velocity.move_toward(Vector2(-112.0, -30.0), delta * 90.0)
			at += velocity * delta
			return
		var gap := at.distance_to(you)
		if gap < 230.0:
			life.see("great_blue_heron")
		wary = move_toward(wary, 1.0 if paddling and gap < 200.0 else 0.0, delta * (1.1 if paddling else 0.7))
		if gap < 34.0 or gap < 135.0 and wary >= 1.0:
			_go()
			return
		if you.x < at.x - 60.0 and not passed and gap < 200.0:
			passed = true
			Rafting.stamp("great_blue_heron")
		next_strike -= delta
		strike = maxf(strike - delta, 0.0)
		if next_strike <= 0.0 and wary < 0.2:
			next_strike = randf_range(4.0, 8.0)
			strike = 0.7
			WaterSurface.ripple(global_position + Vector2(facing * 16.0, 2.0), 0.5)
			Sound.play_at("plop_1", global_position, -8.0)

	func _go() -> void:
		flown = true
		facing = -1
		velocity = Vector2(-20.0, -58.0)
		z_index = 4
		Sound.play_at("flutter", global_position, -4.0)
		Sound.play_at("splash_1", global_position, -16.0)

	func _draw() -> void:
		if flown:
			WildlifeSheet.draw(self, "great_blue_heron", WildlifeSheet.CYCLE + int(age * 5.5) % 4, Vector2.ZERO, facing)
			return
		var frame := 1 if strike > 0.0 else (6 if wary > 0.25 else 0)
		WildlifeSheet.draw(self, "great_blue_heron", frame, Vector2.ZERO, facing)
		draw_rect(Rect2(-5, 1, 9, 1), Color(0.86, 0.96, 0.95, 0.5))


## The dead branch a kingfisher fishes from.
class Perch extends Beast:
	const HIGH := 22.0

	func _init(x: float, south: bool) -> void:
		name = "Perch"
		at = RiverLife.shore(x, south, 2.0)

	## Where a bird sits on it.
	func top() -> Vector2:
		return at + Vector2(-9.0, -HIGH)

	func _draw() -> void:
		paint(Row.PERCH, 0, Vector2.ZERO, 1)


## A kingfisher. It dives off its branch, and each time you draw level it
## rattles at you and goes on down to the next; from the last it goes back up
## the river over your heads.
class Fisher extends Beast:
	## The top of each branch, on the way down (a branch itself can be cleared
	## away with its area while you're off on foot).
	var perches: Array[Vector2] = []
	var on := 0
	var doing := "sit"
	var t := 0.0
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	var dive_in := 2.0

	func _init(tops: Array[Vector2]) -> void:
		name = "Fisher"
		z_index = 4
		perches = tops
		at = perches[0]

	func tick(delta: float, you: Vector2, _paddling: bool) -> void:
		t += delta
		match doing:
			"sit":
				if at.distance_to(you) < 250.0:
					life.see("belted_kingfisher")
				if you.x - at.x < 130.0:
					_fly_on(you)
				elif you.x - at.x < 460.0:
					dive_in -= delta
					if dive_in <= 0.0:
						dive_in = randf_range(5.0, 9.0)
						from = at
						to = at + Vector2(-20.0, 0.0)
						to.y = lerpf(River.lane(to.x), perches[on].y + Perch.HIGH, 0.6)
						_start("dive")
			"dive":
				at = from.lerp(to, minf(t / 0.34, 1.0) ** 1.6)
				if t >= 0.34:
					_start("under")
					Sound.play_at("bird_dive_1", global_position, -2.0)
					life.company.wake.splash(to, 0.25)
			"under":
				if t > 0.3:
					_start("up")
			"up":
				at = to.lerp(from, smoothstep(0.0, 1.0, t / 0.7))
				facing = 1
				if t >= 0.7:
					facing = -1
					at = from
					_start("sit")
			"fly":
				var whole := maxf(from.distance_to(to) / 195.0, 0.2)
				at = from.lerp(to, minf(t / whole, 1.0)) + Vector2(0.0, sin(minf(t / whole, 1.0) * PI) * 12.0 + sin(t * 9.0) * 2.0)
				if t >= whole:
					if on >= perches.size():
						at = Vector2(1e6, 0.0)
						_start("gone")
					else:
						at = to
						_start("sit")

	func _start(what: String) -> void:
		doing = what
		t = 0.0

	func _fly_on(you: Vector2) -> void:
		on += 1
		from = at
		if on < perches.size():
			to = perches[on]
			facing = -1
		else:
			to = Vector2(you.x + 620.0, River.lane(you.x + 620.0) - 40.0)
			facing = 1
		Sound.play_at("call_kingfisher", global_position, 0.0, 420.0)
		_start("fly")

	func _draw() -> void:
		match doing:
			"sit":
				WildlifeSheet.draw(self, "belted_kingfisher", 6 if int(age * 0.7) % 3 == 1 else 0, Vector2.ZERO, facing)
			"dive":
				WildlifeSheet.draw(self, "belted_kingfisher", 1, Vector2.ZERO, facing)
			"up", "fly":
				WildlifeSheet.draw(self, "belted_kingfisher", WildlifeSheet.CYCLE + int(age * 13.0) % 4, Vector2.ZERO, facing)


## Trout holding in a pool with their noses upstream. A raft's shadow sends
## them off, and they come back once it's gone by; now and then one jumps.
class Shoal extends Beast:
	## [home, where it is, velocity, how far through its tail's beat]
	var fish: Array = []
	var leap := -1.0
	var leap_at := Vector2.ZERO
	var leapt := false

	func _init(x: float) -> void:
		name = "Shoal"
		z_index = -5
		at = Vector2(x, River.lane(x))
		for i in randi_range(6, 9):
			var home := Vector2(randf_range(-74.0, 74.0), randf_range(-26.0, 26.0))
			fish.append([home, home, Vector2.ZERO, randf() * 4.0])

	func tick(delta: float, you: Vector2, _paddling: bool) -> void:
		var raft := you - at
		if raft.length() < 100.0:
			life.see("trout")
		for one: Array in fish:
			var off: Vector2 = one[1] - raft
			var near := Vector2(off.x * 0.7, off.y).length()
			if near < 42.0:
				one[2] = (one[2] as Vector2).move_toward(off.normalized() * 150.0, delta * 900.0)
			else:
				var back: Vector2 = one[0] + Vector2(sin(age * 0.7 + one[3]) * 3.0, sin(age * 0.45 + one[3] * 2.0) * 3.0) - one[1]
				one[2] = (one[2] as Vector2).lerp(back.limit_length(20.0) * 0.9, minf(delta * 2.2, 1.0))
			if RiverChart.to_bank(at + one[1]) < 12.0:
				one[2] = (one[2] as Vector2) + RiverChart.off_bank(at + one[1]) * 260.0 * delta
			one[1] += one[2] * delta
			one[3] += delta * (2.5 + (one[2] as Vector2).length() * 0.08)
		if not leapt and raft.length() < 210.0 and raft.x > 60.0:
			leapt = true
			if randf() < 0.65:
				leap = 0.0
				leap_at = Vector2(randf_range(-40.0, 20.0), randf_range(-12.0, 12.0))
				Sound.play_at("splash_1", global_position, -7.0)
				life.company.wake.splash(at + leap_at + Vector2(8.0, 0.0), 0.15)
		if leap >= 0.0:
			leap += delta
			if leap > 0.62:
				leap = -1.0
				Sound.play_at("splash_2", global_position, -7.0)
				life.company.wake.splash(at + leap_at + Vector2(-16.0, 0.0), 0.3)
				WaterSurface.ripple(global_position + leap_at + Vector2(-16.0, 0.0), 0.8)

	func _draw() -> void:
		for one: Array in fish:
			var velocity: Vector2 = one[2]
			CritterSheet.draw(self, CritterSheet.SHADOW_FISH, int(one[3] * 3.0) % 4, one[1], -1 if velocity.x < -30.0 else 1, 0.8)
		if leap >= 0.0:
			var way := leap / 0.62
			var up := sin(way * PI) * 22.0
			CritterSheet.draw(self, CritterSheet.LEAPERS["rainbow_trout"], clampi(int(way * 3.0), 0, 2), leap_at + Vector2(lerpf(8.0, -16.0, way), -up), -1)


## A black bear swimming across ahead of you: over to the south bank, up it,
## one look back, and off.
class Swimmer extends Beast:
	var coat := 0
	var to := Vector2.ZERO
	var doing := "wait"
	var t := 0.0

	func _init(x: float) -> void:
		name = "Swimmer"
		coat = [0, 0, 1, 2, 3].pick_random()
		at = RiverLife.shore(x + 60.0, false, 4.0)
		to = RiverLife.shore(x - 60.0, true, 2.0)

	func tick(delta: float, you: Vector2, _paddling: bool) -> void:
		t += delta
		match doing:
			"wait":
				if you.x - at.x < 400.0:
					doing = "swim"
					Sound.play_at("splash_1", global_position, -6.0, 520.0)
			"swim":
				life.see("black_bear")
				at = at.move_toward(to, 23.0 * delta)
				if randf() < delta * 7.0:
					life.company.wake.splash(at + Vector2(randf_range(-14.0, 10.0), 0.0), 0.0, Vector2(6.0, 0.0))
				if at.distance_to(to) < 1.0:
					_next("look")
					Sound.play_at("splash_2", global_position, -6.0, 520.0)
					life.company.wake.splash(at, 0.8)
			"look":
				if t > 2.4:
					Sound.play_at("bear_huff_1", global_position, -4.0, 420.0)
					_next("go")
			"go":
				at += Vector2(-22.0, 34.0) * delta
				modulate.a = clampf(5.0 - t, 0.0, 1.0)

	func _next(what: String) -> void:
		doing = what
		t = 0.0

	func _draw() -> void:
		match doing:
			"swim":
				# its back and head, and the water round it
				var src := Bear.cell(int(age * 5.0) % Bear.WALK_FRAMES, coat)
				src.size.y = 20.0
				var dip := roundf(sin(age * 3.2))
				draw_set_transform(Vector2(0, dip), 0.0, Vector2(-1, 1))
				draw_texture_rect_region(Bear.SHEET, Rect2(-26, -19, 52, 20), src)
				draw_set_transform(Vector2.ZERO)
				for i in 5:
					var wide := 40 - i * 7
					draw_rect(Rect2(-22 + i * 9 + (int(age * 6.0) + i) % 3, 1 + i % 3, wide - i * 3, 1), Color(0.9, 0.98, 0.97, 0.7 - i * 0.1))
			"look", "go":
				var frame := Bear.LOOK if doing == "look" else int(t * 6.0) % Bear.WALK_FRAMES
				draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1, 1))
				draw_texture_rect_region(Bear.SHEET, Rect2(-26, -35, 52, 36), Bear.cell(frame, coat))
				draw_set_transform(Vector2.ZERO)


func _init(with: RiverCompany) -> void:
	name = "RiverLife"
	company = with


## Puts out what's still ahead of someone at [param you].
func fill(you: Vector2) -> void:
	for x: float in TROUT_AT:
		_add(Shoal.new(x), you)
	for x: float in DUCKS_AT:
		_add(Brood.new(x), you)
	for spot: Array in HERONS_AT:
		_add(Heron.new(spot[0], spot[1]), you)
	var tops: Array[Vector2] = []
	for spot: Array in PERCHES_AT:
		if spot[0] < you.x - 200.0:
			var branch := Perch.new(spot[0], spot[1])
			tops.append(branch.top())
			_add(branch, you)
	if not tops.is_empty():
		_add(Fisher.new(tops), you)
	_deer_due = you.x > DEER_AT + 500.0 and randf() < DEER_CHANCE
	if randf() < BEAR_CHANCE:
		_add(Swimmer.new(BEAR_AT), you)


func _add(beast: Beast, you: Vector2) -> void:
	if beast.at.x > you.x - 160.0:
		beast.free()
		return
	beast.life = self
	_beasts.append(beast)


func tick(delta: float, world: Node, you: Vector2, paddling: bool) -> void:
	for i in range(_beasts.size() - 1, -1, -1):
		var beast: Beast = _beasts[i]
		if not is_instance_valid(beast):
			_beasts.remove_at(i) # its area was cleared away behind you
			continue
		if beast.at.distance_squared_to(you) > AWAKE * AWAKE:
			if beast.at.x > you.x:
				beast.queue_free()
				_beasts.remove_at(i)
			continue
		if not beast.settle(world, you):
			continue
		beast.age += delta
		beast.tick(delta, you, paddling)
		beast.queue_redraw()
	if _deer_due and you.x < DEER_AT + 430.0:
		_deer_due = false
		_put_deer(world)


## True with a heron close ahead that hasn't made up its mind about you: whoever's
## with you lifts their paddle too.
func hush(you: Vector2) -> bool:
	if RiverChart.to_bank(you) < 34.0:
		return false # there's steering to do
	for beast in _beasts:
		if is_instance_valid(beast) and beast is Heron and not (beast as Heron).flown and beast.at.distance_to(you) < 240.0 and beast.at.x < you.x + 40.0:
			return true
	return false


## A doe and her fawn at the water's edge under Leidig Meadow, from the game's own
## deer.
func _put_deer(world: Node) -> void:
	for child: Node in world.get_children():
		if not child is Deer:
			continue
		var spot := shore(DEER_AT, false, -9.0) - ValleyAtlas.pos(world.region.region_id)
		var doe: Wanderer = (child as Deer).add_group(spot, spot + Vector2(-260.0, -200.0), Deer.look_for(false, GameClock.season), 1, true)
		if doe:
			doe.state = "forage"
			doe.act = "drink"
			doe.timer = 60.0
			doe.facing = 1
		return


## [param id] (of the field log, or "trout") is in sight: it's written down,
## and whoever's along says so, once a float.
func see(id: String) -> void:
	if not Rafting.aboard:
		return
	var saw: Array = Rafting.trip.get_or_add("saw", [])
	if id in saw:
		return
	saw.append(id)
	FieldLog.spot("rainbow_trout" if id == "trout" else id)
	if id != "great_blue_heron": # that one you have to earn (Heron)
		Rafting.stamp(id)
	Rafting.speak(RiverTalk.saw(Rafting.mate, id))


func clear() -> void:
	for beast in _beasts:
		if is_instance_valid(beast):
			beast.queue_free()
	_beasts.clear()


## Trout to swim with, at [param x], off a beach you've stopped at.
func trout_by(x: float) -> void:
	if _beasts.any(func(beast: Beast) -> bool: return beast is Shoal and absf(beast.at.x - x) < 260.0):
		return
	var shoal := Shoal.new(x)
	shoal.leapt = true
	shoal.life = self
	_beasts.append(shoal)


## Out from the channel at [param x] toward the south or north bank, the first
## point that's [param off] px from it (below 0 for up on the land).
static func shore(x: float, south: bool, off := 0.0) -> Vector2:
	var from := River.lane(x)
	var y := from
	while RiverChart.to_bank(Vector2(x, y)) > off and absf(y - from) < 180.0:
		y += 2.0 if south else -2.0
	return Vector2(x, y)
