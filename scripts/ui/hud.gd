class_name HUD
extends CanvasLayer
## On-screen info: date, time, where you are, a hint line naming the keys for
## the Journal, Quests and Backpack (which hold everything else), messages,
## signs you're reading, and screen fades.

## Walking this far (pixels) from a sign closes it.
const INFO_CLOSE_DISTANCE := 24.0
## Gap (pixels) between the message and the sign panel it sits above.
const MESSAGE_GAP := 2.0
## Seconds the place name stays up after you arrive.
const LOCATION_SHOWN := 4.0
## Longest wait (seconds) for a trip's black to lift before a region card shows.
const ARRIVAL_WAIT := 3.0
## A short reminder when returning from the book.
const HINTS_SHOWN := 3.0
## The wipe's color: the deep night of the palette, not flat black.
const WIPE_COLOR := Color(0.067, 0.059, 0.09)
## Over everything drawn on the world, the depth pass last (HD2DPost, on 2):
## under it, the date at the top of the screen went soft and pale with the
## far hills. Under the lookouts' film bars and every menu.
const LAYER := 5
const COVERING_GROUPS := ["journal", "pause_menu", "park_map", "day_summary", "photo_album", "gear_tent", "park_guide", "museum_view", "hike_planner"]

var _player: Player
## The food energy you carry, under the time.
var food_label: Label
var _location_text := ""
var _region_name := ""
var _location_tween: Tween
var _hints_tween: Tween
var _status: Label
## The "you got this" cards at the top left.
var toasts: ItemToasts
## Discoveries wait for a quiet moment. Pickups always get immediate feedback.
var _discoveries: Array[String] = []
var _discovery_card: ItemToasts
var _discovery_icon: Texture2D
var _book_open := false
var _discovery_sting_at := -100000
## Milliseconds between discovery stings.
const DISCOVERY_STING_GAP_MS := 6000
## The menu-sized root every HUD element sits under (see UiScale).
var _screen: Control
## Darkens the world behind the pause menu and the book.
var _dim: ColorRect
var _message_tween: Tween
var _info_anchor := Vector2.ZERO
## True while a menu, map or conversation covers the screen.
var _covered := false
## The big region name card shown on a first arrival (see show_arrival).
var arrival_title: ArrivalTitle
## What the use prompt names, so a new target fades its prompt in.
var _prompt_target: Node
var _prompt_tween: Tween

## Sent when the player switches between keyboard and gamepad, so screens
## showing button names can refresh them.
signal device_changed

@onready var date_label: Label = %DateLabel
@onready var time_label: Label = %TimeLabel
@onready var status_bar: HBoxContainer = %StatusBar
@onready var message_label: Label = %MessageLabel
@onready var fade: ColorRect = %Fade
@onready var location_label: Label = %LocationLabel
## Pickups closer together than this (ms) count as one haul (see
## pickup_pitch): each a step higher, up to PICKUP_STEPS steps.
const PICKUP_CHAIN_MS := 1500
const PICKUP_STEP := 0.06
const PICKUP_STEPS := 6
var _pickup_chain := 0
var _pickup_at := -100000
## Items that come with no picture in the world fly in from whoever handed
## them over (see _arc_in): at most ARC_MAX in one go (one on Low), each
## ARC_STAGGER behind the last, a find's own pop counting as one.
const ARC_WINDOW_MS := 400
const ARC_MAX := 3
const ARC_STAGGER := 0.07
var _arc_at := -100000
var _arc_count := 0
## The food purse when last shown, so a change can bump it.
var _purse_shown := -1
var _purse_apple: TextureRect
var _purse_tween: Tween
## The use prompt's dip when you press to use what it names (whole pixels).
var _prompt_dip := 0.0
var _dip_tween: Tween
## The compass across the top of the screen (see Compass).
var compass: Compass
## "Quest complete" stamped across the top, once the talk is over.
var quest_stamp: QuestStamp
@onready var info_panel: PanelContainer = %InfoPanel
@onready var info_title: Label = %InfoTitle
@onready var info_text: Label = %InfoText
@onready var prompt_panel: PanelContainer = %PromptPanel
@onready var prompt_label: Label = %PromptLabel
@onready var clock_panel: PanelContainer = $ClockPanel
@onready var location_panel: PanelContainer = %LocationPanel

## True after the last input came from a gamepad, so prompts name its buttons.
var _gamepad := false


func _ready() -> void:
	layer = LAYER
	add_to_group("hud")
	add_to_group(UiText.GROUP)
	UiScale.layer(self)
	_screen = UiScale.wrap_children(self)
	message_label.modulate.a = 0.0
	message_label.custom_minimum_size.x = UiText.px_up_to(260.0, UiScale.SCREEN.x - 8.0)
	status_bar.modulate.a = 0.0
	var wipe := ShaderMaterial.new()
	wipe.shader = preload("res://assets/shaders/pixel_wipe.gdshader")
	wipe.set_shader_parameter("rect_size", UiScale.SCREEN)
	fade.material = wipe
	fade.color = Color(WIPE_COLOR, fade.color.a)
	GameClock.time_changed.connect(_refresh_clock.unbind(2))
	GameClock.day_started.connect(_refresh_clock.unbind(3))
	device_changed.connect(_refresh_status)
	QuestLog.changed.connect(_refresh_status)
	_dim = ColorRect.new()
	_dim.color = Color(0.082, 0.078, 0.11, 0)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(_dim)
	_screen.move_child(_dim, 0)
	# Use the same slim frame for messages and guidance.
	message_label.add_theme_stylebox_override("normal", MenuInput.float_card_style(7, 7, 3, 3))
	toasts = ItemToasts.new()
	_screen.add_child(toasts)
	_discovery_card = ItemToasts.new()
	add_overlay(_discovery_card)
	# signs at the screen's edge toward landmarks and undiscovered places
	var signs := Wayfinding.new()
	_screen.add_child(signs)
	# a region's name across the screen on a first arrival
	arrival_title = ArrivalTitle.new()
	_screen.add_child(arrival_title)
	# a pointer toward what you track on the park map
	var tracker := Tracker.new()
	_screen.add_child(tracker)
	# the compass across the top, with the tracked pin and what's near
	compass = Compass.new()
	compass.tracker = tracker
	compass.signs = signs
	_screen.add_child(compass)
	# the plate of the trail signpost you stand by
	_screen.add_child(SignPlate.new())
	# the followed quest and its next step, under the clock
	_screen.add_child(ObjectiveLine.new())
	_screen.move_child(toasts, fade.get_index()) # under the fade, so the black covers it
	# the region card too: leaving on a trip while it shows, the black takes it
	_screen.move_child(arrival_title, fade.get_index())
	quest_stamp = QuestStamp.new()
	quest_stamp.arrival = arrival_title
	_screen.add_child(quest_stamp)
	_screen.move_child(quest_stamp, fade.get_index())
	Inventory.added.connect(_on_item_added)
	Gear.added.connect(_on_gear_added)
	Gear.sent_to_camp.connect(_on_gear_sent_to_camp)
	QuestLog.quest_completed.connect(_on_quest_done)
	var panel := PanelContainer.new()
	# the hint line wears the light card the first-day card and the tracker
	# use: heavy brass is for the clock and menus, so the play screen stays calm
	UiInk.on_paper(panel)
	panel.add_theme_stylebox_override("panel", MenuInput.float_card_style(6.0, 6.0, 3.0, 3.0))
	_status = ButtonHints.new()
	_status.add_theme_color_override("font_color", MenuInput.DIM)
	panel.add_child(_status)
	status_bar.add_child(panel)
	# The clock and the place name are full cards; the hint line keeps the slim one.
	var plaque := clock_panel.get_theme_stylebox("panel", "PanelContainer").duplicate() as StyleBoxTexture
	plaque.texture = FineArt.tex("res://assets/ui/plaque.png")
	clock_panel.add_theme_stylebox_override("panel", plaque)
	# A thin oak rule between the date and the sky dial + time below it.
	var labels := time_label.get_parent()
	var divider := ColorRect.new()
	divider.color = UiInk.RULE
	divider.custom_minimum_size = Vector2(0, 1)
	labels.add_child(divider)
	labels.move_child(divider, time_label.get_index())
	# The sky dial sits on the time's row, under the date, so the plaque
	# grows down rather than out toward the place name.
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	labels.add_child(row)
	labels.move_child(row, time_label.get_index())
	labels.remove_child(time_label)
	var dial := ClockDial.new()
	dial.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(dial)
	time_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 1)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(right)
	right.add_child(time_label)
	# The food you carry, which is what you trade with, sits in a recessed
	# slot under the time, as Stardew Valley keeps your gold under its clock.
	var purse_box := PanelContainer.new()
	var purse_style := StyleBoxFlat.new()
	purse_style.bg_color = UiInk.CARD
	purse_style.border_color = Color("b88a4c")
	purse_style.set_border_width_all(1)
	purse_style.content_margin_left = 3.0
	purse_style.content_margin_right = 3.0
	purse_style.content_margin_top = 0.0
	purse_style.content_margin_bottom = 0.0
	purse_style.anti_aliasing = false
	purse_box.add_theme_stylebox_override("panel", purse_style)
	var purse := HBoxContainer.new()
	purse.alignment = BoxContainer.ALIGNMENT_END
	purse.add_theme_constant_override("separation", 2)
	var apple := TextureRect.new()
	var fruit := ItemDB.get_item("lamon_apple")
	apple.texture = ItemArt.row(fruit.icon) if fruit else null
	apple.custom_minimum_size = Vector2(16, 16)
	apple.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	apple.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	apple.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	purse.add_child(apple)
	_purse_apple = apple
	food_label = Label.new()
	food_label.add_theme_color_override("font_color", UiInk.HEADING)
	food_label.tooltip_text = "Food energy you carry (what you trade with)"
	purse.add_child(food_label)
	purse_box.add_child(purse)
	right.add_child(purse_box)
	Inventory.changed.connect(_refresh_food)
	_refresh_food()
	location_panel.add_theme_stylebox_override("panel", plaque)
	# The use prompt is a slim pixel-art beveled pill, so it doesn't cover
	# the person or the sign you're facing.
	var bubble := MenuInput.nine_slice("res://assets/ui/prompt_pill.png", 4.0)
	bubble.content_margin_left = 5.0
	bubble.content_margin_right = 5.0
	bubble.content_margin_top = 1.0
	bubble.content_margin_bottom = 2.0
	prompt_panel.add_theme_stylebox_override("panel", bubble)
	for box: Control in [clock_panel, location_panel, info_panel, prompt_panel, message_label]:
		UiInk.on_paper(box)


## Adds [param control] to the HUD's screen, under the wipe, so the black
## between places covers it (the first day's card and arrow use it).
func add_overlay(control: Control) -> void:
	_screen.add_child(control)
	_screen.move_child(control, fade.get_index())


## True while a menu, map or conversation covers the screen.
func is_covered() -> bool:
	return _covered


## Let the player read an arrival or a sign before offering the next step.
func guidance_blocked() -> bool:
	return _covered or arrival_title.is_showing() or info_panel.visible


func bind_player(player: Player) -> void:
	_player = player
	_refresh_clock()
	_refresh_status()


## Call after the player changes a setting, so prompts follow it.
func refresh_settings() -> void:
	device_changed.emit()


func show_message(text: String) -> void:
	message_label.text = text
	if _message_tween:
		_message_tween.kill()
	_message_tween = create_tween()
	_message_tween.tween_property(message_label, "modulate:a", 1.0, 0.2)
	_message_tween.tween_interval(2.5)
	_message_tween.tween_property(message_label, "modulate:a", 0.0, 0.6)


func _on_item_added(id: String, amount: int) -> void:
	var item := ItemDB.get_item(id)
	if item:
		toasts.notify(id, item.icon, item.display_name, amount)
		Sound.play("pickup", 0.0, 0.0, pickup_pitch())
		_arc_in(item.icon)


## Something came into the pack with no picture of its own in the world (a
## gift, a quest's reward, a buy, out of the chest): its icon pops out of
## whoever you're facing, or just over your head, and flies into you as a
## find does. A find already flying in (PickupPop.spawn) needs no second one.
func _arc_in(icon: Texture2D) -> void:
	if icon == null:
		return
	# a find sends its own pop just before or just after adding the item
	await get_tree().process_frame
	if not is_instance_valid(_player) or not _player.is_inside_tree() or fade.color.a > 0.05:
		return
	var now := Time.get_ticks_msec()
	if now - PickupPop.last_spawn_ms < ARC_WINDOW_MS:
		return
	if now - _arc_at > ARC_WINDOW_MS:
		_arc_at = now
		_arc_count = 0
	if _arc_count >= (1 if Settings.low() else ARC_MAX):
		return
	PickupPop.spawn_icon(icon, arc_origin(_player), _player, ARC_STAGGER * _arc_count)
	_arc_count += 1


## Where a handed-over thing comes from: the head of the person you face
## (or the thing: a chest, a rack, a stall), else a little over your own head.
static func arc_origin(player: Player) -> Vector2:
	var target := player.get_target() as Node2D
	if target and target.is_inside_tree():
		var at := target.global_position
		var off := at.distance_to(player.global_position)
		if off > 6.0 and off < 72.0:
			return at + Vector2(0, -24 if target is NPC or target.is_in_group("talkers") else -8)
	return player.global_position + Vector2(0, -48)


## Pickups in quick succession (a bush of berries, a handful of pine nuts)
## climb a little in pitch, up a step each, so a good haul sings; a pause
## starts over. Returns the pitch for this pickup.
func pickup_pitch() -> float:
	var now := Time.get_ticks_msec()
	_pickup_chain = _pickup_chain + 1 if now - _pickup_at < PICKUP_CHAIN_MS else 0
	_pickup_at = now
	return 1.0 + PICKUP_STEP * mini(_pickup_chain, PICKUP_STEPS) + randf_range(-0.02, 0.02)


## The region already has a title or a location banner. Only queue the
## smaller sights. The map and Logbook keep the counts.
func show_discovery(found: Dictionary) -> void:
	if found.get("viewpoint", false):
		show_message("From %s the whole Valley lies below you. Every place in it is on your area map now." % found.name)
		return
	_queue_discovery(found.name)
	# one sting at a time: an area and a spot in it often come together
	var now := Time.get_ticks_msec()
	if now - _discovery_sting_at > DISCOVERY_STING_GAP_MS:
		_discovery_sting_at = now
		Sound.play("discover", -4.0, 0.0)


## A landmark walked to for the first time (Landmarks): a card of its own,
## and its note opens in the Logbook.
func show_landmark(landmark: Dictionary) -> void:
	_queue_discovery(landmark.name)


func _queue_discovery(place: String) -> void:
	if place == _region_name or place in _discoveries or _discovery_card.text_for(place) != "":
		return
	# A fast trip can cross many places. Don't replay a long travel history.
	if _discoveries.size() >= ItemToasts.MAX_CARDS:
		_discoveries.pop_front()
	_discoveries.append(place)


func discovery_visible() -> bool:
	return _discovery_card.visible and _discovery_card.count() > 0


func _update_discoveries() -> void:
	if _discoveries.is_empty() and _discovery_card.count() == 0:
		return
	var clear := not guidance_blocked() and visible and _screen.visible and fade.color.a < 0.05 \
			and not quest_stamp.is_busy() and message_label.modulate.a == 0.0 \
			and location_panel.modulate.a == 0.0 and toasts.count() == 0
	_discovery_card.visible = clear
	_discovery_card.set_process(clear)
	if clear and _discovery_card.count() == 0:
		var place: String = _discoveries.pop_front()
		if _discovery_icon == null:
			_discovery_icon = Discoveries.icon()
		_discovery_card.notify(place, _discovery_icon, place, 1)


## A hidden find taken (FindSpot): its little story, with what you took, and
## the story sting. The reward's own toast comes from Inventory or Gear.
func show_find(find: Dictionary) -> void:
	show_info(str(find.get("title", "")), "%s\n\nYou take: %s." % [str(find.get("text", "")), Finds.reward_text(find)], false)
	Sound.play("discover", -4.0, 0.0)


## A rock note looked at (RockSpot): its page, and, the first time, the
## discovery motif and where it went.
func show_rock_note(note: Dictionary, first: bool) -> void:
	var text := str(note.get("text", ""))
	if first:
		text += "\n\nIt goes in your Rock notes (Logbook)."
		Sound.play("discover", -4.0, 0.0)
	show_info(str(note.get("title", "")), text, not first)


## New gear is a bigger moment than a berry: it gets the brighter chime.
func _on_gear_added(id: String, amount: int) -> void:
	var gear := Gear.get_gear(id)
	if gear:
		# a "cam" arrives as its size (Gear.add), so it shows that size's icon
		toasts.notify("gear:" + id, gear.icon, gear.display_name, amount)
		Sound.play("item_get", 0.0, 0.0)
		_arc_in(gear.icon)


## New gear that didn't fit in the bag: say where it went.
func _on_gear_sent_to_camp(id: String, amount: int) -> void:
	var gear := Gear.get_gear(id)
	if gear:
		var what := gear.display_name if amount == 1 else ItemDB.count_name(amount, gear.display_name)
		show_message("No room in your gear bag: %s went to the gear rack at camp." % what)


## Shows a region's name big across the screen (BotW-style), unless the
## Region titles setting is off. The small location banner steps aside.
## [param note] is a third, smaller line: how much of that part of the park
## you've explored (MapFog.tally_line).
func show_arrival(title: String, subtitle: String, note := "") -> void:
	if not Settings.arrival_titles or arrival_title == null:
		return
	# Arriving by a trip, the place is entered while the screen is still dark:
	# the card waits for the black to lift, so none of it plays unseen.
	var waited := 0.0
	while fade.visible and fade.color.a > 0.05 and waited < ARRIVAL_WAIT and is_inside_tree():
		await get_tree().create_timer(0.05).timeout
		waited += 0.05
	if location_panel.modulate.a > 0.0:
		if _location_tween:
			_location_tween.kill()
		location_panel.modulate.a = 0.0
	arrival_title.show_title(title, subtitle, note)


## The location banner at the top of the screen.
## Parts of a long name ("Yosemite Valley · Curry Village · ...") are dropped
## from the front until it fits between the screen's left side and the clock.
func set_location(text: String, region_name := "") -> void:
	if region_name != _region_name:
		_region_name = region_name
		# Leaving a region ends its announcements, never its Logbook entries.
		_discoveries.clear()
		_discovery_card.dismiss_all()
	if text == _location_text:
		return
	_location_text = text
	_show_location_banner()
	var parts := text.split(" · ")
	# the banner is centered, so its right edge is half its width past the middle
	var middle := UiScale.SCREEN.x / 2.0
	var clock_left := clock_panel.get_global_rect().position.x
	var room := 2.0 * (clock_left - 4.0 - middle)
	location_label.text = " · ".join(parts)
	while parts.size() > 1 and location_panel.get_combined_minimum_size().x > room:
		parts.remove_at(0)
		location_label.text = " · ".join(parts)
	# keep it centered at its new width
	var width := roundf(location_panel.get_combined_minimum_size().x / 2.0) * 2.0
	location_panel.offset_left = -width / 2.0
	location_panel.offset_right = width / 2.0


## The place name shows as you arrive, then fades after a few seconds, as
## in Stardew Valley; it comes back each time you go somewhere new.
func _show_location_banner() -> void:
	if arrival_title != null and arrival_title.is_showing():
		return # the big region card stands in for it
	if _location_tween:
		_location_tween.kill()
	if _covered:
		location_panel.modulate.a = 0.0
		return
	location_panel.modulate.a = 1.0
	_location_tween = create_tween()
	_location_tween.tween_interval(LOCATION_SHOWN)
	_location_tween.tween_property(location_panel, "modulate:a", 0.0, 0.8)


## Brings the hint line up for a while, then fades it, as cozy games keep
## their screen clear once you know the keys.
func _show_hints() -> void:
	if _hints_tween:
		_hints_tween.kill()
	if _covered:
		return
	status_bar.modulate.a = 1.0
	_hints_tween = create_tween()
	_hints_tween.tween_interval(HINTS_SHOWN)
	_hints_tween.tween_property(status_bar, "modulate:a", 0.0, 0.8)


## Shows a sign's text until the player walks away from it. It opens with a
## quick grow and a soft page sound ([param sound] false leaves the sound
## out, when the caller plays its own sting).
func show_info(title: String, text: String, sound := true) -> void:
	info_title.text = title
	info_text.text = text
	var opening := not info_panel.visible
	info_panel.visible = true
	# centred again (a long note before may have moved it left of the clock)
	var half := roundf(info_width() / 2.0)
	info_panel.offset_left = -half
	info_panel.offset_right = half
	info_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if UiText.big() else TextServer.AUTOWRAP_OFF
	info_title.custom_minimum_size.x = half * 2.0 - 10.0 if UiText.big() else 0.0
	info_text.custom_minimum_size.x = half * 2.0 - 10.0
	# at a bigger Text size a long sign keeps under the clock: its words are
	# drawn a step smaller if they must be (never smaller than Normal)
	var room := UiScale.SCREEN.y - 30.0 - clock_panel.get_rect().end.y - 4.0 - 14.0 \
			- info_title.get_theme_font("font").get_height(10) * (2.0 if UiText.big() else 1.0)
	UiText.fit_label(info_text, info_text.custom_minimum_size.x, maxf(room, 40.0))
	info_panel.set_deferred("size", Vector2.ZERO) # shrink to fit
	if opening:
		# after the shrink, so it grows from the panel's real middle
		_pop_info.call_deferred(sound)
	if _player:
		_info_anchor = _player.global_position


func _pop_info(sound: bool) -> void:
	if not info_panel.visible:
		return
	MenuInput.pop_in(info_panel, false)
	if sound:
		Sound.play("ui_open", -8.0, 0.05)


## The sign card's width: 300 at Normal, wider with bigger letters.
static func info_width() -> float:
	return UiText.px_up_to(300.0, 392.0)


## The Text size changed: the cards that are sized in pixels follow.
func text_size_changed() -> void:
	message_label.custom_minimum_size.x = UiText.px_up_to(260.0, UiScale.SCREEN.x - 8.0)
	if info_panel.visible:
		show_info(info_title.text, info_text.text, false)


## A long read (Lamon's note) grows up past the clock: the clock and the
## card under it drew over its right edge. It moves left until it clears
## them, as far as the screen's left edge allows.
func _keep_info_clear() -> void:
	var box := info_panel.get_rect()
	var clock := clock_panel.get_rect()
	if box.position.y > clock.end.y + 80.0:
		return
	var want := minf(box.position.x, clock.position.x - 6.0 - box.size.x)
	want = maxf(want, 4.0)
	if absf(want - box.position.x) >= 1.0:
		info_panel.position.x = roundf(want)


## Puts the sign's text away at once (the game goes on as soon as it's
## gone), with a soft page sound.
func hide_info() -> void:
	if not info_panel.visible:
		return
	MenuInput._stop(info_panel)
	info_panel.modulate.a = 1.0
	info_panel.scale = Vector2.ONE
	info_panel.visible = false
	Sound.play("ui_close", -8.0, 0.05)


func _process(_delta: float) -> void:
	# Cards drop below the place name while it's up, if it reaches over them.
	toasts.top_margin = 4.0
	var banner := location_panel.get_rect()
	if location_panel.modulate.a > 0.0 and banner.position.x < 4.0 + toasts.widest():
		toasts.top_margin = banner.end.y + 2.0
	if info_panel.visible and _player and _player.global_position.distance_to(_info_anchor) > INFO_CLOSE_DISTANCE:
		hide_info()
	if info_panel.visible:
		_keep_info_clear()
	_update_cover()
	_update_discoveries()
	_update_message_position()
	_update_prompt()
	status_bar.visible = Settings.tips and not guidance_blocked() \
			and message_label.modulate.a == 0.0 and not prompt_panel.visible


func _input(event: InputEvent) -> void:
	var was_gamepad := _gamepad
	Rumble.note(event)
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		_gamepad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		_gamepad = false
	if _gamepad != was_gamepad:
		device_changed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if info_panel.visible and event.is_action_pressed("ui_cancel"):
		hide_info()
		get_viewport().set_input_as_handled()


## Hides the HUD while the journal, pause menu, map or a conversation is open.
func _update_cover() -> void:
	var covered := not get_tree().get_nodes_in_group("dialogue_box").is_empty()

	var was_reading := _book_open
	_book_open = false
	var menu := false
	for group: String in COVERING_GROUPS:
		var screen := get_tree().get_first_node_in_group(group)
		if screen and screen.is_open():
			menu = true
			if group == "journal":
				_book_open = true
	# Cards hide under a menu, and during a conversation unless they're
	# fresh (what you just bought or cooked), so they don't sit over the
	# person you're talking to.
	# Looking through the camera hides the HUD too, but leaves the view as
	# it is: the viewfinder does its own shading.
	var viewfinder := get_tree().get_first_node_in_group("camera_view")
	var shooting: bool = viewfinder != null and viewfinder.is_open()
	toasts.visible = not menu and not shooting and (not covered or toasts.has_fresh())
	_dim.color.a = move_toward(_dim.color.a, 0.42 if menu else 0.0, get_process_delta_time() * 3.0)
	covered = covered or menu or shooting
	# the quest stamp also waits out the black between places, a hidden HUD
	# and a player busy with something (a scene, a minigame's own screen)
	quest_stamp.set_covered(covered or fade.color.a > 0.05 or not visible or not _screen.visible \
			or not is_instance_valid(_player) or not _player.is_inside_tree() or not _player.can_act)
	if covered == _covered:
		return
	_covered = covered
	var alpha := 0.0 if covered else 1.0
	for panel: Control in [clock_panel, info_panel]:
		panel.modulate.a = alpha
	message_label.visible = not covered
	arrival_title.set_covered(covered)
	if covered:
		if _location_tween:
			_location_tween.kill()
		location_panel.modulate.a = 0.0
		if _hints_tween:
			_hints_tween.kill()
		status_bar.modulate.a = 0.0
	elif was_reading:
		_show_hints()


## The pickup message sits at the bottom left, or above the sign panel while one is open.
func _update_message_position() -> void:
	var bottom := -26.0
	if info_panel.visible:
		bottom = -30.0 - maxf(info_panel.size.y, info_panel.get_combined_minimum_size().y) - MESSAGE_GAP
	message_label.offset_bottom = bottom
	message_label.offset_top = bottom - 12.0


## The name of the interact button on the current device.
func interact_button() -> String:
	return prompt("E", "A")


## Picks the button name to show for the current device: [param keyboard] or [param gamepad].
## The Button prompts setting can pin it to one device.
## Keyboard names follow the keys changed on the Controls page.
func prompt(keyboard: String, gamepad: String) -> String:
	match Settings.prompts:
		Settings.Prompts.KEYBOARD:
			return Settings.key_text(keyboard)
		Settings.Prompts.GAMEPAD:
			return gamepad
	return gamepad if _gamepad else Settings.key_text(keyboard)


## Shows "E  Talk to ..." above the player when something usable is in front of them.
func _update_prompt() -> void:
	var target: Node = null
	if _player and _player.can_act and not info_panel.visible and _player.is_inside_tree():
		target = _player.get_target()
	prompt_panel.visible = target != null
	if target != _prompt_target:
		_prompt_target = target
		if _prompt_tween and _prompt_tween.is_valid():
			_prompt_tween.kill()
		if target:
			prompt_panel.modulate.a = 0.0
			_prompt_tween = create_tween()
			_prompt_tween.tween_property(prompt_panel, "modulate:a", 1.0, 0.12)
	if target == null:
		return
	var text := "[%s] %s" % [interact_button(), Player.prompt_for(target)]
	if target.has_method("can_receive_gift") and target.can_receive_gift():
		text += "   [%s] Give a gift" % prompt("G", "LB")
	# Set (and the panel shrunk to it) only when it changes: it was laid out
	# again every frame you faced something, twice for anyone you can give a
	# gift to, the line without the gift and then with it.
	if prompt_label.text != text:
		prompt_label.text = text
		# its buttons' width this frame, so the clamp below keeps it all on screen
		if prompt_label is ButtonHints:
			(prompt_label as ButtonHints).fit_now()
		prompt_panel.size = Vector2.ZERO
	var screen := UiScale.from_view(_player.get_global_transform_with_canvas().origin)
	# Above whichever head is higher, so it never covers the person you face.
	if target is CanvasItem:
		screen.y = minf(screen.y, UiScale.from_view((target as CanvasItem).get_global_transform_with_canvas().origin).y)
	var size := prompt_panel.get_combined_minimum_size()
	prompt_panel.position = (screen + Vector2(-size.x / 2.0, -40)).clamp(Vector2(2, 2), UiScale.SCREEN - size - Vector2(2, 2)).round() + Vector2(0, _prompt_dip)


## A quest done: its chime, and warm motes rising round the player.
func _on_quest_done(quest: QuestData) -> void:
	# a card for each thing it brings your homestead, so it stands out from
	# the food and gear
	for thing: Dictionary in Camp.home_things():
		if thing.quest == quest.id:
			toasts.notify("home:" + str(thing.id), HomeIcon.texture(), "Homestead: %s" % thing.name, 1)
	Sound.play("quest_done", 0.0, 0.0)
	Rumble.play("quest")
	if is_instance_valid(_player) and _player.is_inside_tree():
		Sparkle.burst(_player.get_parent(), _player.global_position + Vector2(0, -16), Sparkle.GLOW)
	# the stamp waits for the talk (and any region card) to clear
	quest_stamp.queue_stamp(quest.title)


## Covers the screen with the pixel-diamond wipe (see pixel_wipe.gdshader).
## How much the HUD shows, 0 to 1 (a CanvasLayer has no modulate of its
## own), so it can fade out rather than vanish.
var opacity: float:
	get:
		return _screen.modulate.a if _screen else 1.0
	set(value):
		if _screen:
			_screen.modulate.a = value


## Timed and eased as every transition is (see Transition).
func fade_to_black() -> void:
	await _fade_to(1.0, Transition.COVER_TIME)


## Wipes the cover away the same way, a touch slower, so the new place opens up.
## The place name shows again as it opens, so none of its time was spent
## under the cover.
func fade_from_black() -> void:
	if location_panel.modulate.a > 0.0:
		_show_location_banner()
	await _fade_to(0.0, Transition.REVEAL_TIME)


func _fade_to(alpha: float, seconds: float) -> void:
	var from := fade.color.a
	await Transition.run(self, seconds, func(t: float) -> void: fade.color.a = lerpf(from, alpha, t))


func _refresh_food() -> void:
	var purse := Barter.food_purse()
	food_label.text = "%d energy" % purse
	if _purse_shown >= 0 and purse != _purse_shown:
		_bump_purse(purse > _purse_shown)
	_purse_shown = purse


## The purse answers a change: the apple hops a pixel and the number warms
## to gold when it grows (you ate less than you found, a sale), or dims a
## moment when it shrinks (eating, paying).
func _bump_purse(gain: bool) -> void:
	if _purse_tween and _purse_tween.is_valid():
		_purse_tween.kill()
		# the last hop's lay-down went with it: lay the apple down now, so
		# a run of changes (a bush of berries) never climbs it
		var laid := _purse_apple.get_parent() as Container if _purse_apple else null
		if laid:
			laid.queue_sort()
			laid.notification(Container.NOTIFICATION_SORT_CHILDREN)
	food_label.modulate = Color(1.7, 1.25, 0.7) if gain else Color(1, 1, 1, 0.55)
	_purse_tween = food_label.create_tween()
	_purse_tween.tween_property(food_label, "modulate", Color.WHITE, 0.25)
	if _purse_apple and gain:
		# a pixel up, and the row lays it back down a moment later
		_purse_apple.position.y -= 1.0
		var row := _purse_apple.get_parent() as Container
		_purse_tween.parallel().tween_callback(func() -> void:
			if is_instance_valid(row):
				row.queue_sort()).set_delay(0.12)


## The prompt dips a pixel as you use what it names, so the press lands.
func dip_prompt() -> void:
	if _dip_tween and _dip_tween.is_valid():
		_dip_tween.kill()
	_prompt_dip = 1.0
	_dip_tween = create_tween()
	_dip_tween.tween_interval(0.08)
	_dip_tween.tween_callback(func() -> void: _prompt_dip = 0.0)


func _refresh_clock() -> void:
	if food_label:
		_refresh_food()
	date_label.text = "%s, Year %d" % [GameClock.get_date_string(), GameClock.year]
	time_label.text = GameClock.get_time_string()


## The main story's next step, or what to do when there isn't one (the pause
## menu shows it). Empty when there's nothing to point at.
static func objective_text() -> String:
	var main := QuestLog.main_objective()
	if not main.is_empty():
		return main.objective
	if not QuestLog.has_guidebook():
		return "Pick up a climbing guidebook at the Mountain Shop in Curry Village."
	if QuestLog.final_entry_pending():
		return "Talk to Galen Clark and write your last page."
	var year := QuestLog.guardian_objective()
	if not year.is_empty():
		return year.objective
	return ""


## The hint line: the keys that open the book's three tabs (a gamepad opens
## it with Y and turns the tabs from there), and the camera once you have it.
func _refresh_status() -> void:
	_status.text = prompt("[J] Journal  ·  [Q] Quests  ·  [B] Backpack", "[Y] Journal, Quests, Backpack")
	if Photos.has_camera():
		_status.text += prompt("  ·  [F] Camera", "  ·  [RB] Camera")
