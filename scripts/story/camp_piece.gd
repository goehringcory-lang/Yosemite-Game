class_name CampPiece
extends Node2D
## One thing at the Guardian's camp (Camp.PIECES): the chest, the canvas
## tent, the lantern, the keepsake shelf, the summit cairn and the rest. It
## isn't there until you have it, and then it stays. Look at it to read where
## it came from; the chest opens to put things away and take them out.
##
## It draws itself in the sprites' pixel style (shaded from the upper left,
## a dark rim), so the homestead map never needs a rebuild. Some pieces show
## what you've done: your rope on the gear rack, a stone for each summit, the
## outline of your best fish, a keepsake for every main-line quest.

const NAME_PREFIX := "Camp_"
## The chest's menu shows this many things a page.
const PAGE := 6

## A Camp.PIECES entry.
var piece: Dictionary = {}

var _hitbox: Area2D
var _body: StaticBody2D
var _busy := false


## [param at] places it somewhere other than its "pos" (things that live in
## the cabin pass their "room" spot).
static func make(for_piece: Dictionary, at := Vector2.INF) -> CampPiece:
	var node := CampPiece.new()
	node.piece = for_piece
	node.name = node_name(for_piece.id)
	node.position = for_piece.pos if at == Vector2.INF else at
	return node


## True for things hung on the cabin's back wall (their feet are the foot of
## the wall; you look at them from the floor below).
func on_wall() -> bool:
	return piece.get("wall", false)


static func node_name(id: String) -> String:
	return NAME_PREFIX + id


## Footprint (solid) and reach, by piece. Small things you can walk round
## have no body.
const FOOTPRINT := {
	"chest": Vector2(26, 10), "gear_rack": Vector2(36, 8), "wall_tent": Vector2(0, 0),
	"keepsake_shelf": Vector2(44, 8), "print": Vector2(14, 6), "hammock": Vector2(70, 10),
	"bird_bath": Vector2(22, 8), "woodpile": Vector2(40, 12), "bear_box": Vector2(30, 10),
	"fish_board": Vector2(8, 6), "press_frames": Vector2(80, 6), "summit_cairn": Vector2(22, 8), "curio_shelf": Vector2(30, 8),
	"guardian_sign": Vector2(10, 6), "lantern": Vector2(6, 6),
	"field_table": Vector2(34, 10), "string_lights": Vector2(0, 0),
	"workbench": Vector2(38, 10), "hearth_kettle": Vector2(12, 6),
	"hill_study": Vector2(14, 6),
	"apple_tree": Vector2(12, 8), "kitchen_garden": Vector2(76, 10), "rock_garden": Vector2(56, 10),
	"redbud": Vector2(8, 6), "food_pole": Vector2(8, 6), "root_cellar": Vector2(46, 12),
	"rope_hooks": Vector2(6, 6), "iron_board": Vector2(34, 8), "topo_board": Vector2(28, 8),
	"tent_trunk": Vector2(22, 8), "rescue_litter": Vector2(30, 8), "sar_peg": Vector2(6, 6),
	"ice_pegs": Vector2(26, 6), "drying_line": Vector2(0, 0),
	"anvil": Vector2(18, 8), "wall_hammer": Vector2(6, 6), "range_pole": Vector2(6, 6),
	"glacier_chart": Vector2(28, 8),
	"candle_lantern": Vector2(6, 6), "canyon_staff": Vector2(6, 6), "smoke_rack": Vector2(26, 8), "dip_net": Vector2(6, 6),
	"scope_log": Vector2(12, 6), "rim_compass": Vector2(8, 6), "polish_slate": Vector2(16, 8),
	"lily_bed": Vector2(20, 6), "sedge_trough": Vector2(50, 10), "bike_rack": Vector2(34, 10),
	"snow_stake": Vector2(6, 6), "cider_press": Vector2(24, 8), "grafted_row": Vector2(44, 6), "long_table": Vector2(52, 8),
	"old_skis": Vector2(10, 6), "second_chair": Vector2(16, 6), "trail_post": Vector2(8, 6),
}
## How wide the things hung on the cabin wall are.
const WALL_WIDTH := {"fish_board": 30.0, "press_frames": 32.0}
## Pixels from a new thing you walk within for it to count as seen.
const SEEN_REACH := 72.0
## How high over each thing its "new" twinkle hangs.
const TWINKLE_HEIGHT := {"apple_tree": 70.0, "redbud": 54.0, "food_pole": 62.0, "drying_line": 40.0, "kitchen_garden": 34.0,
	"snow_stake": 52.0, "old_skis": 52.0, "trail_post": 40.0, "cider_press": 40.0}


func _ready() -> void:
	z_index = 0
	var foot: Vector2 = Vector2.ZERO if on_wall() else FOOTPRINT.get(piece.id, Vector2.ZERO)
	if foot.x > 0.0:
		_body = StaticBody2D.new()
		_body.name = "Body"
		_body.collision_mask = 0
		var solid := CollisionShape2D.new()
		var solid_rect := RectangleShape2D.new()
		solid_rect.size = foot
		solid.shape = solid_rect
		solid.position = Vector2(0, -foot.y / 2.0)
		_body.add_child(solid)
		add_child(_body)
	if piece.id != "wall_tent" and piece.id != "pot_crane":
		_hitbox = Area2D.new()
		_hitbox.name = "Hitbox"
		_hitbox.collision_layer = 4
		_hitbox.collision_mask = 0
		_hitbox.monitoring = false
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(maxf(foot.x + 16.0, 32.0), 36) if not on_wall() else Vector2(maxf(WALL_WIDTH.get(piece.id, 24.0) + 8.0, 32.0), 36)
		shape.shape = rect
		# a wall thing is looked at from the floor in front of it
		shape.position = Vector2(0, 10) if on_wall() else Vector2(0, -14)
		_hitbox.add_child(shape)
		add_child(_hitbox)
	if piece.id == "lantern" or piece.id == "string_lights":
		var light := PointLight2D.new()
		light.name = "NightLight"
		light.set_script(load("res://scripts/world/night_light.gd"))
		light.position = Vector2(0, -34)
		light.set("radius", 145.0 if piece.id == "string_lights" else 110.0)
		light.set("strength", 0.95 if piece.id == "string_lights" else 0.9)
		light.set("flicker", 0.05 if piece.id == "string_lights" else 0.12)
		add_child(light)
	Camp.changed.connect(_refresh)
	QuestLog.changed.connect(_refresh)
	GameClock.day_started.connect(queue_redraw.unbind(3))
	Gear.changed.connect(_refresh)
	Herbarium.changed.connect(_refresh)
	Achievements.changed.connect(_refresh)
	if piece.id == "curio_shelf":
		Finds.changed.connect(_refresh)
	GameClock.time_changed.connect(queue_redraw.unbind(2))
	_refresh()


func is_shown() -> bool:
	# gear that went to camp needs somewhere to hang, rack or no rack yet,
	# and so does the backpacking pack when you take it off
	return Camp.has(piece.id) or (piece.id == "gear_rack" and (Gear.any_cached() or Gear.count(Backpacking.PACK) > 0))


func _refresh() -> void:
	var shown := is_shown()
	visible = shown
	if _hitbox:
		_hitbox.set_deferred("monitorable", shown)
	if _body:
		_body.process_mode = Node.PROCESS_MODE_INHERIT if shown else Node.PROCESS_MODE_DISABLED
		for child in _body.get_children():
			(child as CollisionShape2D).set_deferred("disabled", not shown)
	if piece.id == "curio_shelf":
		_curio_sprites()
	queue_redraw()


var _twinkle := 0.0


func _process(delta: float) -> void:
	if not Camp.is_new(piece.id) or not is_shown():
		return
	_twinkle += delta
	if fmod(_twinkle, 0.25) < delta:
		queue_redraw()
	var scene := get_tree().get_first_node_in_group("world")
	var player: Node2D = scene.get("player") if scene else null
	if player and player.is_inside_tree() and is_inside_tree() and player.global_position.distance_to(global_position) < SEEN_REACH:
		Camp.mark_seen(piece.id)
		Sparkle.burst(get_parent(), global_position + Vector2(0, -_twinkle_height()), Sparkle.GLOW)
		queue_redraw()


func _twinkle_height() -> float:
	return 60.0 if on_wall() else TWINKLE_HEIGHT.get(piece.id, 30.0)


## A little four-point star over a thing you haven't gone to see yet.
func _draw_twinkle() -> void:
	if not Camp.is_new(piece.id):
		return
	var big := int(_twinkle * 4.0) % 2 == 0
	var c := Vector2(0, -_twinkle_height() - 6.0)
	var arm := 5.0 if big else 4.0
	draw_rect(Rect2(c + Vector2(-1, -arm - 1), Vector2(3, arm * 2 + 3)), INK)
	draw_rect(Rect2(c + Vector2(-arm - 1, -1), Vector2(arm * 2 + 3, 3)), INK)
	draw_rect(Rect2(c + Vector2(0, -arm), Vector2(1, arm * 2 + 1)), FLAME_HI)
	draw_rect(Rect2(c + Vector2(-arm, 0), Vector2(arm * 2 + 1, 1)), FLAME_HI)
	draw_rect(Rect2(c, Vector2(1, 1)), Color.WHITE)


func get_prompt() -> String:
	if Camp.can_harvest(piece.id):
		return HARVEST_PROMPT.get(piece.id, "Pick")
	if piece.id == "chest":
		return "Open the chest"
	if piece.id == "gear_rack":
		return "Pack your gear bag"
	if piece.id == "hearth_kettle" and Camp.can_pour_kettle():
		return "Pour hot spiced wassail"
	if piece.id == "bike_rack":
		return "Paint your bike"
	return "Look at the %s" % str(piece.name).to_lower() if piece.id != "guardian_sign" else "Read the sign"


const HARVEST_PROMPT := {"apple_tree": "Pick apples", "kitchen_garden": "Pull an onion", "root_cellar": "Fetch dried apples from the cellar"}


func interact(player: Player) -> void:
	if not is_shown() or _busy:
		return
	Camp.mark_seen(piece.id)
	var picked := Camp.harvest(piece.id)
	if picked != "":
		Sound.play("pickup", 0.0, 0.08)
		get_tree().call_group("hud", "show_message", "From your %s: %s." % [str(piece.name).to_lower(), picked])
		return
	if piece.id == "chest":
		await open_chest(player)
		return
	if piece.id == "gear_rack":
		await open_rack(player)
		return
	if piece.id == "bike_rack":
		await open_paints(player)
		return
	if piece.id == "hearth_kettle" and Camp.pour_kettle():
		Sound.play("item_get", -6.0, 0.05)
		get_tree().call_group("hud", "show_message", "Poured a steaming mug of Bracebridge Spiced Wassail from the hearth kettle.")
		return
	get_tree().call_group("hud", "show_info", piece.name, Camp.describe(piece.id))


# ------------------------------------------------------------- the paint cans

## Tina's paint cans: pick a color, and the bike in the rack beside them is
## that color.
func open_paints(player: Player) -> void:
	if not Bikes.own_at_home():
		get_tree().call_group("hud", "show_message", "Your bike isn't here. Ride it home and you can paint it.")
		return
	_busy = true
	player.can_act = false
	var box := DialogueBox.open(player)
	var paints: Array = Bikes.PAINTS.keys()
	var cursor := paints.find(Bikes.own_paint)
	while true:
		var menu := paint_menu()
		var choice := await box.choose("What color should your bike be?", menu.options, "", menu.icons, menu.details, cursor)
		if choice < 0 or choice >= paints.size():
			break
		cursor = choice
		if paints[choice] != Bikes.own_paint:
			Bikes.repaint(paints[choice])
			Sound.play("bike_paint", -2.0, 0.08)
	box.close()
	player.can_act = true
	_busy = false


## The menu of paints: {"options", "icons", "details"}, the one it's in now
## marked, and Done last.
static func paint_menu() -> Dictionary:
	var options := []
	var icons := []
	var details := []
	var can := 0
	for paint: String in Bikes.PAINTS:
		var words: Array = Bikes.PAINTS[paint]
		options.append(str(words[0]) + (" (on it now)" if paint == Bikes.own_paint else ""))
		var icon := AtlasTexture.new()
		icon.atlas = PAINT_CANS
		icon.region = Rect2(can * 32, 0, 32, 32)
		icons.append(icon)
		details.append({"title": words[0], "rows": [], "picture": ParkedBike.portrait(BikePainter.PAINTS[paint]), "note": words[1]})
		can += 1
	options.append("Done")
	icons.append(null)
	details.append(null)
	return {"options": options, "icons": icons, "details": details}


# ------------------------------------------------------------------ the chest

## The chest's menu: put things away, take them out, until you walk off.
func open_chest(player: Player) -> void:
	_busy = true
	player.can_act = false
	var box := DialogueBox.open(player)
	var cursor := 0
	while true:
		var prompt := "Your apple-box chest. %d of %d spaces used." % [Camp.chest.size(), Camp.chest_spaces()]
		var choice := await box.choose(prompt, ["Put things away", "Take things out", "Close the lid"], "", [], [], cursor)
		if choice < 0 or choice == 2:
			break
		cursor = choice
		if choice == 0:
			await _move_menu(box, true)
		else:
			await _move_menu(box, false)
	box.close()
	player.can_act = true
	_busy = false


## A paged list of what's in your pack ([param putting]) or the chest; pick
## one to move all of it, or one at a time.
func _move_menu(box: DialogueBox, putting: bool) -> void:
	var page := 0
	var cursor := 0
	var first_row := 0
	# what the last move did, shown over the next list instead of a page
	var note := ""
	while true:
		var menu := chest_menu(putting, page)
		if menu.ids.is_empty():
			var lines: Array[Dictionary] = []
			if note != "":
				lines.append({"speaker": "", "text": note})
			lines.append({"speaker": "", "text": "Your pack is empty." if putting else "The chest is empty."})
			await box.say(lines)
			return
		var prompt := "What will you put away?" if putting else "What will you take out?"
		if note != "":
			prompt = note + "\n" + prompt
			note = ""
		var choice := await box.choose(prompt, menu.options, "", menu.icons, menu.details, cursor, first_row)
		first_row = box.last_first_row
		if choice < 0:
			return
		cursor = choice
		var action: String = menu.actions[choice]
		if action == "back":
			return
		if action == "more":
			page += 1
			cursor = 0
			first_row = 0
			continue
		var id := action
		var item_name: String = ItemDB.get_item(id).display_name
		var have := Inventory.count(id) if putting else Camp.chest_count(id)
		var amount := have
		if have > 1:
			var how := await box.choose("How many?", ["All %d" % have, "Just one", "Back"])
			if how < 0 or how == 2:
				continue
			amount = have if how == 0 else 1
		if putting:
			var moved := Camp.put_away(id, amount)
			if moved == 0:
				Sound.play("ui_back", -6.0)
				note = "The chest is full. Take something out to make room."
				continue
			note = "Put away %s." % ItemDB.count_name(moved, item_name)
		else:
			Camp.take_out(id, amount)
			note = "Took out %s." % ItemDB.count_name(amount, item_name)
		Sound.play("item_get", -10.0, 0.05)


## The menu for the pack ([param putting]) or the chest: {"options",
## "icons", "details", "actions", "ids"}, a page at a time.
static func chest_menu(putting: bool, page := 0) -> Dictionary:
	var ids: Array[String] = []
	var source: Dictionary = Inventory.items if putting else Camp.chest
	for id: String in source:
		if int(source[id]) > 0 and ItemDB.get_item(id):
			ids.append(id)
	ids.sort_custom(func(a: String, b: String) -> bool:
		return ItemDB.get_item(a).display_name < ItemDB.get_item(b).display_name)
	var options := []
	var icons := []
	var details := []
	var actions := []
	var pages := maxi(1, ceili(ids.size() / float(PAGE)))
	page = posmod(page, pages)
	for id: String in ids.slice(page * PAGE, (page + 1) * PAGE):
		var item := ItemDB.get_item(id)
		var n := int(source[id])
		options.append("%s (%d)" % [item.display_name, n])
		icons.append(item.icon)
		var note := item.description
		var facts := ""
		var days := Larder.days_left(id) if putting else int(Camp.chest_batches.get(id, [0])[0])
		if FoodDB.shelf_life(id) > 0 and days > 0:
			facts = "Keeps %d more day%s" % [days, "" if days == 1 else "s"]
		if putting and not Camp.has_room_for(id):
			note = "The chest is full: there's no room for another kind of thing."
		elif putting:
			note += " Quests only count what's in your pack."
		details.append({"title": item.display_name, "rows": [], "facts": facts, "note": note})
		actions.append(id)
	if pages > 1:
		options.append("More (%d/%d)" % [page + 1, pages])
		icons.append(null)
		details.append(null)
		actions.append("more")
	options.append("Back")
	icons.append(null)
	details.append(null)
	actions.append("back")
	return {"options": options, "icons": icons, "details": details, "actions": actions, "ids": ids}


# ---------------------------------------------------------------- the gear rack

## The rack's menu: pack the gear bag from what hangs here, or hang things
## up, until you walk off.
func open_rack(player: Player) -> void:
	_busy = true
	player.can_act = false
	var box := DialogueBox.open(player)
	var cursor := 0
	while true:
		var details := [
			{"title": "Pack for a climb", "rows": [], "facts": "", "note": "Pick a route from your guidebook: the bag gets everything it needs, and whatever else fits."},
			{"title": "Pick gear to pack", "rows": [], "facts": "", "note": "Take gear off the rack and into your bag."},
			{"title": "Hang gear up", "rows": [], "facts": "", "note": "Leave gear here at camp to make room in your bag."},
			{"title": "Pack what fits", "rows": [], "facts": "", "note": "Fill the bag from the rack: your climbing rack first, then the wall and ice gear, then the rest."},
			{"title": "Hang up everything", "rows": [], "facts": "", "note": "Empty the bag onto the rack, all but what takes no room."},
			null,
		]
		var choice := await box.choose(rack_prompt(), ["Pack for a climb", "Pick gear to pack", "Hang gear up", "Pack what fits", "Hang up everything", "Done"], "", [], details, cursor)
		if choice < 0 or choice == 5:
			break
		cursor = choice
		match choice:
			0:
				await _route_menu(box)
			1:
				await _rack_menu(box, true)
			2:
				await _rack_menu(box, false)
			3:
				if Gear.pack_all() == 0:
					await box.say([{"speaker": "", "text": "Nothing more fits, or nothing's hanging here." if Gear.any_cached() else "Nothing's hanging here."}])
				else:
					Sound.play("item_get", -10.0, 0.05)
			4:
				if Gear.unpack_all() > 0:
					Sound.play("item_get", -10.0, 0.05)
	box.close()
	player.can_act = true
	_busy = false


static func rack_prompt() -> String:
	return "Your gear rack. Gear bag: %d of %d filled." % [Gear.bag_used(), Gear.bag_room()]


## Pick a route you own the gear for, and pack for it.
func _route_menu(box: DialogueBox) -> void:
	var page := 0
	while true:
		var menu := route_menu(page)
		if menu.routes.is_empty():
			await box.say([{"speaker": "", "text": "You don't have the gear for any route in your guidebook yet."}])
			return
		var choice := await box.choose("Pack for which climb?", menu.options, "", [], menu.details)
		if choice < 0:
			return
		var action = menu.actions[choice]
		if action is String and action == "back":
			return
		if action is String and action == "more":
			page += 1
			continue
		var route: RouteData = action
		if Gear.pack_for(route.required_gear):
			Sound.play("item_get", -10.0, 0.05)
			await box.say([{"speaker": "", "text": "Packed for %s. %s" % [route.display_name, rack_prompt().trim_prefix("Your gear rack. ")]}])
		else:
			await box.say([{"speaker": "", "text": "It won't all fit in your bag. A haul bag would carry the wall gear."}])
		return


## Routes in the guidebook you own the gear for: the one a main quest is
## waiting on first, then the ones not ticked yet, then the rest. {"options",
## "details", "actions", "routes"}, a page at a time.
static func route_menu(page := 0) -> Dictionary:
	var routes: Array[RouteData] = []
	for entry: Dictionary in Guidebook.entries():
		var route: RouteData = entry.route
		if entry.ready and not route.required_gear.is_empty():
			routes.append(route)
	routes.sort_custom(func(a: RouteData, b: RouteData) -> bool:
		var ka := (0 if Guidebook.main_quest_for(a.id) else 2) + (1 if QuestLog.has_climbed(a.id) else 0)
		var kb := (0 if Guidebook.main_quest_for(b.id) else 2) + (1 if QuestLog.has_climbed(b.id) else 0)
		return ka < kb or (ka == kb and a.guide_order < b.guide_order))
	var options := []
	var details := []
	var actions := []
	var pages := maxi(1, ceili(routes.size() / float(PAGE)))
	page = posmod(page, pages)
	for route: RouteData in routes.slice(page * PAGE, (page + 1) * PAGE):
		options.append("%s (%s%s)" % [route.display_name, route.grade, (", ticked" if QuestLog.has_climbed(route.id) else "")])
		var need := 0
		for id: String in route.required_gear:
			need += int(route.required_gear[id]) * Gear.bulk(id)
		details.append({"title": route.display_name, "rows": [], "facts": "Needs %d room" % need, "note": "Takes: " + Guidebook.gear_text(route) + "."})
		actions.append(route)
	if pages > 1:
		options.append("More (%d/%d)" % [page + 1, pages])
		details.append(null)
		actions.append("more")
	options.append("Back")
	details.append(null)
	actions.append("back")
	return {"options": options, "details": details, "actions": actions, "routes": routes}


## A paged list of what hangs on the rack ([param packing]) or is in the bag;
## pick one to move all of it, or one at a time.
func _rack_menu(box: DialogueBox, packing: bool) -> void:
	var page := 0
	var cursor := 0
	while true:
		var menu := rack_menu(packing, page)
		if menu.ids.is_empty():
			await box.say([{"speaker": "", "text": "Nothing's hanging on the rack." if packing else "Nothing in your bag takes up room."}])
			return
		var choice := await box.choose(rack_prompt(), menu.options, "", menu.icons, menu.details, cursor)
		if choice < 0:
			return
		cursor = choice
		var action: String = menu.actions[choice]
		if action == "back":
			return
		if action == "more":
			page += 1
			cursor = 0
			continue
		var id := action
		var have := Gear.cached_count(id) if packing else Gear.carried(id)
		var amount := have
		if have > 1:
			var how := await box.choose("How many?", ["All %d" % have, "Just one", "Back"])
			if how < 0 or how == 2:
				continue
			amount = have if how == 0 else 1
		var moved := Gear.pack(id, amount) if packing else Gear.unpack(id, amount)
		if moved > 0:
			Sound.play("item_get", -10.0, 0.05)
		if packing and moved < amount:
			await box.say([{"speaker": "", "text": ("Only %d fit. " % moved if moved > 0 else "") + "There's no more room in your bag. Hang something up first."}])
		elif not packing and moved == 0 and id == "haul_bag":
			await box.say([{"speaker": "", "text": "Your wall gear rides in the haul bag. Hang some of it up first."}])


## The menu for the rack ([param packing]) or the bag: {"options", "icons",
## "details", "actions", "ids"}, a page at a time.
static func rack_menu(packing: bool, page := 0) -> Dictionary:
	var ids: Array[String] = []
	for gear: GearData in Gear.GEAR:
		if gear.generic:
			continue
		var n := Gear.cached_count(gear.id) if packing else Gear.carried(gear.id)
		if n > 0 and (packing or Gear.bulk(gear.id) > 0 or gear.id in ["haul_bag", Backpacking.PACK]):
			ids.append(gear.id)
	var options := []
	var icons := []
	var details := []
	var actions := []
	var pages := maxi(1, ceili(ids.size() / float(PAGE)))
	page = posmod(page, pages)
	for id: String in ids.slice(page * PAGE, (page + 1) * PAGE):
		var gear := Gear.get_gear(id)
		var n := Gear.cached_count(id) if packing else Gear.carried(id)
		options.append("%s (%d)" % [gear.display_name, n])
		icons.append(gear.icon)
		var room := Gear.bulk(id)
		var facts := "Takes no room" if room == 0 else "Takes %d room%s" % [room, " each" if n > 1 else ""]
		if id == "haul_bag":
			facts = "Adds %d room" % Gear.HAUL_BAG_ROOM
		elif id == Backpacking.PACK:
			facts = "Worn on your back while it's in your bag"
		var note := gear.description
		if packing and Gear.carried(id) > 0:
			note += " %d already in your bag." % Gear.carried(id)
		elif not packing and Gear.cached_count(id) > 0:
			note += " %d more on the rack." % Gear.cached_count(id)
		details.append({"title": gear.display_name, "rows": [], "facts": facts, "note": note})
		actions.append(id)
	if pages > 1:
		options.append("More (%d/%d)" % [page + 1, pages])
		icons.append(null)
		details.append(null)
		actions.append("more")
	options.append("Back")
	icons.append(null)
	details.append(null)
	actions.append("back")
	return {"options": options, "icons": icons, "details": details, "actions": actions, "ids": ids}


# ---------------------------------------------------------------- drawing

const INK := Color("2a1b14")
const WOOD := Color("8a5a32")
const WOOD_HI := Color("b07a46")
const WOOD_DARK := Color("5a3820")
const CANVAS := Color("ece4cc")
const CANVAS_SHADE := Color("c8bc9c")
const CANVAS_DARK := Color("9c8f70")
const IRON := Color("3a3836")
const IRON_HI := Color("6a6662")
const STEEL := Color("4d5544")
const STEEL_HI := Color("6e785f")
const STEEL_DARK := Color("2f352a")
const GRANITE := Color("c9c4b8")
const GRANITE_HI := Color("e4e0d6")
const GRANITE_SHADE := Color("8c877c")
const GRANITE_DARK := Color("5f5a52")
const ROPE_RED := Color("b8402e")
const ROPE_HI := Color("e0745a")
const WEBBING := Color("3f6fa8")
const WEBBING_HI := Color("6c98cc")
const PAPER := Color("f5eee0")
const GLASS := Color("cfe4ea")
const FLAME := Color("f5a33a")
const FLAME_HI := Color("fbe08a")
const SHADOW := Color(0, 0, 0, 0.25)
const PAINTS := preload("res://assets/sprites/bikes/paints.png")
const PAINT_CANS := preload("res://assets/sprites/bikes/paint_cans.png")


func _draw() -> void:
	if not is_shown():
		return
	match piece.id:
		"chest": _draw_chest()
		"camp_chair": _draw_stool()
		"gear_rack": _draw_gear_rack()
		"lantern": _draw_lantern()
		"wall_tent": _draw_wall_tent()
		"print": _draw_print()
		"hammock": _draw_hammock()
		"chalk_peg": _draw_chalk_peg()
		"bird_bath": _draw_bird_bath()
		"woodpile": _draw_woodpile()
		"pot_crane": _draw_pot_crane()
		"dutch_oven": _draw_dutch_oven()
		"bear_box": _draw_bear_box()
		"fish_board": _draw_fish_board()
		"press_frames": _draw_press_frames()
		"keepsake_shelf": _draw_keepsake_shelf()
		"summit_cairn": _draw_cairn()
		"curio_shelf": _draw_curio_shelf()
		"guardian_sign": _draw_sign()
		"field_table": _draw_field_table()
		"string_lights": _draw_string_lights()
		"workbench": _draw_workbench()
		"hearth_kettle": _draw_hearth_kettle()
		"hill_study": _draw_hill_study()
		"apple_tree": _draw_apple_tree()
		"kitchen_garden": _draw_kitchen_garden()
		"rock_garden": _draw_rock_garden()
		"lily_bed": _draw_lily_bed()
		"sedge_trough": _draw_sedge_trough()
		"redbud": _draw_redbud()
		"food_pole": _draw_food_pole()
		"root_cellar": _draw_root_cellar()
		"rope_hooks": _draw_rope_hooks()
		"iron_board": _draw_iron_board()
		"topo_board": _draw_topo_board()
		"haul_bag": _draw_haul_bag()
		"guide_slate": _draw_guide_slate()
		"chalk_bucket": _draw_chalk_bucket()
		"tent_trunk": _draw_tent_trunk()
		"rescue_litter": _draw_rescue_litter()
		"sar_peg": _draw_sar_peg()
		"ice_pegs": _draw_ice_pegs()
		"drying_line": _draw_drying_line()
		"anvil": _draw_anvil()
		"wall_hammer": _draw_wall_hammer()
		"range_pole": _draw_range_pole()
		"glacier_chart": _draw_glacier_chart()
		"candle_lantern": _draw_candle_lantern()
		"canyon_staff": _draw_canyon_staff()
		"smoke_rack": _draw_smoke_rack()
		"dip_net": _draw_dip_net()
		"scope_log": _draw_scope_log()
		"rim_compass": _draw_rim_compass()
		"polish_slate": _draw_polish_slate()
		"snow_stake": _draw_snow_stake()
		"cider_press": _draw_cider_press()
		"grafted_row": _draw_grafted_row()
		"long_table": _draw_long_table()
		"old_skis": _draw_old_skis()
		"second_chair": _draw_second_chair()
		"trail_post": _draw_trail_post()
		"bike_rack": _draw_paints()
	_draw_twinkle()


## Tina's paint cans on their crate, your bike's color in the open one.
func _draw_paints() -> void:
	_shadow(34, 7)
	draw_texture(PAINTS, Vector2(-18, -28))
	var color := Color(BikePainter.PAINTS[Bikes.own_paint].color)
	draw_rect(Rect2(7, -9, 8, 2), color)
	draw_rect(Rect2(6, -6, 9, 5), color)
	draw_rect(Rect2(6, -6, 1, 5), color.lightened(0.2))
	draw_rect(Rect2(14, -6, 1, 5), color.darkened(0.2))
	draw_rect(Rect2(8, -7, 1, 3), color.lightened(0.2))


func _draw_snow_stake() -> void:
	_shadow(10, 4)
	draw_rect(Rect2(-2, -46, 4, 46).grow(1), INK)
	for i in 8:
		draw_rect(Rect2(-2, -46 + i * 6, 4, mini(6, 46 - i * 6)), ROPE_RED if i % 2 == 0 else PAPER)


func _draw_cider_press() -> void:
	_shadow(30, 7)
	# the frame, the screw and its handle, over a slatted tub
	for x in [-13, 11]:
		_plank_box(Rect2(x, -30, 3, 30), WOOD_DARK)
	_plank_box(Rect2(-13, -32, 27, 4))
	draw_rect(Rect2(-1, -36, 3, 16), IRON)
	draw_rect(Rect2(-9, -37, 19, 2), IRON_HI)
	_plank_box(Rect2(-9, -18, 18, 14), WOOD_HI)
	for x in [-5, 0, 5]:
		draw_rect(Rect2(x, -18, 1, 14), WOOD_DARK)
	draw_rect(Rect2(-9, -15, 18, 2), IRON)


func _draw_grafted_row() -> void:
	for x in [-18, 0, 18]:
		draw_rect(Rect2(x - 5, -1, 10, 3), Color(INK, 0.25))
		draw_rect(Rect2(x - 1, -20, 2, 20), WOOD_DARK)
		draw_rect(Rect2(x - 2, -11, 4, 4), CANVAS)
		for leaf: Vector2 in [Vector2(-5, -20), Vector2(1, -23), Vector2(1, -16)]:
			draw_rect(Rect2(Vector2(x, 0) + leaf, Vector2(4, 3)), Color("5c8a3a"))


func _draw_long_table() -> void:
	_shadow(58, 8)
	for x in [-22, -3, 16]:
		_plank_box(Rect2(x, -9, 6, 9), WOOD_DARK)
	_plank_box(Rect2(-28, -14, 56, 5))
	draw_rect(Rect2(-28, -14, 56, 1), WOOD_HI)


func _draw_old_skis() -> void:
	_shadow(14, 4)
	for side in [-1, 1]:
		var foot := Vector2(side * 4, 0)
		var tip := Vector2(-side * 6, -46)
		draw_line(foot, tip, INK, 5.0)
		draw_line(foot, tip, WOOD_HI if side < 0 else WOOD, 3.0)
		draw_line(tip, tip + Vector2(-side * 4, 2), WOOD_HI, 3.0)


func _draw_second_chair() -> void:
	_shadow(20, 6)
	_plank_box(Rect2(-8, -22, 16, 11), WOOD_HI)
	_plank_box(Rect2(-9, -11, 18, 4))
	for x in [-9, 6]:
		_plank_box(Rect2(x, -7, 3, 7), WOOD_DARK)


func _draw_trail_post() -> void:
	_shadow(12, 4)
	_plank_box(Rect2(-4, -32, 8, 32))
	for y in [-28, -23, -18]:
		draw_rect(Rect2(-2, y, 5, 2), PAPER)


func _shadow(width: float, height := 6.0) -> void:
	draw_set_transform(Vector2(0, -1), 0.0, Vector2(1.0, height / width))
	draw_circle(Vector2.ZERO, width / 2.0, SHADOW)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## A box of planks: [param rect] with a rim, a lit top edge and a shaded foot.
func _plank_box(rect: Rect2, fill := WOOD) -> void:
	draw_rect(rect.grow(1), INK)
	draw_rect(rect, fill)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, 2)), fill.lightened(0.25))
	draw_rect(Rect2(rect.position.x, rect.end.y - 2, rect.size.x, 2), fill.darkened(0.3))


func _post(x: float, top: float, width := 3.0) -> void:
	draw_rect(Rect2(x - width / 2.0 - 1, top - 1, width + 2, -top + 1), INK)
	draw_rect(Rect2(x - width / 2.0, top, width, -top), WOOD)
	draw_rect(Rect2(x - width / 2.0, top, 1, -top), WOOD_HI)


func _draw_chest() -> void:
	_shadow(30)
	_plank_box(Rect2(-13, -16, 26, 16))
	for y in [-11, -6]:
		draw_rect(Rect2(-13, y, 26, 1), WOOD_DARK)
	# the lid
	draw_rect(Rect2(-14, -20, 28, 5).grow(1), INK)
	draw_rect(Rect2(-14, -20, 28, 5), WOOD_HI)
	draw_rect(Rect2(-14, -16, 28, 1), WOOD_DARK)
	# hasp and a stencilled apple
	draw_rect(Rect2(-2, -17, 4, 5), IRON)
	draw_rect(Rect2(-1, -16, 2, 1), IRON_HI)
	draw_rect(Rect2(5, -10, 4, 3), Color("b8322a"))
	draw_rect(Rect2(6, -11, 1, 1), Color("4f7a34"))


func _draw_stool() -> void:
	_shadow(18, 5)
	draw_line(Vector2(-7, 0), Vector2(6, -11), INK, 2.0)
	draw_line(Vector2(7, 0), Vector2(-6, -11), INK, 2.0)
	draw_line(Vector2(-7, 0), Vector2(6, -11), WOOD_HI, 1.0)
	draw_line(Vector2(7, 0), Vector2(-6, -11), WOOD, 1.0)
	draw_rect(Rect2(-8, -14, 16, 4).grow(1), INK)
	draw_rect(Rect2(-8, -14, 16, 4), Color("4f6a3a"))
	draw_rect(Rect2(-8, -14, 16, 1), Color("6f8a52"))
	# the taped leg
	draw_rect(Rect2(3, -6, 3, 2), Color("d8d0b8"))


func _draw_gear_rack() -> void:
	_shadow(40)
	_post(-16, -30)
	_post(16, -30)
	draw_rect(Rect2(-19, -31, 38, 3).grow(1), INK)
	draw_rect(Rect2(-19, -31, 38, 3), WOOD_HI)
	# what hangs here: the gear you left at camp
	if Gear.cached_count("rope") > 0:
		# a coiled rope hanging from the bar
		for i in 4:
			var y := -26.0 + i * 3.0
			draw_arc(Vector2(-6, y), 6.0 - i * 0.5, 0.2, PI - 0.2, 8, INK, 2.0)
			draw_arc(Vector2(-6, y), 6.0 - i * 0.5, 0.2, PI - 0.2, 8, ROPE_RED if i % 2 == 0 else ROPE_HI, 1.0)
		draw_rect(Rect2(-7, -28, 2, 4), ROPE_RED)
	var cams := mini(Gear.cached_count("cam"), 6)
	for i in cams:
		var x := 2.0 + i * 2.5
		draw_line(Vector2(x, -28), Vector2(x, -20), Color("8c877c"), 1.0)
		draw_rect(Rect2(x - 1, -20, 2, 3), [Color("c83a2a"), Color("e8b83a"), Color("3a86a8"), Color("6aa84a"), Color("a84a8a"), Color("8c877c")][i % 6])
	var draws := mini(Gear.cached_count("quickdraw"), 5)
	for i in draws:
		var x := -16.0 + i * 3.0
		draw_rect(Rect2(x, -27, 1, 5), Color("b8b8a8"))
		draw_rect(Rect2(x, -22, 1, 3), Color("3a86a8"))
	if Gear.cached_count("ice_axe") > 0:
		draw_line(Vector2(13, -8), Vector2(18, -29), INK, 2.0)
		draw_line(Vector2(13, -8), Vector2(18, -29), Color("c8a46a"), 1.0)
		draw_rect(Rect2(14, -31, 8, 2), IRON_HI)


func _draw_lantern() -> void:
	_shadow(10, 4)
	_post(0, -30, 3.0)
	draw_rect(Rect2(0, -31, 7, 2), WOOD_DARK)
	# hanging from the arm
	draw_line(Vector2(6, -29), Vector2(6, -27), IRON, 1.0)
	draw_rect(Rect2(3, -27, 7, 2), IRON)
	draw_rect(Rect2(3, -25, 7, 7).grow(1), INK)
	draw_rect(Rect2(3, -25, 7, 7), GLASS)
	var lit := _night()
	draw_rect(Rect2(5, -23, 3, 4), FLAME if lit else Color("c8b48a"))
	if lit:
		draw_rect(Rect2(6, -22, 1, 2), FLAME_HI)
	draw_rect(Rect2(3, -18, 7, 2), IRON)


func _night() -> bool:
	return GameClock.hour >= 19 or GameClock.hour < 6


func _draw_wall_tent() -> void:
	# a white canvas wall tent on a plank floor, the door flaps tied back
	_shadow(84, 10)
	draw_rect(Rect2(-42, -6, 84, 6).grow(1), INK)
	draw_rect(Rect2(-42, -6, 84, 6), WOOD)
	draw_rect(Rect2(-42, -6, 84, 1), WOOD_HI)
	for x in [-30, -14, 2, 18, 34]:
		draw_rect(Rect2(x, -6, 1, 6), WOOD_DARK)
	# walls
	draw_rect(Rect2(-36, -40, 72, 34).grow(1), INK)
	draw_rect(Rect2(-36, -40, 72, 34), CANVAS)
	draw_rect(Rect2(-36, -40, 72, 3), CANVAS_SHADE)
	# the roof
	var roof := PackedVector2Array([Vector2(-40, -38), Vector2(0, -62), Vector2(40, -38)])
	draw_colored_polygon(PackedVector2Array([Vector2(-42, -37), Vector2(0, -64), Vector2(42, -37)]), INK)
	draw_colored_polygon(roof, CANVAS)
	draw_colored_polygon(PackedVector2Array([Vector2(0, -62), Vector2(40, -38), Vector2(0, -38)]), CANVAS_SHADE)
	draw_line(Vector2(-40, -38), Vector2(40, -38), CANVAS_DARK, 1.0)
	# the door, flaps tied back on a dark inside, with a cot's end showing
	draw_rect(Rect2(-9, -34, 18, 28), Color("3a2c22"))
	draw_colored_polygon(PackedVector2Array([Vector2(-10, -35), Vector2(-3, -35), Vector2(-12, -6)]), CANVAS_SHADE)
	draw_colored_polygon(PackedVector2Array([Vector2(10, -35), Vector2(3, -35), Vector2(12, -6)]), CANVAS_DARK)
	draw_rect(Rect2(-6, -14, 12, 3), Color("8a6a4a"))
	draw_rect(Rect2(-6, -14, 12, 1), Color("a8402e"))
	# guy lines and pegs
	for side in [-1, 1]:
		draw_line(Vector2(side * 36, -36), Vector2(side * 48, -2), CANVAS_DARK, 1.0)
		draw_rect(Rect2(side * 48 - 1, -3, 2, 3), WOOD_DARK)
	# a stovepipe out of the roof
	draw_rect(Rect2(20, -58, 4, 12), IRON)
	draw_rect(Rect2(19, -59, 6, 2), IRON_HI)


func _draw_print() -> void:
	_shadow(16, 4)
	# easel legs
	draw_line(Vector2(-6, 0), Vector2(0, -26), INK, 2.0)
	draw_line(Vector2(6, 0), Vector2(0, -26), INK, 2.0)
	draw_line(Vector2(-6, 0), Vector2(0, -26), WOOD, 1.0)
	draw_line(Vector2(6, 0), Vector2(0, -26), WOOD, 1.0)
	# the frame, the mat, and Half Dome's face in black and white
	draw_rect(Rect2(-9, -26, 18, 16).grow(1), INK)
	draw_rect(Rect2(-9, -26, 18, 16), Color("2a2622"))
	draw_rect(Rect2(-7, -24, 14, 12), PAPER)
	draw_rect(Rect2(-6, -23, 12, 10), Color("1e1e1e"))
	draw_rect(Rect2(-6, -23, 12, 4), Color("5a5a5a"))
	draw_colored_polygon(PackedVector2Array([Vector2(-4, -13), Vector2(-3, -21), Vector2(1, -22), Vector2(4, -18), Vector2(3, -13)]), Color("a8a8a8"))
	draw_line(Vector2(1, -22), Vector2(1, -14), Color("d8d8d8"), 1.0)


func _draw_hill_study() -> void:
	_shadow(16, 4)
	# painter's easel legs
	draw_line(Vector2(-6, 0), Vector2(0, -26), INK, 2.0)
	draw_line(Vector2(6, 0), Vector2(0, -26), INK, 2.0)
	draw_line(Vector2(-6, 0), Vector2(0, -26), WOOD_HI, 1.0)
	draw_line(Vector2(6, 0), Vector2(0, -26), WOOD, 1.0)
	# gilt frame and sunset canyon oil study
	draw_rect(Rect2(-9, -26, 18, 16).grow(1), INK)
	draw_rect(Rect2(-9, -26, 18, 16), Color("c89b3c"))
	draw_rect(Rect2(-8, -25, 16, 2), Color("ebd078"))
	draw_rect(Rect2(-7, -24, 14, 12), Color("f2b866"))
	draw_rect(Rect2(-7, -24, 14, 5), Color("e07b54"))
	# canyon walls and golden Bridalveil mist
	draw_colored_polygon(PackedVector2Array([Vector2(-7, -12), Vector2(-7, -21), Vector2(-2, -19), Vector2(-1, -12)]), Color("52433a"))
	draw_colored_polygon(PackedVector2Array([Vector2(1, -12), Vector2(3, -20), Vector2(7, -21), Vector2(7, -12)]), Color("6b5446"))
	draw_line(Vector2(3, -19), Vector2(3, -13), Color("f7e4b5"), 1.0)
	draw_rect(Rect2(-7, -14, 14, 2), Color("3c5434"))


func _draw_hammock() -> void:
	_shadow(72, 8)
	# an A-frame at each end
	for side in [-1, 1]:
		var x: float = side * 32
		draw_line(Vector2(x - 5, 0), Vector2(x, -30), INK, 3.0)
		draw_line(Vector2(x + 5, 0), Vector2(x, -30), INK, 3.0)
		draw_line(Vector2(x - 5, 0), Vector2(x, -30), WOOD_HI, 1.0)
		draw_line(Vector2(x + 5, 0), Vector2(x, -30), WOOD, 1.0)
	draw_line(Vector2(-32, -29), Vector2(32, -29), INK, 3.0)
	draw_line(Vector2(-32, -29), Vector2(32, -29), WOOD, 1.0)
	# the webbing sags between them, woven in strips
	var points := PackedVector2Array()
	for i in 17:
		var t := i / 16.0
		points.append(Vector2(lerpf(-30, 30, t), -26.0 + sin(t * PI) * 12.0))
	draw_polyline(points, INK, 6.0)
	draw_polyline(points, WEBBING, 4.0)
	for i in range(1, 16, 3):
		draw_rect(Rect2(points[i] - Vector2(1, 2), Vector2(2, 4)), WEBBING_HI)


## Wren's chalk bag and a hook for yours, on a peg by the fire.
func _draw_chalk_peg() -> void:
	_shadow(14, 4)
	_post(0, -26, 3.0)
	# the crossbar with two hooks
	draw_rect(Rect2(-10, -26, 20, 3).grow(1), INK)
	draw_rect(Rect2(-10, -26, 20, 3), WOOD)
	draw_rect(Rect2(-10, -26, 20, 1), WOOD_HI)
	for x in [-7, 6]:
		draw_rect(Rect2(x, -23, 1, 3), IRON)
	# Wren's teal bag, chalky at the rim
	var teal := Color("4a8a8a")
	draw_rect(Rect2(-10, -20, 7, 8).grow(1), INK)
	draw_rect(Rect2(-10, -20, 7, 8), teal)
	draw_rect(Rect2(-10, -13, 7, 1), teal.darkened(0.3))
	draw_rect(Rect2(-10, -20, 7, 2), PAPER)
	draw_rect(Rect2(-9, -21, 5, 1), PAPER)
	# and the empty hook, for yours
	draw_rect(Rect2(6, -20, 1, 1), IRON)


func _draw_bird_bath() -> void:
	_shadow(26)
	draw_rect(Rect2(-4, -10, 8, 10).grow(1), GRANITE_DARK)
	draw_rect(Rect2(-4, -10, 8, 10), GRANITE_SHADE)
	draw_rect(Rect2(-13, -16, 26, 7).grow(1), GRANITE_DARK)
	draw_rect(Rect2(-13, -16, 26, 7), GRANITE)
	draw_rect(Rect2(-13, -16, 26, 2), GRANITE_HI)
	draw_rect(Rect2(-9, -15, 18, 3), Color("6aa8c8"))
	draw_rect(Rect2(-7, -15, 6, 1), Color("b8e0f0"))
	# a junco on the rim, mornings
	if GameClock.hour >= 6 and GameClock.hour < 11:
		draw_rect(Rect2(8, -21, 5, 4), Color("4a4a52"))
		draw_rect(Rect2(8, -19, 5, 2), Color("d8d0c0"))
		draw_rect(Rect2(12, -21, 2, 1), Color("e8c8a0"))


func _draw_woodpile() -> void:
	_shadow(44, 8)
	for row in 3:
		var count := 5 - row
		for i in count:
			var center := Vector2(-16 + i * 8 + row * 4, -5 - row * 7)
			draw_circle(center, 4.5, INK)
			draw_circle(center, 3.5, Color("c8a070"))
			draw_circle(center, 1.5, Color("a87a4a"))
	# a round with the axe in it
	draw_rect(Rect2(18, -8, 10, 8).grow(1), INK)
	draw_rect(Rect2(18, -8, 10, 8), WOOD)
	draw_rect(Rect2(18, -8, 10, 2), Color("c8a070"))
	draw_line(Vector2(23, -8), Vector2(28, -20), Color("c8a46a"), 2.0)
	draw_rect(Rect2(20, -10, 5, 3), IRON_HI)


func _draw_pot_crane() -> void:
	# three iron legs over the fire and a pot on the hook
	draw_line(Vector2(-16, 4), Vector2(0, -34), INK, 3.0)
	draw_line(Vector2(16, 4), Vector2(0, -34), INK, 3.0)
	draw_line(Vector2(-16, 4), Vector2(0, -34), IRON_HI, 1.0)
	draw_line(Vector2(16, 4), Vector2(0, -34), IRON, 1.0)
	draw_line(Vector2(0, -34), Vector2(0, -26), IRON, 1.0)
	draw_rect(Rect2(-6, -26, 12, 9).grow(1), INK)
	draw_rect(Rect2(-6, -26, 12, 9), IRON)
	draw_rect(Rect2(-6, -26, 12, 2), IRON_HI)
	draw_arc(Vector2(0, -26), 6.0, PI, TAU, 8, IRON, 1.0)


func _draw_dutch_oven() -> void:
	_shadow(16, 4)
	draw_rect(Rect2(-7, -9, 14, 9).grow(1), INK)
	draw_rect(Rect2(-7, -9, 14, 9), IRON)
	draw_rect(Rect2(-8, -11, 16, 3), IRON_HI)
	draw_rect(Rect2(-2, -13, 4, 2), IRON)
	# coals on the lid
	for x in [-5, -1, 3]:
		draw_rect(Rect2(x, -12, 2, 1), Color("e86a2a"))


func _draw_bear_box() -> void:
	_shadow(36, 8)
	draw_rect(Rect2(-15, -18, 30, 18).grow(1), STEEL_DARK)
	draw_rect(Rect2(-15, -18, 30, 18), STEEL)
	draw_rect(Rect2(-15, -18, 30, 4), STEEL_HI)
	draw_rect(Rect2(-15, -14, 30, 1), STEEL_DARK)
	draw_rect(Rect2(-6, -12, 4, 4), Color("a8a89a"))
	draw_rect(Rect2(2, -12, 4, 4), Color("a8a89a"))
	draw_rect(Rect2(6, -17, 7, 3), Color("e8c64a"))


func _draw_fish_board() -> void:
	# on a post in the yard, or hung from a nail on the cabin wall
	var top := -30.0
	if on_wall():
		top = -44.0
		draw_line(Vector2(-9, top), Vector2(0, top - 5), Color("c8b080"), 1.0)
		draw_line(Vector2(9, top), Vector2(0, top - 5), Color("c8b080"), 1.0)
		draw_rect(Rect2(0, top - 6, 1, 2), IRON)
		draw_rect(Rect2(-14, top + 15, 29, 2), Color(0, 0, 0, 0.22))
	else:
		_shadow(10, 4)
		_post(0, -16, 3.0)
	draw_rect(Rect2(-14, top, 28, 14).grow(1), INK)
	draw_rect(Rect2(-14, top, 28, 14), WOOD_HI)
	draw_rect(Rect2(-14, top + 12, 28, 2), WOOD)
	var best := Camp.biggest_fish()
	if best.is_empty():
		return
	# a chalk outline: longer for a longer fish
	var length := clampf(float(best.inches) / 24.0, 0.4, 1.0) * 22.0
	var mid := Vector2(-3, top + 7)
	var rx := length / 2.0
	var body := PackedVector2Array()
	for i in 17:
		var t := TAU * i / 16.0
		body.append(mid + Vector2(cos(t) * rx, sin(t) * 3.0))
	draw_polyline(body, PAPER, 1.0)
	# the tail, and an eye
	var tail := mid + Vector2(rx, 0)
	draw_polyline(PackedVector2Array([tail, tail + Vector2(4, -3), tail + Vector2(4, 3), tail]), PAPER, 1.0)
	draw_rect(Rect2(mid + Vector2(-rx + 3, -1), Vector2(1, 1)), PAPER)


func _draw_press_frames() -> void:
	# a line between two posts in the yard, or a row of frames on the
	# cabin wall
	var dy := 0.0
	if on_wall():
		dy = -20.0
	else:
		_shadow(84, 6)
		_post(-40, -30)
		_post(40, -30)
		draw_line(Vector2(-40, -28), Vector2(40, -28), Color("d8d0b8"), 1.0)
	var frames := clampi(Herbarium.count() / 5, 1, 6)
	var greens := [Color("4f7a34"), Color("6aa04a"), Color("8a6a3a"), Color("a84a8a"), Color("3a6a4a"), Color("c8a83a")]
	for i in frames:
		var x := -32.0 + i * 11.0
		if on_wall():
			# two rows of three, the bottom row filled first
			x = -15.0 + (i % 3) * 11.0
			dy = -20.0 - floorf(i / 3.0) * 15.0
			draw_rect(Rect2(x - 1, -14 + dy, 11, 2), Color(0, 0, 0, 0.22))
		draw_rect(Rect2(x, -27 + dy, 9, 12).grow(1), INK)
		draw_rect(Rect2(x, -27 + dy, 9, 12), PAPER)
		draw_line(Vector2(x + 4, -17 + dy), Vector2(x + 4, -24 + dy), greens[i], 1.0)
		draw_rect(Rect2(x + 2, -24 + dy, 2, 2), greens[i])
		draw_rect(Rect2(x + 5, -22 + dy, 2, 2), greens[(i + 3) % greens.size()])
		draw_rect(Rect2(x + 3, -28 + dy, 2, 1), WOOD_DARK if not on_wall() else IRON)


func _draw_keepsake_shelf() -> void:
	_shadow(48, 8)
	for x in [-18, 18]:
		draw_rect(Rect2(x - 4, -10, 8, 10).grow(1), INK)
		draw_rect(Rect2(x - 4, -10, 8, 10), WOOD)
		draw_rect(Rect2(x - 4, -10, 8, 2), Color("c8a070"))
	draw_rect(Rect2(-23, -13, 46, 4).grow(1), INK)
	draw_rect(Rect2(-23, -13, 46, 4), WOOD_HI)
	draw_rect(Rect2(-23, -10, 46, 1), WOOD_DARK)
	var items := Camp.keepsakes()
	for i in items.size():
		# two rows: the first seven on the plank, the rest on the ground
		var at := Vector2(-20 + (i % 7) * 6.5, -13.0) if i < 7 else Vector2(-14 + (i - 7) * 6.0, 0.0)
		_keepsake(items[i].look, at)


## One keepsake, standing on a line at [param at] (its foot).
func _keepsake(look: String, at: Vector2) -> void:
	match look:
		"card":
			draw_rect(Rect2(at + Vector2(0, -6), Vector2(4, 6)), PAPER)
			draw_rect(Rect2(at + Vector2(1, -4), Vector2(2, 1)), Color("3a86a8"))
		"coil":
			draw_circle(at + Vector2(2, -3), 3.0, Color("c8b080"))
			draw_circle(at + Vector2(2, -3), 1.5, Color("8a6a3a"))
		"postcard":
			draw_rect(Rect2(at + Vector2(0, -5), Vector2(5, 5)), Color("6aa8c8"))
			draw_rect(Rect2(at + Vector2(0, -2), Vector2(5, 2)), Color("8a8a7a"))
		"nut":
			draw_rect(Rect2(at + Vector2(1, -4), Vector2(3, 4)), Color("c8c8c8"))
			draw_line(at + Vector2(2, -4), at + Vector2(2, -8), Color("e8b83a"), 1.0)
		"page":
			draw_rect(Rect2(at + Vector2(0, -6), Vector2(4, 6)), Color("e8dcb8"))
			draw_rect(Rect2(at + Vector2(1, -5), Vector2(2, 1)), INK)
			draw_rect(Rect2(at + Vector2(1, -3), Vector2(2, 1)), INK)
		"piton":
			draw_rect(Rect2(at + Vector2(1, -7), Vector2(1, 7)), Color("4a5a7a"))
			draw_rect(Rect2(at + Vector2(1, -7), Vector2(3, 2)), Color("4a5a7a"))
		"tape":
			draw_circle(at + Vector2(2, -2), 2.5, PAPER)
			draw_circle(at + Vector2(2, -2), 1.0, WOOD_DARK)
		"hand":
			draw_rect(Rect2(at + Vector2(0, -6), Vector2(5, 6)), Color("8a6a4a"))
			draw_rect(Rect2(at + Vector2(1, -5), Vector2(3, 3)), PAPER)
		"hanger":
			draw_rect(Rect2(at + Vector2(0, -5), Vector2(4, 5)), Color("a8a8a0"))
			draw_rect(Rect2(at + Vector2(1, -4), Vector2(2, 2)), INK)
		"cone":
			draw_rect(Rect2(at + Vector2(0, -5), Vector2(4, 5)), Color("7a5634"))
			draw_rect(Rect2(at + Vector2(1, -5), Vector2(2, 1)), Color("a87a4a"))
		"pebble":
			draw_rect(Rect2(at + Vector2(0, -3), Vector2(5, 3)), Color("a8b0b8"))
			draw_rect(Rect2(at + Vector2(1, -3), Vector2(2, 1)), Color("e0e8f0"))
		"pencil":
			draw_line(at + Vector2(0, -1), at + Vector2(5, -3), Color("e8b83a"), 1.0)
		"tin":
			draw_rect(Rect2(at + Vector2(0, -4), Vector2(6, 4)), Color("9aa0a0"))
			draw_rect(Rect2(at + Vector2(0, -4), Vector2(6, 1)), Color("d0d8d8"))


## The curio shelf: an apple crate on end, three shelves of what you've
## found off the trails (Finds.keepsakes), each drawn from its own icon at
## half size, four to a shelf; more than twelve sit on top and at its foot.
func _draw_curio_shelf() -> void:
	_shadow(36, 8)
	var box := Rect2(-15, -34, 30, 34)
	draw_rect(box.grow(1), INK)
	draw_rect(box, WOOD)
	draw_rect(Rect2(box.position, Vector2(box.size.x, 2)), WOOD_HI)
	draw_rect(Rect2(-13, -32, 26, 31), WOOD_DARK)
	for y in [-22.0, -11.0]:
		draw_rect(Rect2(-14, y, 28, 2), WOOD_HI)
	draw_rect(Rect2(-14, -1, 28, 1), WOOD)


## The curio shelf's keepsakes, as little sprites standing on its shelves
## (textures drawn straight onto a piece come out as white blocks under the
## world's lighting, so they're Sprite2Ds like the finds on the ground).
func _curio_sprites() -> void:
	var items := Finds.keepsakes()
	var holder := get_node_or_null("Curios") as Node2D
	if holder == null:
		holder = Node2D.new()
		holder.name = "Curios"
		add_child(holder)
	if holder.get_child_count() == items.size():
		return
	for child in holder.get_children():
		child.free()
	for i in items.size():
		var icon := Finds.icon_of(items[i])
		if icon == null:
			continue
		var at: Vector2
		if i < 12:
			at = Vector2(-13 + (i % 4) * 6.5, -22.0 + floorf(i / 4.0) * 11.0 - 9.0)
		elif i < 16:
			at = Vector2(-13 + (i - 12) * 7.0, -34.0 - 8.0)
		else:
			at = Vector2(-26 + (i - 16) * 7.0 + (40.0 if i >= 18 else 0.0), -8.0)
		var sprite := Sprite2D.new()
		sprite.texture = icon
		sprite.centered = false
		sprite.position = at
		sprite.scale = Vector2.ONE * 8.0 / icon.get_width()
		holder.add_child(sprite)


func _draw_cairn() -> void:
	var stones := maxi(Achievements.summit_count(), 1)
	_shadow(24, 6)
	var y := 0.0
	for i in stones:
		var width := 18.0 - i * 3.0
		var height := 6.0 - i * 0.5
		var rect := Rect2(-width / 2.0 + (i % 2) * 1.0, y - height, width, height)
		draw_rect(rect.grow(1), GRANITE_DARK)
		draw_rect(rect, GRANITE if i % 2 == 0 else GRANITE_SHADE.lightened(0.15))
		draw_rect(Rect2(rect.position, Vector2(rect.size.x, 1)), GRANITE_HI)
		y -= height


func _draw_sign() -> void:
	_shadow(14, 4)
	_post(0, -20, 4.0)
	draw_rect(Rect2(-22, -36, 44, 14).grow(1), INK)
	draw_rect(Rect2(-22, -36, 44, 14), WOOD_HI)
	draw_rect(Rect2(-22, -24, 44, 2), WOOD)
	# carved letters, roughly
	for x in range(-18, 18, 4):
		draw_rect(Rect2(x, -32, 3, 1 + int(x * 7 % 3 == 0)), WOOD_DARK)
	for x in range(-14, 14, 4):
		draw_rect(Rect2(x, -28, 3, 1), WOOD_DARK)
	# a little flag on top
	draw_line(Vector2(18, -36), Vector2(18, -48), INK, 1.0)
	draw_colored_polygon(PackedVector2Array([Vector2(19, -48), Vector2(27, -45), Vector2(19, -42)]), Color("3a7a4a"))


func _draw_field_table() -> void:
	_shadow(38, 7)
	# cedar legs
	for x in [-14, 14]:
		draw_rect(Rect2(x - 2, -16, 4, 16).grow(1), INK)
		draw_rect(Rect2(x - 2, -16, 4, 16), WOOD)
		draw_rect(Rect2(x - 2, -16, 1, 16), WOOD_HI)
	# tabletop
	_plank_box(Rect2(-18, -20, 36, 5), WOOD_HI)
	# plant press and drying wildflower sheet on top
	draw_rect(Rect2(-13, -25, 11, 5).grow(1), INK)
	draw_rect(Rect2(-13, -25, 11, 5), WOOD)
	draw_rect(Rect2(-12, -23, 9, 2), PAPER)
	draw_rect(Rect2(-10, -25, 1, 5), IRON)
	draw_rect(Rect2(-5, -25, 1, 5), IRON)
	draw_rect(Rect2(2, -23, 12, 3), PAPER)
	draw_rect(Rect2(5, -22, 2, 1), Color("5a9a42"))
	draw_rect(Rect2(8, -23, 2, 2), Color("d86a9a"))
	draw_rect(Rect2(11, -22, 2, 1), Color("e8c24a"))


func _draw_string_lights() -> void:
	_shadow(64, 5)
	_post(-30, -36, 3.0)
	_post(30, -36, 3.0)
	var lit := _night()
	var cord := PackedVector2Array()
	for i in 13:
		var t := i / 12.0
		cord.append(Vector2(lerpf(-29.0, 29.0, t), -34.0 + sin(t * PI) * 8.0))
	draw_polyline(cord, INK, 2.0)
	for i in range(1, 12, 2):
		var p := cord[i] + Vector2(0, 2)
		if lit:
			draw_circle(p, 4.0, Color(1.0, 0.86, 0.48, 0.35))
		draw_rect(Rect2(p - Vector2(1.5, 1.5), Vector2(3, 3)).grow(1), INK)
		draw_rect(Rect2(p - Vector2(1.5, 1.5), Vector2(3, 3)), FLAME_HI if lit else GLASS)


func _draw_workbench() -> void:
	_shadow(42, 8)
	# heavy timber legs and lower shelf
	for x in [-16, 16]:
		draw_rect(Rect2(x - 2, -18, 4, 18).grow(1), INK)
		draw_rect(Rect2(x - 2, -18, 4, 18), WOOD_DARK)
	draw_rect(Rect2(-15, -7, 30, 3).grow(1), INK)
	draw_rect(Rect2(-15, -7, 30, 3), WOOD)
	_plank_box(Rect2(-20, -22, 40, 5), WOOD)
	# vise on the left, coiled cord and rock hammer on top
	draw_rect(Rect2(-18, -25, 6, 4).grow(1), INK)
	draw_rect(Rect2(-18, -25, 6, 4), IRON_HI)
	draw_circle(Vector2(8, -24), 3.0, ROPE_RED)
	draw_circle(Vector2(8, -24), 1.5, ROPE_HI)
	draw_rect(Rect2(-4, -24, 7, 2), Color("c8a46a"))
	draw_rect(Rect2(-6, -26, 3, 4), IRON)


func _draw_hearth_kettle() -> void:
	_shadow(16, 4)
	# glowing coals beneath the copper kettle
	for x in [-4, 0, 3]:
		draw_rect(Rect2(x, -2, 3, 2), Color("e86a2a"))
	# copper kettle body and spout
	var copper := Color("c8743c")
	var copper_hi := Color("ecc08a")
	var copper_dark := Color("7a3c1c")
	draw_rect(Rect2(-6, -12, 12, 9).grow(1), INK)
	draw_rect(Rect2(-6, -12, 12, 9), copper)
	draw_rect(Rect2(-5, -11, 3, 6), copper_hi)
	draw_rect(Rect2(2, -12, 4, 9), copper_dark)
	draw_rect(Rect2(-4, -14, 8, 2).grow(1), INK)
	draw_rect(Rect2(-4, -14, 8, 2), copper_hi)
	draw_line(Vector2(6, -8), Vector2(10, -12), copper, 2.0)
	draw_arc(Vector2(0, -13), 6.0, PI, TAU, 8, IRON, 1.0)
	# steam when a fresh mug is ready to pour today
	if Camp.can_pour_kettle():
		draw_rect(Rect2(-1, -18, 2, 2), Color(1, 1, 1, 0.55))
		draw_rect(Rect2(1, -21, 2, 2), Color(1, 1, 1, 0.35))



# ------------------------------------------------------- the homestead's yard

const LEAF := Color("4f7a34")
const LEAF_HI := Color("78a24a")
const LEAF_DARK := Color("33521f")
const BARK := Color("6a4a30")
const APPLE := Color("c23a2a")
const SOIL := Color("5a3e28")
const SOIL_HI := Color("7a5636")
const PICKET := Color("e4dccb")
const REDBUD := Color("c8458a")
const REDBUD_HI := Color("e47ab0")


## A leafy blob: a rimmed circle, lit from the upper left.
func _leaves(at: Vector2, r: float, fill := LEAF, hi := LEAF_HI) -> void:
	draw_circle(at, r + 1.0, INK)
	draw_circle(at, r, fill)
	draw_circle(at + Vector2(-r * 0.3, -r * 0.3), r * 0.55, hi)


func _draw_apple_tree() -> void:
	_shadow(46, 10)
	# trunk and the stake it's tied to
	draw_rect(Rect2(-3, -34, 6, 34).grow(1), INK)
	draw_rect(Rect2(-3, -34, 6, 34), BARK)
	draw_rect(Rect2(-3, -34, 2, 34), WOOD_HI)
	draw_rect(Rect2(7, -26, 2, 26), WOOD_DARK)
	draw_line(Vector2(3, -18), Vector2(7, -18), PICKET, 1.0)
	# the crown
	_leaves(Vector2(-13, -46), 14.0, LEAF_DARK, LEAF)
	_leaves(Vector2(13, -48), 14.0, LEAF_DARK, LEAF)
	_leaves(Vector2(0, -58), 16.0)
	var ripe := GameClock.season in [GameClock.Season.SUMMER, GameClock.Season.FALL]
	if ripe and Camp.can_harvest(piece.id):
		for at: Vector2 in [Vector2(-16, -44), Vector2(-4, -52), Vector2(10, -46), Vector2(16, -54), Vector2(2, -64), Vector2(-9, -38), Vector2(20, -42)]:
			draw_rect(Rect2(at - Vector2(1, 1), Vector2(4, 4)), INK)
			draw_rect(Rect2(at, Vector2(2, 2)), APPLE)
	elif GameClock.season == GameClock.Season.SPRING:
		for at: Vector2 in [Vector2(-12, -48), Vector2(-2, -58), Vector2(9, -50), Vector2(14, -44)]:
			draw_rect(Rect2(at, Vector2(2, 2)), Color("f4dde6"))


func _draw_kitchen_garden() -> void:
	# two raised beds of dark soil
	for x: float in [-34.0, 2.0]:
		_plank_box(Rect2(x, -22, 32, 14), WOOD_DARK)
		draw_rect(Rect2(x + 1, -21, 30, 9), SOIL)
		draw_rect(Rect2(x + 1, -21, 30, 1), SOIL_HI)
	# onions in the left bed (green tops, pink heads in spring), mint in the right
	var growing := GameClock.season != GameClock.Season.WINTER
	if growing:
		for i in 5:
			var x := -31.0 + i * 6.0
			draw_line(Vector2(x, -14), Vector2(x - 1, -24), LEAF_DARK, 1.0)
			draw_line(Vector2(x + 1, -14), Vector2(x + 2, -23), LEAF_HI, 1.0)
			if Camp.can_harvest(piece.id):
				draw_rect(Rect2(x - 1, -27, 3, 3), Color("d478a8"))
		for i in 4:
			_leaves(Vector2(8.0 + i * 7.0, -17), 3.0)
	# a picket fence along the back and the ends
	for x in range(-40, 42, 6):
		draw_rect(Rect2(x - 1, -38, 4, 12), INK)
		draw_rect(Rect2(x, -37, 2, 11), PICKET)
	draw_rect(Rect2(-40, -33, 82, 1), CANVAS_DARK)
	for x: float in [-40.0, 40.0]:
		for y in range(-30, -4, 6):
			draw_rect(Rect2(x - 1, y - 1, 4, 6), INK)
			draw_rect(Rect2(x, y, 2, 4), PICKET)


func _draw_rock_garden() -> void:
	_shadow(70, 10)
	# a bed of crushed granite, with boulders round it
	draw_set_transform(Vector2(0, -6), 0.0, Vector2(1.0, 0.36))
	draw_circle(Vector2.ZERO, 31.0, INK)
	draw_circle(Vector2.ZERO, 30.0, GRANITE_SHADE)
	draw_circle(Vector2(-4, -6), 24.0, GRANITE)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for rock: Array in [[Vector2(-26, -8), 7.0], [Vector2(22, -10), 8.0], [Vector2(4, -16), 6.0]]:
		var at: Vector2 = rock[0]
		var r: float = rock[1]
		draw_circle(at, r + 1.0, INK)
		draw_circle(at, r, GRANITE_SHADE)
		draw_circle(at + Vector2(-r * 0.3, -r * 0.35), r * 0.6, GRANITE_HI)
	# cushion plants: phlox, sky pilot, a tuft of grass
	for plant: Array in [[Vector2(-12, -6), Color("e8b8d8")], [Vector2(10, -4), Color("8a7ad8")], [Vector2(-2, -2), Color("f0f0e0")]]:
		var at: Vector2 = plant[0]
		draw_circle(at, 4.0, INK)
		draw_circle(at, 3.0, LEAF_DARK)
		draw_rect(Rect2(at + Vector2(-1, -2), Vector2(1, 1)), plant[1])
		draw_rect(Rect2(at + Vector2(1, -1), Vector2(1, 1)), plant[1])
		draw_rect(Rect2(at + Vector2(-2, 0), Vector2(1, 1)), plant[1])


func _draw_redbud() -> void:
	_shadow(26, 6)
	draw_rect(Rect2(-1, -30, 3, 30).grow(1), INK)
	draw_rect(Rect2(-1, -30, 3, 30), BARK)
	draw_line(Vector2(0, -22), Vector2(-8, -32), BARK, 1.0)
	draw_line(Vector2(1, -26), Vector2(9, -36), BARK, 1.0)
	var spring := GameClock.season == GameClock.Season.SPRING
	var fall := GameClock.season == GameClock.Season.FALL
	var fill := REDBUD if spring else (Color("c88a3a") if fall else LEAF)
	var hi := REDBUD_HI if spring else (Color("e8b45a") if fall else LEAF_HI)
	if GameClock.season != GameClock.Season.WINTER:
		_leaves(Vector2(-8, -36), 7.0, fill, hi)
		_leaves(Vector2(9, -40), 7.0, fill, hi)
		_leaves(Vector2(0, -46), 8.0, fill, hi)
	# its freight tag
	draw_rect(Rect2(3, -14, 5, 4), PAPER)
	draw_rect(Rect2(4, -13, 3, 1), INK)


func _draw_food_pole() -> void:
	_shadow(70, 8)
	_post(-30, -66, 4)
	_post(30, -66, 4)
	draw_rect(Rect2(-32, -66, 64, 3).grow(1), INK)
	draw_rect(Rect2(-32, -66, 64, 3), WOOD_HI)
	# the pulley, the line and the sack
	draw_rect(Rect2(-2, -64, 4, 4), IRON)
	draw_line(Vector2(0, -60), Vector2(0, -44), CANVAS_DARK, 1.0)
	draw_line(Vector2(1, -62), Vector2(26, -20), CANVAS_DARK, 1.0)
	draw_rect(Rect2(-5, -44, 10, 12).grow(1), INK)
	draw_rect(Rect2(-5, -44, 10, 12), Color("5f7a8a"))
	draw_rect(Rect2(-5, -44, 3, 12), Color("7f9aaa"))


func _draw_root_cellar() -> void:
	# a grassy mound with a plank door in its face
	draw_set_transform(Vector2(0, -12), 0.0, Vector2(1.0, 0.6))
	draw_circle(Vector2.ZERO, 26.0, INK)
	draw_circle(Vector2.ZERO, 25.0, LEAF_DARK)
	draw_circle(Vector2(-6, -6), 18.0, LEAF)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# stone facing round the door
	draw_rect(Rect2(-14, -26, 28, 26).grow(1), INK)
	draw_rect(Rect2(-14, -26, 28, 26), GRANITE_SHADE)
	for y: float in [-24.0, -17.0, -10.0]:
		draw_rect(Rect2(-13, y, 26, 1), GRANITE_DARK)
	draw_rect(Rect2(-9, -22, 18, 22).grow(1), INK)
	draw_rect(Rect2(-9, -22, 18, 22), WOOD)
	for x: float in [-4.0, 1.0, 6.0]:
		draw_rect(Rect2(x, -22, 1, 22), WOOD_DARK)
	draw_rect(Rect2(-9, -22, 18, 1), WOOD_HI)
	draw_rect(Rect2(4, -12, 3, 2), IRON)
	if Camp.can_harvest(piece.id):
		# a string of dried apples hung by the door
		draw_line(Vector2(-16, -24), Vector2(-16, -8), CANVAS_DARK, 1.0)
		for y in range(-22, -8, 4):
			draw_rect(Rect2(-18, y, 4, 3), Color("c8a060"))


# ---------------------------------------------------- the gear tent's fittings

func _draw_rope_hooks() -> void:
	_shadow(12, 4)
	_post(0, -40, 4)
	for i in 3:
		var y := -36.0 + i * 11.0
		draw_rect(Rect2(2, y, 4, 2), IRON)
		draw_rect(Rect2(5, y - 2, 1, 3), IRON_HI)
	# a rope coiled over the top hook
	if Gear.have("rope") > 0:
		for i in 3:
			draw_arc(Vector2(6, -30 + i * 2), 5.0 - i * 0.6, 0.2, PI - 0.2, 8, INK, 2.0)
			draw_arc(Vector2(6, -30 + i * 2), 5.0 - i * 0.6, 0.2, PI - 0.2, 8, ROPE_RED if i % 2 == 0 else ROPE_HI, 1.0)


func _draw_iron_board() -> void:
	_shadow(38)
	_post(-14, -30)
	_post(14, -30)
	draw_rect(Rect2(-18, -32, 36, 16).grow(1), INK)
	draw_rect(Rect2(-18, -32, 36, 16), WOOD)
	draw_rect(Rect2(-18, -32, 36, 1), WOOD_HI)
	# a row of old pitons and an eyebolt
	for i in 6:
		var x := -15.0 + i * 5.5
		draw_rect(Rect2(x, -29, 2, 9), IRON)
		draw_rect(Rect2(x, -29, 1, 9), IRON_HI)
		draw_rect(Rect2(x - 1, -29, 4, 2), IRON)
	draw_circle(Vector2(14, -22), 2.5, IRON_HI)
	draw_circle(Vector2(14, -22), 1.2, WOOD)


func _draw_topo_board() -> void:
	_shadow(30)
	_post(-10, -34)
	_post(10, -34)
	draw_rect(Rect2(-14, -36, 28, 22).grow(1), INK)
	draw_rect(Rect2(-14, -36, 28, 22), Color("d8cfb4"))
	# three pencil topos: a crack line with belay dots
	for i in 3:
		var x := -10.0 + i * 9.0
		draw_rect(Rect2(x - 1, -34, 8, 18), PAPER)
		draw_line(Vector2(x + 3, -17), Vector2(x + 1, -26), INK, 1.0)
		draw_line(Vector2(x + 1, -26), Vector2(x + 4, -33), INK, 1.0)
		draw_rect(Rect2(x + 1, -26, 1, 1), ROPE_RED)
	draw_rect(Rect2(-14, -36, 28, 1), Color("f0ead8"))


func _draw_haul_bag() -> void:
	_shadow(16, 5)
	draw_rect(Rect2(-6, -18, 12, 18).grow(1), INK)
	draw_rect(Rect2(-6, -18, 12, 18), Color("8a7a52"))
	draw_rect(Rect2(-6, -18, 3, 18), Color("a8966a"))
	draw_rect(Rect2(-6, -12, 12, 1), Color("6a5a3a"))
	draw_rect(Rect2(1, -9, 4, 4), Color("b8402e"))
	# the haul loops
	draw_arc(Vector2(-2, -19), 3.0, PI, TAU, 6, INK, 1.0)
	draw_arc(Vector2(3, -19), 3.0, PI, TAU, 6, INK, 1.0)


func _draw_guide_slate() -> void:
	draw_rect(Rect2(-1, -10, 2, 10), WOOD_DARK)
	draw_rect(Rect2(-8, -22, 16, 12).grow(1), INK)
	draw_rect(Rect2(-8, -22, 16, 12), WOOD)
	draw_rect(Rect2(-7, -21, 14, 10), Color("2e3a36"))
	draw_rect(Rect2(-5, -19, 6, 1), PAPER)
	draw_rect(Rect2(-5, -16, 9, 1), PAPER)
	draw_rect(Rect2(-5, -13, 4, 1), Color(PAPER, 0.6))


func _draw_chalk_bucket() -> void:
	_shadow(12, 4)
	draw_rect(Rect2(-5, -9, 10, 9).grow(1), INK)
	draw_rect(Rect2(-5, -9, 10, 9), IRON_HI)
	draw_rect(Rect2(-5, -9, 2, 9), Color("8a8682"))
	draw_rect(Rect2(-4, -10, 8, 2), PAPER)
	# the brush
	draw_line(Vector2(2, -9), Vector2(6, -16), WOOD, 2.0)
	draw_rect(Rect2(5, -18, 3, 3), Color("d8c8a0"))


func _draw_tent_trunk() -> void:
	_shadow(24, 5)
	_plank_box(Rect2(-11, -12, 22, 12), Color("4f5a38"))
	draw_rect(Rect2(-12, -15, 24, 4).grow(1), INK)
	draw_rect(Rect2(-12, -15, 24, 4), Color("5f6a44"))
	draw_rect(Rect2(-7, -13, 14, 1), PAPER)
	draw_rect(Rect2(-1, -11, 2, 3), IRON_HI)


func _draw_rescue_litter() -> void:
	_shadow(30, 6)
	# a wire basket leaned up on its end against a stake
	var frame := PackedVector2Array([Vector2(-12, 0), Vector2(-8, -30), Vector2(6, -30), Vector2(12, 0)])
	draw_colored_polygon(frame, Color(INK, 0.9))
	var inner := PackedVector2Array([Vector2(-10, -1), Vector2(-7, -28), Vector2(5, -28), Vector2(10, -1)])
	draw_colored_polygon(inner, Color("a8b0a8"))
	for y in range(-26, -1, 4):
		draw_line(Vector2(-9, y), Vector2(9, y), Color("6a726a"), 1.0)
	draw_line(Vector2(-1, -28), Vector2(0, -1), Color("6a726a"), 1.0)
	draw_rect(Rect2(-12, -2, 3, 2), Color("d04a2a"))
	draw_rect(Rect2(9, -2, 3, 2), Color("d04a2a"))


func _draw_sar_peg() -> void:
	_shadow(10, 4)
	_post(0, -34, 4)
	draw_rect(Rect2(2, -30, 4, 2), WOOD_DARK)
	# the helmet hung on the peg, and the radio case under it
	draw_circle(Vector2(6, -26), 6.0, INK)
	draw_circle(Vector2(6, -26), 5.0, Color("e8a020"))
	draw_circle(Vector2(4, -28), 2.0, Color("f8d070"))
	draw_rect(Rect2(-1, -28, 14, 2), Color("e8a020"))
	draw_rect(Rect2(2, -16, 7, 9).grow(1), INK)
	draw_rect(Rect2(2, -16, 7, 9), Color("6a5a3a"))
	draw_line(Vector2(8, -16), Vector2(10, -22), IRON, 1.0)


func _draw_ice_pegs() -> void:
	_shadow(28, 5)
	_post(-11, -28)
	_post(11, -28)
	draw_rect(Rect2(-13, -28, 26, 2).grow(1), INK)
	draw_rect(Rect2(-13, -28, 26, 2), WOOD_HI)
	for x in range(-10, 12, 4):
		draw_rect(Rect2(x, -28, 1, 1), INK)
	if Gear.have("ice_axe") > 0:
		draw_line(Vector2(-4, -27), Vector2(-4, -6), WOOD_DARK, 2.0)
		draw_rect(Rect2(-9, -30, 10, 2), IRON_HI)
	if Gear.have("crampons") > 0:
		draw_rect(Rect2(3, -24, 6, 8), Color(IRON, 0.9))
		for y in range(-24, -15, 2):
			draw_rect(Rect2(2, y, 1, 1), IRON_HI)


## Salathé's bench anvil, spiked into an oak round, a piton across its face.
func _draw_anvil() -> void:
	_shadow(24, 5)
	# the stump
	draw_rect(Rect2(-9, -12, 18, 12).grow(1), INK)
	draw_rect(Rect2(-9, -12, 18, 12), WOOD)
	draw_rect(Rect2(-9, -12, 18, 2), WOOD_HI)
	draw_rect(Rect2(-9, -4, 18, 4), WOOD_DARK)
	# the anvil: foot, waist, face and horn
	draw_rect(Rect2(-6, -15, 12, 3).grow(1), INK)
	draw_rect(Rect2(-3, -19, 6, 4).grow(1), INK)
	draw_rect(Rect2(-8, -23, 14, 4).grow(1), INK)
	draw_rect(Rect2(6, -22, 5, 2).grow(1), INK)
	draw_rect(Rect2(-6, -15, 12, 3), IRON)
	draw_rect(Rect2(-3, -19, 6, 4), IRON)
	draw_rect(Rect2(-8, -23, 14, 4), IRON)
	draw_rect(Rect2(6, -22, 5, 2), IRON)
	draw_rect(Rect2(-8, -23, 14, 1), IRON_HI)
	draw_rect(Rect2(6, -22, 5, 1), IRON_HI)
	# a piton waiting on the face
	draw_rect(Rect2(-5, -25, 8, 1), STEEL_HI)
	draw_rect(Rect2(2, -26, 2, 2), STEEL_HI)


## Salathé's wall hammer, hung by its cord from a peg on a post.
func _draw_wall_hammer() -> void:
	_shadow(10, 4)
	_post(0, -34, 4)
	draw_rect(Rect2(2, -30, 4, 2), WOOD_DARK)
	# the cord loop, the handle and the head
	draw_line(Vector2(5, -29), Vector2(7, -24), ROPE_RED, 1.0)
	draw_rect(Rect2(6, -24, 2, 13).grow(1), INK)
	draw_rect(Rect2(6, -24, 2, 13), WOOD_HI)
	draw_rect(Rect2(3, -13, 9, 4).grow(1), INK)
	draw_rect(Rect2(3, -13, 9, 4), IRON)
	draw_rect(Rect2(3, -13, 9, 1), IRON_HI)
	draw_rect(Rect2(11, -14, 2, 6), IRON)


## Matthes's range pole: red and white bands, a steel shoe.
func _draw_range_pole() -> void:
	_shadow(8, 3)
	draw_rect(Rect2(-1, -58, 3, 58).grow(1), INK)
	for i in 7:
		draw_rect(Rect2(-1, -58 + i * 8, 3, 8), ROPE_RED if i % 2 == 0 else PAPER)
	draw_rect(Rect2(-1, -2, 3, 2), IRON_HI)
	draw_rect(Rect2(-1, -58, 1, 56), Color(1, 1, 1, 0.25))


## Matthes's chart of the range's glaciers on a board under oilcloth.
func _draw_glacier_chart() -> void:
	_shadow(30)
	_post(-10, -34)
	_post(10, -34)
	draw_rect(Rect2(-14, -36, 28, 22).grow(1), INK)
	draw_rect(Rect2(-14, -36, 28, 22), PAPER)
	draw_rect(Rect2(-14, -36, 28, 1), Color("f0ead8"))
	# the crest as a pencil line, the glaciers as blue marks under it
	var crest := PackedVector2Array([Vector2(-12, -22), Vector2(-7, -28), Vector2(-3, -24), Vector2(2, -31), Vector2(6, -26), Vector2(12, -29)])
	draw_polyline(crest, INK, 1.0)
	for at: Vector2 in [Vector2(-8, -25), Vector2(-2, -22), Vector2(1, -28), Vector2(5, -24), Vector2(9, -26)]:
		draw_rect(Rect2(at.x, at.y, 2, 2), WEBBING)
		draw_rect(Rect2(at.x, at.y, 1, 1), WEBBING_HI)
	# the title, and the ruled margin for more years
	draw_rect(Rect2(-11, -34, 14, 1), INK)
	for y in [-19, -17]:
		draw_rect(Rect2(-11, y, 22, 1), Color(INK, 0.35))


## A punched-tin candle lantern hung from a post.
func _draw_candle_lantern() -> void:
	_shadow(10, 4)
	_post(0, -36, 4)
	draw_rect(Rect2(2, -34, 6, 2), WOOD_DARK)
	draw_line(Vector2(7, -32), Vector2(7, -28), IRON, 1.0)
	draw_rect(Rect2(4, -28, 6, 10).grow(1), INK)
	draw_rect(Rect2(4, -28, 6, 10), STEEL_HI)
	draw_rect(Rect2(4, -28, 6, 2), STEEL)
	# the punched holes, lit
	for at: Vector2 in [Vector2(5, -24), Vector2(7, -22), Vector2(8, -25), Vector2(6, -20)]:
		draw_rect(Rect2(at.x, at.y, 1, 1), FLAME_HI)


## Muir's alder staff leaning in a forked stake.
func _draw_canyon_staff() -> void:
	_shadow(10, 4)
	_post(-3, -18, 3)
	draw_line(Vector2(-4, -18), Vector2(-7, -23), WOOD_DARK, 2.0)
	draw_line(Vector2(-2, -18), Vector2(1, -23), WOOD_DARK, 2.0)
	draw_line(Vector2(7, 0), Vector2(-3, -46), INK, 4.0)
	draw_line(Vector2(7, 0), Vector2(-3, -46), WOOD_HI, 2.0)
	draw_line(Vector2(1, -28), Vector2(-1, -36), WOOD_DARK, 2.0)


## Greg's smoke rack: four poles, a willow lattice, trout going gold.
func _draw_smoke_rack() -> void:
	_shadow(30, 6)
	for x in [-12.0, 12.0]:
		_post(x, -26, 3)
	draw_rect(Rect2(-14, -26, 28, 2).grow(1), INK)
	draw_rect(Rect2(-14, -26, 28, 2), WOOD_HI)
	for x in range(-10, 12, 5):
		draw_rect(Rect2(x, -25, 1, 8), WOOD_DARK)
	# split trout hung on the lattice
	for x in [-9.0, -2.0, 5.0]:
		draw_rect(Rect2(x, -23, 4, 8).grow(1), INK)
		draw_rect(Rect2(x, -23, 4, 8), Color("c98a3c"))
		draw_rect(Rect2(x, -23, 1, 8), Color("e8b860"))
	# the ring of stones and a thread of smoke
	for x in [-8.0, -2.0, 4.0]:
		draw_rect(Rect2(x, -4, 5, 3), GRANITE_SHADE)
		draw_rect(Rect2(x, -4, 5, 1), GRANITE)
	draw_rect(Rect2(-1, -10, 2, 4), Color(1, 1, 1, 0.3))
	draw_rect(Rect2(1, -15, 2, 4), Color(1, 1, 1, 0.2))


## Grinnell's dip net and a specimen jar on a peg.
func _draw_dip_net() -> void:
	_shadow(10, 4)
	_post(0, -34, 4)
	draw_rect(Rect2(2, -28, 5, 2), WOOD_DARK)
	# the net: a long handle, a hoop, the bag
	draw_line(Vector2(8, -2), Vector2(8, -40), INK, 3.0)
	draw_line(Vector2(8, -2), Vector2(8, -40), WOOD_HI, 1.0)
	draw_arc(Vector2(8, -44), 5.0, 0, TAU, 12, INK, 2.0)
	draw_arc(Vector2(8, -44), 5.0, 0, TAU, 12, IRON_HI, 1.0)
	draw_rect(Rect2(5, -44, 6, 6), Color(CANVAS_SHADE, 0.8))
	# the jar at the foot
	draw_rect(Rect2(-9, -8, 6, 8).grow(1), INK)
	draw_rect(Rect2(-9, -8, 6, 8), GLASS)
	draw_rect(Rect2(-9, -9, 6, 2), IRON_HI)
	draw_rect(Rect2(-8, -5, 4, 2), PAPER)


func _draw_drying_line() -> void:
	_shadow(10, 4)
	_post(-22, -40, 4)
	_post(22, -40, 4)
	# the line sags between the poles, with things pegged on it
	var sag := PackedVector2Array()
	for i in 11:
		var t := i / 10.0
		sag.append(Vector2(-20 + 40.0 * t, -36 + 5.0 * sin(t * PI)))
	draw_polyline(sag, INK, 1.0)
	# a rope draped over it, a sock, a bandana
	draw_rect(Rect2(-14, -34, 3, 12), ROPE_RED)
	draw_rect(Rect2(-12, -34, 2, 14), ROPE_HI)
	draw_rect(Rect2(-2, -32, 4, 8).grow(1), INK)
	draw_rect(Rect2(-2, -32, 4, 8), Color("d8d0b8"))
	draw_rect(Rect2(-2, -26, 6, 2), Color("d8d0b8"))
	draw_rect(Rect2(8, -34, 8, 7).grow(1), INK)
	draw_rect(Rect2(8, -34, 8, 7), Color("b83a3a"))
	draw_rect(Rect2(10, -31, 1, 1), PAPER)


## Leopard lilies (John Muir's, from the meadow work): tall stalks of
## nodding orange flowers, freckled, in summer; green stalks in spring and
## seed heads in fall; cut back in winter.
func _draw_lily_bed() -> void:
	_shadow(26, 6)
	if GameClock.season == GameClock.Season.WINTER:
		for x in [-6, 0, 6]:
			draw_rect(Rect2(x, -5, 2, 5), BARK)
		return
	var orange := Color("e8742a")
	for stalk: Array in [[-8.0, -38.0], [-2.0, -46.0], [5.0, -40.0], [10.0, -32.0]]:
		var x: float = stalk[0]
		var top: float = stalk[1]
		draw_line(Vector2(x, 0), Vector2(x, top), LEAF_DARK, 2.0)
		for y in range(int(top) + 8, -4, 7):
			draw_line(Vector2(x, y), Vector2(x - 4, y - 2), LEAF, 1.0)
			draw_line(Vector2(x, y + 3), Vector2(x + 4, y + 1), LEAF, 1.0)
		if GameClock.season == GameClock.Season.SUMMER:
			for f: Vector2 in [Vector2(-3, 2), Vector2(3, 4)]:
				var at := Vector2(x, top) + f
				draw_rect(Rect2(at + Vector2(-2, 0), Vector2(5, 3)).grow(1), INK)
				draw_rect(Rect2(at + Vector2(-2, 0), Vector2(5, 3)), orange)
				draw_rect(Rect2(at + Vector2(-3, -1), Vector2(1, 2)), orange)
				draw_rect(Rect2(at + Vector2(3, -1), Vector2(1, 2)), orange)
				draw_rect(Rect2(at + Vector2(0, 1), Vector2(1, 1)), Color("5a1a10"))
		elif GameClock.season == GameClock.Season.FALL:
			draw_rect(Rect2(Vector2(x - 1, top - 2), Vector2(3, 5)), Color("a08a5a"))


## Enid Michael's sedge nursery: a wooden trough of wet soil and rows of
## sedge plugs, with a seed envelope tacked to the end.
func _draw_sedge_trough() -> void:
	_shadow(56, 8)
	draw_rect(Rect2(-26, -14, 52, 14).grow(1), INK)
	draw_rect(Rect2(-26, -14, 52, 14), WOOD)
	draw_rect(Rect2(-26, -14, 52, 2), WOOD_HI)
	draw_rect(Rect2(-24, -12, 48, 4), Color("2e241a"))
	if GameClock.season != GameClock.Season.WINTER:
		var green := LEAF if GameClock.season != GameClock.Season.FALL else Color("a8984a")
		for i in 8:
			var x := -22 + i * 6
			for k in 3:
				draw_line(Vector2(x + k, -11), Vector2(x + (k - 1) * 2, -18 - (i + k) % 3), green, 1.0)
	draw_rect(Rect2(-26, -6, 52, 1), WOOD_DARK)
	draw_rect(Rect2(20, -10, 7, 6), PAPER)
	draw_rect(Rect2(21, -8, 5, 1), INK)


## Dot Pemberton's Nose watch sheet: a cedar shingle on a stake with her
## penciled tally sheet pinned under tin tacks.
func _draw_scope_log() -> void:
	_shadow(14, 5)
	_post(0, -18, 3)
	draw_rect(Rect2(-9, -30, 18, 16).grow(1), INK)
	draw_rect(Rect2(-9, -30, 18, 16), WOOD)
	draw_rect(Rect2(-9, -30, 18, 2), WOOD_HI)
	draw_rect(Rect2(-6, -27, 12, 11), PAPER)
	draw_rect(Rect2(-5, -26, 2, 2), IRON_HI)
	draw_rect(Rect2(3, -26, 2, 2), IRON_HI)
	for y in [-23, -21, -19]:
		draw_rect(Rect2(-4, y, 8, 1), IRON_HI)
	draw_rect(Rect2(0, -24, 1, 6), ROPE_RED)


## Dick Leonard's brass sighting compass on a chamfered post.
func _draw_rim_compass() -> void:
	_shadow(12, 5)
	_post(0, -22, 4)
	draw_rect(Rect2(-5, -26, 10, 5).grow(1), INK)
	draw_rect(Rect2(-5, -26, 10, 5), WOOD_HI)
	draw_circle(Vector2(0, -28), 6.0, INK)
	draw_circle(Vector2(0, -28), 5.0, Color("c89a38"))
	draw_circle(Vector2(0, -28), 3.6, GLASS)
	draw_line(Vector2(-2, -26), Vector2(2, -30), ROPE_RED, 1.0)
	draw_rect(Rect2(-1, -29, 2, 2), INK)


## François Matthes's glacial-polished Tenaya granite sample on a wooden cradle.
func _draw_polish_slate() -> void:
	_shadow(18, 6)
	_plank_box(Rect2(-9, -6, 18, 6), WOOD_DARK)
	draw_rect(Rect2(-7, -14, 14, 9).grow(1), INK)
	draw_rect(Rect2(-7, -14, 14, 9), GRANITE)
	draw_rect(Rect2(-7, -14, 14, 3), GRANITE_HI)
	draw_line(Vector2(-5, -13), Vector2(2, -10), GLASS, 1.5)
	draw_rect(Rect2(-4, -9, 8, 3), PAPER)
	draw_rect(Rect2(-3, -8, 6, 1), INK)

