extends Node
## Raft trips down the Merced (autoload "Rafting"): rent one at the stand on
## the beach by Curry Village (RaftStand), float through the Valley with
## someone along, pull over where you like, and come out at Sentinel Beach
## (RaftLanding), where the crew's shuttle runs back. Summer only, from the
## morning the river's low enough (River.closed_reason).
##
## RaftRide is the raft with you in it, BeachedRaft the raft while you're
## ashore. This keeps what outlasts both: where the raft is, who came, who else
## is on the river (RiverCompany), what people say (RaftHud) and what you've
## done (the River Card). It's saved, so a game saved in the middle of the
## river goes on from there.

signal changed

## What a raft costs once the first has been free, in food energy: a good
## part of a lunch (Barter.pay_food).
const FEE := 24
## What a day on the river does for you and whoever came, once a day, in
## Friendship's points.
const FLOAT_POINTS := 25
const FLOATED_KEY := "raft_float"
## What a full River Card gets you.
const CAP := "raft_crew_cap"
## Where rafts leave from, in the Valley's one frame, and which way they point.
const LAUNCH := Vector2(6222, 1806)
const LAUNCH_HEADING := -PI * 0.56
## Who can come along: the character whose own place they leave to do it, and
## the hearts it takes for them to say yes. Opal always can.
const MATES := {
	"raft_opal": {"who": "visitors/raft_opal", "name": "Opal Teale", "hearts": 0, "ask": "Opal, who's going down anyway"},
	"greg": {"who": "staff/greg", "name": "Greg", "hearts": 1, "ask": "Greg, who brought his own hat"},
	"jennie_curry": {"who": "jennie_curry", "name": "Jennie Curry", "hearts": 1, "ask": "Jennie Curry, who closed the ledger early"},
	"john_muir": {"who": "john_muir", "name": "John Muir", "hearts": 2, "ask": "John Muir, who walked down to look at the river"},
}
const CREW_DIR := "res://assets/sprites/raft/crew/%s.png"
## Leave the raft this far behind (px) and the crew comes for it.
const LEFT_BEHIND := 2600.0
## And whatever happens, by this hour.
const CREW_SWEEP := 20 * 60
## The most lost things there are to dive for on one float, and what Rory
## gives you for each.
const LOST_THINGS := 3
const LOST_PAY := "dried_apples"

## A raft is yours just now: you're in it, or it's on a beach.
var out := false
## You're in it.
var aboard := false
## Where it is and which way it points, in the Valley's one frame.
var raft_at := Vector2.ZERO
var raft_heading := PI
## Who came along ("" for nobody).
var mate := ""
## Whole floats, launch to Sentinel Beach.
var floats := 0
## The River Card: what you've done and seen from the water, ever (RiverCard),
## each true once you've been shown its hole.
var card := {}
## This float: "bumps", "stops" (beach ids), "looked" (sight ids), "said"
## (what's been remarked on), "saw" (animals), "from" (minutes past midnight),
## "lost" ({beach: [RiverGlint id, x, y]} on the bottom), "found" (their ids,
## once you've brought them up).
var trip := {}
var ride: RaftRide
var swim: SwimRide
var hud_card: RaftHud
var company: RiverCompany
var glint: RiverGlint
## What keeps you, the raft and the towel in sight past the trees.
var view := RaftView.new()
var _beached: BeachedRaft
var _towel: BeachTowel
var _mate_ashore: MateAshore
## Just loaded, from a game saved in the middle of a swim.
var _was_swimming := false
var _sheet: Texture2D
var _sheet_of := ""


func _ready() -> void:
	add_to_group("persist")


func start_new_game() -> void:
	_put_away()
	floats = 0
	card = {}
	changed.emit()


## No raft: what's kept of one is let go.
func _put_away() -> void:
	out = false
	aboard = false
	mate = ""
	trip = {}
	ride = null
	for thing: Variant in [_beached, hud_card, company]:
		if is_instance_valid(thing):
			(thing as Node).queue_free()
	_beached = null
	hud_card = null
	company = null
	_pack_up()
	view.clear()


## True while [param character_id] is off in the raft with you, so they aren't
## standing at their own place too (NPC.is_here).
func has_along(character_id: String) -> bool:
	return out and mate == character_id


# ------------------------------------------------------------------ the stand

const WADE := RaftStand.NAME
const LEVELS := {
	"high": "The river's high and quick today, so you'll be steering more than looking.",
	"middling": "The river's about right today, quick in the narrows and easy in between.",
	"low": "The river's low and slow, so watch for gravel and bring some patience.",
}


## How the river is today, for the crew to say.
static func level() -> String:
	var high := River.high()
	return "high" if high > 0.62 else ("middling" if high > 0.26 else "low")


## Wade at the counter: what a raft costs, who's going with you, or why nobody
## is going anywhere.
func rent(player: Player) -> void:
	player.can_act = false
	var box := DialogueBox.open(player)
	var who := await _at_the_counter(box)
	box.close()
	if who == "":
		player.can_act = true
		return
	await set_off(player, who)


## The talk at the counter. Returns who's coming, or "" if you aren't going.
func _at_the_counter(box: DialogueBox) -> String:
	if out:
		await box.say([_wade("You've already got a raft, and %s is sitting in it on a beach somewhere. I'd see about that first." % _mate_name())])
		return ""
	Calendar.learn("raft_season", "from Wade Linden", true)
	match River.closed_reason():
		"high":
			await box.say([_wade("The gage at Pohono Bridge is too high this morning, so nobody goes. It drops a little every day in June."),
				_wade("The rule is under seven feet at eight in the morning, because above that the river does the steering.")])
			return ""
		"storm":
			await box.say([_wade("Nobody goes out in this, because a raft on a river is no place to meet lightning. It'll pass.")])
			return ""
		"early":
			await box.say([_wade("The first raft's at ten. Until then I count paddles, because there's always one fewer than I left.")])
			return ""
		"late":
			await box.say([_wade("The last raft goes at three, so everyone's off the river before the shuttle quits. Come back in the morning.")])
			return ""
	if floats == 0:
		return await _first_time(box)
	await box.say([_wade("Back again. %s" % LEVELS[level()])])
	var who := []
	var asks := []
	for id: String in MATES:
		if Friendship.hearts(id) >= int(MATES[id].hearts) and not Memorials.is_gone(id):
			who.append(id)
			asks.append(MATES[id].ask)
	asks.append("Show me my River Card")
	asks.append("Not today")
	var ask := "Two to a raft is the rule, because one person can't lift one. Who's going with you?"
	var pick := await box.choose(ask, asks, WADE)
	while pick == who.size():
		await RiverCard.show_card(get_tree().get_first_node_in_group("world").player)
		pick = await box.choose(ask, asks, WADE)
	if pick < 0 or pick > who.size():
		return ""
	if RiverCard.full():
		await box.say([_wade("Your card's full, so your raft's free. Those are the rules, because I wrote them.")])
		return who[pick]
	if not Barter.can_afford_food(FEE):
		await box.say([_wade("A raft's a lunch, because the crew that carries them has to eat. Come back with something to share.")])
		return ""
	var paid := Barter.describe(Barter.pay_food(FEE))
	await box.say([_wade("%s. That'll feed whoever carries it back. Jackets are on the line, and they stay buckled." % paid)])
	return who[pick]


func _first_time(box: DialogueBox) -> String:
	await box.say([_wade("It's three miles down to Sentinel Beach, and the river does most of it. You steer around the rest."),
		_wade("Two to a raft is the rule, because one person can't lift one. Opal needs a ride down, so this one's free.")])
	while true:
		var pick := await box.choose(LEVELS[level()], ["Buckle on a life jacket", "What should I know?", "Not today"], WADE)
		match pick:
			0:
				return "raft_opal"
			1:
				await box.say([_wade("Water goes around a rock and takes you with it. It goes straight through a fallen tree, so paddle off early."),
					_wade("Pull over on sand or gravel and nowhere else, because the plants are all that's holding the banks up."),
					_wade("Come out at Sentinel Beach, where Rory has a rope and an opinion. The last shuttle back is at six.")])
			_:
				return ""
	return ""


static func _wade(text: String) -> Dictionary:
	return {"speaker": WADE, "text": text}


func _mate_name() -> String:
	return MATES.get(mate, {}).get("name", "somebody")


# --------------------------------------------------------------- on the water

## Down to the water with [param who] and off.
func set_off(player: Player, who: String) -> void:
	player.can_act = false
	var hud := _hud()
	if hud:
		await hud.fade_to_black()
	out = true
	mate = who
	trip = {"bumps": 0, "stops": [], "looked": [], "said": [], "saw": [], "from": GameClock.minutes}
	raft_at = LAUNCH
	raft_heading = LAUNCH_HEADING
	GameClock.advance_minutes(10)
	_board(player)
	Sound.play("step_splash_1")
	for i in 2:
		await get_tree().physics_frame
	if hud:
		await hud.fade_from_black()
	player.can_act = true
	ride.body.shove_off()
	Sound.play("raft_scrape", -4.0)
	if floats == 0 and not RiverTalk.lines(mate, "first").is_empty():
		speak(" ".join(RiverTalk.lines(mate, "first")), true)
	else:
		say("set_off", true)
	Lessons.begin("rafting")
	changed.emit()


## What goes with the raft wherever it is: the others on the river, and the
## HUD's part.
func _go_along() -> void:
	if not is_instance_valid(company):
		company = RiverCompany.new()
		_world().add_child(company)
	if not is_instance_valid(hud_card) and _hud():
		hud_card = RaftHud.new()
		_hud().add_overlay(hud_card)
	if is_instance_valid(hud_card):
		hud_card.strip = aboard


## You (and whoever's along) in the raft, where it is.
func _board(player: Player) -> void:
	if is_instance_valid(_beached):
		_beached.queue_free()
	_beached = null
	swim = null
	Lessons.stop("swimming")
	_pack_up()
	ride = RaftRide.new(raft_at, raft_heading)
	ride.you = RaftSprite.Rider.new(_your_sheet(), RaftCrew.Seat.PORT, -7.0)
	ride.raft.riders = [ride.you]
	if mate != "":
		ride.mate = _mate_rider()
		ride.raft.riders.append(ride.mate)
	ride.raft.hat = str(trip.get("hat", "")) == "held"
	aboard = true
	player.start_ride(ride)
	_go_along()


func _mate_rider() -> RaftSprite.Rider:
	return RaftSprite.Rider.new(load(CREW_DIR % mate), RaftCrew.Seat.STARBOARD, 9.0)


## Your own paddling sheet, painted once for each look you put on.
func _your_sheet() -> Texture2D:
	var look := PlayerLook.look()
	var key := str(look)
	if _sheet == null or key != _sheet_of:
		_sheet = ImageTexture.create_from_image(RaftCrew.paint(look, RaftCrew.Seat.PORT))
		_sheet_of = key
	return _sheet


## The raft's nosed up on a beach: you hop out onto [param foot] (the current
## area's px), and it waits there.
func go_ashore(player: Player, foot: Vector2) -> void:
	raft_at = ride.body.at
	raft_heading = ride.body.heading
	aboard = false
	ride = null
	player.end_ride()
	_beach(player.get_parent())
	_go_along()
	player.global_position = foot
	player.squash()
	Sound.play("step_splash_2")
	Lessons.stop("rafting")
	say("beach", true)
	changed.emit()


func _beach(entities: Node) -> void:
	var riders: Array[RaftSprite.Rider] = []
	if mate != "":
		riders.append(_mate_rider())
	_beached = BeachedRaft.new(raft_at, raft_heading, riders)
	_beached.position = raft_at - ValleyAtlas.pos(_world().region.region_id)
	entities.add_child(_beached)
	_lay_towel(entities)
	_lose_something()
	if is_instance_valid(company):
		company.life.trout_by(raft_at.x - 90.0)


# ------------------------------------------------------------------- a swim

func swimming() -> bool:
	return is_instance_valid(swim)


## True if the raft's on the river's south bank.
func _on_south_bank() -> bool:
	return RiverChart.off_bank(raft_at).y < 0.0


## What lies on the beach while you're ashore (px in the areas' shared frame).
func on_the_beach() -> Array[Rect2]:
	var shown: Array[Rect2] = []
	if is_instance_valid(_beached) and _beached.yours and _beached.is_inside_tree():
		shown.append(RaftView.hull(_beached.global_position))
	if is_instance_valid(_towel) and _towel.is_inside_tree():
		shown.append(Rect2(_towel.global_position + BeachTowel.GROUND.position, BeachTowel.GROUND.size))
	return shown


## You're ashore: whatever's tall enough to hide the raft or the towel goes faint.
func look_past(delta: float) -> void:
	view.tick(delta, _areas(), on_the_beach())


## The area you're in and every one laid out round it.
func _areas() -> Array[Region]:
	var areas: Array[Region] = _world().laid_neighbors()
	areas.append(_world().region)
	return areas


## A towel on the sand by the raft, wherever there's room for one, and out from
## under the ferns and flowers if it can be. The ones it can't get out from under
## go faint.
func _lay_towel(entities: Node) -> void:
	_pack_up()
	var player: Player = _world().player
	var region: Region = _world().region
	var corner := ValleyAtlas.pos(region.region_id)
	var south := _on_south_bank()
	var low := RaftView.low_over(_areas(), Rect2(region.to_global(raft_at - corner), Vector2.ZERO).grow(180.0))
	var best := Vector2.INF
	var least := INF
	var over_it: Array[Node2D] = []
	for along: float in [64.0, -64.0, 76.0, -76.0, 88.0, -88.0, 100.0, -100.0, 112.0, -112.0, 124.0, -124.0, 136.0, -136.0]:
		var foot := RiverLife.shore(raft_at.x + along, south, -19.0)
		var bare := func(off: float) -> bool:
			var spot := foot + Vector2(off, 0.0)
			return RiverChart.sand(spot) > 0.4 and RiverChart.to_bank(spot) < -9.0 \
					and not player.test_move(Transform2D(0.0, spot + Vector2(0, 6) - corner), Vector2.ZERO)
		if not [-20.0, 0.0, 20.0].all(bare):
			continue
		var ground := Rect2(region.to_global(foot - corner) + BeachTowel.GROUND.position, BeachTowel.GROUND.size)
		var over := low.keys().filter(func(thing: Node2D) -> bool: return low[thing].intersects(ground))
		if not over.all(func(thing: Node2D) -> bool: return String(thing.name).begins_with("Plant")):
			continue
		var hidden := 0.0
		for plant: Node2D in over:
			hidden += low[plant].intersection(ground).get_area()
		if hidden < least:
			best = foot
			least = hidden
			over_it.assign(over)
		if least <= 0.0:
			break
	if best != Vector2.INF:
		_towel = BeachTowel.new(best - corner, RiverLife.shore(best.x, south, 18.0), over_it)
		entities.add_child(_towel)


## The towel's rolled up, and whatever's on the bottom is behind you.
func _pack_up() -> void:
	if is_instance_valid(_towel):
		_towel.stand_up()
		_towel.queue_free()
	_towel = null
	if is_instance_valid(glint):
		glint.queue_free()
	glint = null


## Something lies on the bottom off this beach, on the first few you stop at.
func _lose_something() -> void:
	var lost: Dictionary = trip.get_or_add("lost", {})
	var beach := str(roundi(raft_at.x / 300.0))
	if not lost.has(beach):
		if lost.size() >= LOST_THINGS:
			return
		var had := lost.values().map(func(one: Array) -> String: return one[0])
		var left := RiverGlint.IDS.filter(func(id: String) -> bool: return not id in had)
		var way := -1.0 if _on_south_bank() else 1.0
		for try in 12:
			var x := raft_at.x + randf_range(60.0, 140.0) * (-1.0 if try % 3 else 1.0)
			var spot := Vector2(x, River.lane(x) + way * randf_range(-6.0, 16.0))
			if RiverChart.to_bank(spot) > 20.0 and spot.distance_to(raft_at) > 56.0 \
					and River.snags().all(func(snag: River.Snag) -> bool: return snag.nearest(spot).distance_to(spot) > snag.r + 18.0):
				lost[beach] = [left.pick_random(), spot.x, spot.y]
				break
	if lost.has(beach) and not lost[beach][0] in trip.get("found", []):
		glint = RiverGlint.new(lost[beach][0], Vector2(lost[beach][1], lost[beach][2]))


## Off the towel and into the river at [param water] (the Valley's one frame).
func go_swimming(player: Player, water: Vector2) -> void:
	if not out or aboard or swimming():
		return
	player.can_act = false
	player.squash()
	Sound.play("step_splash_1")
	await get_tree().create_timer(0.2).timeout
	if not is_instance_valid(player) or not out or aboard:
		return
	swim = SwimRide.new(water, _on_south_bank(), ImageTexture.create_from_image(SwimSheet.paint(PlayerLook.look())))
	player.start_ride(swim)
	player.can_act = true
	if is_instance_valid(company):
		company.wake.splash(water, 0.6)
	if is_instance_valid(_towel):
		_towel.queue_redraw()
	Sound.play("splash_1", -5.0)
	say("swim", true)
	Lessons.begin("swimming")


## Out of the water, onto [param foot] (the area's px).
func out_of_water(player: Player, foot: Vector2) -> void:
	swim = null
	player.end_ride()
	player.global_position = foot
	player.squash()
	Sound.play("step_splash_2")
	Lessons.stop("swimming")
	if is_instance_valid(_towel):
		_towel.queue_redraw()


## You've brought [param id] up off the bottom.
func found(id: String) -> void:
	(trip.get_or_add("found", []) as Array).append(id)
	if is_instance_valid(glint):
		glint.queue_free()
	glint = null
	Sound.play("pickup", -3.0)
	get_tree().call_group("hud", "show_message", RiverTalk.lost(id, "got"))


## Back in, and off the sand.
func get_in(player: Player) -> void:
	if not out or aboard:
		return
	player.can_act = false
	player.squash()
	Sound.play("step_splash_3")
	await get_tree().create_timer(0.25).timeout
	if not is_instance_valid(player) or not out:
		return
	_board(player)
	player.can_act = true
	ride.body.shove_off()
	Sound.play("raft_scrape", -6.0)
	say("back_in", true)
	changed.emit()


## The player's off the raft some other way (asleep, off on a trip): the crew
## picks it up.
func lost(what: RaftRide) -> void:
	if what != ride:
		return
	Lessons.stop("rafting")
	_put_away()
	changed.emit()


## Where you are, in the Valley's one frame.
func you_at() -> Vector2:
	if aboard and is_instance_valid(ride):
		return ride.body.at
	var world := _world()
	return world.player.global_position + ValleyAtlas.pos(world.region.region_id)


## True the first time this float [param what] comes up.
func once(what: String) -> bool:
	var said: Array = trip.get_or_add("said", [])
	if what in said:
		return false
	said.append(what)
	return true


## Whoever's along says something about [param kind] (see RiverTalk).
func say(kind: String, now := false) -> void:
	if mate != "":
		speak(RiverTalk.line(mate, kind), now)


## Whoever's along says [param text].
func speak(text: String, now := false) -> void:
	if is_instance_valid(hud_card) and mate != "":
		var under := _talk_under()
		hud_card.say(text, _mate_feet if under else _mate_head, now, under)


## On a north bank beach you stand above the raft on screen, right where a
## bubble over their head would go, so it hangs below the raft. Swimming, it's
## the other way about.
func _talk_under() -> bool:
	return not aboard and is_instance_valid(_beached) and _on_south_bank() == swimming()


func _mate_feet() -> Vector2:
	if is_instance_valid(_beached) and _beached.is_inside_tree():
		return _beached.get_global_transform_with_canvas() * Vector2(0, 40)
	return _mate_head()


## Over their head, on the 960x540 view.
func _mate_head() -> Vector2:
	if is_instance_valid(ride):
		return ride.mate_head()
	if is_instance_valid(_beached) and _beached.is_inside_tree() and not _beached.raft.riders.is_empty():
		return _beached.get_global_transform_with_canvas() * (_beached.raft.seat_at(_beached.raft.riders[0]) + Vector2(0, -40))
	return Vector2(480, 200)


# --------------------------------------------------------------- the take-out

## At Sentinel Beach: out you get, the card's punched, and the shuttle's there
## if you want it.
func finish(player: Player) -> void:
	var done := ride
	raft_at = done.body.at
	raft_heading = done.body.heading
	aboard = false
	ride = null
	player.can_act = false
	player.end_ride()
	view.clear()
	var riders: Array[RaftSprite.Rider] = []
	_beached = BeachedRaft.new(raft_at, raft_heading, riders)
	_beached.yours = false
	_beached.position = raft_at - ValleyAtlas.pos(RaftLanding.REGION)
	player.get_parent().add_child(_beached)
	player.global_position = _foot_or(player, raft_at + RaftLanding.YOU_GET_OUT)
	player.squash()
	player.facing = Vector2i.RIGHT
	if mate != "":
		_mate_ashore = MateAshore.new(load("res://data/characters/%s.tres" % MATES[mate].who), _foot_or(player, raft_at + RaftLanding.THEY_GET_OUT))
		player.get_parent().add_child(_mate_ashore)
	Sound.play("step_splash_2")
	Lessons.stop("rafting")
	floats += 1
	trip["to"] = GameClock.minutes
	var clean: bool = trip.get("bumps", 0) == 0
	stamp("sentinel_beach")
	if clean:
		stamp("clean_run")
	Perks.note("raft_floats")
	var with := mate
	if int(MATES.get(with, {}).get("hearts", 0)) > 0 and not Friendship.done_today(FLOATED_KEY):
		Friendship.mark_today(FLOATED_KEY)
		Friendship.add(with, FLOAT_POINTS)
	if is_instance_valid(hud_card):
		hud_card.queue_free()
	hud_card = null
	await get_tree().create_timer(0.5).timeout
	var rory := player.get_parent().get_node_or_null("Extra_raft_rory") as RaftHand
	if rory:
		rory.attend(player)
	var box := DialogueBox.open(player)
	await box.say(RiverTalk.landing(with, trip, floats))
	box.close()
	await _lost_and_found(player)
	await RiverCard.show_card(player)
	if RiverCard.full() and Inventory.count(CAP) == 0 and not card.has("cap"):
		await _full_card(player)
	out = false
	mate = ""
	changed.emit()
	await offer_shuttle(player, true)
	if is_instance_valid(rory):
		rory.at_ease()
	if is_instance_valid(_mate_ashore):
		_mate_ashore.leave()


## Somewhere to stand at [param at] (the Valley's one frame), in the landing's px.
func _foot_or(player: Player, at: Vector2) -> Vector2:
	var corner := ValleyAtlas.pos(RaftLanding.REGION)
	var foot := RaftRide.foothold(player, at, corner)
	return foot if foot != Vector2.INF else at - corner


## What you brought up off the bottom goes in Rory's drawer.
func _lost_and_found(player: Player) -> void:
	var things: Array = trip.get("found", [])
	if things.is_empty():
		return
	var lines := things.map(func(id: String) -> Dictionary: return {"speaker": RaftLanding.NAME, "text": RiverTalk.lost(id, "rory")})
	lines.append({"speaker": RaftLanding.NAME, "text": RiverTalk.rory("paid")})
	await DialogueBox.say_to(player, lines)
	player.can_act = false
	Inventory.add(LOST_PAY, things.size())
	Sound.play("item_get")


## The crew's own cap, for a card with every hole in it.
func _full_card(player: Player) -> void:
	card["cap"] = true
	await DialogueBox.say_to(player, [
		{"speaker": RaftLanding.NAME, "text": "Every hole. I've only seen one other full one, and I punched it for myself."},
		{"speaker": RaftLanding.NAME, "text": "Here, that's a crew cap. Wade says your rafts are free now, and he looked happy about it, for Wade."}])
	player.can_act = false
	Inventory.add(CAP)
	Sound.play("item_get")


## The shuttle back to Curry Village, while it's running.
func offer_shuttle(player: Player, just_landed := false) -> void:
	player.can_act = false
	if not RaftLanding.shuttle_running():
		await DialogueBox.say_to(player, [{"speaker": RaftLanding.NAME,
			"text": "The shuttle's done for the day. The Valley shuttle stops just across the road, and it runs a good deal later."}])
		player.can_act = true
		return
	var box := DialogueBox.open(player)
	var ask := "Shuttle's loaded and I've counted heads. Riding back to Curry Village?" if just_landed \
			else "There's room in the shuttle to Curry Village. Are you riding?"
	var pick := await box.choose(ask, ["Ride back to Curry Village", "Stay here a while"], RaftLanding.NAME)
	box.close()
	player.can_act = true
	if pick == 0:
		await get_tree().get_first_node_in_group("world").go_to_region(RaftStand.REGION, "shuttle", ShuttleStop.RIDE_MINUTES,
				{"title": "Raft shuttle", "shuttle": true})


# ------------------------------------------------------------- the River Card

## Marks [param id] on the River Card. True the first time.
func stamp(id: String) -> bool:
	if card.has(id) or not RiverCard.SPOTS.has(id):
		return false
	card[id] = false
	changed.emit()
	return true


## What's been marked since the card was last looked at. It counts as seen now.
func fresh_holes() -> Array:
	var fresh := RiverCard.SPOTS.keys().filter(func(id: String) -> bool: return card.get(id, true) == false)
	for id: String in fresh:
		card[id] = true
	return fresh


func _process(_delta: float) -> void:
	if not out:
		_clear_river()
		return
	var world := _world()
	if world == null or world.region == null or world.is_busy() or world.player == null or not world.player.is_inside_tree():
		return
	if not ValleyAtlas.has(world.region.region_id):
		lost(ride)
		return
	if aboard:
		if not is_instance_valid(ride):
			_board(world.player) # a game saved on the river
		return
	_go_along()
	if not is_instance_valid(_beached):
		_find_beached(world)
	if is_instance_valid(glint) and is_instance_valid(company):
		glint.settle(world, you_at())
	if _was_swimming:
		_was_swimming = false
		_onto_the_sand(world.player)
	_left_behind(world)


## Once you've handed the raft back, what was on the HUD goes, and the others
## on the river are let go as soon as none of them is in sight.
func _clear_river() -> void:
	if is_instance_valid(hud_card):
		hud_card.queue_free()
		hud_card = null
	if not is_instance_valid(company):
		return
	var world := _world()
	if world and world.region and world.player and world.player.is_inside_tree() and ValleyAtlas.has(world.region.region_id):
		var here := you_at()
		if company.boats.any(func(boat: RiverCompany.Boat) -> bool: return boat.body.at.distance_to(here) < 800.0):
			return
	company.queue_free()
	company = null


## After a load, or once you've come back to the beach's area.
func _find_beached(world: Node) -> void:
	if River.home_of(raft_at) == world.region.region_id:
		_beach(world.region.entities)


## Loaded in the middle of a swim, you're back on the sand by the raft.
func _onto_the_sand(player: Player) -> void:
	var foot := RaftRide.step_out(player, raft_at, -RiverChart.off_bank(raft_at), ValleyAtlas.pos(_world().region.region_id))
	if foot != Vector2.INF:
		player.global_position = foot


## The crew doesn't leave a raft out: gone far from it, or late in the day,
## they bring it in.
func _left_behind(world: Node) -> void:
	var here: Vector2 = world.player.global_position + ValleyAtlas.pos(world.region.region_id)
	var late := GameClock.minutes >= CREW_SWEEP or GameClock.season != GameClock.Season.SUMMER
	if not late and here.distance_to(raft_at) < LEFT_BEHIND:
		return
	if late and is_instance_valid(_beached) and here.distance_to(raft_at) < 700.0:
		return # not from under your nose
	var who := _mate_name()
	_put_away()
	changed.emit()
	get_tree().call_group("hud", "show_message", "%s took the raft down to Sentinel Beach." % who)


func _world() -> Node:
	return get_tree().get_first_node_in_group("world")


func _hud() -> HUD:
	return get_tree().get_first_node_in_group("hud") as HUD


# --------------------------------------------------------------------- saving

func save_data() -> Dictionary:
	var data := {"floats": floats, "card": card}
	if out:
		var at := ride.body.at if aboard and is_instance_valid(ride) else raft_at
		var heading := ride.body.heading if aboard and is_instance_valid(ride) else raft_heading
		data["raft"] = {"at": [at.x, at.y], "heading": heading, "mate": mate, "aboard": aboard, "swimming": swimming(), "trip": trip}
	return data


func load_data(data: Dictionary) -> void:
	_put_away()
	floats = int(data.get("floats", 0))
	card = data.get("card", {}).duplicate()
	var raft: Dictionary = data.get("raft", {})
	if not raft.is_empty():
		out = true
		aboard = raft.get("aboard", false)
		mate = str(raft.get("mate", ""))
		raft_at = Vector2(float(raft.at[0]), float(raft.at[1]))
		raft_heading = float(raft.get("heading", PI))
		trip = raft.get("trip", {})
		_was_swimming = raft.get("swimming", false)
	changed.emit()
