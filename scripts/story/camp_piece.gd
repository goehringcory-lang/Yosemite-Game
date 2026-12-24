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
	"lily_bed": Vector2(20, 6), "sedge_trough": Vector2(50, 10),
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
	if piece.id == "hearth_kettle" and Camp.pour_kettle():
		Sound.play("item_get", -6.0, 0.05)
		get_tree().call_group("hud", "show_message", "Poured a steaming mug of Bracebridge Spiced Wassail from the hearth kettle.")
		return
	get_tree().call_group("hud", "show_info", piece.name, Camp.describe(piece.id))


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
const PAPER := Color("f5eee0")
const GLASS := Color("cfe4ea")
const FLAME := Color("f5a33a")
const FLAME_HI := Color("fbe08a")
const SHADOW := Color(0, 0, 0, 0.25)


## The pieces that are pictures, modelled and lit in Blender by
## tools/blender/buildings/homestead_yard.py: where each one's top left corner
## goes from the point it stands on, and the size of its shadow (none for
## what stands over the fire). What changes on them is drawn on top.
const YARD := {
	"chest": [Vector2(-18, -28), Vector2(30, 6)],
	"camp_chair": [Vector2(-12, -20), Vector2(18, 5)],
	"gear_rack": [Vector2(-22, -38), Vector2(40, 6)],
	"lantern": [Vector2(-8, -38), Vector2(10, 4)],
	"wall_tent": [Vector2(-52, -70), Vector2(84, 10)],
	"hammock": [Vector2(-40, -36), Vector2(72, 8)],
	"chalk_peg": [Vector2(-14, -34), Vector2(14, 4)],
	"bird_bath": [Vector2(-18, -24), Vector2(26, 6)],
	"woodpile": [Vector2(-24, -30), Vector2(44, 8)],
	"pot_crane": [Vector2(-20, -40), Vector2(0, 0)],
	"dutch_oven": [Vector2(-12, -20), Vector2(16, 4)],
	"bear_box": [Vector2(-20, -26), Vector2(36, 8)],
	"guardian_sign": [Vector2(-26, -52), Vector2(14, 4)],
	"field_table": [Vector2(-24, -32), Vector2(38, 7)],
	"workbench": [Vector2(-24, -32), Vector2(42, 8)],
	"hearth_kettle": [Vector2(-14, -24), Vector2(16, 4)],
	"kitchen_garden": [Vector2(-46, -42), Vector2(0, 0)],
	"rock_garden": [Vector2(-38, -28), Vector2(70, 10)],
	"food_pole": [Vector2(-38, -72), Vector2(70, 8)],
	"root_cellar": [Vector2(-32, -34), Vector2(0, 0)],
	"rope_hooks": [Vector2(-8, -48), Vector2(12, 4)],
	"iron_board": [Vector2(-22, -40), Vector2(38, 6)],
	"topo_board": [Vector2(-18, -42), Vector2(30, 6)],
	"haul_bag": [Vector2(-12, -28), Vector2(16, 5)],
	"guide_slate": [Vector2(-12, -28), Vector2(0, 0)],
	"chalk_bucket": [Vector2(-10, -24), Vector2(12, 4)],
	"tent_trunk": [Vector2(-16, -22), Vector2(24, 5)],
	"rescue_litter": [Vector2(-18, -38), Vector2(30, 6)],
	"sar_peg": [Vector2(-8, -42), Vector2(10, 4)],
	"ice_pegs": [Vector2(-18, -36), Vector2(28, 5)],
	"drying_line": [Vector2(-28, -46), Vector2(10, 4)],
	"anvil": [Vector2(-16, -34), Vector2(24, 5)],
	"wall_hammer": [Vector2(-8, -42), Vector2(10, 4)],
	"range_pole": [Vector2(-6, -64), Vector2(8, 3)],
	"glacier_chart": [Vector2(-18, -42), Vector2(30, 6)],
	"candle_lantern": [Vector2(-8, -44), Vector2(10, 4)],
	"canyon_staff": [Vector2(-14, -52), Vector2(10, 4)],
	"smoke_rack": [Vector2(-20, -34), Vector2(30, 6)],
	"dip_net": [Vector2(-14, -54), Vector2(10, 4)],
	"scope_log": [Vector2(-14, -36), Vector2(14, 5)],
	"rim_compass": [Vector2(-12, -40), Vector2(12, 5)],
	"polish_slate": [Vector2(-14, -22), Vector2(18, 6)],
	"snow_stake": [Vector2(-6, -52), Vector2(10, 4)],
	"cider_press": [Vector2(-20, -44), Vector2(30, 7)],
	"long_table": [Vector2(-34, -24), Vector2(58, 8)],
	"old_skis": [Vector2(-14, -54), Vector2(14, 4)],
	"second_chair": [Vector2(-14, -30), Vector2(20, 6)],
	"trail_post": [Vector2(-10, -40), Vector2(12, 4)],
	"sedge_trough": [Vector2(-30, -20), Vector2(56, 8)],
	"grafted_row": [Vector2(-26, -8), Vector2(0, 0)],
	"string_lights": [Vector2(-36, -40), Vector2(64, 5)],
}


func _draw() -> void:
	if not is_shown():
		return
	if YARD.has(piece.id):
		var place: Array = YARD[piece.id]
		if place[1].x > 0:
			_shadow(place[1].x, place[1].y)
		draw_texture(Cabin.art("yard/" + piece.id), place[0])
	match piece.id:
		"gear_rack": _draw_gear_rack()
		"lantern": _draw_lantern()
		"print": _draw_print()
		"bird_bath": _draw_bird_bath()
		"fish_board": _draw_fish_board()
		"press_frames": _draw_press_frames()
		"keepsake_shelf": _draw_keepsake_shelf()
		"summit_cairn": _draw_cairn()
		"curio_shelf": _draw_curio_shelf()
		"string_lights": _draw_string_lights()
		"hearth_kettle": _draw_hearth_kettle()
		"hill_study": _draw_hill_study()
		"apple_tree": _draw_apple_tree()
		"kitchen_garden": _draw_kitchen_garden()
		"lily_bed": _draw_lily_bed()
		"sedge_trough": _draw_sedge_trough()
		"redbud": _draw_redbud()
		"root_cellar": _draw_root_cellar()
		"rope_hooks": _draw_rope_hooks()
		"ice_pegs": _draw_ice_pegs()
		"smoke_rack": _draw_smoke_rack()
		"grafted_row": _draw_grafted_row()
	_draw_twinkle()


func _draw_grafted_row() -> void:
	for x in [-18, 0, 18]:
		draw_rect(Rect2(x - 1, -20, 2, 20), WOOD_DARK)
		draw_rect(Rect2(x - 2, -11, 4, 4), CANVAS)
		for leaf: Vector2 in [Vector2(-5, -20), Vector2(1, -23), Vector2(1, -16)]:
			draw_rect(Rect2(Vector2(x, 0) + leaf, Vector2(4, 3)), Color("5c8a3a"))


func _shadow(width: float, height := 6.0) -> void:
	draw_set_transform(Vector2(0, -1), 0.0, Vector2(1.0, height / width))
	draw_circle(Vector2.ZERO, width / 2.0, SHADOW)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _post(x: float, top: float, width := 3.0) -> void:
	draw_rect(Rect2(x - width / 2.0 - 1, top - 1, width + 2, -top + 1), INK)
	draw_rect(Rect2(x - width / 2.0, top, width, -top), WOOD)
	draw_rect(Rect2(x - width / 2.0, top, 1, -top), WOOD_HI)


func _draw_gear_rack() -> void:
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
	if not _night():
		return
	for x in [4, 7]:
		draw_rect(Rect2(x, -24, 2, 6), FLAME)
		draw_rect(Rect2(x, -23, 2, 3), FLAME_HI)


func _night() -> bool:
	return GameClock.hour >= 19 or GameClock.hour < 6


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


func _draw_bird_bath() -> void:
	# a junco on the rim, mornings
	if GameClock.hour >= 6 and GameClock.hour < 11:
		draw_rect(Rect2(8, -21, 5, 4), Color("4a4a52"))
		draw_rect(Rect2(8, -19, 5, 2), Color("d8d0c0"))
		draw_rect(Rect2(12, -21, 2, 1), Color("e8c8a0"))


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


func _draw_string_lights() -> void:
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


func _draw_hearth_kettle() -> void:
	# steam when a fresh mug is ready to pour today
	if Camp.can_pour_kettle():
		draw_rect(Rect2(-1, -24, 2, 2), Color(1, 1, 1, 0.55))
		draw_rect(Rect2(1, -27, 2, 2), Color(1, 1, 1, 0.35))


# ------------------------------------------------------- the homestead's yard

const LEAF := Color("4f7a34")
const LEAF_HI := Color("78a24a")
const LEAF_DARK := Color("33521f")
const BARK := Color("6a4a30")
const APPLE := Color("c23a2a")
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
	# onions in the left bed (green tops, pink heads in spring), mint in the right
	if GameClock.season == GameClock.Season.WINTER:
		return
	for i in 5:
		var x := -31.0 + i * 6.0
		draw_line(Vector2(x, -14), Vector2(x - 1, -24), LEAF_DARK, 1.0)
		draw_line(Vector2(x + 1, -14), Vector2(x + 2, -23), LEAF_HI, 1.0)
		if Camp.can_harvest(piece.id):
			draw_rect(Rect2(x - 1, -27, 3, 3), Color("d478a8"))
	for i in 4:
		_leaves(Vector2(8.0 + i * 7.0, -17), 3.0)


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


func _draw_root_cellar() -> void:
	if Camp.can_harvest(piece.id):
		# a string of dried apples hung by the door
		draw_line(Vector2(-16, -24), Vector2(-16, -8), CANVAS_DARK, 1.0)
		for y in range(-22, -8, 4):
			draw_rect(Rect2(-18, y, 4, 3), Color("c8a060"))


# ---------------------------------------------------- the gear tent's fittings

func _draw_rope_hooks() -> void:
	# a rope coiled over the top hook
	if Gear.have("rope") > 0:
		for i in 3:
			draw_arc(Vector2(6, -30 + i * 2), 5.0 - i * 0.6, 0.2, PI - 0.2, 8, INK, 2.0)
			draw_arc(Vector2(6, -30 + i * 2), 5.0 - i * 0.6, 0.2, PI - 0.2, 8, ROPE_RED if i % 2 == 0 else ROPE_HI, 1.0)


func _draw_ice_pegs() -> void:
	if Gear.have("ice_axe") > 0:
		draw_line(Vector2(-4, -27), Vector2(-4, -6), WOOD_DARK, 2.0)
		draw_rect(Rect2(-9, -30, 10, 2), IRON_HI)
	if Gear.have("crampons") > 0:
		draw_rect(Rect2(3, -24, 6, 8), Color(IRON, 0.9))
		for y in range(-24, -15, 2):
			draw_rect(Rect2(2, y, 1, 1), IRON_HI)


## Greg's smoke rack: four poles, a willow lattice, trout going gold.
func _draw_smoke_rack() -> void:
	# a thread of smoke
	draw_rect(Rect2(-1, -10, 2, 4), Color(1, 1, 1, 0.3))
	draw_rect(Rect2(1, -15, 2, 4), Color(1, 1, 1, 0.2))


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
	if GameClock.season == GameClock.Season.WINTER:
		return
	var green := LEAF if GameClock.season != GameClock.Season.FALL else Color("a8984a")
	for i in 8:
		var x := -22 + i * 6
		for k in 3:
			draw_line(Vector2(x + k, -11), Vector2(x + (k - 1) * 2, -18 - (i + k) % 3), green, 1.0)


