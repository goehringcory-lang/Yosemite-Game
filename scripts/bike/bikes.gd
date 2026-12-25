extends Node
## Bikes on the Valley floor (autoload "Bikes"): Yosemite Conservancy's free
## Bike Share, run by Tina from her stand at Curry Village, and later on a
## bike of your own, kept at the homestead.
##
## Once Tina has signed you up you can take a Bike Share bike from any hub
## (BikeRack), ride it on the pavement (BikeRide, BikeGround) and give it back
## at any hub. Get off anywhere and it stands there until you want it again.
## Overnight the crew fills the hubs again and brings in what was left out,
## and your own bike comes home unless you left it in a rack near where you
## slept. Snow on the Valley floor in the morning puts them all away.
##
## Every bike of yours is known by a kind: "share" (the one you have out),
## "own", or "stray:<id>" (one a visitor left a long way from its hub, for
## Tina's errand: Stewardship's spot <id>).

signal changed
## You got on, or off, a bike of [param kind].
signal got_on(kind: String)
signal got_off(kind: String)
## A bike of [param kind] went back to the Bike Share at hub [param rack_id].
signal returned(kind: String, rack_id: String)

const RACKS_PATH := "res://data/park/bike_racks.json"
## The ability (QuestLog) Tina gives you: the Bike Share is open to you.
const ABILITY := "bike_share"
## The thing at your homestead (Camp.PIECES) that is your own bike and its
## rack, and the rack.
const OWN_PIECE := "bike_rack"
const HOME_RACK := "home"
## Tina's errands (Stewardship.TASKS): a bike to leave at the Village's rack,
## and the strays to bring in.
const DELIVERY := "bike_delivery"
const DELIVERY_RACK := "village"
const STRAYS := "bike_strays"
const STRAY := "stray:"
const ERRANDS := [DELIVERY, STRAYS]
## The hub by Tina's canopy.
const TINAS_RACK := "curry"
## Snow lying deeper than this in the morning (Seasons.snow_now) keeps the
## bikes put away all day.
const SNOW := 0.12
## Seconds to swing a leg over, or to step down, and to wheel a bike into a
## rack or out of it.
const HOP := 0.2
const WHEEL := 0.3
## Wheeled out of a rack, a bike stops about this far from where it stood.
const OUT_OF_RACK := Vector2(-14, 24)
## How far to the side you step down from a bike, tried in this order: beside
## a bike standing across the screen, and beside one standing up and down it.
const DOWN_ACROSS := [Vector2(0, 13), Vector2(0, -13), Vector2(30, 0), Vector2(-30, 0)]
const DOWN_ALONG := [Vector2(-18, 0), Vector2(18, 0), Vector2(0, 16), Vector2(0, -20)]
## On foot at a rack, a bike of yours standing this near can go into it.
const BESIDE := 96.0
## Riding up to a rack, it's in reach from this far off: some stand on the
## shoulder, where the bike can't go.
const RIDE_UP := 46.0
## The colors your own bike comes in (BikePainter.PAINTS): what each is
## called, and what the can says about it.
const PAINTS := {
	"poppy": ["Poppy orange", "As loud as the foothills in March."],
	"lupine": ["Lupine purple", "What the roadsides wear in May."],
	"pine": ["Pine green", "Easy to lose in the woods. Remember where you left it."],
	"snow_plant": ["Snow plant red", "The first red thing up when the snow goes."],
	"sky": ["Sky blue", "Paler than the Bike Share's, so nobody rides off on yours."],
	"granite": ["Granite gray", "It matches everything here."],
}
## The bell carries this far ahead, and this far to the sides.
const BELL_AHEAD := 260.0
const BELL_ASIDE := 90.0
const THANKS := [
	"Back in the rack. Thanks for riding.",
	"Back in the rack, ready for the next person.",
	"Back in the rack. Ride as often as you like: it's free.",
]

## Your own bike's paint (a key of BikePainter.PAINTS).
var own_paint := "poppy"
## Where each bike of yours that you aren't on is: kind -> {"region", "at" (in
## that region's pixels), "way", and "rack" and "slot" if it's in one}.
var parked: Dictionary = {}
## The Bike Share's bikes waiting in each hub: rack id -> the slots they're in.
var fleet: Dictionary = {}
## The kind you're riding, or "".
var riding := ""
## Pixels ridden, ever.
var ridden := 0.0
## Bikes brought back to a hub, ever.
var brought_back := 0
## How often you've been told why the bike won't leave the pavement.
var edge_notes := 0

var _racks: Dictionary = {}
## Visitors' bikes in the plain racks today: rack id -> {"day", "slots": {slot
## -> paint}}.
var _guests: Dictionary = {}
## Getting on, off, or wheeling a bike to or from a rack.
var _busy := false
## Stands in for the World in tests (anything with a region and a player).
var world_override: Node


func _ready() -> void:
	add_to_group("persist")
	GameClock.day_started.connect(_on_day_started.unbind(3))
	QuestLog.changed.connect(_settle)
	_stock_up()


func start_new_game() -> void:
	own_paint = "poppy"
	parked = {}
	riding = ""
	ridden = 0.0
	brought_back = 0
	edge_notes = 0
	_guests = {}
	_stock_up()
	_refresh()
	changed.emit()


# -------------------------------------------------------------- the bikes

## The paint of a bike of [param kind].
func style(kind: String) -> Dictionary:
	if kind == "own":
		return BikePainter.PAINTS.get(own_paint, BikePainter.PAINTS.values()[0])
	return BikePainter.SHARE


## Whether Tina has signed you up for the Bike Share.
func signed_up() -> bool:
	return QuestLog.is_unlocked(ABILITY)


## Whether you have a bike of your own.
func has_own() -> bool:
	return Camp.has(OWN_PIECE)


## Whether your own bike is at the homestead, by the paint.
func own_at_home() -> bool:
	return parked.get("own", {}).get("region", "") == Park.HOME_REGION


## Whether you have a Bike Share bike out, standing somewhere or under you.
func share_out() -> bool:
	return riding == "share" or parked.has("share")


## Paints your own bike [param paint] (a key of BikePainter.PAINTS).
func repaint(paint: String) -> void:
	if BikePainter.PAINTS.has(paint):
		own_paint = paint
		_refresh()
		changed.emit()


## Whether the bikes are put away today: there was snow on the Valley floor
## this morning.
func put_away() -> bool:
	return Seasons.snow_now(float(GameClock.DAY_START_HOUR), "curry_village") > SNOW


## Why there's no riding a bike of [param kind] now, or "" if there is.
func closed_reason(kind := "share") -> String:
	if put_away():
		return "There's too much snow to ride. Your bike can wait until it melts." if kind == "own" else "The bikes are put away until the snow melts."
	if Rescues.current_stage() == "carry":
		return "Not with someone on your back."
	return ""


# -------------------------------------------------------------- the racks

## Every rack and hub: id -> its entry in bike_racks.json.
func racks() -> Dictionary:
	if _racks.is_empty():
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RACKS_PATH))
		for rack: Dictionary in data.racks:
			_racks[rack.id] = rack
	return _racks


## Slot [param slot] of rack [param rack_id], as [member parked] keeps it.
func place_in(rack_id: String, slot: int) -> Dictionary:
	var rack: Dictionary = racks()[rack_id]
	return {"region": rack.region, "at": Vector2(rack.at[0], rack.at[1]) + BikeRack.bike_at(slot, int(rack.slots)),
		"way": BikeRack.WAY, "rack": rack_id, "slot": slot}


## The paint of the bike standing in [param slot] of [param rack] (yours, the
## Bike Share's or a visitor's), or {} if it's empty.
func in_slot(rack: BikeRack, slot: int) -> Dictionary:
	for kind: String in parked:
		if parked[kind].get("rack", "") == rack.id and int(parked[kind].slot) == slot:
			return {} if kind != "own" and put_away() else style(kind)
	if put_away():
		return {}
	if rack.hub:
		return BikePainter.SHARE if slot in fleet[rack.id] else {}
	return BikePainter.PAINTS.get(_guests_in(rack.entry).get(slot, ""), {}) if rack.visited else {}


## Your bikes standing in [param rack]: slot -> kind.
func yours_in(rack: BikeRack) -> Dictionary:
	var out := {}
	for kind: String in parked:
		if parked[kind].get("rack", "") == rack.id and (kind == "own" or not put_away()):
			out[int(parked[kind].slot)] = kind
	return out


## The visitors' bikes in a plain rack today: slot -> paint. They come and go
## from one day to the next, and leave you room for two.
func _guests_in(rack: Dictionary) -> Dictionary:
	var today := (GameClock.year * 4 + GameClock.season) * GameClock.DAYS_PER_SEASON + GameClock.day
	if _guests.get(rack.id, {}).get("day", -1) == today:
		return _guests[rack.id].slots
	var here := {}
	if not rack.get("home", false):
		var dice := RandomNumberGenerator.new()
		dice.seed = hash("%s:%d" % [rack.id, today])
		var free: Array[int] = []
		for slot in int(rack.slots):
			free.append(slot)
		for kind: String in parked:
			if parked[kind].get("rack", "") == rack.id:
				free.erase(int(parked[kind].slot))
		var paints := BikePainter.PAINTS.keys()
		for i in dice.randi_range(0, free.size() - 2):
			here[free.pop_at(dice.randi() % free.size())] = paints[dice.randi() % paints.size()]
	_guests[rack.id] = {"day": today, "slots": here}
	return here


## The slot of [param rack] nearest [param to] (global) that has a bike of the
## Bike Share's waiting in it, or is empty; -1 if none is.
func _nearest_slot(rack: BikeRack, to: Vector2, empty: bool) -> int:
	var best := -1
	var nearest := INF
	for slot in rack.slots:
		var fits: bool = in_slot(rack, slot).is_empty() if empty else slot in fleet[rack.id]
		var off := (rack.global_position + rack.slot_spot(slot)).distance_to(to)
		if fits and off < nearest:
			nearest = off
			best = slot
	return best


## Fills the hubs as the crew leaves them each morning.
func _stock_up() -> void:
	fleet = {}
	for id: String in racks():
		if racks()[id].get("hub", false):
			var full: Array[int] = []
			full.assign(racks()[id].full)
			fleet[id] = full


## A bike of yours, not in a rack, standing near [param rack] ("" if none is):
## one that belongs there first.
func _beside(rack: BikeRack) -> String:
	var found := ""
	var nearest := BESIDE + rack.slots * BikeRack.SPACING / 2.0
	for kind: String in parked:
		if parked[kind].region != rack.entry.region or parked[kind].has("rack") or (kind != "own" and put_away()):
			continue
		var off := (parked[kind].at as Vector2).distance_to(rack.position)
		if off < nearest:
			nearest = off
			found = kind
	return found


## What Use does at [param rack] for you now: {"do", "kind", "slot"}, where
## "do" is "return" (to the Bike Share), "park", "take" (yours, out of it),
## "borrow", "about" (you haven't signed up), "none" (all out), "closed", or
## "" for nothing.
func rack_offer(rack: BikeRack, player: Player) -> Dictionary:
	var with := riding if riding != "" else ""
	if with == "" and player:
		var reach := player.interaction_area.global_position
		var yours := yours_in(rack)
		var best := {"do": ""}
		var nearest := INF
		for slot: int in yours:
			var off := (rack.global_position + rack.slot_spot(slot)).distance_to(reach)
			if off < nearest:
				nearest = off
				best = {"do": "take", "kind": yours[slot], "slot": slot}
		if rack.hub and not put_away():
			var waiting := _nearest_slot(rack, reach, false)
			if waiting >= 0 and signed_up() and (rack.global_position + rack.slot_spot(waiting)).distance_to(reach) < nearest:
				best = {"do": "borrow", "kind": "share", "slot": waiting}
		if best.do != "take":
			with = _beside(rack)
		if with == "":
			if best.do == "" and rack.hub:
				return {"do": "closed" if put_away() else "none" if signed_up() else "about"}
			return best
	return {"do": "return" if rack.hub and with != "own" else "park", "kind": with}


## The rack someone riding at [param at] (global) is pulling up to, or null.
func rack_by(at: Vector2) -> BikeRack:
	for rack: BikeRack in get_tree().get_nodes_in_group("bike_racks"):
		if rack.is_visible_in_tree() and rack.space().grow(RIDE_UP).has_point(at):
			return rack
	return null


func rack_prompt(rack: BikeRack) -> String:
	var offer := rack_offer(rack, _player())
	match offer.do:
		"return":
			return "Return the bike"
		"park":
			return "Park your bike" if offer.kind == "own" else "Park the bike"
		"take":
			return ParkedBike.prompt(offer.kind)
		"borrow":
			return "Borrow a bike"
	return "Bike Share"


## Use, at [param rack].
func use_rack(rack: BikeRack, player: Player) -> void:
	if _busy:
		return
	var offer := rack_offer(rack, player)
	match offer.do:
		"return", "park":
			if player.ride is BikeRide:
				(player.ride as BikeRide).hop_off(rack)
			else:
				_put_in(offer.kind, rack, player)
		"take", "borrow":
			var why := closed_reason(offer.kind)
			if why != "":
				_say(why)
			else:
				_take_out(offer.kind, rack, offer.slot, player)
		"about":
			_say("Tina signs people up for the Bike Share, at the blue canopy in Curry Village. It's free.")
		"none":
			_say("Every bike here is out. The crew fills the racks again overnight.")
		"closed":
			_say(closed_reason())


## Wheels your bike of [param kind] out of [param slot] of [param rack] (at a
## hub, one of the Bike Share's) and gets on it.
func _take_out(kind: String, rack: BikeRack, slot: int, player: Player) -> void:
	if _busy or riding != "" or player.ride:
		return
	_busy = true
	if parked.has(kind) and int(parked[kind].get("slot", -1)) == slot and parked[kind].get("rack", "") == rack.id:
		parked.erase(kind)
	else:
		# borrowed (and if you had one out already, the crew picks that up)
		(fleet[rack.id] as Array).erase(slot)
		parked.erase("share")
	_refresh()
	changed.emit()
	Sound.play("bike_lock", -4.0, 0.04)
	_roll_out(kind, _region_of(rack), rack.global_position + rack.slot_spot(slot), BikeRack.WAY, player, OUT_OF_RACK)


## Wheels a bike of [param kind] from [param from] (global, in [param region])
## to the nearest pavement [param toward] there, and gets on it.
func _roll_out(kind: String, region: Region, from: Vector2, way: Vector2i, player: Player, toward := Vector2.ZERO) -> void:
	var world := _world()
	BikeGround.share = kind != "own"
	var out := BikeGround.nearest(world, from + toward)
	if out == Vector2.INF:
		out = from + toward
	player.facing = Player.facing_for(from - player.global_position, player.facing)
	player.hold_still = WHEEL + HOP
	var bike := await _wheel(kind, region, from, out, way)
	if not is_instance_valid(player) or not is_instance_valid(world):
		# (you left the game with one hand on it)
		_busy = false
		return
	var off := _way_off(world, out, player)
	if bike:
		bike.turn(off)
	await _swing_on(kind, player, out, off)
	if is_instance_valid(bike):
		bike.queue_free()


## Wheels your bike of [param kind], standing by [param rack], into it: back
## to the Bike Share at a hub, or to wait for you.
func _put_in(kind: String, rack: BikeRack, player: Player) -> void:
	if _busy or not parked.has(kind):
		return
	var region := _region_of(rack)
	var from := region.to_global(parked[kind].at)
	var way: Vector2i = parked[kind].way
	var slot := _nearest_slot(rack, from, true)
	var back := rack.hub and kind != "own"
	if slot < 0 and not back:
		_say("There's no room in this rack.")
		_hop(player, player.global_position + _step_down(player, way))
		return
	_busy = true
	if back:
		parked.erase(kind)
		brought_back += 1
		if slot >= 0:
			(fleet[rack.id] as Array).append(slot)
	else:
		parked[kind] = place_in(rack.id, slot)
	if slot >= 0:
		rack.hold(slot)
	_refresh()
	changed.emit()
	if player.global_position.distance_to(from) < 6.0:
		_hop(player, player.global_position + _step_down(player, way))
	else:
		player.facing = Player.facing_for(from - player.global_position, player.facing)
	player.hold_still = WHEEL + 0.05
	# (with every slot full, the crew takes it in from the end of the rack)
	var bike := await _wheel(kind, region, from, rack.global_position + rack.slot_spot(maxi(slot, 0)), BikeRack.WAY)
	if is_instance_valid(bike):
		bike.queue_free()
	_busy = false
	if not is_instance_valid(rack):
		return
	if slot >= 0:
		rack.let_go(slot)
	Sound.play("bike_lock", 0.0, 0.04)
	if back:
		_came_back(kind, rack.id)


## Moves a bike of [param kind] in [param region] from [param from] to
## [param to] (both global) over WHEEL seconds, turned to head [param way],
## and returns it (or null if the area went away meanwhile).
func _wheel(kind: String, region: Region, from: Vector2, to: Vector2, way: Vector2i) -> ParkedBike:
	var bike := ParkedBike.make_wheeled(kind, style(kind), region.to_local(from), way)
	region.entities.add_child(bike)
	var start := bike.position
	var end := region.to_local(to).round()
	var t := 0.0
	while t < 1.0:
		await get_tree().process_frame
		if not is_instance_valid(bike) or not bike.is_inside_tree():
			return null
		if not get_tree().paused:
			t = minf(t + get_process_delta_time() / WHEEL, 1.0)
			bike.position = start.lerp(end, smoothstep(0.0, 1.0, t))
	return bike


## The heading for [param player] to set off on from [param at] (global): along
## the way that's open farthest, turning least from how it stood in the rack.
func _way_off(world: Node, at: Vector2, player: Player) -> Vector2i:
	var best := Vector2i(-1, 0)
	var farthest := -INF
	for heading in BikePainter.HEADINGS:
		var dir := Vector2(heading).normalized()
		var open := BikeGround.room(world, at, dir, 160.0) + dir.dot(Vector2(BikeRack.WAY).normalized()) * 20.0
		if player.test_move(Transform2D(0.0, at), dir * 48.0):
			open -= 160.0
		if open > farthest:
			farthest = open
			best = heading
	return best


## A bike went back to the Bike Share: Tina's errands, or just thanks.
func _came_back(kind: String, rack_id: String) -> void:
	if kind.begins_with(STRAY):
		Stewardship.finish(kind.trim_prefix(STRAY))
		var left := Stewardship.spots_for(STRAYS).size() - Stewardship.count(STRAYS)
		_say("That's the last of the strays. Tina will want to know." if left == 0 else "One stray in. %d to go." % left)
	elif rack_id == DELIVERY_RACK and Stewardship.is_wanted(DELIVERY):
		for spot in Stewardship.spots_for(DELIVERY):
			Stewardship.finish(spot.id)
		_say("Left where people need it. Tina's back at Curry Village, and any bike here will take you.")
	else:
		_say(THANKS[brought_back % THANKS.size()])
	returned.emit(kind, rack_id)


## Where one of Tina's errands (ERRANDS) wants you now, for the map's pin and
## the tracker: {"region", "at"}. That's a bike to fetch (one in area
## [param here] before the rest) or, once you're on it, the rack it goes in.
## {} when there's nothing left to do.
func errand_place(task: String, here := "") -> Dictionary:
	if task == DELIVERY:
		if Stewardship.count(DELIVERY) == Stewardship.spots_for(DELIVERY).size():
			return {}
		if riding == "share":
			return _rack_place(DELIVERY_RACK)
		return parked.get("share", _rack_place(TINAS_RACK))
	if riding.begins_with(STRAY):
		return _nearest_hub()
	var next := {}
	for spot in Stewardship.spots_for(STRAYS):
		if Stewardship.is_done(spot.id):
			continue
		var place: Dictionary = parked.get(STRAY + spot.id, {"region": spot.region, "at": spot.pos})
		if place.region == here:
			return place
		if next.is_empty():
			next = place
	return next


func _rack_place(rack_id: String) -> Dictionary:
	var rack: Dictionary = racks()[rack_id]
	return {"region": rack.region, "at": Vector2(rack.at[0], rack.at[1])}


## The hub nearest you, as [method errand_place] has it.
func _nearest_hub() -> Dictionary:
	var player := _player()
	var region := _region_of(player) if player else null
	var best := _rack_place(TINAS_RACK)
	if region == null or not ValleyAtlas.has(region.region_id):
		return best
	var you := ValleyAtlas.pos(region.region_id) + region.to_local(player.global_position)
	var nearest := INF
	for id: String in fleet:
		var place := _rack_place(id)
		var off := (ValleyAtlas.pos(place.region) + (place.at as Vector2)).distance_to(you)
		if off < nearest:
			nearest = off
			best = place
	return best


# ---------------------------------------------------------- getting on, off

## Takes hold of [param bike], a bike standing by itself. One left off the
## pavement is wheeled onto it first.
func take(bike: ParkedBike, player: Player) -> void:
	var why := closed_reason(bike.kind)
	if why != "":
		_say(why)
		return
	if _busy or riding != "" or player.ride:
		return
	var at := bike.global_position
	BikeGround.share = bike.kind != "own"
	if BikeGround.rideable(_world(), at):
		get_on(bike.kind, player, at, bike.way)
		return
	_busy = true
	var region := _region_of(bike)
	parked.erase(bike.kind)
	_refresh()
	_roll_out(bike.kind, region, at, bike.way, player)


## Swings onto a bike of [param kind] standing at [param at] (global) on
## heading [param way].
func get_on(kind: String, player: Player, at: Vector2, way: Vector2i) -> void:
	if _busy or riding != "" or player.ride:
		return
	_busy = true
	_swing_on(kind, player, at, way)


func _swing_on(kind: String, player: Player, at: Vector2, way: Vector2i) -> void:
	if at.distance_to(player.global_position) > 4.0:
		player.facing = Player.facing_for(at - player.global_position, player.facing)
	var there := await _hop(player, at)
	_busy = false
	if not there or player.ride:
		# something else took you away: it stays where it was, or your own
		# goes home (_settle)
		BikeGround.share = false
		_settle()
		return
	parked.erase(kind)
	_refresh()
	var ride := BikeRide.new()
	ride.kind = kind
	ride.style = style(kind)
	ride.dir = Vector2(way).normalized()
	riding = kind
	player.start_ride(ride)
	Sound.play("bike_stand", -4.0)
	got_on.emit(kind)
	changed.emit()


## BikeRide says you're off it, at the player's own spot: it stands there on
## its stand, and you step down beside it.
func got_down(ride: BikeRide) -> void:
	var player := ride.player
	var kind := ride.kind
	riding = ""
	ridden += ride.gone
	var region := _region_of(player)
	if region:
		parked[kind] = {"region": region.region_id, "at": region.to_local(player.global_position).round(), "way": ride.way}
	_refresh()
	got_off.emit(kind)
	changed.emit()


## Gets off here, then uses [param then] if there's something: a rack takes
## the bike.
func leave_here(then: Node = null) -> void:
	var player := _player()
	if player == null or not player.ride is BikeRide:
		return
	var way := (player.ride as BikeRide).way
	var kind := (player.ride as BikeRide).kind
	player.end_ride()
	if then is BikeRack:
		_put_in(kind, then, player)
		return
	Sound.play("bike_stand")
	_busy = true
	var down := await _hop(player, player.global_position + _step_down(player, way))
	_busy = false
	if down and is_instance_valid(then) and then.is_inside_tree() and then.has_method("interact") and player.can_act:
		then.call("interact", player)


## Where there's room to step down beside the bike, from the player.
func _step_down(player: Player, way: Vector2i) -> Vector2:
	for step: Vector2 in (DOWN_ACROSS if way.x != 0 else DOWN_ALONG):
		if not player.test_move(player.global_transform, step):
			return step
	return Vector2.ZERO


## A little hop of [param player] to [param to] (global). Returns true if they
## got there (nothing took them out of the area meanwhile).
func _hop(player: Player, to: Vector2) -> bool:
	var from := player.global_position
	var parent := player.get_parent()
	player.hold_still = maxf(player.hold_still, HOP + 0.05)
	var t := 0.0
	while t < 1.0:
		await get_tree().process_frame
		if not is_instance_valid(player) or not player.is_inside_tree() or player.get_parent() != parent:
			if is_instance_valid(player):
				player.sprite.offset.y = Player.SPRITE_Y
			return false
		if not get_tree().paused:
			t = minf(t + get_process_delta_time() / HOP, 1.0)
			player.global_position = from.lerp(to, t)
			player.sprite.offset.y = Player.SPRITE_Y - sin(t * PI) * 7.0
	player.sprite.offset.y = Player.SPRITE_Y
	return true


# -------------------------------------------------------------- the world

func _world() -> Node:
	if is_instance_valid(world_override):
		return world_override
	return get_tree().get_first_node_in_group("world") if is_inside_tree() else null


func _player() -> Player:
	var world := _world()
	return world.get("player") as Player if world else null


## The region [param node] stands in.
func _region_of(node: Node) -> Region:
	var up := node.get_parent()
	while up and not up is Region:
		up = up.get_parent()
	return up as Region


## Sets out [param region]'s racks, with what stands by the hubs, and the
## bikes left in it, now and whenever it's laid out again.
func dress(region: Region) -> void:
	if not BikeGround.in_reach(region):
		return
	for rack: Dictionary in racks().values():
		if rack.region != region.region_id:
			continue
		if rack.get("home", false):
			var at := Vector2(rack.at[0], rack.at[1])
			Camp.clear_under(region, Rect2(at - Vector2(64, 34), Vector2(116, 66)))
		region.entities.add_child(BikeRack.make(rack))
		if rack.get("hub", false):
			region.entities.add_child(BikeStand.make(rack))
	region.tree_entered.connect(_put_out.bind(region))
	_put_out(region)


## Stands your bikes that are in [param region], out of a rack, where they
## are, and takes away the ones that aren't.
func _put_out(region: Region) -> void:
	if region.entities == null:
		return
	for child in region.entities.get_children():
		if child is ParkedBike and not child.wheeled and not child.is_queued_for_deletion():
			var spot := _loose(child.kind, region)
			if spot.is_empty() or (spot.at as Vector2).distance_to(child.position) > 1.0 or child.style != style(child.kind):
				region.entities.remove_child(child)
				child.queue_free()
	for kind: String in parked:
		var spot := _loose(kind, region)
		if not spot.is_empty() and not region.entities.has_node("Bike_" + kind.replace(":", "_")):
			region.entities.add_child(ParkedBike.make(kind, style(kind), spot.at, spot.way))


## Where a bike of [param kind] stands loose in [param region], or {}.
func _loose(kind: String, region: Region) -> Dictionary:
	var spot: Dictionary = parked.get(kind, {})
	if spot.is_empty() or spot.region != region.region_id or spot.has("rack") or (kind != "own" and put_away()):
		return {}
	return spot


## The same for every area laid out now.
func _refresh() -> void:
	var world := _world()
	if world == null or world.get("region") == null:
		return
	_put_out(world.region)
	for other: Region in world.laid_neighbors():
		_put_out(other)


# --------------------------------------------------------------- on the way

## The bell: people ahead look round, and animals on the path move off.
func rang(at: Vector2, dir: Vector2) -> void:
	for group in ["travelers", "trail_passers"]:
		for node in get_tree().get_nodes_in_group(group):
			var person := node as Node2D
			if person and person.is_visible_in_tree() and _ahead(at, dir, person.global_position):
				Emote.ambient(person, "surprised")
	get_tree().call_group("wildlife_alarm", "alarm", at + dir * 80.0, 150.0, "ground")


func _ahead(at: Vector2, dir: Vector2, spot: Vector2) -> bool:
	var off := spot - at
	var along := off.dot(dir)
	return along > -20.0 and along < BELL_AHEAD and absf(off.cross(dir)) < BELL_ASIDE


## Pushing on past where the bike may go, toward [param ahead] (global): says
## why not. (That bikes stay off the dirt, only the first few times.)
func told_edge(_ride: BikeRide, world: Node, ahead: Vector2) -> void:
	if not BikeGround.closed_path(world, ahead).is_empty():
		_say("Bike Share bikes stop here. Leave it at the rack and walk up, or come back with a bike of your own.")
		return
	if edge_notes >= 3:
		return
	edge_notes += 1
	_say("Bikes keep to the pavement here. Hop off to go on by foot.")


func _say(text: String) -> void:
	get_tree().call_group("hud", "show_message", text)


# ----------------------------------------------------------------- the days

func _on_day_started() -> void:
	parked.erase("share")
	_stock_up()
	if has_own() and riding != "own":
		# in a rack near where you slept, it's still there; else it's home
		var world := _world()
		var here: String = world.region.region_id if world and world.get("region") else ""
		var spot: Dictionary = parked.get("own", {})
		if here in ["", Park.HOME_REGION, Cabin.ROOM_REGION] or not spot.has("rack"):
			parked.erase("own")
	_settle()
	_refresh()
	changed.emit()


## Sees that no bike has gone astray: your own is at home if it's nowhere
## else, and Tina's strays stand where they were left while she wants them.
func _settle() -> void:
	var moved := false
	if has_own() and riding != "own" and not parked.has("own") and not _busy:
		parked["own"] = place_in(HOME_RACK, 1)
		moved = true
	var wanted := Stewardship.is_wanted(STRAYS)
	for spot in Stewardship.spots_for(STRAYS):
		var kind: String = STRAY + spot.id
		var out := wanted and not Stewardship.is_done(spot.id)
		if out and not parked.has(kind) and riding != kind and not _busy:
			parked[kind] = {"region": spot.region, "at": spot.pos, "way": spot.way}
			moved = true
		elif not out and parked.has(kind):
			parked.erase(kind)
			moved = true
	if moved:
		_refresh()
		changed.emit()


func save_data() -> Dictionary:
	var out := {}
	for kind: String in parked:
		var spot: Dictionary = parked[kind]
		out[kind] = {"region": spot.region, "at": [spot.at.x, spot.at.y], "way": [spot.way.x, spot.way.y]}
		if spot.has("rack"):
			out[kind]["rack"] = spot.rack
			out[kind]["slot"] = spot.slot
	var player := _player()
	if riding != "" and player and player.ride is BikeRide:
		# saved while riding: it's standing beside you when you come back
		var region := _region_of(player)
		var ride := player.ride as BikeRide
		if region:
			var at := region.to_local(player.global_position).round()
			out[riding] = {"region": region.region_id, "at": [at.x, at.y], "way": [ride.way.x, ride.way.y]}
	return {"own_paint": own_paint, "parked": out, "fleet": fleet, "ridden": ridden,
		"brought_back": brought_back, "edge_notes": edge_notes}


func load_data(data: Dictionary) -> void:
	own_paint = str(data.get("own_paint", "poppy"))
	ridden = float(data.get("ridden", 0.0))
	brought_back = int(data.get("brought_back", 0))
	edge_notes = int(data.get("edge_notes", 0))
	riding = ""
	parked = {}
	_guests = {}
	var spots: Dictionary = data.get("parked", {})
	for kind: String in spots:
		var spot: Dictionary = spots[kind]
		var rack := str(spot.get("rack", ""))
		var slot := int(spot.get("slot", 0))
		if racks().has(rack) and slot < int(racks()[rack].slots):
			parked[kind] = place_in(rack, slot)
		elif ValleyAtlas.has(str(spot.get("region", ""))):
			var way := Vector2i(int(spot.way[0]), int(spot.way[1]))
			parked[kind] = {"region": str(spot.region), "at": Vector2(float(spot.at[0]), float(spot.at[1])),
				"way": way if way in BikePainter.HEADINGS else Vector2i(-1, 0)}
	_stock_up()
	var hubs: Dictionary = data.get("fleet", {})
	for id: String in hubs:
		if fleet.has(id):
			fleet[id] = Array((hubs[id] as Array).map(func(slot: float) -> int: return int(slot)), TYPE_INT, "", null)
	_refresh()
	changed.emit()
	# (once the quests are loaded too)
	_settle.call_deferred()
