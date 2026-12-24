extends Node
## Headless test of bikes on the Valley floor (Bikes): the Bike Share's racks
## and your own stand where a bike can get to them, and nothing keeps one off
## the way there; the pavement on file is the pavement on the ground; Tina
## signs you up and it's free; a bike goes faster than your legs, coasts, and
## stays off the grass; you can leave it anywhere, take it up again, and give
## it back at any hub; her two errands count; your own bike comes home, takes
## its paint and may go on up the Mirror Lake road; snow puts them all away;
## and every bike is where you left it when you load.
## Run: godot --headless --path . res://tests/bikes_test.tscn
## Exit code is the number of failed checks. Uses its own save file.

const Terrain := preload("res://scripts/world/terrain.gd")
const Poses := preload("res://tools/blender/bikes/poses.gd")
## The tiles the ground painter paves (tools/bikes/pavement.py, PAVEMENT).
const PAVED_TILES := [Terrain.ROAD, Terrain.PARKING, Terrain.PAVED, Terrain.BUILT, Terrain.BRIDGE]
## The painter moves a road's edge, or carries a path across a dirt crossing,
## this many tiles off the grid's steps at most.
const EDGE := 3
const KEYS := ["move_left", "move_right", "move_up", "move_down", "run"]
## The rides by the clock aside, the test plays this much faster.
const SPED_UP := 3.0
## Where to arrive in the areas with no "arrival".
const ARRIVE := {"lamon_homestead": "home", "the_ahwahnee": "west_road"}

var failures := 0
var world: Node
var player: Player


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	Settings.tips = false
	SaveManager.save_path = "user://bikes_test_save.json"
	SaveManager.delete_save()
	test_racks()
	test_pavement()
	test_ways()
	test_colors()
	test_rider()
	world = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await _frames(3)
	player = world.player
	NewGame.reset()
	Park.open_world = true
	GameClock.paused = true
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 5
	Engine.time_scale = SPED_UP
	await test_sign_up()
	await test_riding()
	await test_leaving_it()
	await test_giving_it_back()
	await test_errands()
	await test_your_own()
	await test_nights()
	await test_snow()
	await test_saving()
	test_new_game()
	Engine.time_scale = 1.0
	_let_go()
	await test_quitting()
	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


# ---------------------------------------------------------- on paper

func test_racks() -> void:
	var hubs := 0
	for id: String in Bikes.racks():
		var rack: Dictionary = Bikes.racks()[id]
		check(ValleyAtlas.has(rack.region) and BikeRack.HOOPS.has(int(rack.slots)), "%s is a rack on the Valley floor" % id)
		if rack.get("hub", false):
			hubs += 1
			check(rack.has("sign") != rack.has("stand") and not rack.full.is_empty() and rack.full.size() < int(rack.slots)
					and rack.full.all(func(slot: float) -> bool: return slot < rack.slots), "%s has a board, bikes, and room for one more" % id)
	check(hubs == 3, "three hubs (%d)" % hubs)
	for id: String in ["village", "camp_4", Bikes.TINAS_RACK]:
		check(Bikes.racks()[id].get("hub", false), "%s is one of them" % id)
	check(Bikes.racks()[Bikes.HOME_RACK].region == Park.HOME_REGION, "and there's a rack at home for yours")
	check(Bikes.racks().values().filter(func(r: Dictionary) -> bool: return r.has("stand")).size() == 1, "Tina has one canopy")


## The pavement on file against the tiles as they are now: what's well inside
## a paved patch must be on it, and what's well clear of any mustn't.
func test_pavement() -> void:
	for id: String in ValleyAtlas.ids():
		var region: Region = (load("res://scenes/regions/%s.tscn" % id) as PackedScene).instantiate()
		var ground := region.get_ground()
		var feet: Array = _laid(id).get("foot", []).map(func(box: Array) -> Rect2i: return Rect2i(box[0], box[1], box[2] - box[0], box[3] - box[1]))
		var lost := 0
		var extra := 0
		var where := ""
		for cell: Vector2i in ground.get_used_cells():
			var spot := (Vector2(cell) + Vector2(0.5, 0.5)) * 32.0
			var on := Pavement.at(id, spot)
			if on == _paved_tile(ground, cell) or feet.any(func(area: Rect2i) -> bool: return area.has_point(cell)):
				continue
			var far := true
			for y in range(-EDGE, EDGE + 1):
				for x in range(-EDGE, EDGE + 1):
					far = far and _paved_tile(ground, cell + Vector2i(x, y)) != on
			if far:
				lost += int(not on)
				extra += int(on)
				where = " (%s)" % spot
		region.free()
		check(lost + extra == 0, "%s's pavement on file is the ground's: %d squares missing, %d too many%s%s" % [id, lost, extra, where,
				"" if lost + extra == 0 else ". Run tools/bikes/pavement.py"])


func _paved_tile(ground: TileMapLayer, cell: Vector2i) -> bool:
	return ground.get_cell_source_id(cell) >= 0 and ground.get_cell_atlas_coords(cell).y in PAVED_TILES


## Every rack and every stray can be ridden to and from, and the Bike Share's
## bikes stop at the foot of the Mirror Lake road.
func test_ways() -> void:
	var share := BikeNetwork.new(true)
	var own := BikeNetwork.new(false)
	var hub: Dictionary = Bikes.racks()[Bikes.TINAS_RACK]
	var from := Vector2(hub.at[0], hub.at[1])
	for id: String in Bikes.racks():
		var rack: Dictionary = Bikes.racks()[id]
		var at := Vector2(rack.at[0], rack.at[1])
		var rides: bool = share.way(hub.region, from, rack.region, at).size() > 0 or id == Bikes.TINAS_RACK
		check(own.way(hub.region, from, rack.region, at).size() > 0 or id == Bikes.TINAS_RACK, "you can ride your own bike from Curry Village to %s" % rack.name)
		if id == "mirror_lake":
			check(not rides, "but the Bike Share's can't go up to the lake")
		else:
			check(rides, "and one of the Bike Share's")
	for spot in Stewardship.spots_for(Bikes.STRAYS):
		check(share.way(spot.region, spot.pos, hub.region, from).size() > 0, "%s can be ridden back to Tina" % spot.id)
		var region: Region = (load("res://scenes/regions/%s.tscn" % spot.region) as PackedScene).instantiate()
		var tile: int = region.get_ground().get_cell_atlas_coords(Vector2i((spot.pos / 32.0).floor())).y
		region.free()
		check(not tile in Terrain.SOLID and tile != Terrain.CREEK, "and stands on dry ground")


func test_colors() -> void:
	check(Bikes.PAINTS.keys() == BikePainter.PAINTS.keys(), "every paint has a name")
	var menu := CampPiece.paint_menu()
	check(menu.options.size() == Bikes.PAINTS.size() + 1 and menu.options[-1] == "Done", "the paint cans offer each of them (%s)" % ", ".join(menu.options))
	check(menu.icons.size() == menu.options.size() and menu.details.size() == menu.options.size(), "with a can and a picture of each")
	check(CampPiece.PAINT_CANS.get_width() == Bikes.PAINTS.size() * 32, "one can to a color")


## The rider's layers (tools/blender/bikes/rider.py) are baked for every top
## there is, and for the bike as it's painted now.
func test_rider() -> void:
	var size := Vector2(BikeRider.TOPS.size() * BikeRider.FW, BikePainter.HEADINGS.size() * BikeRider.TALL)
	var missing: Array[String] = []
	for file in ResourceLoader.list_directory(FigurePainter32.KIT):
		if file.begins_with("top_"):
			var layer := BikeRider.ON_BIKE + file
			if not ResourceLoader.exists(layer) or (load(layer) as Texture2D).get_size() != size:
				missing.append(file)
	check(missing.is_empty(), "every top can be ridden in%s" % ("" if missing.is_empty() else ", but for " + ", ".join(missing)))
	var rider := BikeRider.new(PlayerLook.look(), BikePainter.SHARE)
	var off := {"hands": 0, "feet": 0}
	for way in BikePainter.HEADINGS:
		for pose: Array in BikeRider.LEGS:
			rider.sit(way, pose[0], pose[1])
			var spots := Poses.place(way, pose[0], pose[1])
			for kind: String in off:
				# side on, the far one is behind the bike and the other leg
				for side: int in ([0, 1] if way.x == 0 else [1 if way.x < 0 else 0]):
					var at: Array = spots[kind][side]
					var column: float = at[0] * (1.0 if way.y > 0 else -1.0) + BikeRider.FW / 2.0
					if way.x != 0:
						column = BikeRider.MIDDLE - at[2] if way.x < 0 else BikeRider.FW - 1 - BikeRider.MIDDLE + at[2]
					# (from behind, a hand can be out of sight past its own sleeve)
					off[kind] += int(not _painted(rider, Vector2(column, at[1]), kind == "hands" and way != Vector2i.UP))
	check(off.hands == 0, "your hands are on the grips (%d aren't)" % off.hands)
	check(off.feet == 0, "and your feet on the pedals or the ground (%d aren't)" % off.feet)


## Whether [param rider]'s frame has something within a pixel or two of
## [param at], [param bare] skin if asked.
func _painted(rider: BikeRider, at: Vector2, bare: bool) -> bool:
	var box := Rect2i(Vector2i((at - Vector2(1.5, 1.5)).round()), Vector2i(4, 4)).intersection(Rect2i(0, 0, BikeRider.FW, BikeRider.TALL))
	for y in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			var i := rider.pixels()[y * BikeRider.FW + x]
			if i >= 0 and (not bare or i < FigurePainter32.SKIN_TONES):
				return true
	return false


# ------------------------------------------------------- in the Valley

func test_sign_up() -> void:
	await _go("curry_village")
	var rack := _rack("curry")
	check(rack != null and rack.is_visible_in_tree() and _stand("curry").visible, "Tina's rack and her canopy stand at Curry Village")
	_stand_at(rack, 1)
	check(Bikes.rack_offer(rack, player).do == "about", "until she signs you up, the rack only says who to ask")
	Bikes.use_rack(rack, player)
	check(Bikes.riding == "" and not Bikes.signed_up(), "and you can't take a bike")
	var held := Inventory.items.duplicate(true)
	var said := QuestLog.talk_to("tina")
	check(Bikes.signed_up() and QuestLog.active.has("tina_borrowed_wheels"), "Tina signs you up and gives you an errand")
	check(said.any(func(line: Dictionary) -> bool: return line.text.contains("signed up for the Bike Share")), "you're told so")
	check(said.any(func(line: Dictionary) -> bool: return line.text.contains("Yosemite Conservancy")), "and whose bikes they are")
	check(Inventory.items == held, "it costs nothing")
	check(Bikes.errand_place(Bikes.DELIVERY) == {"region": "curry_village", "at": Vector2(2290, 1152)}, "the errand points at her rack first")
	check(Bikes.rack_offer(rack, player).do == "borrow" and rack.get_prompt() == "Borrow a bike", "now the rack lends you one")
	var before: Array = Bikes.fleet["curry"].duplicate()
	await _use_rack(rack)
	check(Bikes.riding == "share" and player.ride is BikeRide, "and you're on it")
	check(Bikes.fleet["curry"].size() == before.size() - 1, "one fewer stands in the rack")
	check(BikeGround.rideable(world, player.global_position), "it starts on the pavement")
	check(Bikes.errand_place(Bikes.DELIVERY).region == "yosemite_village", "and the errand points at the Village's rack")


func test_riding() -> void:
	await _ride_from("the_ahwahnee", Vector2(260, 1864), "share", Vector2i(1, 0))
	var ride := player.ride as BikeRide
	check(ride != null, "on the road to the Ahwahnee")
	if ride == null:
		return
	Engine.time_scale = 1.0 # (sped up, each tick is a longer step)
	var start := player.global_position
	_hold(["move_right"])
	await _seconds(2.0)
	var cruise := ride.speed
	check(cruise > Player.SPEED * Player.RUN_BOOST, "pedaling along (%d) beats running (%d)" % [cruise, Player.SPEED * Player.RUN_BOOST])
	_hold(["move_right", "run"])
	var bare := await _bare_edges(1.2)
	check(ride.speed > cruise + 20.0, "and pedaling hard is faster still (%d)" % ride.speed)
	check(bare == 0, "the clouds' shade keeps up with the view (%d frames with a bare edge)" % bare)
	var fast := ride.speed
	_let_go()
	await _seconds(1.0)
	check(not ride.pedaling and ride.speed > fast * 0.5 and ride.speed < fast, "let go and it coasts (%d)" % ride.speed)
	check(player.global_position.x > start.x + 600.0, "it's come a good way (%d)" % (player.global_position.x - start.x))
	# pushed at the grass, it stays on the pavement
	_hold(["move_up"])
	var off := 0
	for i in 90:
		await get_tree().physics_frame
		off += int(not BikeGround.rideable(world, player.global_position, BikeGround.VERGE + 4.0))
	_let_go()
	check(off == 0, "it never leaves the pavement for the grass (%d ticks off it)" % off)
	check(Bikes._ahead(Vector2.ZERO, Vector2.RIGHT, Vector2(120, 20)) and not Bikes._ahead(Vector2.ZERO, Vector2.RIGHT, Vector2(-120, 0)), "the bell is for people ahead, not behind")
	check(ride._voice.ring() and not ride._voice.ring(), "it rings, and not twice at once")
	Engine.time_scale = SPED_UP


func test_leaving_it() -> void:
	var ride := player.ride as BikeRide
	if ride == null:
		return
	ride.hop_off()
	await _until(func() -> bool: return player.ride == null and not Bikes._busy)
	check(Bikes.riding == "" and Bikes.parked.has("share"), "hop off anywhere and it stands there")
	var left := world.region.entities.get_node_or_null("Bike_share") as ParkedBike
	check(left != null and left.position == Bikes.parked["share"].at, "on its stand, where you got off")
	if left == null:
		return
	check(left.get_prompt() == "Ride the bike", "ready when you are")
	check(player.global_position.distance_to(left.global_position) > 8.0, "you're beside it and not in it")
	check(Bikes.errand_place(Bikes.DELIVERY).at == Bikes.parked["share"].at, "the errand's pin waits with it")
	Bikes.take(left, player)
	await _until(func() -> bool: return player.ride != null and not Bikes._busy)
	check(Bikes.riding == "share" and not Bikes.parked.has("share"), "and you can ride on")


func test_giving_it_back() -> void:
	await _ride_from("yosemite_village", Vector2(3528, 1372), "share", Vector2i(1, 0))
	var rack := _rack("village")
	var ride := player.ride as BikeRide
	check(ride != null and ride.target(null) == rack, "ride up to a hub and it takes the bike")
	if ride == null:
		return
	check(rack.get_prompt() == "Return the bike", "to give back")
	var before: int = Bikes.fleet["village"].size()
	ride.interact(player) if ride.target(null) == ride else rack.interact(player)
	await _until(func() -> bool: return player.ride == null and not Bikes._busy)
	check(Bikes.riding == "" and not Bikes.parked.has("share") and Bikes.brought_back == 1, "it's the Bike Share's again")
	check(Bikes.fleet["village"].size() == before + 1, "one more in the Village's rack")
	check(Stewardship.count(Bikes.DELIVERY) == 1 and Bikes.errand_place(Bikes.DELIVERY).is_empty(), "and Tina's errand is done")


func test_errands() -> void:
	QuestLog.talk_to("tina")
	check(QuestLog.is_completed("tina_borrowed_wheels") and Inventory.count("bike_share_cap") == 1, "she gives you a cap for it")
	QuestLog.talk_to("tina")
	check(QuestLog.active.has("tina_strays"), "then she's three bikes short")
	var strays := Bikes.parked.keys().filter(func(kind: String) -> bool: return kind.begins_with(Bikes.STRAY))
	check(strays.size() == 3, "and there they stand (%s)" % ", ".join(strays))
	var done := 0
	for spot in Stewardship.spots_for(Bikes.STRAYS):
		var kind: String = Bikes.STRAY + spot.id
		check(Bikes.errand_place(Bikes.STRAYS, spot.region).region == spot.region, "in %s the pin is on the one there" % spot.region)
		await _go(spot.region)
		var bike := world.region.entities.get_node_or_null("Bike_" + kind.replace(":", "_")) as ParkedBike
		check(bike != null, "a bike is lying about at %s" % spot.id)
		if bike == null:
			continue
		player.global_position = bike.global_position + Vector2(0, 18)
		await _frames(2)
		Bikes.take(bike, player)
		await _until(func() -> bool: return player.ride != null and not Bikes._busy)
		check(Bikes.riding == kind and BikeGround.rideable(world, player.global_position), "you can ride it off from there")
		check(Bikes.errand_place(Bikes.STRAYS).region in ["yosemite_village", "curry_village"], "and the pin moves to a rack")
		# (the ride itself is test_ways's: the rest of the way in one step)
		await _go("curry_village")
		var rack := _rack("curry")
		Bikes.parked[kind] = {"region": "curry_village", "at": rack.position + Vector2(0, 40), "way": Vector2i(1, 0)}
		Bikes._refresh()
		player.global_position = rack.global_position + Vector2(0, 54)
		await _frames(2)
		check(Bikes.rack_offer(rack, player).do == "return", "standing by the rack with it, you can give it back")
		await _use_rack(rack)
		done += 1
		check(Stewardship.count(Bikes.STRAYS) == done and not Bikes.parked.has(kind), "%d of 3 in" % done)
	check(not Bikes.has_own(), "nothing's yours yet")
	QuestLog.talk_to("tina")
	check(QuestLog.is_completed("tina_strays") and Bikes.has_own(), "bring in all three and one of the old fleet is yours")


func test_your_own() -> void:
	check(Bikes.own_at_home() and Bikes.parked["own"].get("rack", "") == Bikes.HOME_RACK, "it's at home, in a rack of its own")
	await _go(Park.HOME_REGION)
	var rack := _rack(Bikes.HOME_RACK)
	check(rack != null and rack.visible and rack._bikes[int(Bikes.parked["own"].slot)].visible, "you can see it there")
	var was := rack._bikes[int(Bikes.parked["own"].slot)].texture
	Bikes.repaint("lupine")
	check(Bikes.own_paint == "lupine" and rack._bikes[int(Bikes.parked["own"].slot)].texture != was, "paint it, and it's that color")
	Bikes.repaint("no such paint")
	check(Bikes.own_paint == "lupine", "from the cans she left, and no others")
	_stand_at(rack, int(Bikes.parked["own"].slot))
	check(rack.get_prompt() == "Ride your bike", "it's yours to ride")
	await _use_rack(rack)
	check(Bikes.riding == "own" and not Bikes.own_at_home(), "off you go, and there's nothing at home to paint")
	check(not BikeGround.share, "on your own bike no path is closed")
	await _go("tenaya_creek")
	var closed: Dictionary = {}
	for path: Dictionary in _laid("tenaya_creek").paths:
		if path.get("own_only", false):
			closed = path
	check(not closed.is_empty(), "the Mirror Lake road past the racks is for your own bike")
	if not closed.is_empty():
		var line: Array = closed.line
		var middle: Array = line[line.size() / 2]
		var on: Vector2 = world.region.to_global(Vector2(middle[0], middle[1]))
		BikeGround.share = true
		var barred := BikeGround.rideable(world, on) or BikeGround.closed_path(world, on).is_empty()
		BikeGround.share = false
		check(not barred and BikeGround.rideable(world, on), "the Bike Share's stop there and yours goes on")


func test_nights() -> void:
	await _go("curry_village")
	Bikes.fleet["curry"].clear()
	Bikes.parked["share"] = {"region": "happy_isles", "at": Vector2(1200, 700), "way": Vector2i(1, 0)}
	Bikes.parked["own"] = {"region": "happy_isles", "at": Vector2(1100, 700), "way": Vector2i(1, 0)}
	Bikes._on_day_started()
	check(not Bikes.parked.has("share") and Bikes.fleet["curry"] == _full("curry"), "overnight the crew brings in what was left out and fills the racks")
	check(Bikes.own_at_home(), "and your own bike, left lying about, is back home")
	Bikes.parked["own"] = Bikes.place_in("curry_store", 0)
	Bikes._on_day_started()
	check(Bikes.parked["own"].get("rack", "") == "curry_store", "left in a rack near where you sleep, it's there in the morning")
	# visitors' bikes come and go by day, and leave you room
	var rack := _rack("curry_lodge")
	var most := 0
	for day in range(1, 15):
		GameClock.day = day
		rack.visited = true
		rack.refresh()
		var there := range(rack.slots).filter(func(slot: int) -> bool: return not Bikes.in_slot(rack, slot).is_empty()).size()
		most = maxi(most, there)
		if there > rack.slots - 2:
			check(false, "there's room for you in a plain rack (day %d)" % day)
	check(most > 0, "some days a visitor's bike is in a plain rack")
	rack.visited = false
	check(range(rack.slots).all(func(slot: int) -> bool: return Bikes.in_slot(rack, slot).is_empty()), "and at night none is")
	GameClock.day = 5


func test_snow() -> void:
	GameClock.season = GameClock.Season.WINTER
	GameClock.day = 14
	check(Bikes.put_away(), "a snowy winter morning puts the bikes away")
	Bikes._on_day_started()
	await _go("curry_village")
	var rack := _rack("curry")
	check(range(rack.slots).all(func(slot: int) -> bool: return not rack._bikes[slot].visible), "the hub's rack is empty")
	check(not _stand("curry").visible, "and Tina's canopy is folded away")
	_stand_at(rack, 0)
	check(Bikes.rack_offer(rack, player).do == "closed", "the rack says why")
	Bikes.use_rack(rack, player)
	check(Bikes.riding == "", "and lends nothing")
	check(Bikes.has_own() and Bikes.closed_reason("own") != "", "your own waits for the thaw too")
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 5
	Bikes._on_day_started()
	check(not Bikes.put_away() and _stand("curry").visible and Bikes.fleet["curry"] == _full("curry"), "and in summer they're all back")


func test_saving() -> void:
	await _ride_from("curry_village", Vector2(900, 1300), "own", Vector2i(1, 0))
	Bikes.parked["share"] = Bikes.place_in("happy_isles", 2)
	Bikes.fleet["camp_4"].clear()
	Bikes.ridden = 1234.0
	var at := world.region.to_local(player.global_position) as Vector2
	var saved: Dictionary = JSON.parse_string(JSON.stringify(Bikes.save_data()))
	player.end_ride()
	await _frames(2)
	Bikes.start_new_game()
	Bikes.load_data(saved)
	check(Bikes.own_paint == "lupine" and Bikes.ridden == 1234.0 and Bikes.fleet["camp_4"].is_empty(), "paint, miles and racks come back from the save")
	check(Bikes.riding == "" and Bikes.parked["own"].region == "curry_village" and (Bikes.parked["own"].at as Vector2).distance_to(at) < 2.0, "a bike you were on stands where you saved")
	check(Bikes.parked["share"].rack == "happy_isles" and int(Bikes.parked["share"].slot) == 2, "and one in a rack is in that rack")
	Bikes.load_data({})
	check(Bikes.riding == "" and Bikes.fleet["curry"] == _full("curry"), "a save from before the bikes loads with the racks full")


func test_new_game() -> void:
	NewGame.reset()
	check(Bikes.parked.is_empty() and Bikes.own_paint == "poppy" and not Bikes.signed_up() and not Bikes.has_own(), "a new game starts with no bike of any kind")


## Quitting to the title mid-ride: the world goes, with you still on the bike.
func test_quitting() -> void:
	await _ride_from("curry_village", Vector2(900, 1300), "own", Vector2i(1, 0))
	var sounds := Bikes.get_child_count()
	world.queue_free()
	await _frames(3)
	check(sounds == 1 and Bikes.get_child_count() == 0, "the riding sounds go with it when you quit mid-ride")


# ------------------------------------------------------------- helpers

## What data/park/bike_paths.json lays in area [param id].
func _laid(id: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(BikePaths.PATH)).areas.get(id, {})


func _go(id: String) -> void:
	await world.go_to_region(id, ARRIVE.get(id, "arrival"))
	await _until(func() -> bool: return not world._busy)
	await _frames(4)


func _rack(id: String) -> BikeRack:
	return world.region.entities.get_node_or_null(BikeRack.node_name(id)) as BikeRack


func _stand(id: String) -> BikeStand:
	return world.region.entities.get_node_or_null("BikeStand_" + id) as BikeStand


func _full(id: String) -> Array:
	return Bikes.racks()[id].full.map(func(slot: float) -> int: return int(slot))


## Puts you in front of slot [param slot] of [param rack], facing it.
func _stand_at(rack: BikeRack, slot: int) -> void:
	player.global_position = rack.global_position + rack.slot_spot(slot) + Vector2(0, 24)
	player.facing = Vector2i.UP
	player.interaction_area.position = Vector2(0, -24)


func _use_rack(rack: BikeRack) -> void:
	Bikes.use_rack(rack, player)
	await _until(func() -> bool: return not Bikes._busy)
	await _frames(2)


## Puts you on a bike of [param kind] at [param at] in area [param id].
func _ride_from(id: String, at: Vector2, kind: String, way: Vector2i) -> void:
	await _go(id)
	if player.ride:
		player.end_ride()
	Bikes.parked.erase(kind)
	var spot := BikeGround.nearest(world, world.region.to_global(at))
	player.global_position = spot
	await _frames(2)
	player.can_act = true
	Bikes.get_on(kind, player, spot, way)
	await _until(func() -> bool: return player.ride != null and not Bikes._busy)


## Waits [param seconds] at a slow computer's 30 frames a second. How many of
## them left part of the view out from under the clouds' shade (-1: there was
## no shade to look at).
func _bare_edges(seconds: float) -> int:
	var shade: CloudShadows = world.get_node("CloudShadows")
	var camera: Camera2D = player.get_node("Camera")
	var size := camera.get_viewport_rect().size / camera.zoom
	var count := [0]
	var look := func() -> void:
		count[0] += int(not shade._view.encloses(Rect2(camera.get_screen_center_position() - size / 2.0, size)))
	Engine.max_fps = 30
	get_tree().process_frame.connect(look)
	await _seconds(seconds)
	get_tree().process_frame.disconnect(look)
	Engine.max_fps = 0
	return count[0] if shade.visible else -1


func _hold(keys: Array) -> void:
	for key: String in KEYS:
		if key in keys:
			Input.action_press(key)
		else:
			Input.action_release(key)


func _let_go() -> void:
	_hold([])


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


## Waits [param seconds] of the game's own time.
func _seconds(seconds: float) -> void:
	for i in roundi(seconds * Engine.physics_ticks_per_second / Engine.time_scale):
		await get_tree().physics_frame


## Waits until [param done], or four seconds.
func _until(done: Callable) -> void:
	for i in 4 * Engine.physics_ticks_per_second:
		if done.call():
			return
		await get_tree().physics_frame
