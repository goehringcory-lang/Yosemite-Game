class_name ParkMap
extends CanvasLayer
## The map screen. The Park tab shows all of Yosemite (a relief map made from
## real elevation data) with the hubs and the roads between them. The Area tab
## shows the current hub in detail. Press M to look around; open it from a map
## kiosk or by driving off the edge of a hub to travel.
##
## Yosemite Valley has an illustrated area map (see tools/mapgen/oblique). M
## opens it first. Arrow keys move between the labeled places, and at a Valley
## shuttle stop [E] rides to the chosen stop.
##
## Looking around (not choosing a trip), the Park map is the open-world map:
## it starts as a parchment brochure and fills in as you explore (MapFog).
## A cursor moves freely over it and settles on what's near: the hubs, every
## area you've walked into, your stamps, the story's next steps, and known
## trailheads. [E] follows (tracks) what's under it, so a pointer on screen
## leads the way (Tracker); on bare map it puts down a stamp. [Space] stamps
## or takes a stamp up, and [Shift] zooms in twice as close. Hidden finds are
## never on it: a stamp of your own is how you mark one.

signal travel_requested(leg: Dictionary)
signal shuttle_requested(stop: Dictionary)
signal closed
## A trip planned from a trailhead (open_trips) ended: a point's id to go
## there, "map" for the drive between hubs, "read" for the sign's words, or
## "" for staying put.
signal trip_picked(choice: String)

## PARK: the whole park. AREA: the hub's own map (the illustrated Valley).
## LOCAL: the area you're standing in, from above (LocalMap, "Here").
enum Tab { PARK, AREA, LOCAL }

const PARK_MAP: Texture2D = preload("res://assets/map/park_map.png")
## Hubs are cycled through in this order, roughly west to east.
const HUB_ORDER := ["el_portal", "yosemite_valley", "glacier_point", "wawona", "tuolumne_meadows"]
## Which side of its marker each hub's name goes on (x: -1 left, 1 right;
## y: -1 above, 0 level, 1 below), so the close-together hubs don't overlap.
const LABEL_SIDE := {
	"yosemite_valley": Vector2(-1, -1), "glacier_point": Vector2(1, 1), "el_portal": Vector2(1, 1),
	"wawona": Vector2(1, 0), "tuolumne_meadows": Vector2(-1, -1),
}
## The park map fills the whole screen, edge to edge, the way an open-world
## game's map does: the header (tabs, title) and footer (prompts) bands and
## the info card float over it. MAP_POS and WINDOW are the part of the
## screen left clear of them, where the cursor stays and the map centers;
## the picture (and the brochure print around it) runs on under the rest.
##
## These are the screen's measures at the Normal text size. At the bigger
## sizes (Settings > Text size) the bands are taller, the footer holds two
## lines (the area map's caption moves into its first), and the info card
## is wider: see [method set_metrics], which keeps them up to date.
static var MAP_POS := Vector2(0, 16)
static var WINDOW := Vector2(334, 240)
static var INFO_RECT := Rect2(338, 21, 138, 231)
## The bands across the top and bottom of the screen.
static var HEADER := Rect2(0, 0, 480, 16)
static var FOOTER := Rect2(0, 256, 480, 14)
## The Text size the measures above were worked out for.
static var _metrics_at := 1.0


## Works the screen's measures out for the Text size in use. True if they
## changed (the screen then puts its parts where they belong).
static func set_metrics() -> bool:
	var scale := UiText.scale()
	if is_equal_approx(scale, _metrics_at):
		return false
	_metrics_at = scale
	var big := scale > 1.001
	var line := UiText.px(13.0)
	HEADER = Rect2(0, 0, 480, UiText.px(16.0))
	var foot := line * 2.0 + 2.0 if big else 14.0
	FOOTER = Rect2(0, 270.0 - foot, 480, foot)
	MAP_POS = Vector2(0, HEADER.size.y)
	var card := UiText.px_up_to(138.0, 172.0)
	INFO_RECT = Rect2(476.0 - card, HEADER.end.y + 5.0, card, FOOTER.position.y - 4.0 - HEADER.end.y - 5.0)
	WINDOW = Vector2(INFO_RECT.position.x - 4.0, FOOTER.position.y - HEADER.end.y)
	# the area map's caption: its own strip over the footer at Normal, the
	# footer's first line at the bigger sizes
	CAPTION = Rect2(4, FOOTER.position.y + 1.0, 472, line) if big else Rect2(4, 241, 472, 14)
	var box_end := FOOTER.position.y - 4.0 if big else 240.0
	AREA_BOX = Rect2(6, HEADER.end.y + 2.0, 468, box_end - HEADER.end.y - 2.0)
	return true
## The park in colour at each zoom (1x..4x, painted at one art pixel to a
## screen pixel), and the brochure print the map starts as, which runs PRINT_PAD
## map pixels on past the park map's edges (tools/map/park_art.py).
const TERRAIN: Array[Texture2D] = [
	preload("res://assets/map/park/terrain_1x.png"), preload("res://assets/map/park/terrain_2x.png"),
	preload("res://assets/map/park/terrain_3x.png"), preload("res://assets/map/park/terrain_4x.png"),
]
const PRINT: Array[Texture2D] = [
	preload("res://assets/map/park/print_1x.png"), preload("res://assets/map/park/print_2x.png"),
	preload("res://assets/map/park/print_3x.png"), preload("res://assets/map/park/print_4x.png"),
]
const PRINT_PAD := Vector2(216, 24)
## Seconds the map takes to fade in, and how far (UI pixels) the card slides.
const OPEN_TIME := 0.16
const CARD_SLIDE := 10.0
static var AREA_BOX := Rect2(6, 18, 468, 222)
## The picture of a shuttle stop's area (assets/map/stops, baked at twice
## this by tools/map/bake_stop_views.tscn, drawn at this on the 480x270 map).
const STOP_VIEW_SIZE := Vector2i(128, 72)
const FONT_SIZE := 8
## Signs may slide this far (pixels) from their spot to clear a neighbor.
const NUDGE_X := [0, 4, -4, 8, -8, 12, -12, 16, -16, 20, -20, 24, -24, 32, -32, 40, -40, 48, -48]
const NUDGE_Y := [0, 3, -3, 6, -6, 9, -9, 12, -12, 15, -15, 18, -18, 22, -22, 26, -26]
## A sign moved further than this from its place gets a thin line back to it.
const LEADER_GAP := 4.0
## Where the picture of the chosen stop's area sits on the Valley map: the
## top-left corner, over the cliffs west of Yosemite Falls, where no stop is.
const STOP_VIEW_AT := Vector2(5, 5)
const STOP_VIEWS := "res://assets/map/stops"

const SCREEN := Vector2(480, 270)

const INK := Color("2a1b14")
## The old patrol's line on the map (Blazes).
const PATROL_INK := Color("c0603a")
const GOLD := Color("f1cf6a")
const CLOSED := Color("b3362b")
const LOCKED := Color("93918f")
const TEXT := Color("f5eee0")
const DIM := MenuInput.DIM
## Sub-heading text: light enough to read on the dark panel.
const SUBHEAD := UiInk.DIM

# Illustrated area map: wood frame, parchment signs, slate ribbons.
const WOOD_PLANK := Color("2a1b14")
const WOOD_PLANK_LINE := Color("47301f")
const WOOD_DARK := Color("2a1b14")
const WOOD_MID := Color("7e531c")
const WOOD_LIGHT := Color("ad7a22")
const PARCHMENT := Color("d6bd88")
const PARCHMENT_SHADE := Color("d6bd88")
const BROWN := Color("47301f")
const SLATE := Color("2d3050")
const SLATE_SHADE := Color("142f47")
const CREAM := Color("f5eee0")
const SIGN_GOLD := Color("f1cf6a")
const SIGN_GOLD_SHADE := Color("d8a63b")
const FALL_BLUE := Color("9fd8d9")
const GEAR_LOCKED := Color("6a6a70")
const KIOSK_GREEN := Color("5c8f3c")
const HERE_RED := Color("b3362b")
const PARCHMENT_LIGHT := Color("f5eee0")
const SIGN_GOLD_LIGHT := Color("f1cf6a")
const SLATE_LIGHT := Color("235679")
## The bands' and the area map's board, and the brass rule along them (the
## menus' panel edge).
const BAND := UiInk.PAPER
const BOARD := UiInk.CARD
const BRASS := UiInk.OAK
## The caption strip under the area map, one line.
static var CAPTION := Rect2(4, 241, 472, 14)
## Miles across one park map pixel (east-west, at the park's middle).
const MILES_PER_PIXEL := 0.75 * 69.17 * 0.7903 / 200.0
## Width of the wooden frame around a picture, in pixels.
const FRAME_WIDTH := 4.0
const WOOD_BEVEL := Color("92693d")
const WOOD_SHADE := Color("6b4829")

## The gamepad's name for each keyboard control the map's hints mention.
const GAMEPAD_BUTTONS := {"Arrows": "D-pad", "E": "A", "Esc": "B", "M": "Back", "Tab": "LB/RB", "Space": "X", "Shift": "Y",
		"F": "L3", "Q": "R3", "Left/Right": "D-pad", "L": "Y"}
## The look-around cursor's speed over the park map, in map pixels a second,
## at first and once held a moment.
const CURSOR_SPEED := 50.0
const CURSOR_FAST := 150.0
## Seconds a held direction takes to ramp the cursor from CURSOR_SPEED up to
## CURSOR_FAST (eased, not a sudden step).
const CURSOR_RAMP := 0.7
## Over a marker the cursor slows to this share of its speed, so it's easy to
## stop on one (a sticky cursor, as the big open-world maps have).
const CURSOR_STICKY := 0.45
## How fast the view glides to where it's going: rates of an exponential ease,
## per second. 14 settles a pan in about a fifth of a second.
const PAN_EASE := 14.0
const ZOOM_EASE := 11.0
## The gamepad's right stick pans the map this fast (screen pixels a second,
## at full tilt), past this much tilt.
const STICK_PAN := 280.0
const STICK_DEAD := 0.2
## How far a trigger must be pulled to zoom, and how often a held one repeats.
const TRIGGER_ON := 0.6
const TRIGGER_REPEAT := 0.32
## Screen pixels the mouse must move with a button down before it drags the
## map rather than clicks, and how long a flung drag keeps gliding (seconds of
## its speed).
const DRAG_START := 4.0
const DRAG_FLING := 0.14
## How near (screen pixels) the cursor must be to settle on a marker.
const HOVER_REACH := 7.0
const ZOOM_MAX := 4
## Looking around, the map opens this close, centered on you: near enough to
## tell the areas apart, far enough to see the country around.
const ZOOM_OPEN := 3
## Colors of the stamps (MapFog.STAMPS), and the tracked target's ring.
const STAMP_COLORS := {"star": Color("f1cf6a"), "tent": Color("d9783a"), "fish": Color("6fb3d2"), "flower": Color("e58bb4"), "climb": Color("c9c2b4")}
const TRACK_RING := Color("f5eee0")
const WAYPOINT_RED := Color("d9483b")
const WAYPOINT_LIGHT := Color("f5b39a")
const AREA_DOT := Color("e4ddcc")
## The trails between walked areas, and how close the map must be to show them.
const TRAIL_INK := Color(0.29, 0.19, 0.12, 0.75)
const TRAIL_ZOOM := 2
## Places known only by name (MapFog.heard_of): their ring and lettering.
const HEARD_INK := Color("5e3f22")
const HEARD_FONT := 7

var _tab := Tab.PARK
var _travel := false
var _region: Region
var _hub_here := ""
var _here := Vector2.ZERO # longitude/latitude of the player
var _here_name := ""
## The "Here" tab (LocalMap), and where the player stands in the area.
var _local: LocalMap
var _has_local := false
## Planning a trip from a trailhead on the map (open_trips), or null.
var _trip: TripPicker = null
var _trip_result := ""
var _selected := ""
var _legs: Dictionary = {} # destination hub id -> leg

## The illustrated area map's data (empty when the hub has none): the
## projection, labeled points, kiosks, and route starts.
var _view: Dictionary = {}
var _relief: Image
var _points: Array = []
## Top-left of each point's sign on the area canvas, nudged clear of the
## other signs and the markers (same order as _points).
var _sign_at: Array[Vector2] = []
## Read-only caches, so the map opens quickly after the first time: each
## hub's view data and relief image (by path), and its sign layout (by hub).
var _view_cache: Dictionary = {}
var _sign_cache: Dictionary = {}
## Each stop's picture (by point id) and where on it the shuttle lets you off
## (stops.json, 0..1 across and down), loaded once.
var _stop_views: Dictionary = {}
var _stop_spots: Dictionary = {}
var _cursor := -1
## Name of the shuttle stop the player is riding from, while choosing where to go.
var _shuttle_from := ""
var _routes: Dictionary = {}
var _park_frame: Control
var _park_marker: Control
var _area_marker: Control
## The bob-and-pulse step of the "you are here" pin, the only thing redrawn every frame.
var _pin_phase := 0
## Where the story's next steps are (QuestTarget.all), worked out on opening.
var _targets: Array[Dictionary] = []
var _note_box: StyleBox
## The slim strip under the area map: the panels' dark board and gold edge,
## without the wood frame, which is too deep for it.
var _strip_box: StyleBox
## The menus' frame kit: the brass title tag, the recessed card, and the
## carved frame portraits wear.
var _title_box: StyleBox
var _chip_box: StyleBox
var _frame_box: StyleBox

var _park_view: Control
var _park_canvas: Control
var _area_view: Control
var _area_frame: Control
var _area_rect: TextureRect
var _area_canvas: Control
var _area_scale := 1
var _area_title: Label
var _area_footer: Label
var _area_hint: Label
var _name_label: Label
var _sub_label: Label
var _desc_label: Label
var _acts_label: Label
var _route_label: Label
var _hint_label: Label
## The travel map's description panel (for tests: its text must fit).
var _info_panel: PanelContainer

# The open-world map (Park tab, looking around).
## The park map's zoom (1 to ZOOM_MAX) and the map pixel at the view's top-left.
## Both glide: _zoom and _pan_goal are where the view is going, _view_zoom and
## _pan where it is this frame.
var _zoom := 1
var _pan := Vector2.ZERO
var _view_zoom := 1.0
var _pan_goal := Vector2.ZERO
## A zoom or a "find me" glides one map pixel (the focus) from where it is on
## screen to [_focus_to], so what you zoom on stays under the cursor or mouse.
var _focusing := false
var _focus_map := Vector2.ZERO
var _focus_screen := Vector2.ZERO
var _focus_to := Vector2.ZERO
## The mouse: the cursor follows it once it moves, without the gentle snap.
var _mouse_mode := false
var _drag_button := MOUSE_BUTTON_NONE
var _drag_from := Vector2.ZERO
var _drag_pan := Vector2.ZERO
var _dragging := false
var _drag_velocity := Vector2.ZERO
var _trigger_wait := 0.0
## The cursor, in park map pixels (unzoomed).
var _cursor_at := Vector2.ZERO
var _cursor_held := 0.0
## Everything the cursor can settle on: {kind, id, label, lonlat, ...}.
var _markers: Array[Dictionary] = []
var _hover: Dictionary = {}
## Choosing which stamp to put down, and which one.
var _picking := false
var _pick := 0
var _park_clip: Control
var _parchment: ColorRect
## _trail_lines, worked out when the map opens.
var _trails: Array = []
var _park_layers: Control
var _print_rect: TextureRect
var _terrain_rect: TextureRect
## The zoom whose pictures are showing.
var _art_zoom := 0
var _root: Control
## The header and footer bands, the tabs and title, and the scale bar.
var _chrome: Control
var _open_tween: Tween
var _fog_rect: MapFogLayer
## The list of places to head for (Q), over the note panel.
var _places: MapPlaces
## Where you stand, measured the way the route data is (Wayfinding.lonlat_of):
## the start of MapRoute's plans.
var _route_here := Vector2.INF
## The places you know (MapMarkers.collect), read on opening; their badges
## gathered for the zoom (MapMarkers.gather); and the legend/filters panel.
var _known_places: Array[Dictionary] = []
var _groups: Array[Dictionary] = []
var _legend: MapLegend


func _ready() -> void:
	set_metrics()
	layer = 20
	UiScale.layer(self)
	add_to_group("park_map")
	visible = false
	_build()


## Shows the map. [param travel] lets the player pick a destination.
func open(region: Region, player_position: Vector2, travel: bool, preselect := "") -> void:
	_show(region, player_position, travel, preselect, "")


## Shows the Valley map to pick a shuttle stop. [param from_stop] is the stop
## the player is standing at.
func open_shuttle(region: Region, player_position: Vector2, from_stop: String) -> void:
	_show(region, player_position, false, "", from_stop)


## Shows the park map to plan a trip from the found point [param from_id] to
## any other found one (TripPicker). [param with_map] offers the drive
## between hubs on [Tab]; [param can_read] the sign's words on [Space].
## Ends with trip_picked.
func open_trips(region: Region, player_position: Vector2, from_id: String, with_map: bool, can_read: bool) -> void:
	_trip = TripPicker.new(self, from_id, with_map, can_read)
	_trip_result = ""
	_show(region, player_position, false, "", "")
	_tab = Tab.PARK
	_trip_focus()
	_set_zoom(ZOOM_OPEN)
	_trip_focus()
	_refresh()


## Slides the view to keep the picked post in it.
func _trip_focus() -> void:
	var choice := _trip.picked()
	var at := _here if choice.is_empty() else _trip.lonlat_of(choice)
	_cursor_at = ParkAtlas.geo_to_map(at, PARK_MAP.get_size())
	_follow_cursor()


func _trip_input(event: InputEvent) -> void:
	var dir := Vector2.ZERO
	if MenuInput.pressed(event, "move_left"):
		dir = Vector2.LEFT
	elif MenuInput.pressed(event, "move_right"):
		dir = Vector2.RIGHT
	elif MenuInput.pressed(event, "move_up"):
		dir = Vector2.UP
	elif MenuInput.pressed(event, "move_down"):
		dir = Vector2.DOWN
	if dir != Vector2.ZERO:
		if _trip.step(dir):
			Sound.play("ui_move", -6.0)
			_trip_focus()
			_refresh()
	elif event.is_action_pressed("tab_next") or event.is_action_pressed("tab_previous"):
		_trip.cycle(-1 if event.is_action_pressed("tab_previous") else 1)
		Sound.play("ui_move", -6.0)
		_trip_focus()
		_refresh()
	elif event.is_action_pressed("ui_focus_next"):
		if _trip.with_map:
			_end_trip("map")
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_set_zoom(_zoom + (1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1))
		_trip_focus()
	elif event.is_action_pressed("assist"):
		_set_zoom(_zoom + 1 if _zoom < ZOOM_MAX else 1)
		_trip_focus()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var clicked := _trip.post_near(_park_canvas.get_local_mouse_position())
		if clicked >= 0 and clicked == _trip.pick:
			_trip_go()
		elif clicked >= 0:
			_trip.pick = clicked
			Sound.play("ui_move", -6.0)
			_refresh()
	elif event.is_action_pressed("use_tool"):
		if _trip.can_read:
			_end_trip("read")
	elif event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		_trip_go()


func _trip_go() -> void:
	var choice := _trip.picked()
	if choice.is_empty() or bool(choice.trip.get("too_late", false)):
		Sound.play("ui_back", -6.0)
		return
	Sound.play("ui_select")
	_end_trip(str(choice.point.id))


func _end_trip(result: String) -> void:
	_trip_result = result
	close()


func _show(region: Region, player_position: Vector2, travel: bool, preselect: String, from_stop: String) -> void:
	if set_metrics():
		_place_parts()
		_sign_cache.clear()
	_region = region
	_travel = travel
	_shuttle_from = from_stop
	_hub_here = region.hub_id
	# an area drawn out of true has its real spots pinned (GeoPins); the
	# rest stand at their area's geo anchor on this map, as they always have
	_here = GeoPins.lonlat_of(region.region_id, player_position) if GeoPins.has_pins(region.region_id) else region.to_lonlat(player_position)
	_route_here = Wayfinding.lonlat_of(region, player_position)
	var place := region.place_at(player_position)
	_here_name = place.display_name if place else region.display_name
	_targets = QuestTarget.all()
	_known_places = MapMarkers.collect()
	_legend.close()
	_trails = _trail_lines()
	_legs.clear()
	# from a stop along a road (Badger Pass, Hetch Hetchy), priced from here
	for leg in Park.legs_from_region(region.region_id, _hub_here):
		var best: Dictionary = _legs.get(leg.to, {})
		if best.is_empty() or (leg.open and not best.open) or (leg.open == best.open and leg.minutes < best.minutes):
			_legs[leg.to] = leg
	_selected = preselect
	if _selected == "":
		_selected = _hub_here
		if travel:
			for id: String in HUB_ORDER:
				if _legs.has(id) and _legs[id].open:
					_selected = id
					break
	_load_area_map()
	_picking = false
	_places.close()
	_zoom = 1
	_pan = Vector2.ZERO
	_focusing = false
	_mouse_mode = false
	_drag_button = MOUSE_BUTTON_NONE
	_dragging = false
	_cursor_at = ParkAtlas.geo_to_map(_here, PARK_MAP.get_size())
	MapFog.refresh_tracked()
	_has_local = _local.setup(region, region.to_local(player_position)) if from_stop == "" else false
	# Looking around opens the illustrated hub map first; a kiosk opens the park map to travel.
	# Out past the edge of the picture (up at Crane Flat, say), it opens on the
	# area you're in, seen from above, or the park map where there's none.
	if not _view.is_empty() and (not travel or from_stop != "") and _on_view(_here):
		_tab = Tab.AREA
	elif _has_local and not travel:
		_tab = Tab.LOCAL
	else:
		_tab = Tab.PARK
	_start_cursor()
	if _looking():
		_set_zoom(ZOOM_OPEN)
	else:
		_set_zoom(1)
	_refresh()
	if not visible:
		Sound.play("ui_open", -2.0)
		_animate_open()
	visible = true


## The map fades up and its card slides in from the right, quickly, so it
## doesn't blink on; input isn't held for it.
func _animate_open() -> void:
	if _open_tween and _open_tween.is_valid():
		_open_tween.kill()
	_root.modulate.a = 0.0
	_info_panel.position.x = INFO_RECT.position.x + CARD_SLIDE
	_open_tween = create_tween().set_parallel()
	_open_tween.tween_property(_root, "modulate:a", 1.0, OPEN_TIME).set_ease(Tween.EASE_OUT)
	_open_tween.tween_property(_info_panel, "position:x", INFO_RECT.position.x, OPEN_TIME + 0.04).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func is_open() -> bool:
	return visible


func close() -> void:
	if visible:
		Sound.play("ui_close", -4.0)
	visible = false
	_picking = false
	_places.close()
	_shuttle_from = ""
	closed.emit()
	if _trip != null:
		_trip = null
		trip_picked.emit(_trip_result)


func _process(delta: float) -> void:
	if not visible:
		return
	if _looking() and _tab == Tab.PARK and not _picking and not _places.visible and not _legend.visible:
		_steer_cursor(delta)
		_pad_view(delta)
	if _tab == Tab.PARK:
		_glide_view(delta)
	# The maps are only redrawn on change. The "you are here" pin bobs and pulses,
	# so only its small overlays redraw, and only when the animation steps.
	var phase := int(Time.get_ticks_msec() / 160) % 4
	if phase != _pin_phase:
		_pin_phase = phase
		_park_marker.queue_redraw()
		_area_marker.queue_redraw()
		if _tab == Tab.LOCAL:
			_local.animate()
		# the story's flags wave under the signs, on the area picture itself
		if _tab == Tab.AREA and not _view.is_empty() and (not _targets.is_empty() or not Camp.unseen.is_empty()):
			_area_canvas.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	get_viewport().set_input_as_handled()
	if _trip != null and not (event.is_action_pressed("map") or MenuInput.back(event)):
		_trip_input(event)
	elif _places.visible and _tab == Tab.PARK and not event.is_action_pressed("map"):
		_places.handle(event)
	elif _picking and _tab == Tab.PARK and not event.is_action_pressed("map"):
		_pick_input(event)
	elif _legend.visible and not event.is_action_pressed("map"):
		if not _legend.handle(event):
			_legend.close()
			_refresh()
	elif _tab == Tab.PARK and _looking() and (event.is_action_pressed("logbook") or MapLegend._is_pad_legend(event)):
		_open_legend()
	elif event.is_action_pressed("map") or MenuInput.back(event):
		close()
	elif _tab == Tab.PARK and _looking() and event is InputEventMouseButton \
			and (event as InputEventMouseButton).button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		# The wheel is also tab_next/tab_previous; looking round the map it zooms.
		_look_input(event)
	elif event.is_action_pressed("ui_focus_next") or event.is_action_pressed("tab_next") or event.is_action_pressed("tab_previous"):
		var tabs := _tabs()
		if tabs.size() > 1:
			var step := -1 if event.is_action_pressed("tab_previous") else 1
			_tab = tabs[wrapi(tabs.find(_tab) + step, 0, tabs.size())]
			Sound.play("ui_move", -4.0)
			_refresh()
	elif _tab == Tab.LOCAL:
		_local.handle(event)
	elif _tab != Tab.PARK:
		_area_input(event)
	elif _looking():
		_look_input(event)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var clicked := _hub_near(_park_canvas.get_local_mouse_position())
		if clicked != "" and clicked == _selected:
			_confirm()
		elif clicked != "":
			Sound.play("ui_move", -6.0)
			_select(clicked)
	elif MenuInput.pressed(event, "move_left") or MenuInput.pressed(event, "move_up"):
		_cycle(-1)
	elif MenuInput.pressed(event, "move_right") or MenuInput.pressed(event, "move_down"):
		_cycle(1)
	elif event.is_action_pressed("interact") or event.is_action_pressed("use_tool") or event.is_action_pressed("ui_accept"):
		_confirm()


func _cycle(step: int) -> void:
	var i := HUB_ORDER.find(_selected)
	Sound.play("ui_move", -6.0)
	_select(HUB_ORDER[wrapi(i + step, 0, HUB_ORDER.size())])


func _select(hub_id: String) -> void:
	_selected = hub_id
	if _looking():
		var hub := Park.get_hub(hub_id)
		if hub:
			_cursor_at = ParkAtlas.geo_to_map(Vector2(hub.longitude, hub.latitude), PARK_MAP.get_size())
			_follow_cursor()
			_hover_nearest()
	_refresh()


func _confirm() -> void:
	if not _travel or not _legs.has(_selected):
		return
	var leg: Dictionary = _legs[_selected]
	if leg.open:
		Sound.play("ui_select")
		close()
		travel_requested.emit(leg)
	else:
		Sound.play("ui_back", -6.0)


func _hub_near(point: Vector2) -> String:
	var best := ""
	var best_d := 10.0
	for hub in ParkAtlas.HUBS:
		var d := _map_point(Vector2(hub.longitude, hub.latitude)).distance_to(point)
		if d < best_d:
			best_d = d
			best = hub.id
	return best


## Where a longitude/latitude is on the park canvas, with the zoom.
func _map_point(lonlat: Vector2) -> Vector2:
	return _view_of(ParkAtlas.geo_to_map(lonlat, PARK_MAP.get_size())).floor()


## A park map pixel on the canvas, with the zoom (as drawn this frame).
func _view_of(map_px: Vector2) -> Vector2:
	return map_px * _view_zoom - _view_offset()


## The park map pixel under a point on the canvas.
func _map_of_view(at: Vector2) -> Vector2:
	return (at + _view_offset()) / _view_zoom


## The picture's offset in whole screen pixels, so it scrolls a screen pixel at
## a time, crisp, rather than a whole map pixel (3 or 4 screen pixels) at once.
func _view_offset() -> Vector2:
	return (_pan * _view_zoom).round()


## The longitude/latitude of a park map pixel.
static func _lonlat_of_map(map_px: Vector2) -> Vector2:
	var size := Vector2(PARK_MAP.get_size())
	return Vector2(ParkAtlas.MAP_WEST + map_px.x / size.x * (ParkAtlas.MAP_EAST - ParkAtlas.MAP_WEST),
		ParkAtlas.MAP_NORTH - map_px.y / size.y * (ParkAtlas.MAP_NORTH - ParkAtlas.MAP_SOUTH))


# ---------------------------------------------------------------- area map navigation

## Arrow keys move to the nearest labeled place in that direction; [E] rides
## the shuttle when choosing a stop.
func _area_input(event: InputEvent) -> void:
	if _points.is_empty():
		return
	var dir := Vector2.ZERO
	if MenuInput.pressed(event, "move_left"):
		dir = Vector2.LEFT
	elif MenuInput.pressed(event, "move_right"):
		dir = Vector2.RIGHT
	elif MenuInput.pressed(event, "move_up"):
		dir = Vector2.UP
	elif MenuInput.pressed(event, "move_down"):
		dir = Vector2.DOWN
	if dir != Vector2.ZERO:
		var was := _cursor
		_move_cursor(dir)
		if _cursor != was:
			Sound.play("ui_move", -6.0)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var clicked := _point_near(_area_canvas.get_local_mouse_position())
		if clicked >= 0 and clicked == _cursor:
			_ride()
		elif clicked >= 0:
			_cursor = clicked
			Sound.play("ui_move", -6.0)
			_refresh()
	elif event.is_action_pressed("interact") or event.is_action_pressed("use_tool") or event.is_action_pressed("ui_accept"):
		_ride()


func _move_cursor(dir: Vector2) -> void:
	if _cursor < 0:
		_start_cursor()
		return
	var from := _label_pos(_points[_cursor])
	var best := -1
	var best_score := INF
	for i in _points.size():
		if i == _cursor:
			continue
		var delta := _label_pos(_points[i]) - from
		var along := delta.dot(dir)
		if along <= 1.0:
			continue
		var off := absf(delta.dot(Vector2(-dir.y, dir.x)))
		# Prefer places straight ahead over ones far off to the side.
		var score := along + off * 2.0
		if score < best_score:
			best_score = score
			best = i
	if best >= 0:
		_cursor = best
		_refresh()


func _point_near(at: Vector2) -> int:
	if _sign_at.size() == _points.size() and _area_canvas:
		var font := _area_canvas.get_theme_default_font()
		for i in _points.size():
			if Rect2(_sign_at[i], _sign_size(font, _points[i])).grow(2.0).has_point(at):
				return i
	var best := -1
	var best_d := 14.0
	for i in _points.size():
		var d := _label_pos(_points[i]).distance_to(at / float(_area_scale))
		if d < best_d:
			best_d = d
			best = i
	return best


## Starts on the shuttle stop being ridden from, or the place nearest the player.
func _start_cursor() -> void:
	_cursor = -1
	if _points.is_empty():
		return
	if _shuttle_from != "":
		for i in _points.size():
			if _points[i].get("stop", "") == _shuttle_from:
				_cursor = i
				return
	var here := _view_point(_here)
	var best_d := INF
	for i in _points.size():
		var d := (_v2(_points[i].anchor) - here).length()
		if d < best_d:
			best_d = d
			_cursor = i


## Rides the shuttle to the chosen stop, when choosing one.
func _ride() -> void:
	if _shuttle_from == "" or _cursor < 0:
		return
	var stop_name: String = _points[_cursor].get("stop", "")
	if stop_name == "" or stop_name == _shuttle_from:
		return
	for stop: Dictionary in ShuttleStop.STOPS:
		if stop.name == stop_name:
			Sound.play("ui_select")
			close()
			shuttle_requested.emit(stop)
			return


func _label_pos(point: Dictionary) -> Vector2:
	return _v2(point.label)


func _v2(pair: Array) -> Vector2:
	return Vector2(float(pair[0]), float(pair[1]))


# ---------------------------------------------------------------- text

func _refresh() -> void:
	_park_view.visible = _tab == Tab.PARK
	_area_view.visible = _tab == Tab.AREA
	_local.visible = _tab == Tab.LOCAL
	if _tab == Tab.LOCAL:
		_local.refresh()
	var hub := Park.get_hub(_selected)
	_name_label.text = hub.display_name
	_sub_label.text = "%s. %s%s" % [hub.get_elevation_text(), hub.tagline, "" if hub.tagline.ends_with(".") else "."]
	var count := MapFog.tally(hub.id)
	if count.y > 0:
		_sub_label.text += "\nExplored: %d of %d areas." % [count.x, count.y]
	_desc_label.text = hub.description
	_acts_label.text = "\n".join(Array(hub.activities).map(func(a: String) -> String: return "• " + a))
	_route_label.text = _route_text(hub)
	_ink_route(UiInk.HEADING if _legs.has(_selected) and _legs[_selected].open else (UiInk.TEXT if _selected == _hub_here else CLOSED))
	_hint_label.visible = _tab == Tab.PARK
	# the Area and Here tabs share the footer's line of prompts
	_area_hint.visible = _tab == Tab.AREA or _tab == Tab.LOCAL
	var tab_hint := "[%s] %s" % [_button("Tab"), next_tab_name()] if _tabs().size() > 1 else ""
	if _travel:
		_hint_label.text = "[%s] Choose   [%s] Travel   [%s] Close   %s" % [_button("Arrows"), _button("E"), _button("Esc"), tab_hint]
	else:
		_hint_label.text = "[%s] Choose   %s   [%s] Close" % [_button("Arrows"), tab_hint, _button("M")]
	_area_title.text = "" if not _view.is_empty() else "%s area map" % Park.get_hub(_hub_here).display_name
	_refresh_fog()
	if _looking():
		_refresh_look_info()
	if _trip != null:
		_refresh_trip_info()
	_fit_info()
	# still too long: the map's flag shows the story's next step, so the note
	# can drop it and keep the road
	if _trip == null and _info_panel.get_combined_minimum_size().y > INFO_RECT.size.y and not (_looking() and _hover.get("kind", "hub") != "hub"):
		_route_label.text = _road_text(hub)
	_refresh_area_text()
	if _tab == Tab.LOCAL:
		_area_hint.text = _local.hint_text()
	_park_frame.queue_redraw()
	_chrome.queue_redraw()
	_park_canvas.queue_redraw()
	_park_marker.queue_redraw()
	_area_frame.queue_redraw()
	_area_canvas.queue_redraw()
	_area_marker.queue_redraw()


## The note beside the map while planning a trip: the picked place, how
## long it takes and by which way, when you'd get in.
func _refresh_trip_info() -> void:
	var choice := _trip.picked()
	_name_label.text = _trip.title()
	_sub_label.text = _trip.subtitle()
	_desc_label.text = _trip.details()
	_acts_label.text = ""
	var too_late := not choice.is_empty() and bool(choice.trip.get("too_late", false))
	_route_label.text = "Too late to set out tonight." if too_late else _trip.count_text()
	_ink_route(CLOSED if too_late else SUBHEAD)
	var keys := "[%s] Choose   [%s] Go   [%s] Zoom" % [_button("Arrows"), _button("E"), _button("Shift")]
	if _trip.with_map:
		keys += "   [%s] Drive" % _button("Tab")
	if _trip.can_read:
		keys += "   [%s] Read" % _button("Space")
	_hint_label.text = keys + "   [%s] Stay" % _button("Esc")


## The name of a keyboard control on the current device, like the HUD's prompts.
## Steps the description's type down a size at a time until the hub's whole
## note fits its panel (the longest notes, or a wider font, need it).
func _fit_info() -> void:
	# (at the bigger text sizes a 6 is drawn as big as Normal's 7)
	for size in [9, 8, 7, 6] if UiText.big() else [9, 8, 7]:
		_desc_label.add_theme_font_size_override("font_size", size)
		_acts_label.add_theme_font_size_override("font_size", size)
		if _info_panel.get_combined_minimum_size().y <= INFO_RECT.size.y:
			return
	# the note is narrow beside the wide map: drop the list of things to
	# do, then all but the description's first sentence
	_acts_label.text = ""
	if _info_panel.get_combined_minimum_size().y <= INFO_RECT.size.y:
		return
	var cut := _desc_label.text.find(". ")
	if cut > 0:
		_desc_label.text = _desc_label.text.substr(0, cut + 1)
	# still too tall (big text and a long road note): the note matters more
	if UiText.big() and _info_panel.get_combined_minimum_size().y > INFO_RECT.size.y:
		_desc_label.text = ""


func _button(keyboard: String) -> String:
	var hud := get_tree().get_first_node_in_group("hud") as HUD
	if hud and not hud.device_changed.is_connected(_on_device_changed):
		hud.device_changed.connect(_on_device_changed)
	return hud.prompt(keyboard, GAMEPAD_BUTTONS.get(keyboard, keyboard)) if hud else keyboard


func _on_device_changed() -> void:
	if visible:
		_refresh()


func _refresh_area_text() -> void:
	if _view.is_empty():
		_area_footer.text = "You are at %s." % _here_name
		_area_hint.text = "[%s] %s   [%s] Close" % [_button("Tab"), next_tab_name(), _button("M")]
		return
	var selected: Dictionary = _points[_cursor] if _cursor >= 0 else {}
	var lines := ""
	if not selected.is_empty():
		var stop_name: String = selected.get("stop", "")
		if _point_known(selected) or (_shuttle_from != "" and stop_name != ""):
			lines = "%s. %s" % [selected.name, selected.blurb]
		else:
			lines = "Somewhere you haven't been yet. Go and find it, or see the Valley from a high lookout."
		if _shuttle_from != "" and stop_name != "" and stop_name != _shuttle_from:
			lines += "  [%s] Ride here, free, %d min." % [_button("E"), ShuttleStop.RIDE_MINUTES]
		elif _shuttle_from != "" and stop_name == _shuttle_from:
			lines += "  You are at this stop."
		elif stop_name != "":
			lines += " Valley shuttle stop."
	else:
		lines = "You are at %s." % _here_name
	_area_footer.text = lines
	# the strip holds one line: drop the blurb's later sentences, then the
	# blurb, until the name and the ride fit
	if not selected.is_empty() and _area_footer.get_line_count() > 1:
		var blurb: String = selected.get("blurb", "")
		var cut := blurb.find(". ")
		if cut > 0:
			_area_footer.text = lines.replace(blurb, blurb.substr(0, cut + 1))
		if _area_footer.get_line_count() > 1:
			_area_footer.text = lines.replace(" " + blurb, "")
	if _shuttle_from != "":
		_area_hint.text = "[%s] Stop   [%s] Ride   [%s] Stay" % [_button("Arrows"), _button("E"), _button("Esc")]
	else:
		_area_hint.text = "[%s] Look   [%s] %s   [%s] Close" % [_button("Arrows"), _button("Tab"), next_tab_name(), _button("M")]


func _route_text(hub: HubData) -> String:
	var next := ""
	for target: Dictionary in _targets:
		if target.hub == hub.id:
			next += "%s next: %s. " % [{"main": "Story", "press": "Press book"}.get(target.what, "Following"), target.quest.title]
	return next + _road_text(hub)


func _road_text(hub: HubData) -> String:
	if hub.id == _hub_here and not _legs.has(hub.id):
		return "You are here." if not _travel or _any_road_open() else "You are here. Every road out is closed." + _on_foot_text()
	if not _legs.has(hub.id):
		return "No road leads there from here."
	var leg: Dictionary = _legs[hub.id]
	if not leg.open:
		return ("Locked. " if leg.locked else "Closed. ") + leg.closed_reason + ("" if _any_road_open() else _on_foot_text())
	return "Drive %s mi via %s, about %s." % [str(leg.miles), leg.via, Park.format_minutes(leg.minutes)]


func _any_road_open() -> bool:
	return _legs.values().any(func(leg: Dictionary) -> bool: return leg.open)


## " On foot: Four Mile Trail, down to Curry Village." for the trails that
## still leave this region when every road is shut, or "" if there are none.
func _on_foot_text() -> String:
	var trails: Array[String] = []
	# Trails that walk straight on over the map edge and on down (the Four
	# Mile Trail west from Glacier Point, through Union Point) come first.
	for exit in _region.find_children("*", "RegionExit", true, false):
		if exit.target_region != "" and exit.minutes == 0 and exit.label.contains("Trail, down"):
			trails.append(exit.label)
	for door in _region.find_children("*", "RegionDoor", true, false):
		if door.minutes > 0 and door.is_unlocked() and (door.closure == "" or Park.is_open(door.closure)):
			trails.append(door.label)
	return "" if trails.is_empty() else " On foot: %s." % "; ".join(trails)


# ---------------------------------------------------------------- drawing

func _draw_park() -> void:
	var canvas := _park_canvas
	var font := canvas.get_theme_default_font()
	var leg: Dictionary = _legs.get(_selected, {})
	var points := PackedVector2Array()
	if not leg.is_empty():
		for lonlat: Vector2 in leg.path:
			points.append(_map_point(lonlat) + Vector2(0.5, 0.5))
		var color := GOLD if leg.open else (LOCKED if leg.locked else CLOSED)
		canvas.draw_polyline(points, INK, 3.0)
		canvas.draw_polyline(points, color, 1.0)
	if _looking():
		_draw_open_world(canvas)
	# Markers first, then the names, so no name is hidden under a marker.
	var markers: Array[Rect2] = []
	for hub in ParkAtlas.HUBS:
		var p := _map_point(Vector2(hub.longitude, hub.latitude))
		var fill := TEXT
		if hub.id != _hub_here and _legs.has(hub.id) and not _legs[hub.id].open:
			fill = LOCKED if _legs[hub.id].locked else CLOSED
		var selected: bool = hub.id == _selected
		var r := 3.0 if selected else 2.0
		# The selected hub gets a square highlight ring around its marker.
		if selected:
			canvas.draw_rect(Rect2(p - Vector2(r + 4, r + 4), Vector2(r * 2 + 9, r * 2 + 9)), INK, false, 1.0)
			canvas.draw_rect(Rect2(p - Vector2(r + 3, r + 3), Vector2(r * 2 + 7, r * 2 + 7)), GOLD, false, 1.0)
		canvas.draw_rect(Rect2(p - Vector2(r + 1, r + 1) + Vector2(1, 1), Vector2(r * 2 + 3, r * 2 + 3)), Color(INK, 0.5))
		canvas.draw_rect(Rect2(p - Vector2(r + 1, r + 1), Vector2(r * 2 + 3, r * 2 + 3)), INK)
		canvas.draw_rect(Rect2(p - Vector2(r, r), Vector2(r * 2 + 1, r * 2 + 1)), GOLD if selected else fill)
		markers.append(Rect2(p - Vector2(r + 1, r + 1), Vector2(r * 2 + 3, r * 2 + 3)))
	if _looking():
		markers.append_array(_place_rects())
	var taken: Array[Rect2] = []
	for hub in ParkAtlas.HUBS:
		var p := _map_point(Vector2(hub.longitude, hub.latitude))
		var width := font.get_string_size(hub.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
		var at := _park_label_at(p, Vector2(width, FONT_SIZE), LABEL_SIDE.get(hub.id, Vector2(1, 0)), points, markers, taken)
		taken.append(Rect2(at - Vector2(0, FONT_SIZE - 1), Vector2(width, FONT_SIZE + 2)))
		# A map's place names: cream lettering with a dark edge, straight on
		# the land; the selected hub's on a gold plaque.
		if hub.id == _selected:
			_plaque(canvas, at + Vector2(-3, -8), Vector2(ceilf(width) + 6.0, 11.0), GOLD, SIGN_GOLD_SHADE, SIGN_GOLD_LIGHT, 1.0)
			canvas.draw_string(font, at, hub.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, BROWN)
		else:
			_outlined(canvas, font, at, hub.display_name)
	if _looking():
		_draw_places(canvas, font)


## Baseline of a hub's name: its preferred side of the marker, or the nearest
## spot around it that stays off the route, the markers and the other names.
func _park_label_at(p: Vector2, size: Vector2, side: Vector2, route: PackedVector2Array, markers: Array[Rect2], taken: Array[Rect2]) -> Vector2:
	var bounds := Rect2(Vector2.ZERO, WINDOW)
	var best := p
	var best_cost := INF
	var tries := 0
	for sx: float in [side.x, -side.x]:
		for sy: float in [side.y, -side.y, 0.0, 1.0, -1.0, 2.0, -2.0]:
			var at := p + Vector2(5 if sx > 0 else -5 - size.x, 3 + sy * 6)
			var rect := Rect2(at - Vector2(0, size.y - 1), size + Vector2(0, 2))
			var cost := tries * 0.5
			tries += 1
			if not bounds.encloses(rect):
				cost += 1000.0
			for other: Rect2 in taken:
				cost += _overlap(rect.grow(2), other) * 4.0
			for marker: Rect2 in markers:
				cost += _overlap(rect, marker) * 4.0
			for i in range(1, route.size()):
				var steps := ceili(route[i - 1].distance_to(route[i]) / 2.0)
				for step in maxi(steps, 1):
					if rect.grow(1).has_point(route[i - 1].lerp(route[i], float(step) / maxi(steps, 1))):
						cost += 3.0
			if cost < best_cost:
				best_cost = cost
				best = at
	return best


func _draw_area() -> void:
	if not _view.is_empty():
		_draw_area_illustrated()
		return
	var canvas := _area_canvas
	var hub := Park.get_hub(_hub_here)
	if _area_rect.texture == null or hub == null:
		return
	var font := canvas.get_theme_default_font()
	var taken: Array[Rect2] = []
	for place in _region.get_places():
		if not place.show_on_map:
			continue
		var p := _area_point(hub, _region.to_lonlat(place.position))
		_draw_marker_dot(canvas, p, 1.0, false)
		var size := font.get_string_size(place.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE)
		for offset: Vector2 in [Vector2(6, 3), Vector2(-6 - size.x, 3), Vector2(-size.x / 2, -6), Vector2(-size.x / 2, 11)]:
			var sign_rect := Rect2(p + offset - Vector2(3, 8), Vector2(size.x + 6, 11))
			if not taken.any(func(other: Rect2) -> bool: return other.intersects(sign_rect.grow(1))) and Rect2(Vector2.ZERO, _area_canvas.size).encloses(sign_rect):
				taken.append(sign_rect)
				_plaque(canvas, sign_rect.position, sign_rect.size, PARCHMENT, PARCHMENT_SHADE, PARCHMENT_LIGHT, 1.0)
				canvas.draw_string(font, p + offset, place.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, BROWN)
				break


## Pixel on the area map for a longitude/latitude inside [param hub].
func _area_point(hub: HubData, lonlat: Vector2) -> Vector2:
	if not _view.is_empty():
		return _view_point(lonlat) * _area_scale
	var mpd := ParkAtlas.meters_per_degree((hub.north + hub.south) / 2.0)
	var tile := Vector2((lonlat.x - hub.west) * mpd.x, (hub.north - lonlat.y) * mpd.y) / hub.meters_per_tile
	return (tile * _area_scale).floor()


## Is this longitude/latitude on the illustrated map's picture?
func _on_view(lonlat: Vector2) -> bool:
	return Rect2(0, 0, float(_view.width), float(_view.height)).has_point(_view_point(lonlat))


## Lifts a longitude/latitude onto the illustrated map, which is drawn as seen
## from the south with the real terrain height, so tall places sit higher up.
func _view_point(lonlat: Vector2) -> Vector2:
	var sx: float = (lonlat.x - float(_view.west)) / (float(_view.east) - float(_view.west)) * float(_view.width)
	var sy: float = (float(_view.lat0) - lonlat.y) / float(_view.dlat)
	var elevation := _relief_at(sx, sy)
	return Vector2(sx, sy - float(_view.t0) - (elevation - float(_view.eb)) * float(_view.hs)).floor()


func _relief_at(sx: float, sy: float) -> float:
	if _relief == null:
		return float(_view.eb)
	var x := clampi(int(sx), 0, _relief.get_width() - 1)
	var y := clampi(int(sy), 0, _relief.get_height() - 1)
	return _relief.get_pixel(x, y).r * 255.0 * float(_view.relief_step) + float(_view.relief_base)


func _draw_area_illustrated() -> void:
	var canvas := _area_canvas
	var font := canvas.get_theme_default_font()
	var s := float(_area_scale)
	var choosing := _shuttle_from != ""
	# Markers first so the signs stay readable on top of them.
	for point: Dictionary in _points:
		_draw_dot(canvas, point)
	for kiosk: Dictionary in _view.kiosks:
		_draw_kiosk(canvas, _v2(kiosk.anchor) * s)
	for climb: Dictionary in _view.climbs:
		_draw_climb(canvas, _v2(climb.anchor) * s, _route_ready(climb.route))
	# the story's flags go under the signs, so a flag never hides a name
	for target: Dictionary in _targets:
		if target.hub != _hub_here:
			continue
		var anchor := _target_anchor(target)
		if anchor != Vector2.INF:
			_draw_quest_flag(canvas, anchor * s, target.what)
	if not Camp.unseen.is_empty():
		for point: Dictionary in _points:
			if point.id == Camp.REGION:
				_draw_home_flag(canvas, _v2(point.anchor) * s)
	for i in _points.size():
		_draw_leader(canvas, font, i)
	for i in _points.size():
		if i != _cursor:
			_draw_point(canvas, font, i, false, choosing and not _points[i].has("stop"))
	if _cursor >= 0:
		# the chosen stop's marker gets the same gold ring as in its picture
		var at := (_v2(_points[_cursor].anchor) * s).floor()
		canvas.draw_arc(at, 6.0, 0.0, TAU, 20, INK, 2.0)
		canvas.draw_arc(at, 6.0, 0.0, TAU, 20, GOLD, 1.0)
		_draw_point(canvas, font, _cursor, true, false)


## A thin line from a sign that had to move off its place back to the place.
func _draw_leader(canvas: Control, font: Font, index: int) -> void:
	if index >= _sign_at.size():
		return
	var point: Dictionary = _points[index]
	var rect := Rect2(_sign_at[index], _sign_size(font, point))
	var at := (_v2(point.anchor) * float(_area_scale)).floor() + Vector2(0.5, 0.5)
	var from := Vector2(clampf(at.x, rect.position.x, rect.end.x), clampf(at.y, rect.position.y, rect.end.y))
	if from.distance_to(at) <= LEADER_GAP:
		return
	# cream on a dark edge, so it reads over the forest
	canvas.draw_line(from, at, INK, 3.0)
	canvas.draw_line(from, at, CREAM, 1.0)


## The picture of the chosen stop's area, as the game draws it, with a pin
## where the shuttle lets you off: so you can see where you're going.
func _draw_stop_view(canvas: Control, font: Font) -> void:
	if _cursor < 0 or _cursor >= _points.size():
		return
	var point: Dictionary = _points[_cursor]
	var texture := _stop_view(point)
	if texture == null:
		return
	var area := Rect2(STOP_VIEW_AT, Vector2(STOP_VIEW_SIZE))
	var outer := _stop_view_rect()
	# the menus' recessed card, the picture on a brass rule
	canvas.draw_rect(Rect2(outer.position + Vector2(1, 2), outer.size + Vector2(1, 0)), Color(INK, 0.55))
	canvas.draw_style_box(_strip_box, outer)
	canvas.draw_rect(area.grow(1), BRASS)
	canvas.draw_texture_rect(texture, area, false)
	# the stop's own bus sign where the shuttle lets you off, in a gold ring
	# (the red pin is only ever you)
	var spot := area.position + (area.size * _stop_spot(point)).floor()
	canvas.draw_arc(spot, 6.0 + float(_pin_phase % 2), 0.0, TAU, 20, INK, 2.0)
	canvas.draw_arc(spot, 6.0 + float(_pin_phase % 2), 0.0, TAU, 20, GOLD, 1.0)
	_draw_stop(canvas, spot, 1.0)
	var here: bool = _shuttle_from != "" and point.get("stop", "") == _shuttle_from
	var caption := ("You are at %s" if here else "%s stop") % point.name
	if font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x > area.size.x - 2.0:
		caption = point.name
	canvas.draw_string(font, Vector2(area.position.x + 1, area.end.y + 10.0), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, UiInk.HEADING)


## Is this sign's place known: a peak or fall (seen from anywhere), your
## camp, a place you've walked to or seen from a vista (Vistas), or any place
## once you've seen the Valley from a high lookout (Discoveries)?
func _point_known(point: Dictionary) -> bool:
	if point.get("tier", "") != "place":
		return true
	return Discoveries.is_name_known(point.get("name", ""))


## The size of a point's sign.
func _sign_size(font: Font, point: Dictionary) -> Vector2:
	var tier: String = point.tier
	var icon := 7.0 if tier == "landmark" or tier == "fall" else (8.0 if tier == "home" else 0.0)
	var width := ceilf(font.get_string_size(point.name, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x)
	return Vector2(width + 7.0 + icon, 12.0)


## Where a point's sign goes before any nudging.
func _sign_home(font: Font, point: Dictionary) -> Vector2:
	return (_label_pos(point) * float(_area_scale) - _sign_size(font, point) / 2.0).floor()


## Rects (on the area canvas) of everything a sign should stay off of: the
## dots, kiosks and climb markers.
func _marker_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	var s := float(_area_scale)
	for point: Dictionary in _points:
		if point.tier != "landmark" and point.tier != "fall" and point.tier != "home":
			var dot := (_v2(point.anchor) * s).floor()
			if point.has("stop"):
				rects.append(Rect2(dot - Vector2(3, 3), Vector2(7, 7)))
			else:
				rects.append(Rect2(dot - Vector2(2, 2), Vector2(5, 5)))
	for kiosk: Dictionary in _view.kiosks:
		rects.append(Rect2((_v2(kiosk.anchor) * s - Vector2(3, 8)).floor() - Vector2(1, 1), Vector2(9, 10)))
	for climb: Dictionary in _view.climbs:
		rects.append(Rect2((_v2(climb.anchor) * s).floor() - Vector2(6, 6), Vector2(13, 13)))
	# the "you are here" pin, head and all
	if _here != Vector2.ZERO:
		rects.append(Rect2((_view_point(_here) * s).floor() - Vector2(6, 17), Vector2(13, 20)))
	return rects


## Nudges each sign off its neighbors and the markers, as little as it can.
## Signs keep their picture-space order; the nearest free spot wins.
func _place_signs() -> void:
	_sign_at.clear()
	if _view.is_empty() or _area_rect.texture == null:
		return
	var font := _area_canvas.get_theme_default_font()
	var bounds := Rect2(Vector2.ZERO, _area_rect.size)
	var markers := _marker_rects()
	var preview := _stop_view_rect()
	var placed: Array[Rect2] = []
	for point: Dictionary in _points:
		var size := _sign_size(font, point)
		var home := _sign_home(font, point)
		var best := home
		var best_cost := INF
		for dy: int in NUDGE_Y:
			for dx: int in NUDGE_X:
				var rect := Rect2(home + Vector2(dx, dy), size)
				var cost := absf(dx) * 0.5 + absf(dy) * 0.5
				if not bounds.encloses(rect):
					cost += 100000.0
				# signs never touch each other or the stop picture: a sign
				# that would is pushed on, however far it has to go
				for other: Rect2 in placed:
					if rect.grow(2).intersects(other):
						cost += 10000.0 + _overlap(rect.grow(2), other) * 4.0
				if rect.grow(1).intersects(preview):
					cost += 10000.0
				for marker: Rect2 in markers:
					cost += _overlap(rect.grow(1), marker) * 8.0
				if cost < best_cost:
					best_cost = cost
					best = rect.position
		placed.append(Rect2(best, size))
		_sign_at.append(best)


func _overlap(a: Rect2, b: Rect2) -> float:
	var common := a.intersection(b)
	return common.size.x * common.size.y


func _draw_point(canvas: Control, font: Font, index: int, selected: bool, dimmed: bool) -> void:
	var point: Dictionary = _points[index]
	var text: String = point.name
	# Places you haven't found keep their sign blank, unless the shuttle
	# stops there (its stops are posted) and you're choosing one.
	var unknown := not _point_known(point) and not (_shuttle_from != "" and point.has("stop"))
	var tier: String = point.tier
	var ribbon := tier == "landmark" or tier == "fall"
	var icon := 7.0 if ribbon else (8.0 if tier == "home" else 0.0)
	var size := _sign_size(font, point)
	var pos := _sign_at[index] if index < _sign_at.size() else _sign_home(font, point)
	if unknown:
		# a small blank sign in the middle of where the name will go
		text = "???"
		var small := Vector2(ceilf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x) + 7.0, size.y)
		pos = (pos + Vector2((size.x - small.x) / 2.0, 0.0)).floor()
		size = small
	var fill := PARCHMENT
	var shade := PARCHMENT_SHADE
	var light := PARCHMENT_LIGHT
	var ink := BROWN
	if ribbon:
		fill = SLATE
		shade = SLATE_SHADE
		light = SLATE_LIGHT
		ink = CREAM
	elif tier == "home":
		fill = SIGN_GOLD
		shade = SIGN_GOLD_SHADE
		light = SIGN_GOLD_LIGHT
	if selected:
		fill = SIGN_GOLD
		shade = SIGN_GOLD_SHADE
		light = SIGN_GOLD_LIGHT
		ink = BROWN
		# A highlight ring around the selected sign: cream inside, dark outside.
		canvas.draw_rect(Rect2(pos - Vector2(2, 2), size + Vector2(4, 4)), TEXT, false, 1.0)
		canvas.draw_rect(Rect2(pos - Vector2(3, 3), size + Vector2(6, 6)), INK, false, 1.0)
	var alpha := 0.55 if dimmed else 1.0
	_plaque(canvas, pos, size, fill, shade, light, alpha)
	var text_x := pos.x + 4.0 + icon
	if ribbon:
		var c := FALL_BLUE if tier == "fall" else CREAM
		var o := pos + Vector2(3, 3)
		canvas.draw_colored_polygon(PackedVector2Array([o + Vector2(0, 6), o + Vector2(2.5, 1), o + Vector2(3.5, 3), o + Vector2(4.5, 2), o + Vector2(6, 6)]), Color(c, alpha))
	elif tier == "home":
		var o := pos + Vector2(3, 3)
		canvas.draw_colored_polygon(PackedVector2Array([o + Vector2(3, 0), o + Vector2(6, 3), o + Vector2(5, 3), o + Vector2(5, 6), o + Vector2(1, 6), o + Vector2(1, 3), o + Vector2(0, 3)]), BROWN)
	var ascent := font.get_ascent(FONT_SIZE)
	var baseline := pos.y + (size.y - 2.0 - (ascent + font.get_descent(FONT_SIZE))) / 2.0 + 1.0 + ascent
	canvas.draw_string(font, Vector2(text_x, floorf(baseline)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color(ink, alpha))


## Places sit on a marker where they actually are: a shuttle stop gets its bus
## sign, other places a plain dot. Drawn before the signs.
func _draw_dot(canvas: Control, point: Dictionary) -> void:
	if point.tier == "landmark" or point.tier == "fall" or point.tier == "home":
		return
	var dot := (_v2(point.anchor) * float(_area_scale)).floor()
	if point.has("stop"):
		_draw_stop(canvas, dot, 1.0)
	else:
		_draw_marker_dot(canvas, dot, 1.0, false)


func _draw_kiosk(canvas: Control, at: Vector2) -> void:
	var o := (at - Vector2(4, 8)).floor()
	canvas.draw_rect(Rect2(o + Vector2(1, 1), Vector2(9, 6)), Color(INK, 0.5))
	canvas.draw_rect(Rect2(o, Vector2(9, 6)), INK)
	canvas.draw_rect(Rect2(o + Vector2(1, 1), Vector2(7, 4)), WOOD_MID)
	canvas.draw_rect(Rect2(o + Vector2(2, 2), Vector2(5, 2)), KIOSK_GREEN)
	canvas.draw_rect(Rect2(o + Vector2(2, 2), Vector2(2, 1)), Color("f5eee0"))
	canvas.draw_rect(Rect2(o + Vector2(2, 6), Vector2(1, 2)), INK)
	canvas.draw_rect(Rect2(o + Vector2(6, 6), Vector2(1, 2)), INK)


## A climb: a diamond, gold when the gear is in hand and gray until then.
func _draw_climb(canvas: Control, at: Vector2, ready: bool) -> void:
	var c := at.floor()
	canvas.draw_colored_polygon(_diamond(c + Vector2(1, 1), 5.0), Color(INK, 0.5))
	canvas.draw_colored_polygon(_diamond(c, 5.0), INK)
	canvas.draw_colored_polygon(_diamond(c, 3.5), SIGN_GOLD if ready else GEAR_LOCKED)
	canvas.draw_rect(Rect2(c + Vector2(-2, -1), Vector2(1, 1)), SIGN_GOLD_LIGHT if ready else Color("bdb8ae"))
	if ready:
		canvas.draw_rect(Rect2(c + Vector2(0, -2), Vector2(1, 4)), BROWN)
	else:
		canvas.draw_rect(Rect2(c + Vector2(-1, 0), Vector2(3, 2)), Color("e4ddcc"))
		canvas.draw_rect(Rect2(c + Vector2(0, -1), Vector2(1, 1)), Color("e4ddcc"))


func _diamond(c: Vector2, r: float) -> PackedVector2Array:
	return PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])


## The "you are here" pin: a red head on a point. It bobs and its ground ring
## pulses, one step per phase of the animation.
func _draw_pin(canvas: Control, at: Vector2) -> void:
	var bob: float = [0.0, -1.0, -2.0, -1.0][_pin_phase]
	var base := at.floor()
	var shadow_w := int(4.0 + bob)
	canvas.draw_rect(Rect2(base + Vector2(-(shadow_w / 2), -1), Vector2(shadow_w, 2)), Color(INK, 0.5))
	canvas.draw_arc(base, 4.0 + float(_pin_phase), 0.0, TAU, 16, Color(HERE_RED, 0.6 - 0.1 * float(_pin_phase)), 1.0)
	var tip := base + Vector2(0, bob)
	var head := tip + Vector2(0, -6)
	canvas.draw_colored_polygon(PackedVector2Array([tip + Vector2(0, 1), head + Vector2(-4, 0), head + Vector2(4, 0)]), INK)
	canvas.draw_circle(head, 4.0, INK)
	canvas.draw_colored_polygon(PackedVector2Array([tip, head + Vector2(-3, 0.5), head + Vector2(3, 0.5)]), HERE_RED)
	canvas.draw_circle(head, 3.0, HERE_RED)
	canvas.draw_rect(Rect2(head + Vector2(-2, -2), Vector2(1, 1)), Color(0.961, 0.933, 0.878, 0.85))


## The "you are here" pin on the park map, and a flag on the hub where the
## story's next step is (QuestTarget).
func _draw_park_marker() -> void:
	for target: Dictionary in _targets:
		var at := _quest_lonlat(target)
		if at != Vector2.INF:
			_draw_quest_flag(_park_marker, _map_point(at) + Vector2(0, -4), target.what)
	var home := _home_lonlat()
	if home != Vector2.INF:
		_draw_home_flag(_park_marker, _map_point(home) + Vector2(0, -4))
	if str(MapFog.tracked.get("kind", "")) == "waypoint":
		_draw_waypoint(_park_marker, _map_point(MapFog._v2(MapFog.tracked.lonlat)))
	if _looking():
		_draw_tracked_ring(_park_marker)
		_draw_route_tag(_park_marker)
		_draw_cursor(_park_marker)
		if _tab == Tab.PARK and not _picking:
			_draw_hover_label(_park_marker)
	if _trip != null:
		_trip.draw(_park_marker)
	# you are always on top
	_draw_pin(_park_marker, _map_point(_here))
	if _looking() and _picking:
		_draw_picker(_park_marker)


## Where the homestead's "something new" flag goes on the park map, or
## Vector2.INF when there's nothing new there to go and see.
func _home_lonlat() -> Vector2:
	if Camp.unseen.is_empty():
		return Vector2.INF
	return MapFog.region_lonlat(Camp.REGION)


## A little cabin with a gold star over it: something new at your
## homestead (Camp.unseen) that you haven't gone to see.
func _draw_home_flag(canvas: Control, at: Vector2) -> void:
	var c := at.floor() + Vector2(10, -2)
	canvas.draw_rect(Rect2(c + Vector2(-5, -6), Vector2(11, 7)), INK)
	canvas.draw_rect(Rect2(c + Vector2(-4, -5), Vector2(9, 5)), WOOD_MID)
	canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(-7, -5), c + Vector2(0.5, -11), c + Vector2(8, -5)]), INK)
	canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(-5, -6), c + Vector2(0.5, -10), c + Vector2(6, -6)]), WOOD_LIGHT)
	canvas.draw_rect(Rect2(c + Vector2(0, -3), Vector2(2, 3)), INK)
	var arm := 3.0 if _pin_phase % 2 == 0 else 2.0
	var star := c + Vector2(0, -15)
	canvas.draw_rect(Rect2(star + Vector2(0, -arm), Vector2(1, arm * 2 + 1)), SIGN_GOLD)
	canvas.draw_rect(Rect2(star + Vector2(-arm, 0), Vector2(arm * 2 + 1, 1)), SIGN_GOLD)


## Where a story target's flag goes on the park map: its area, if the map
## knows where that is, else its hub.
func _quest_lonlat(target: Dictionary) -> Vector2:
	var at := MapFog.region_lonlat(str(target.get("region", "")))
	if at != Vector2.INF:
		return at
	var hub := Park.get_hub(str(target.get("hub", "")))
	return Vector2(hub.longitude, hub.latitude) if hub else Vector2.INF


## A flag on a pole for the story's next step: gold with a "!" for the main
## story, green for the press book's, sky blue for a side story you follow.
func _draw_quest_flag(canvas: Control, at: Vector2, what: String) -> void:
	var base := at.floor()
	var wave: float = [0.0, 1.0, 0.0, -1.0][_pin_phase]
	var top := base + Vector2(0, -16)
	var fill := SIGN_GOLD if what == "main" else Color("8fc46a") if what == "press" else Color("8fb9dc")
	canvas.draw_rect(Rect2(base + Vector2(-2, -1), Vector2(5, 2)), Color(INK, 0.5))
	canvas.draw_rect(Rect2(top + Vector2(-1, 0), Vector2(3, 17)), INK)
	canvas.draw_rect(Rect2(top, Vector2(1, 16)), Color("e4ddcc"))
	var cloth := PackedVector2Array([top + Vector2(1, 0), top + Vector2(12, 1 + wave), top + Vector2(12, 8 + wave), top + Vector2(1, 9)])
	var rim := PackedVector2Array([top + Vector2(1, -1), top + Vector2(13, wave), top + Vector2(13, 9 + wave), top + Vector2(1, 10)])
	canvas.draw_colored_polygon(rim, INK)
	canvas.draw_colored_polygon(cloth, fill)
	canvas.draw_rect(Rect2(top + Vector2(6, 2), Vector2(1, 4)), BROWN)
	canvas.draw_rect(Rect2(top + Vector2(6, 7), Vector2(1, 1)), BROWN)


## Where a target's flag goes on the illustrated map: its route's climb
## marker, or its place's point, or nowhere (Vector2.INF).
func _target_anchor(target: Dictionary) -> Vector2:
	if target.route != "":
		for climb: Dictionary in _view.get("climbs", []):
			if climb.route == target.route:
				return _v2(climb.anchor)
	for point: Dictionary in _points:
		if point.id == target.point:
			return _v2(point.anchor)
	return Vector2.INF


## The "you are here" pin on the area map, where the player stands, and a
## flag where the story's next step is in this part of the park.
func _draw_area_marker() -> void:
	if not _view.is_empty():
		_draw_pin(_area_marker, _view_point(_here) * float(_area_scale))
		_draw_stop_view(_area_marker, _area_marker.get_theme_default_font())
		return
	var hub := Park.get_hub(_hub_here)
	if _area_rect.texture == null or hub == null:
		return
	_draw_pin(_area_marker, _area_point(hub, _here))


## The park map runs edge to edge under the bands and the card, so nothing
## is drawn behind it; kept as the park view's backmost layer.
func _draw_park_frame() -> void:
	pass


func _route_ready(route_id: String) -> bool:
	if not _routes.has(route_id):
		var path := "res://data/routes/%s.tres" % route_id
		_routes[route_id] = load(path) if ResourceLoader.exists(path) else null
	var route: RouteData = _routes[route_id]
	return route != null and Gear.has_all(route.required_gear)


## Behind the area map: the menus' dark board, the carved frame every
## portrait in the game wears around the picture (a slim brass rule where
## the picture fills its box), and the caption strip under it.
func _draw_area_frame() -> void:
	var canvas := _area_frame
	canvas.draw_rect(Rect2(Vector2.ZERO, SCREEN), BOARD)
	if _area_rect.texture != null:
		draw_picture_frame(canvas, _area_rect.get_rect())
	# the caption strip: the menus' recessed card, one line (at the bigger
	# text sizes the caption is the footer band's first line instead)
	if not UiText.big():
		canvas.draw_style_box(_strip_box, CAPTION)


## The carved frame every portrait in the game wears, around a map's
## picture (a slim brass rule where the picture fills its box). The Area
## and Here tabs both wear it.
func draw_picture_frame(canvas: Control, picture: Rect2) -> void:
	var room := minf(picture.position.x - AREA_BOX.position.x, picture.position.y - AREA_BOX.position.y)
	if room >= 5.0:
		canvas.draw_rect(Rect2(picture.position + Vector2(2, 4), picture.size + Vector2(4, 2)), Color(INK, 0.45))
		canvas.draw_style_box(_frame_box, picture.grow(5.0))
	else:
		canvas.draw_rect(Rect2(picture.position + Vector2(1, 2), picture.size + Vector2(1, 1)), Color(INK, 0.5))
		canvas.draw_rect(picture.grow(2.0), INK)
		canvas.draw_rect(picture.grow(1.0), BRASS)


## The tabs this map has here, left to right from the area you're in out to
## the whole park, so [Tab] always steps out a level (and wraps back in):
## Here, the hub's own map (the illustrated Valley, or an older hub picture
## where an area has no picture of its own), and Park.
func _tabs() -> Array[Tab]:
	var tabs: Array[Tab] = []
	if _has_local:
		tabs.append(Tab.LOCAL)
	if not _view.is_empty():
		tabs.append(Tab.AREA)
	tabs.append(Tab.PARK)
	return tabs


func _tab_name(tab: Tab) -> String:
	match tab:
		Tab.AREA:
			return "Valley" if _hub_here == "yosemite_valley" else "Area"
		Tab.LOCAL:
			return "Here"
	return "Park"


## The tab that [Tab] goes to next, by name ("Here", "Park").
func next_tab_name() -> String:
	var tabs := _tabs()
	var i := tabs.find(_tab)
	return _tab_name(tabs[wrapi(i + 1, 0, tabs.size())]) if tabs.size() > 1 else ""


## The bands over both maps: the header (Park and Area tabs, the title, how
## much is explored) and the footer the prompts sit on, the edge shading on
## the park map, and its scale bar and north arrow.
func _draw_chrome() -> void:
	var canvas := _chrome
	var font := canvas.get_theme_default_font()
	if _tab == Tab.PARK:
		_draw_map_edges(canvas)
		_draw_scale_bar(canvas, font)
	# header
	canvas.draw_rect(HEADER, BAND)
	canvas.draw_rect(Rect2(HEADER.position.x, HEADER.end.y, HEADER.size.x, 1), BRASS)
	canvas.draw_rect(Rect2(HEADER.position.x, HEADER.end.y + 1, HEADER.size.x, 1), Color(INK, 0.5))
	var x := 4.0
	# the header's words sit in the middle of a taller band
	var down := floorf((HEADER.size.y - 16.0) * 0.75)
	for tab: Tab in _tabs():
		var text := _tab_name(tab)
		var width := ceilf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x) + 12.0
		_tab_chip(canvas, font, Rect2(x, 2, width, HEADER.size.y - 3.0), text, _tab == tab)
		x += width + 2.0
	canvas.draw_string(font, Vector2(x + 3, 11 + down), _button("Tab"), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, DIM)
	var title := _header_title()
	var title_w := ceilf(font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x)
	var tag := Rect2(floorf((SCREEN.x - title_w) / 2.0) - 8.0, 1, title_w + 16.0, HEADER.size.y - 1.0)
	canvas.draw_style_box(_title_box, tag)
	canvas.draw_string(font, Vector2(tag.position.x + 8, 12 + down), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UiInk.TITLE)
	var status := _header_status()
	if status != "":
		var status_w := font.get_string_size(status, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
		canvas.draw_string(font, Vector2(SCREEN.x - 6.0 - status_w, 11 + down), status, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, SUBHEAD)
	# footer: the prompts' band
	canvas.draw_rect(Rect2(FOOTER.position.x, FOOTER.position.y - 2, FOOTER.size.x, 1), Color(INK, 0.5))
	canvas.draw_rect(Rect2(FOOTER.position.x, FOOTER.position.y - 1, FOOTER.size.x, 1), BRASS)
	canvas.draw_rect(FOOTER, BAND)


## The header's title: the park, or the area whose map is open.
func _header_title() -> String:
	if _tab == Tab.LOCAL and _region:
		return _region.display_name
	if _tab == Tab.AREA:
		var hub := Park.get_hub(_hub_here)
		return hub.display_name if hub else "Area"
	return "Yosemite National Park"


## The header's right-hand note: what the map is for just now.
func _header_status() -> String:
	if _trip != null:
		return "Plan a trip"
	if _shuttle_from != "":
		return "Valley shuttle, free"
	if _travel:
		return "Choose where to go"
	if _tab == Tab.PARK:
		return "%d%% explored" % roundi(MapFog.seen_fraction() * 100.0)
	return ""


## The park map darkens a little toward the screen's edges and under the
## bands, and the info card casts a shadow on it, so the map reads as a
## sheet under glass and the card and bands sit on top of it.
func _draw_map_edges(canvas: Control) -> void:
	for i in 6:
		var a := 0.07 * float(6 - i) / 6.0
		var shade := Color(INK, a)
		canvas.draw_rect(Rect2(i, HEADER.end.y, 1, FOOTER.position.y - HEADER.end.y), shade)
		canvas.draw_rect(Rect2(SCREEN.x - 1 - i, HEADER.end.y, 1, FOOTER.position.y - HEADER.end.y), shade)
		canvas.draw_rect(Rect2(0, HEADER.end.y + 2 + i, SCREEN.x, 1), shade)
		canvas.draw_rect(Rect2(0, FOOTER.position.y - 3 - i, SCREEN.x, 1), shade)
	var card := INFO_RECT
	canvas.draw_rect(Rect2(card.position.x - 2, card.position.y + 2, 2, card.size.y), Color(INK, 0.25))
	canvas.draw_rect(Rect2(card.position.x - 1, card.end.y, card.size.x, 2), Color(INK, 0.25))


## A scale bar in miles and a north arrow, bottom left of the park map,
## sized for the zoom: the length is a round number of miles.
func _draw_scale_bar(canvas: Control, font: Font) -> void:
	var px_per_mile := _view_zoom / MILES_PER_PIXEL
	var miles := 1.0
	for step: float in [1.0, 2.0, 5.0, 10.0]:
		if step * px_per_mile <= 44.0:
			miles = step
	var length := roundf(miles * px_per_mile)
	var at := Vector2(10, FOOTER.position.y - 11)
	# north arrow
	var n := at + Vector2(3, -14)
	canvas.draw_colored_polygon(PackedVector2Array([n + Vector2(0, -5), n + Vector2(3, 3), n + Vector2(0, 1), n + Vector2(-3, 3)]), INK)
	canvas.draw_colored_polygon(PackedVector2Array([n + Vector2(0, -4), n + Vector2(2, 2), n + Vector2(0, 1)]), CREAM)
	_outlined(canvas, font, n + Vector2(5, 3), "N")
	# the bar: dark under, alternating cream and ink halves
	canvas.draw_rect(Rect2(at - Vector2(1, 1), Vector2(length + 2, 5)), INK)
	canvas.draw_rect(Rect2(at, Vector2(floorf(length / 2.0), 3)), CREAM)
	canvas.draw_rect(Rect2(at + Vector2(floorf(length / 2.0), 0), Vector2(length - floorf(length / 2.0), 3)), Color("93918f"))
	_outlined(canvas, font, at + Vector2(length + 5, 4), "%d mi" % int(miles))


## Small cream text with a dark edge, to sit on any part of the map.
func _outlined(canvas: Control, font: Font, at: Vector2, text: String) -> void:
	canvas.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, 2, Color(INK, 0.9))
	canvas.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, CREAM)


## The road line's ink: what it says decides its colour.
func _ink_route(ink: Color) -> void:
	_route_label.add_theme_color_override("font_color", ink)


## A header tab: the open one on the honey tab the menus' titles wear, the
## other on the plain paper one.
func _tab_chip(canvas: Control, font: Font, rect: Rect2, text: String, active: bool) -> void:
	canvas.draw_style_box(_title_box if active else _chip_box, rect)
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	var at := rect.position + Vector2(floorf((rect.size.x - width) / 2.0), rect.size.y - 3)
	canvas.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, UiInk.TITLE if active else DIM)


## A small flat sign: a 1 px dark outline, a lit top edge, a shaded bottom
## edge, and a 2 px drop shadow down and to the right.
func _plaque(canvas: Control, pos: Vector2, size: Vector2, fill: Color, shade: Color, light: Color, alpha: float) -> void:
	canvas.draw_rect(Rect2(pos + Vector2(1, 2), size + Vector2(1, 0)), Color(INK, 0.55 * alpha))
	canvas.draw_rect(Rect2(pos, size), Color(INK, alpha))
	canvas.draw_rect(Rect2(pos + Vector2(1, 1), size - Vector2(2, 2)), Color(fill, alpha))
	canvas.draw_rect(Rect2(pos + Vector2(1, 1), Vector2(size.x - 2, 1)), Color(light, alpha))
	canvas.draw_rect(Rect2(pos + Vector2(1, size.y - 3), Vector2(size.x - 2, 2)), Color(shade, alpha))


## A plain place's marker: a small cream dot in a dark outline.
func _draw_marker_dot(canvas: Control, at: Vector2, alpha: float, selected: bool) -> void:
	var o := (at - Vector2(2, 2)).floor()
	canvas.draw_rect(Rect2(o + Vector2(1, 1), Vector2(5, 5)), Color(INK, 0.5 * alpha))
	canvas.draw_rect(Rect2(o, Vector2(5, 5)), Color(INK, alpha))
	canvas.draw_rect(Rect2(o + Vector2(1, 1), Vector2(3, 3)), Color(GOLD if selected else TEXT, alpha))


## A shuttle stop's marker: a small bus sign, cream with a slate header band.
func _draw_stop(canvas: Control, at: Vector2, alpha: float) -> void:
	var o := (at - Vector2(3, 3)).floor()
	canvas.draw_rect(Rect2(o + Vector2(1, 1), Vector2(7, 7)), Color(INK, 0.5 * alpha))
	canvas.draw_rect(Rect2(o, Vector2(7, 7)), Color(INK, alpha))
	canvas.draw_rect(Rect2(o + Vector2(1, 1), Vector2(5, 5)), Color(CREAM, alpha))
	canvas.draw_rect(Rect2(o + Vector2(1, 1), Vector2(5, 2)), Color(SLATE, alpha))


func _load_area_map() -> void:
	var path := "res://assets/map/areas/%s.png" % _hub_here
	var texture: Texture2D = load(path) if ResourceLoader.exists(path) else null
	_area_rect.texture = texture
	_load_view()
	_sign_at.clear()
	if texture == null:
		return
	var size := texture.get_size()
	_area_scale = maxi(1, floori(minf(AREA_BOX.size.x / size.x, AREA_BOX.size.y / size.y)))
	var shown := size * _area_scale
	_area_rect.position = (AREA_BOX.position + (AREA_BOX.size - shown) / 2.0).floor()
	_area_rect.size = shown
	_area_canvas.position = _area_rect.position
	_area_canvas.size = shown
	_area_footer.position = CAPTION.position + Vector2(6, 1)
	# Where the signs go depends only on the hub's picture and data, so the
	# search runs once per hub.
	if _sign_cache.has(_hub_here):
		_sign_at = _sign_cache[_hub_here].duplicate()
	else:
		_place_signs()
		_sign_cache[_hub_here] = _sign_at.duplicate()


## Reads the illustrated map's data, if this hub has one (<hub>_view.json).
func _load_view() -> void:
	_view = {}
	_relief = null
	_points = []
	var path := "res://assets/map/areas/%s_view.json" % _hub_here
	if _view_cache.has(path):
		_view = _view_cache[path].view
		_relief = _view_cache[path].relief
		_points = _view_cache[path].points
		return
	if not FileAccess.file_exists(path):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(data) != TYPE_DICTIONARY:
		push_warning("Could not read %s" % path)
		return
	_view = data
	_points = _travel_points(_view.get("points", []))
	var relief: Texture2D = load(str(_view.relief)) if ResourceLoader.exists(str(_view.relief)) else null
	_relief = relief.get_image() if relief else null
	_view_cache[path] = {"view": _view, "relief": _relief, "points": _points}


## Only the places you can travel to on this map: the shuttle's stops. The
## peaks and falls are painted on the picture already, and a sign for a
## place the shuttle doesn't go only crowds the ones it does.
static func _travel_points(points: Array) -> Array:
	return points.filter(func(point: Dictionary) -> bool: return point.has("stop"))


## The picture of the area around a stop (baked by tools/map/bake_stop_views),
## or null if it has none.
func _stop_view(point: Dictionary) -> Texture2D:
	var id: String = point.get("id", "")
	if not _stop_views.has(id):
		var path := "%s/%s.png" % [STOP_VIEWS, id]
		_stop_views[id] = load(path) if ResourceLoader.exists(path) else null
	return _stop_views[id]


## Where on the stop's picture the shuttle lets you off (0..1 across and
## down), the middle if it isn't known.
func _stop_spot(point: Dictionary) -> Vector2:
	if _stop_spots.is_empty():
		var path := STOP_VIEWS + "/stops.json"
		if FileAccess.file_exists(path):
			var data = JSON.parse_string(FileAccess.get_file_as_string(path))
			if typeof(data) == TYPE_DICTIONARY:
				_stop_spots = data
		if _stop_spots.is_empty():
			_stop_spots = {"": [0.5, 0.5]}
	var spot: Array = _stop_spots.get(point.get("id", ""), [0.5, 0.5])
	return Vector2(clampf(float(spot[0]), 0.0, 1.0), clampf(float(spot[1]), 0.0, 1.0))


## The rect the stop picture fills on the area canvas, frame and caption
## included, so the signs keep off it.
func _stop_view_rect() -> Rect2:
	return Rect2(STOP_VIEW_AT - Vector2(3, 3), Vector2(STOP_VIEW_SIZE) + Vector2(6, 17))


# ---------------------------------------------------------------- layout

func _build() -> void:
	var root := Control.new()
	UiScale.fit(root)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	UiInk.on_paper(root)
	_root = root
	var bg := ColorRect.new()
	bg.color = Color(0.082, 0.078, 0.11, 0.94)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)

	_park_view = Control.new()
	_park_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_park_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_park_view)
	_note_box = _make_note_box()
	_strip_box = MenuInput.card_style()
	_title_box = MenuInput.nine_slice("res://assets/ui/tag.png", 4.0)
	_chip_box = MenuInput.nine_slice("res://assets/ui/tab_idle.png", 4.0)
	_frame_box = MenuInput.portrait_frame()
	_park_frame = _overlay(_park_view, _draw_park_frame)
	# The picture and its fog fill the screen, scaled for the zoom; each zoom
	# has its own picture, drawn a texel to a screen pixel (_show_zoom_art).
	_park_clip = Control.new()
	_park_clip.size = SCREEN
	_park_clip.clip_contents = true
	_park_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_park_view.add_child(_park_clip)
	_parchment = ColorRect.new()
	_parchment.size = SCREEN
	_parchment.color = PARCHMENT
	_parchment.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_park_clip.add_child(_parchment)
	_park_layers = Control.new()
	_park_layers.size = PARK_MAP.get_size()
	_park_layers.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_park_clip.add_child(_park_layers)
	_print_rect = TextureRect.new()
	_print_rect.position = -PRINT_PAD
	_print_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_park_layers.add_child(_print_rect)
	# the print past the map's edges is country you've never seen, as faint
	# as the rest of it (map_fog.gdshader)
	var margin := ColorRect.new()
	margin.position = -PRINT_PAD
	margin.size = Vector2(PARK_MAP.get_size()) + PRINT_PAD * 2.0
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var faint := ShaderMaterial.new()
	faint.shader = preload("res://scripts/ui/map_margin.gdshader")
	faint.set_shader_parameter("size", margin.size)
	faint.set_shader_parameter("pad", PRINT_PAD)
	margin.material = faint
	_park_layers.add_child(margin)
	_terrain_rect = TextureRect.new()
	_terrain_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_park_layers.add_child(_terrain_rect)
	_fog_rect = MapFogLayer.new()
	_park_layers.add_child(_fog_rect)
	_fog_rect.set_base(PARK_MAP)
	_park_canvas = Control.new()
	_park_canvas.position = MAP_POS
	_park_canvas.size = WINDOW
	_park_canvas.clip_contents = true
	_park_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_park_canvas.draw.connect(_draw_park)
	_park_view.add_child(_park_canvas)
	_park_marker = _overlay(_park_canvas, _draw_park_marker)

	var panel := PanelContainer.new()
	panel.position = INFO_RECT.position
	panel.size = INFO_RECT.size
	panel.add_theme_stylebox_override("panel", _note_box)
	_park_view.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	panel.add_child(box)
	# The panel is a fixed size; the longest hub's text has to fit it whole.
	panel.clip_contents = true
	_info_panel = panel
	_legend = MapLegend.new(_note_box)
	_legend.position = INFO_RECT.position
	_legend.size = INFO_RECT.size
	_park_view.add_child(_legend)
	_legend.changed.connect(_on_filters_changed)
	_name_label = _label(box)
	_name_label.add_theme_font_size_override("font_size", 14)
	_name_label.add_theme_color_override("font_color", UiInk.HEADING)
	_sub_label = _label(box)
	_sub_label.add_theme_font_size_override("font_size", 9)
	_sub_label.add_theme_color_override("font_color", SUBHEAD)
	_desc_label = _label(box)
	_desc_label.add_theme_font_size_override("font_size", 9)
	_acts_label = _label(box)
	_acts_label.add_theme_font_size_override("font_size", 9)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(spacer)
	_route_label = _label(box)
	_route_label.add_theme_font_size_override("font_size", 8)
	_places = MapPlaces.new()
	_places.position = INFO_RECT.position
	_places.size = INFO_RECT.size
	_places.button = _button
	_places.hovered.connect(_on_place_hovered)
	_places.chosen.connect(_on_place_chosen)
	_places.closed.connect(_on_places_closed)
	_park_view.add_child(_places)

	_area_view = Control.new()
	_area_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_area_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_area_view)
	_area_frame = _overlay(_area_view, _draw_area_frame)
	# the header band carries the title now
	_area_title = _label(_area_view)
	_area_title.visible = false
	_area_rect = TextureRect.new()
	_area_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_area_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_area_view.add_child(_area_rect)
	_area_canvas = Control.new()
	_area_canvas.clip_contents = true
	_area_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_area_canvas.draw.connect(_draw_area)
	_area_view.add_child(_area_canvas)
	_area_marker = _overlay(_area_canvas, _draw_area_marker)
	_area_footer = _label(_area_view, true)
	_area_footer.position = CAPTION.position + Vector2(6, 1)
	_area_footer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_area_footer.custom_minimum_size.x = 454
	_area_footer.size.x = 454
	_area_footer.add_theme_font_size_override("font_size", 8)
	# Over both maps: the header and footer bands, the scale bar, and the
	# prompts in the footer (dim words, keycaps at full strength, like the
	# menus' footers), one line each.
	# the Here tab (its picture under the same bands)
	_local = LocalMap.new(self)
	_local.visible = false
	_local.changed.connect(_on_local_changed)
	root.add_child(_local)
	_chrome = _overlay(root, _draw_chrome)
	_hint_label = _footer_label(root)
	_area_hint = _footer_label(root)
	_place_parts()


## Puts the parts that sit at the screen's measures where those are now
## (see set_metrics): when the screen is built, and when it opens at another
## Text size.
func _place_parts() -> void:
	_park_canvas.position = MAP_POS
	_park_canvas.size = WINDOW
	for part: Control in [_info_panel, _legend, _places]:
		part.position = INFO_RECT.position
		part.size = INFO_RECT.size
	for label: Label in [_name_label, _sub_label, _desc_label, _acts_label, _route_label]:
		label.custom_minimum_size.x = INFO_RECT.size.x - 14
	_area_footer.position = CAPTION.position + Vector2(6, 1)
	var big := UiText.big()
	# in the footer band at the bigger sizes, so over it
	_area_footer.z_index = 1 if big else 0
	var line := UiText.px(13.0)
	# the park's prompts take both of the footer's lines at the bigger
	# sizes; an area map's take the second, under its caption
	_hint_label.position = Vector2(FOOTER.position.x + 6, FOOTER.position.y + 1)
	_hint_label.size = Vector2(FOOTER.size.x - 12, FOOTER.size.y - 2)
	_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if big else TextServer.AUTOWRAP_OFF
	_area_hint.position = Vector2(FOOTER.position.x + 6, FOOTER.end.y - 1.0 - line if big else FOOTER.position.y + 1)
	_area_hint.size = Vector2(FOOTER.size.x - 12, line if big else FOOTER.size.y - 2)
	_local.place_parts()


## A line of prompts in the footer band, right-aligned.
func _footer_label(parent: Control) -> Label:
	var label: Label = ButtonHints.new()
	label.position = Vector2(FOOTER.position.x + 6, FOOTER.position.y + 1)
	label.size = Vector2(FOOTER.size.x - 12, FOOTER.size.y - 2)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.add_theme_font_size_override("font_size", 8)
	label.add_theme_color_override("font_color", DIM)
	parent.add_child(label)
	return label


## Something was followed from the Here tab: the park map's markers and the
## info follow suit.
func _on_local_changed() -> void:
	_park_marker.queue_redraw()


## Labels in the info panel wrap to its width; others stay on one line.
func _label(parent: Control, hints := false) -> Label:
	var label: Label = ButtonHints.new() if hints else Label.new()
	if parent is VBoxContainer:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = INFO_RECT.size.x - 14
	parent.add_child(label)
	return label


## A full-size child of [param parent] that draws [param on_draw], so the
## parts that never change are drawn once and the animated part on its own.
func _overlay(parent: Control, on_draw: Callable) -> Control:
	var overlay := Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.draw.connect(on_draw)
	parent.add_child(overlay)
	return overlay


## The panel behind the notes: the game's own cream card in its oak rim, as
## on every other screen.
func _make_note_box() -> StyleBox:
	var box := ThemeDB.get_project_theme().get_stylebox("panel", "PanelContainer").duplicate() as StyleBox
	box.content_margin_left = 7
	box.content_margin_right = 7
	box.content_margin_top = 5
	box.content_margin_bottom = 5
	return box


# ---------------------------------------------------------------- the open-world map

## Looking around (not choosing a trip or a shuttle stop): the cursor, the
## stamps and tracking are on.
func _looking() -> bool:
	return not _travel and _shuttle_from == "" and _trip == null


## Brings the fog up to date (MapFogLayer); on the park map, what's new since
## it was last open inks in, out from where you stand.
func _refresh_fog() -> void:
	_fog_rect.refresh(ParkAtlas.geo_to_map(_here, PARK_MAP.get_size()), _tab == Tab.PARK)


## Moves the cursor while a direction is held, easing up to speed (a stick
## tilted part way goes slower); over a marker it slows so it's easy to stop
## on. Once let go, it settles gently onto the marker it's over.
func _steer_cursor(delta: float) -> void:
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if dir == Vector2.ZERO:
		_cursor_held = 0.0
		if not _hover.is_empty() and not _mouse_mode:
			var goal := ParkAtlas.geo_to_map(_hover.lonlat, PARK_MAP.get_size())
			if _cursor_at.distance_to(goal) > 0.05:
				_cursor_at = _cursor_at.lerp(goal, clampf(delta * 14.0, 0.0, 1.0))
				_park_marker.queue_redraw()
		return
	_mouse_mode = false
	_cursor_held += delta
	var speed := lerpf(CURSOR_SPEED, CURSOR_FAST, smoothstep(0.15, CURSOR_RAMP, _cursor_held))
	if not _hover.is_empty():
		speed *= CURSOR_STICKY if _cursor_held < CURSOR_RAMP else 0.8
	_move_cursor_to(_cursor_at + dir * speed * delta / _view_zoom)


## Puts the cursor at a park map pixel: the view follows it, and the note
## changes if it moved onto something else.
func _move_cursor_to(map_px: Vector2) -> void:
	_cursor_at = map_px.clamp(Vector2.ZERO, Vector2(PARK_MAP.get_size()) - Vector2.ONE)
	var before := _hover
	_follow_cursor()
	_hover_nearest()
	if not _same_marker(before, _hover):
		_refresh()
	else:
		_park_marker.queue_redraw()


## Zoomed in, the view slides to keep the cursor away from its edges. Where
## the window is wider than the picture, the picture sits in its middle.
func _follow_cursor() -> void:
	var window := WINDOW / float(_zoom)
	var margin := window * 0.25
	var pan := _pan_goal
	pan.x = clampf(pan.x, _cursor_at.x - window.x + margin.x, _cursor_at.x - margin.x)
	pan.y = clampf(pan.y, _cursor_at.y - window.y + margin.y, _cursor_at.y - margin.y)
	_pan_goal = _clamp_pan(pan)
	_focusing = false


## [param pan] kept on the picture (or centered, on an axis the window
## outgrows), at [param zoom] (the zoom being glided to, if left out).
func _clamp_pan(pan: Vector2, zoom := 0.0) -> Vector2:
	var size := Vector2(PARK_MAP.get_size())
	var window := WINDOW / (zoom if zoom > 0.0 else float(_zoom))
	for axis in 2:
		if window[axis] >= size[axis]:
			pan[axis] = (size[axis] - window[axis]) / 2.0
		else:
			pan[axis] = clampf(pan[axis], 0.0, size[axis] - window[axis])
	return pan


## Puts up the pictures drawn for the zoom being shown: a texel to a screen
## pixel, so each zoom is crisp pixel art, not a smaller picture blown up.
## While the view glides between zooms, the next larger zoom's picture is
## shown scaled down, so it never goes blocky.
func _show_zoom_art() -> void:
	var art := clampi(ceili(_view_zoom - 0.01), 1, TERRAIN.size())
	if _art_zoom == art:
		return
	_art_zoom = art
	var i := art - 1
	# painted at FACTOR art pixels per menu pixel: one to a screen pixel
	var art_scale := Vector2.ONE / float((i + 1) * UiScale.FACTOR)
	_terrain_rect.texture = TERRAIN[i]
	_terrain_rect.size = TERRAIN[i].get_size()
	_terrain_rect.scale = art_scale
	_print_rect.texture = PRINT[i]
	_print_rect.size = PRINT[i].get_size()
	_print_rect.scale = art_scale
	var map_size := Vector2(PARK_MAP.get_size())
	_fog_rect.set_print(PRINT[i], map_size / (map_size + PRINT_PAD * 2.0), PRINT_PAD / (map_size + PRINT_PAD * 2.0))


## Sets the zoom at once, centered on the cursor (opening the map, and the
## shot tools). The controls glide instead, with _zoom_to.
func _set_zoom(zoom: int) -> void:
	_zoom = clampi(zoom, 1, ZOOM_MAX)
	_view_zoom = float(_zoom)
	# centered on the cursor
	var window := WINDOW / float(_zoom)
	_pan_goal = _clamp_pan(_cursor_at - window / 2.0)
	_pan = _pan_goal
	_focusing = false
	_apply_view()
	if _looking():
		_hover_nearest()
	_refresh()


## Glides to [param zoom], keeping the park map pixel [param focus] where it
## is on screen (zooming toward the cursor or the mouse), or carrying it to
## the screen point [param to] when one is given ("find me").
func _zoom_to(zoom: int, focus: Vector2, to := Vector2.INF) -> void:
	zoom = clampi(zoom, 1, ZOOM_MAX)
	var was := _zoom
	_zoom = zoom
	_focus_map = focus
	_focus_screen = (focus - _pan) * _view_zoom
	_focus_to = _focus_screen if to == Vector2.INF else to
	_focusing = true
	_pan_goal = _clamp_pan(_focus_map - _focus_to / float(_zoom))
	if zoom != was:
		Sound.play("ui_move", -8.0)
		_refresh()


## One zoom step in (+1) or out (-1), toward the cursor.
func _zoom_step(step: int) -> void:
	_zoom_to(_zoom + step, _cursor_at)


## Carries the view back to you, zoomed in enough to see where you are, and
## puts the cursor on you.
func _find_me() -> void:
	var here := ParkAtlas.geo_to_map(_here, PARK_MAP.get_size())
	_mouse_mode = false
	_cursor_at = here
	_zoom_to(maxi(_zoom, ZOOM_OPEN), here, WINDOW / 2.0)
	Sound.play("ui_select", -8.0)
	_hover_nearest()
	_refresh()


## Eases the view toward where it's going, a little each frame.
func _glide_view(delta: float) -> void:
	var zoom_goal := float(_zoom)
	if is_equal_approx(_view_zoom, zoom_goal) and _pan.is_equal_approx(_pan_goal) and not _focusing:
		return
	var zoom_ease := 1.0 - exp(-ZOOM_EASE * delta)
	var pan_ease := 1.0 - exp(-PAN_EASE * delta)
	# zoom eases in steps of scale (log space), so 1x to 2x feels like 3x to 4x
	_view_zoom = exp(lerpf(log(_view_zoom), log(zoom_goal), zoom_ease))
	if absf(_view_zoom - zoom_goal) < 0.002:
		_view_zoom = zoom_goal
	if _focusing:
		_focus_screen = _focus_screen.lerp(_focus_to, pan_ease)
		if _focus_screen.distance_to(_focus_to) < 0.05:
			_focus_screen = _focus_to
		_pan = _clamp_pan(_focus_map - _focus_screen / _view_zoom, _view_zoom)
		if _view_zoom == zoom_goal and _focus_screen == _focus_to:
			_focusing = false
			_pan = _pan_goal
	else:
		_pan = _pan.lerp(_clamp_pan(_pan_goal, _view_zoom), pan_ease)
		if _pan.distance_to(_pan_goal) * _view_zoom < 0.05 and _view_zoom == zoom_goal:
			_pan = _pan_goal
	_apply_view()
	if _view_zoom == zoom_goal and not _focusing and _pan == _pan_goal and _looking():
		# settled: what's in reach of the cursor may have changed with the zoom
		# and the places' badges gather for the new scale
		_hover_nearest()
		_refresh()


## Moves and scales the picture to the view, and redraws what's on it.
func _apply_view() -> void:
	_park_layers.scale = Vector2(_view_zoom, _view_zoom)
	_park_layers.position = MAP_POS - _view_offset()
	_show_zoom_art()
	_park_canvas.queue_redraw()
	_park_marker.queue_redraw()


## The view finished gliding (tests and shots that look at it at once).
func _settle_view() -> void:
	_view_zoom = float(_zoom)
	_pan = _pan_goal
	_focusing = false
	_apply_view()
	if _looking():
		_hover_nearest()
	_refresh()


## The gamepad's right stick pans the map (the cursor rides along, staying put
## on screen); its triggers zoom out (LT) and in (RT), repeating while held.
func _pad_view(delta: float) -> void:
	var stick := Vector2.ZERO
	var triggers := Vector2.ZERO
	for pad in Input.get_connected_joypads():
		var s := Vector2(Input.get_joy_axis(pad, JOY_AXIS_RIGHT_X), Input.get_joy_axis(pad, JOY_AXIS_RIGHT_Y))
		if s.length() > stick.length():
			stick = s
		triggers.x = maxf(triggers.x, Input.get_joy_axis(pad, JOY_AXIS_TRIGGER_LEFT))
		triggers.y = maxf(triggers.y, Input.get_joy_axis(pad, JOY_AXIS_TRIGGER_RIGHT))
	if stick.length() > STICK_DEAD:
		# past the dead zone the speed starts from nothing, not with a jump
		var tilt := stick.normalized() * pow(inverse_lerp(STICK_DEAD, 1.0, minf(stick.length(), 1.0)), 1.6)
		_pan_by(tilt * STICK_PAN * delta / _view_zoom)
	var step := 0
	if triggers.y > TRIGGER_ON:
		step = 1
	elif triggers.x > TRIGGER_ON:
		step = -1
	if step == 0:
		_trigger_wait = 0.0
		return
	_trigger_wait -= delta
	if _trigger_wait <= 0.0:
		_trigger_wait = TRIGGER_REPEAT
		_zoom_step(step)


## Pans the view at once by [param by] map pixels; the cursor rides along.
func _pan_by(by: Vector2) -> void:
	var goal := _clamp_pan(_pan_goal + by)
	var moved := goal - _pan_goal
	if moved == Vector2.ZERO:
		return
	_focusing = false
	_pan_goal = goal
	_pan = _clamp_pan(_pan + moved, _view_zoom)
	_apply_view()
	var before := _hover
	_cursor_at = (_cursor_at + moved).clamp(Vector2.ZERO, Vector2(PARK_MAP.get_size()) - Vector2.ONE)
	_hover_nearest()
	if not _same_marker(before, _hover):
		_refresh()


## The marker nearest the cursor, if it's close enough (on screen).
func _hover_nearest() -> void:
	_build_markers()
	var at := _view_of(_cursor_at)
	var best: Dictionary = {}
	var best_d := HOVER_REACH
	for marker: Dictionary in _markers:
		var d := _marker_point(marker).distance_to(at)
		# the player's own stamps and the story win a tie
		if d < best_d - (0.5 if marker.kind in ["stamp", "quest"] else 0.0):
			best_d = d
			best = marker
	_hover = best
	if _hover.get("kind", "") == "hub":
		_selected = _hover.id


func _same_marker(a: Dictionary, b: Dictionary) -> bool:
	return a.get("kind", "") == b.get("kind", "") and str(a.get("id", "")) == str(b.get("id", ""))


## Everything on the park map the cursor can settle on.
func _build_markers() -> void:
	_markers.clear()
	for hub in ParkAtlas.HUBS:
		_markers.append({"kind": "hub", "id": hub.id, "label": hub.display_name, "lonlat": Vector2(hub.longitude, hub.latitude), "region": hub.id})
	for id: String in MapFog.visited if MapMarkers.is_shown("area") else {}:
		if Park.get_hub(id) != null:
			continue
		var entry: Dictionary = MapFog.visited[id]
		_markers.append({"kind": "area", "id": id, "label": str(entry.name), "lonlat": MapFog.region_lonlat(id), "region": id, "hub": str(entry.hub)})
	# places named on a trail sign you've read, not yet walked (MapFog.hear_of)
	for id: String in MapFog.heard_of if MapMarkers.is_shown("area") else {}:
		if Park.get_hub(id) != null or MapFog.visited.has(id):
			continue
		var data := MapFog.region_data(id)
		_markers.append({"kind": "heard", "id": id, "label": str(data.get("name", id)), "lonlat": MapFog.region_lonlat(id), "region": id, "hub": str(data.get("hub", ""))})
	for i in MapFog.stamps.size() if MapMarkers.is_shown("stamp") else 0:
		var stamp: Dictionary = MapFog.stamps[i]
		_markers.append({"kind": "stamp", "id": "%d" % i, "index": i, "stamp": stamp.kind, "label": MapFog.STAMP_NAMES.get(stamp.kind, "Stamp"), "lonlat": MapFog._v2(stamp.lonlat), "region": ""})
	for target: Dictionary in _targets:
		var at := _quest_lonlat(target)
		if at != Vector2.INF:
			_markers.append({"kind": "quest", "id": target.quest.id, "label": target.quest.title, "lonlat": at, "region": target.region, "what": target.what})
	_markers.append_array(_place_markers())
	if str(MapFog.tracked.get("kind", "")) == "waypoint":
		_markers.append({"kind": "waypoint", "id": "waypoint", "label": str(MapFog.tracked.get("label", "Waypoint")), "lonlat": MapFog._v2(MapFog.tracked.lonlat), "region": ""})


## The trails between the areas you've walked, as the map's dotted lines:
## whole between two you've walked, a short stub into one you haven't. Each
## is [a, b (longitude/latitude), whole], worked out on opening.
func _trail_lines() -> Array:
	var out: Array = []
	var seen := {}
	for id: String in MapFog.visited:
		var a := MapFog.region_lonlat(id)
		if a == Vector2.INF or not TravelNet.has_region(id):
			continue
		for way: Dictionary in TravelNet.ways_from(id):
			if not way.mode in ["walk", "trail", "door", "road"]:
				continue
			var to := str(way.to)
			if bool(TravelNet.graph().get(to, {}).get("indoors", false)):
				continue
			var key := "%s>%s" % [to, id] if to < id else "%s>%s" % [id, to]
			if seen.has(key):
				continue
			seen[key] = true
			var b := MapFog.region_lonlat(to)
			if b == Vector2.INF or a.distance_to(b) < 0.0005:
				continue
			out.append([a, b, MapFog.visited.has(to)])
	return out


func _draw_trails(canvas: Control) -> void:
	for line: Array in _trails:
		var a := _map_point(line[0]) + Vector2(0.5, 0.5)
		var b := _map_point(line[1]) + Vector2(0.5, 0.5)
		if not bool(line[2]):
			b = a.lerp(b, 0.45)
		_dotted(canvas, a, b, TRAIL_INK, 1.0, 2.0, 2.0)


## The way to what you track, from where you stand, over the trails and
## roads (Tracker.route): a gold dashed line, drawn over fog too, without
## clearing it.
func _draw_route(canvas: Control) -> void:
	if _places and _places.visible and not _places.rows.is_empty():
		var row: Dictionary = _places.rows[_places.cursor]
		if row.kind != "clear" and not MapPlaces._target(row).is_empty() and not MapFog.is_tracked(MapPlaces._target(row)):
			_draw_preview(canvas, row)
	var points := _route_points()
	if points.size() < 2:
		return
	var screen := PackedVector2Array()
	for lonlat: Vector2 in points:
		var p := _map_point(lonlat) + Vector2(0.5, 0.5)
		# bends closer than a pixel only make the dashes stutter
		if screen.is_empty() or screen[-1].distance_to(p) >= 1.0:
			screen.append(p)
	if screen.size() < 2:
		return
	# one dash pattern runs on round the bends, so the line reads as a
	# single trail: a dark edge under, gold on top
	_dashed_path(canvas, screen, INK, 3.0, 4.0, 2.0)
	_dashed_path(canvas, screen, GOLD, 1.0, 4.0, 2.0)


## The way to a place you're looking at in the Places list, in cream under
## the gold one, so you can see where it goes before you choose it.
func _draw_preview(canvas: Control, row: Dictionary) -> void:
	if _region == null:
		return
	var trip := MapRoute.plan(_region.region_id, _route_here, row.lonlat, str(row.get("region", "")))
	if trip.is_empty():
		return
	var screen := PackedVector2Array([_map_point(_here) + Vector2(0.5, 0.5)])
	for lonlat: Vector2 in trip.points:
		var p := _map_point(lonlat) + Vector2(0.5, 0.5)
		if screen[-1].distance_to(p) >= 1.0:
			screen.append(p)
	if screen.size() < 2:
		return
	_dashed_path(canvas, screen, Color(INK, 0.7), 3.0, 3.0, 2.0)
	_dashed_path(canvas, screen, CREAM, 1.0, 3.0, 2.0)


## A dashed polyline whose dashes carry on round its bends.
func _dashed_path(canvas: Control, points: PackedVector2Array, color: Color, width: float, dash: float, gap: float) -> void:
	var period := dash + gap
	var walked := 0.0
	for i in range(1, points.size()):
		var a := points[i - 1]
		var b := points[i]
		var length := a.distance_to(b)
		if length < 0.01:
			continue
		var dir := (b - a) / length
		var t := 0.0
		while t < length:
			var phase := fmod(walked + t, period)
			if phase < dash:
				var end := minf(t + dash - phase, length)
				canvas.draw_line(a + dir * t, a + dir * end, color, width)
				t = end
			else:
				t = minf(t + period - phase, length)
		walked += length


## The tracked trip's points (longitude/latitude), or none: where you are,
## each area the way passes, and the target, with roads along their bends.
func _route_points() -> PackedVector2Array:
	var out := PackedVector2Array()
	var target := MapFog.tracked
	if target.is_empty() or _region == null:
		return out
	var goal := MapFog._v2(target.lonlat)
	var goal_region := str(target.get("region", ""))
	if goal_region == "":
		goal_region = Tracker.nearest_region(goal)
	# along the trails and roads you'd walk (MapRoute), from your pin
	var planned := _tracked_trip()
	if not planned.is_empty():
		out.append(_here)
		for p: Vector2 in planned.points:
			if Wayfinding.meters_between(out[-1], p).length() > 1.0:
				out.append(p)
		return out
	if goal_region == _region.region_id or goal_region == "":
		return PackedVector2Array([_here, goal])
	var trip := Tracker.route(_region.region_id, goal_region)
	if trip.is_empty():
		return out
	var at := _here
	out.append(at)
	for step: Dictionary in trip.steps:
		var next := MapFog.region_lonlat(str(step.to))
		if next == Vector2.INF:
			continue
		var bends := TripRoute.route_lonlats({"from": at, "to": next, "from_region": step.from, "to_region": step.to, "on_foot": not step.mode in ["drive", "road"]})
		for i in range(1, bends.size()):
			out.append(bends[i])
		at = next
	if goal.distance_to(at) > 0.0003:
		out.append(goal)
	return out


## The way to what you follow (MapRoute.plan), or {}.
func _tracked_trip() -> Dictionary:
	var target := MapFog.tracked
	if target.is_empty() or _region == null:
		return {}
	return MapRoute.plan(_region.region_id, _route_here, MapFog._v2(target.lonlat), str(target.get("region", "")))


## "Route: 3.2 km · 1 h 20 min" to [param lonlat] (in [param region], ""
## for the area nearest), or "".
func _route_to_text(lonlat: Vector2, region: String) -> String:
	if _region == null:
		return ""
	var trip := MapRoute.plan(_region.region_id, _route_here, lonlat, region)
	return "Route: %s" % MapRoute.summary(trip) if not trip.is_empty() else ""


## A dashed line, [param dash] on and [param gap] off, in canvas pixels.
func _dotted(canvas: Control, a: Vector2, b: Vector2, color: Color, width: float, dash: float, gap: float) -> void:
	var length := a.distance_to(b)
	if length < 0.5:
		return
	var dir := (b - a) / length
	var t := 0.0
	while t < length:
		var end := minf(t + dash, length)
		canvas.draw_line(a + dir * t, a + dir * end, color, width)
		t = end + gap


## Looking around the park map. The mouse: the cursor follows it, a click
## picks what's under it (a second click tracks it), dragging with the left or
## middle button pulls the map along (a flick glides on), and the wheel zooms
## toward the pointer. Keys and pad: see _steer_cursor and _pad_view, plus
## [Shift]/[Y] steps the zoom, +/- zoom, and [F]/[R3] finds you.
func _look_input(event: InputEvent) -> void:
	var local := _park_canvas.get_local_mouse_position()
	var on_map := Rect2(Vector2.ZERO, _park_canvas.size).has_point(local)
	if event is InputEventMouseMotion:
		if _drag_button != MOUSE_BUTTON_NONE:
			if not _dragging and local.distance_to(_drag_from) >= DRAG_START:
				_dragging = true
			if _dragging:
				var was := _pan
				_pan_by(_drag_pan - (local - _drag_from) / _view_zoom - _pan_goal)
				var dt := maxf(get_process_delta_time(), 1.0 / 240.0)
				_drag_velocity = _drag_velocity.lerp((_pan - was) / dt, 0.5)
			return
		if on_map and (event as InputEventMouseMotion).relative != Vector2.ZERO:
			_mouse_mode = true
			_move_cursor_to(_map_of_view(local))
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		# a right click drops a waypoint there (or takes off what it's on)
		if not on_map:
			return
		_cursor_at = _map_of_view(local).clamp(Vector2.ZERO, Vector2(PARK_MAP.get_size()) - Vector2.ONE)
		_hover_nearest()
		if _hover.get("kind", "") == "cluster":
			_zoom_into(_hover)
		elif _hover.is_empty():
			_set_waypoint()
		else:
			_track_hover()
		_hover_nearest()
		_refresh()
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_MIDDLE]:
		var button := (event as InputEventMouseButton).button_index
		if event.pressed and on_map and _drag_button == MOUSE_BUTTON_NONE:
			_drag_button = button
			_drag_from = local
			_drag_pan = _pan_goal
			_dragging = false
			_drag_velocity = Vector2.ZERO
		elif not event.pressed and button == _drag_button:
			_drag_button = MOUSE_BUTTON_NONE
			if _dragging:
				_dragging = false
				# let go mid-flick: the map glides on a little and eases to a stop
				_pan_goal = _clamp_pan(_pan_goal + _drag_velocity * DRAG_FLING)
			elif button == MOUSE_BUTTON_LEFT and on_map:
				_click_at(local)
		return
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var step := 1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1
		if on_map:
			_zoom_to(_zoom + step, _map_of_view(local))
		else:
			_zoom_step(step)
	elif event is InputEventJoypadButton and event.pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_LEFT_STICK:
		_find_me()
	elif event.is_action_pressed("camera") or (event is InputEventKey and event.pressed and not event.is_echo() and (event as InputEventKey).keycode == KEY_HOME):
		_find_me()
	elif event is InputEventKey and event.pressed and (event as InputEventKey).keycode in [KEY_EQUAL, KEY_PLUS, KEY_KP_ADD, KEY_PAGEUP]:
		_zoom_step(1)
	elif event is InputEventKey and event.pressed and (event as InputEventKey).keycode in [KEY_MINUS, KEY_KP_SUBTRACT, KEY_PAGEDOWN]:
		_zoom_step(-1)
	elif event.is_action_pressed("assist"):
		# Shift steps in to the closest view, then back out to the whole park
		_zoom_step(1 if _zoom < ZOOM_MAX else 1 - ZOOM_MAX)
	elif event.is_action_pressed("use_tool"):
		if _hover.get("kind", "") == "stamp":
			MapFog.remove_stamp(int(_hover.index))
			Sound.play("ui_back", -4.0)
			_hover_nearest()
			_refresh()
		else:
			_start_pick()
	elif MapPlaces.opens(event):
		_open_places()
	elif event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		if _hover.get("kind", "") == "cluster":
			_zoom_into(_hover)
		elif _hover.is_empty():
			_set_waypoint()
		else:
			_track_hover()
		_hover_nearest()
		_refresh()


## A click on the map: the cursor goes there, and a second click on the same
## thing tracks it.
func _click_at(local: Vector2) -> void:
	var before := _hover
	_cursor_at = _map_of_view(local).clamp(Vector2.ZERO, Vector2(PARK_MAP.get_size()) - Vector2.ONE)
	_hover_nearest()
	if _hover.get("kind", "") == "cluster" and _same_marker(before, _hover):
		_zoom_into(_hover)
	elif not _hover.is_empty() and _same_marker(before, _hover):
		_track_hover()
	_refresh()


## Follows what's under the cursor, or stops following it.
func _track_hover() -> void:
	var target := {"kind": _track_kind(_hover.kind), "id": str(_hover.id), "label": str(_hover.label), "lonlat": _hover.lonlat, "region": str(_hover.get("region", ""))}
	var now := MapFog.track(target)
	Sound.play("ui_select" if now else "ui_back", -4.0)


## Drops your waypoint where the cursor is (one at a time, as open-world
## games keep it) and follows it: the gold route leads there and the
## pointer in the world points the way. It's taken up when you reach it, by
## [E] on it, or from the Places list.
func _set_waypoint() -> void:
	var at := _lonlat_of_map(_cursor_at)
	MapFog.track({"kind": "waypoint", "id": "waypoint", "label": "Waypoint", "lonlat": at, "region": ""})
	Sound.play("ui_select", -4.0)


func _open_places() -> void:
	_build_markers()
	var markers: Array[Dictionary] = []
	for marker: Dictionary in _markers:
		if marker.kind != "waypoint":
			markers.append(marker)
	_places.open(markers, _here, _region.region_id if _region else "", _note_box)
	_info_panel.visible = false
	Sound.play("ui_open", -6.0)


## The list's cursor moved: the map's cursor goes to that place.
func _on_place_hovered(entry: Dictionary) -> void:
	_cursor_at = ParkAtlas.geo_to_map(entry.lonlat, PARK_MAP.get_size())
	var pan := _pan
	_follow_cursor()
	_hover_nearest()
	# the canvas redraws for the cream preview of the way there
	_park_canvas.queue_redraw()
	_park_marker.queue_redraw()


func _on_place_chosen(_entry: Dictionary) -> void:
	_hover_nearest()
	_park_canvas.queue_redraw()


func _on_places_closed() -> void:
	_info_panel.visible = true
	_hover_nearest()
	_refresh()


## A place known only by name is followed like any area.
static func _track_kind(kind: String) -> String:
	return "area" if kind == "heard" else kind


func _start_pick() -> void:
	if MapFog.stamps.size() >= MapFog.MAX_STAMPS:
		_desc_label.text = "Your map is full of stamps (%d). Take one up with [%s] first." % [MapFog.MAX_STAMPS, _button("Space")]
		return
	_picking = true
	_refresh()


## Choosing a stamp: left and right pick one, [E] puts it down, [Esc] doesn't.
func _pick_input(event: InputEvent) -> void:
	if MenuInput.pressed(event, "move_left") or MenuInput.pressed(event, "move_up"):
		_pick = wrapi(_pick - 1, 0, MapFog.STAMPS.size())
		Sound.play("ui_move", -6.0)
		_refresh()
	elif MenuInput.pressed(event, "move_right") or MenuInput.pressed(event, "move_down"):
		_pick = wrapi(_pick + 1, 0, MapFog.STAMPS.size())
		Sound.play("ui_move", -6.0)
		_refresh()
	elif event.is_action_pressed("ui_cancel"):
		_picking = false
		Sound.play("ui_back", -4.0)
		_refresh()
	elif MenuInput.confirm(event):
		_picking = false
		if MapFog.add_stamp(MapFog.STAMPS[_pick], _lonlat_of_map(_cursor_at)):
			Sound.play("ui_select", -4.0)
		_hover_nearest()
		_refresh()


## The note on the right while looking around: what's under the cursor.
func _refresh_look_info() -> void:
	if _tab == Tab.PARK and _hover.is_empty() and _markers.is_empty():
		_hover_nearest()
	var kind: String = _hover.get("kind", "")
	var tracked := not _hover.is_empty() and MapFog.is_tracked({"kind": _track_kind(kind), "id": str(_hover.get("id", "")), "lonlat": _hover.get("lonlat", Vector2.ZERO)})
	var e_text := "Waypoint"
	if kind != "":
		e_text = ("Clear" if kind == "waypoint" else "Stop") if tracked else "Go here"
	var space_text := "Remove" if kind == "stamp" else "Stamp"
	if kind == "cluster":
		e_text = "Zoom in"
	# one line along the footer, the way the menus' footers read
	_hint_label.text = "[%s] Move   [%s] %s   [%s] %s   %s   [%s] Places   [%s] Legend   [%s] Find me   [%s] Area   [%s] Close" % [_button("Arrows"), _button("E"), e_text, _button("Space"), space_text, _zoom_hint(), _button("Q"), _button("L"), _button("F"), _button("Tab"), _button("M")]
	if _picking:
		var stamp: String = MapFog.STAMPS[_pick]
		_name_label.text = "Put down a stamp"
		_sub_label.text = "%s. %d of %d stamps used." % [MapFog.STAMP_NAMES[stamp], MapFog.stamps.size(), MapFog.MAX_STAMPS]
		_desc_label.text = "Mark a place to come back to: a camp spot, a good hole, a meadow in bloom, a line to climb."
		_acts_label.text = ""
		_route_label.text = ""
		_hint_label.text = "[%s] Choose   [%s] Put it here   [%s] Cancel" % [_button("Arrows"), _button("E"), _button("Esc")]
		return
	if kind == "hub":
		if tracked:
			_route_label.text += " Your destination."
		return
	_acts_label.text = ""
	_ink_route(UiInk.HEADING)
	_route_label.text = ""
	if kind != "" and _region and not (kind == "area" and _region.region_id == _hover.id):
		_route_label.text = _route_to_text(_hover.lonlat, str(_hover.get("region", "")))
		if tracked:
			_route_label.text += "\nYour destination: follow the gold line." if _route_label.text != "" else "Your destination."
	match kind:
		"area":
			var hub := Park.get_hub(str(_hover.get("hub", "")))
			_name_label.text = _hover.label
			_sub_label.text = "Part of %s." % hub.display_name if hub else "An area you've walked."
			_desc_label.text = "You are here." if _region and _region.region_id == _hover.id else "You've walked here. Track it and a pointer shows the way."
		"heard":
			var hub := Park.get_hub(str(_hover.get("hub", "")))
			_name_label.text = _hover.label
			_sub_label.text = "Named on a trail sign%s." % (", in %s" % hub.display_name if hub else "")
			_desc_label.text = "You haven't been yet. Track it and a pointer shows the way."
		"stamp":
			_name_label.text = _hover.label
			_sub_label.text = "Your stamp."
			_desc_label.text = "A place you marked to come back to."
		"waypoint":
			_name_label.text = "Your waypoint"
			_sub_label.text = "Near %s." % MapFog.region_name(Tracker.nearest_region(_hover.lonlat))
			_desc_label.text = "The gold line is the way there, along the trails and roads. It's taken up when you arrive."
		"quest":
			_name_label.text = _hover.label
			_sub_label.text = {"main": "The story's next step.", "press": "The press book's next step."}.get(_hover.what, "The quest you're following.")
			var where := MapFog.region_name(str(_hover.region))
			_desc_label.text = "Head for %s." % where if where != "" else "Head this way."
		"home":
			_name_label.text = "New at your homestead" if not Camp.unseen.is_empty() else _hover.label
			_sub_label.text = Camp.residency_line()
			if Camp.unseen.is_empty():
				_desc_label.text = "Lamon's old place, and yours now. Any trailhead sign can take you home."
			else:
				_desc_label.text = "Waiting at Lamon's place: %s. Go and have a look." % ", ".join(Camp.unseen_names()).to_lower()
		"trailhead", "parking", "camp", "shuttle", "climb", "vista", "shop", "giver", "cluster":
			_place_info(kind)
		_:
			_name_label.text = "Yosemite"
			var count := MapFog.tally()
			_sub_label.text = "%d of %d areas explored. %d%% of the park mapped." % [count.x, count.y, roundi(MapFog.seen_fraction() * 100.0)]
			_desc_label.text = "The map fills in as you go: country you've seen is sketched in ink, ground you've walked in color. Trail signs name the places ahead; a high lookout shows the country all around. Drop a waypoint anywhere to find the way there."
			_acts_label.text = "Stamps: %d of %d." % [MapFog.stamps.size(), MapFog.MAX_STAMPS]
			_route_label.text = ""
	if _route_label.text == "" and not tracked:
		_route_label.text = _following_text()


## The zoom's hint: [Shift] (or the key it was moved to) steps in, then back
## out to the whole park; on a gamepad the triggers zoom out and in.
func _zoom_hint() -> String:
	var key := _button("Shift")
	if key == GAMEPAD_BUTTONS.Shift:
		return "[LT/RT] Zoom"
	return "[%s] %s" % [key, "Whole park" if _zoom >= ZOOM_MAX else "Zoom in"]


## "Following May Lake: McGee Lake Trail next, about 6 h.", or "" when
## nothing is followed (the gold dashes on the map are its way).
func _following_text() -> String:
	var target := MapFog.tracked
	if target.is_empty() or _region == null:
		return ""
	var label := str(target.get("label", ""))
	var goal_region := str(target.get("region", ""))
	if goal_region == "":
		goal_region = Tracker.nearest_region(MapFog._v2(target.lonlat))
	var trip := _tracked_trip()
	var far := " (%s)" % MapRoute.summary(trip) if not trip.is_empty() else ""
	if goal_region == _region.region_id:
		return "Following %s%s: it's in this area." % [label, far]
	var exit := Tracker.best_exit(_region, MapFog._v2(target.lonlat), goal_region)
	if exit.is_empty():
		return "Following %s%s." % [label, far]
	if far == "" and int(exit.get("minutes", 0)) > 0:
		far = " (about %s)" % Tracker.time_text(int(exit.minutes))
	return "Following %s%s: %s next." % [label, far, exit.label]


## Areas you've walked and stamps, under the hubs' markers (the places'
## badges go over the hubs' names, in _draw_places).
func _draw_open_world(canvas: Control) -> void:
	if _zoom >= TRAIL_ZOOM:
		_draw_trails(canvas)
	_draw_patrol(canvas)
	_draw_route(canvas)
	for marker: Dictionary in _markers:
		var p := _map_point(marker.lonlat)
		match marker.kind:
			"area":
				canvas.draw_rect(Rect2(p - Vector2(1, 1), Vector2(3, 3)), INK)
				canvas.draw_rect(Rect2(p, Vector2(1, 1)), AREA_DOT)
	_draw_heard(canvas)
	for marker: Dictionary in _markers:
		if marker.kind == "stamp":
			_draw_stamp(canvas, _map_point(marker.lonlat), marker.stamp, 1.0)


## The Army's old patrol, once Hodges's blaze line is done (Blazes): a
## dashed line in rust from blaze to blaze, Lyell Canyon to Snow Creek, the
## way you'd ink a route onto an old map.
func _draw_patrol(canvas: Control) -> void:
	if not Blazes.route_known():
		return
	var points := PackedVector2Array()
	for lonlat: Vector2 in Blazes.route_lonlats():
		points.append(_map_point(lonlat) + Vector2(0.5, 0.5))
	if points.size() < 2:
		return
	canvas.draw_polyline(points, Color(INK, 0.55), 3.0)
	for i in points.size() - 1:
		canvas.draw_dashed_line(points[i], points[i + 1], PATROL_INK, 1.0, 3.0)


## Places known only by name, from trail signs: a small hollow ring in
## brown ink, and close in, the name lettered beside it in the same ink, the
## way a surveyor pencils in a place not yet visited. Names that would land
## on one another are left to the cursor.
func _draw_heard(canvas: Control) -> void:
	var font := canvas.get_theme_default_font()
	var taken: Array[Rect2] = []
	var ink := Color(HEARD_INK, 0.9)
	for marker: Dictionary in _markers:
		if marker.kind != "heard":
			continue
		var p := _map_point(marker.lonlat).floor()
		canvas.draw_arc(p + Vector2(0.5, 0.5), 2.5, 0.0, TAU, 10, Color(PARCHMENT_LIGHT, 0.8), 2.0)
		canvas.draw_arc(p + Vector2(0.5, 0.5), 2.5, 0.0, TAU, 10, ink, 1.0)
		if _zoom < TRAIL_ZOOM or _same_marker(marker, _hover):
			continue
		var text := str(marker.label)
		var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, HEARD_FONT).x
		var at := p + Vector2(5, 3)
		var rect := Rect2(at - Vector2(0, HEARD_FONT), Vector2(width, HEARD_FONT + 2))
		if not Rect2(Vector2.ZERO, canvas.size).encloses(rect):
			at = p + Vector2(-5 - width, 3)
			rect.position.x = at.x
		var clash := false
		for other in taken:
			if other.intersects(rect.grow(1)):
				clash = true
		if clash:
			continue
		taken.append(rect)
		canvas.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, HEARD_FONT, 2, Color(PARCHMENT_LIGHT, 0.7))
		canvas.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, HEARD_FONT, ink)


## The name of what's under the cursor, on a gold plaque above it.
func _draw_hover_label(canvas: Control) -> void:
	if _hover.get("kind", "") != "hub" and not _hover.is_empty():
		var font := canvas.get_theme_default_font()
		var p: Vector2 = _marker_point(_hover) + Vector2(0, -2 if MapMarkers.icon_of(str(_hover.kind)) >= 0 or _hover.kind == "cluster" else 0)
		var text := str(_hover.label)
		var width := ceilf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x)
		var at := (p + Vector2(-width / 2.0, -19.0 if _hover.kind == "waypoint" else -9.0)).floor()
		# below the marker instead when it would cover the "you are here" pin
		var pin := _map_point(_here)
		if Rect2(at + Vector2(-3, -8), Vector2(width + 6.0, 11.0)).intersects(Rect2(pin - Vector2(6, 12), Vector2(12, 14))):
			at.y = p.y + 14.0
		at.x = clampf(at.x, 4.0, canvas.size.x - width - 4.0)
		at.y = clampf(at.y, 10.0, canvas.size.y - 4.0)
		_plaque(canvas, at + Vector2(-3, -8), Vector2(width + 6.0, 11.0), SIGN_GOLD, SIGN_GOLD_SHADE, SIGN_GOLD_LIGHT, 1.0)
		canvas.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, BROWN)


## A stamp: a small inked shape, centered on [param at].
func _draw_stamp(canvas: Control, at: Vector2, kind: String, alpha: float) -> void:
	var c := at.floor()
	var fill: Color = STAMP_COLORS.get(kind, GOLD)
	fill.a = alpha
	var ink := Color(INK, alpha)
	canvas.draw_rect(Rect2(c - Vector2(4, 4), Vector2(9, 9)), ink)
	canvas.draw_rect(Rect2(c - Vector2(3, 3), Vector2(7, 7)), Color(PARCHMENT_LIGHT, alpha))
	match kind:
		"star":
			canvas.draw_rect(Rect2(c + Vector2(0, -2), Vector2(1, 5)), fill)
			canvas.draw_rect(Rect2(c + Vector2(-2, 0), Vector2(5, 1)), fill)
			canvas.draw_rect(Rect2(c + Vector2(-1, -1), Vector2(3, 3)), fill)
		"tent":
			canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(0.5, -2), c + Vector2(3.5, 3), c + Vector2(-2.5, 3)]), fill)
			canvas.draw_rect(Rect2(c + Vector2(0, 1), Vector2(1, 2)), ink)
		"fish":
			canvas.draw_rect(Rect2(c + Vector2(-2, -1), Vector2(4, 3)), fill)
			canvas.draw_rect(Rect2(c + Vector2(2, -2), Vector2(1, 1)), fill)
			canvas.draw_rect(Rect2(c + Vector2(2, 2), Vector2(1, 1)), fill)
			canvas.draw_rect(Rect2(c + Vector2(-1, 0), Vector2(1, 1)), ink)
		"flower":
			canvas.draw_rect(Rect2(c + Vector2(-1, -2), Vector2(3, 1)), fill)
			canvas.draw_rect(Rect2(c + Vector2(-2, -1), Vector2(5, 1)), fill)
			canvas.draw_rect(Rect2(c + Vector2(-1, 0), Vector2(3, 1)), fill)
			canvas.draw_rect(Rect2(c + Vector2(0, -1), Vector2(1, 1)), Color(SIGN_GOLD, alpha))
			canvas.draw_rect(Rect2(c + Vector2(0, 1), Vector2(1, 2)), Color(KIOSK_GREEN, alpha))
		"climb":
			canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(-3, 3), c + Vector2(0, -3), c + Vector2(1, -3), c + Vector2(4, 3)]), Color(fill.darkened(0.25), alpha))
			canvas.draw_rect(Rect2(c + Vector2(0, -3), Vector2(1, 2)), Color(CREAM, alpha))


## A cream ring that pulses round whatever is being tracked.
func _draw_tracked_ring(canvas: Control) -> void:
	if MapFog.tracked.is_empty():
		return
	var p := _map_point(MapFog._v2(MapFog.tracked.lonlat))
	var r := 7.0 + float(_pin_phase % 2)
	canvas.draw_arc(p, r + 1.0, 0.0, TAU, 20, Color(INK, 0.8), 1.0)
	canvas.draw_arc(p, r, 0.0, TAU, 20, TRACK_RING, 1.0)


## Your waypoint: a red diamond on a short pole, the way open-world maps
## mark the spot you chose, bobbing gently.
func _draw_waypoint(canvas: Control, at: Vector2) -> void:
	var c := at.floor()
	var lift := float(_pin_phase % 2)
	var top := c + Vector2(0, -10 - lift)
	canvas.draw_rect(Rect2(c + Vector2(-1, -5 - lift), Vector2(3, 6 + lift)), INK)
	canvas.draw_rect(Rect2(c + Vector2(0, -5 - lift), Vector2(1, 5 + lift)), CREAM)
	canvas.draw_colored_polygon(_diamond(top + Vector2(0.5, 0.5), 5.5), INK)
	canvas.draw_colored_polygon(_diamond(top + Vector2(0.5, 0.5), 4.0), WAYPOINT_RED)
	canvas.draw_colored_polygon(_diamond(top + Vector2(0.5, -0.5), 1.6), WAYPOINT_LIGHT)
	canvas.draw_rect(Rect2(c + Vector2(-1, 0), Vector2(3, 1)), Color(INK, 0.6))


## The way's length and a hiker's time, on a small plaque by what you
## follow (when it's not under the cursor, whose own name plaque is there).
func _draw_route_tag(canvas: Control) -> void:
	if _tab != Tab.PARK or _picking or MapFog.tracked.is_empty():
		return
	var trip := _tracked_trip()
	if trip.is_empty():
		return
	var font := canvas.get_theme_default_font()
	var text := MapRoute.summary(trip)
	var width := ceilf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x)
	var p := _map_point(MapFog._v2(MapFog.tracked.lonlat))
	# beside the ring, on whichever side has room
	var at := (p + Vector2(12.0, 3.0)).floor()
	if at.x + width + 4.0 > canvas.size.x:
		at.x = p.x - 12.0 - width
	at.x = clampf(at.x, 4.0, canvas.size.x - width - 4.0)
	at.y = clampf(at.y, 10.0, canvas.size.y - 4.0)
	_plaque(canvas, at + Vector2(-3, -8), Vector2(width + 6.0, 11.0), UiInk.PAPER, UiInk.WELL, Color("fffaec"), 0.95)
	canvas.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, UiInk.HEADING)


## The look-around cursor: a small cross of corner ticks, gold when it's on
## something.
func _draw_cursor(canvas: Control) -> void:
	if _tab != Tab.PARK:
		return
	var c := _view_of(_cursor_at).floor()
	var color := SIGN_GOLD if not _hover.is_empty() else CREAM
	var s := 5.0 if _hover.is_empty() else 6.0 + float(_pin_phase % 2)
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var o := c + corner * s
		var h := Rect2(Vector2(minf(o.x, o.x - corner.x * 2.0), o.y), Vector2(3, 1))
		var v := Rect2(Vector2(o.x, minf(o.y, o.y - corner.y * 2.0)), Vector2(1, 3))
		canvas.draw_rect(h.grow(1.0), Color(INK, 0.85))
		canvas.draw_rect(v.grow(1.0), Color(INK, 0.85))
		canvas.draw_rect(h, color)
		canvas.draw_rect(v, color)
	if _hover.is_empty():
		canvas.draw_rect(Rect2(c, Vector2(1, 1)), color)


## The row of stamps to choose from, just above the cursor.
func _draw_picker(canvas: Control) -> void:
	var count := MapFog.STAMPS.size()
	var width := count * 12.0 + 4.0
	var at := (_view_of(_cursor_at) + Vector2(-width / 2.0, -26.0)).floor()
	at = at.clamp(Vector2(2, 2), canvas.size - Vector2(width + 2.0, 18.0))
	_plaque(canvas, at, Vector2(width, 16.0), WOOD_MID, WOOD_SHADE, WOOD_LIGHT, 1.0)
	for i in count:
		var c := at + Vector2(8.0 + i * 12.0, 7.0)
		if i == _pick:
			canvas.draw_rect(Rect2(c - Vector2(6, 6), Vector2(13, 13)), SIGN_GOLD, false, 1.0)
		_draw_stamp(canvas, c, MapFog.STAMPS[i], 1.0)


# ---------------------------------------------------------------- places, legend, filters

## How far (screen px) a badge may move aside from its spot at each zoom.
const PLACE_SPREAD := [0.0, 0.0, 8.0, 12.0, 20.0]


## The places' markers for the cursor, as they're laid out at this zoom
## (MapMarkers.gather): each place on its own, maybe moved a little aside
## ("fan"), or one "cluster" for places with no room of their own.
func _place_markers() -> Array[Dictionary]:
	var shown: Array[Dictionary] = []
	for place: Dictionary in _known_places:
		place.erase("fan")
		if MapMarkers.is_shown(place.kind) and _zoom >= MapMarkers.zoom_of(place.kind):
			shown.append(place)
	# off the hubs' markers and your pin, where there's room
	var keep_clear: Array[Vector2] = [_map_point(_here) + Vector2(0, -6)]
	for hub in ParkAtlas.HUBS:
		keep_clear.append(_map_point(Vector2(hub.longitude, hub.latitude)))
	_groups = MapMarkers.gather(shown, func(m: Dictionary) -> Vector2: return _map_point(m.lonlat), PLACE_SPREAD[clampi(_zoom, 0, PLACE_SPREAD.size() - 1)], keep_clear)
	var out: Array[Dictionary] = []
	for group: Dictionary in _groups:
		var members: Array = group.members
		if members.size() == 1:
			out.append(members[0])
			continue
		var first: Dictionary = members[0]
		out.append({"kind": "cluster", "id": _cluster_id(members), "label": "%d places" % members.size(),
				"lonlat": first.lonlat, "fan": first.get("fan", Vector2.ZERO), "region": "", "members": members})
	return out


## Where a marker is drawn on the canvas: its spot, or moved aside from it.
func _marker_point(marker: Dictionary) -> Vector2:
	return _map_point(marker.lonlat) + marker.get("fan", Vector2.ZERO)


## The places' badges, over the hubs' names: one each, moved aside with a
## short line back to its spot where its spot is taken, or a gathered badge
## with a count where there's no room.
func _draw_places(canvas: Control, font: Font) -> void:
	for group: Dictionary in _groups:
		var members: Array = group.members
		var first: Dictionary = members[0]
		var spot := _map_point(first.lonlat)
		var at: Vector2 = spot + first.get("fan", Vector2.ZERO)
		if at != spot:
			canvas.draw_line(spot + Vector2(0.5, 0.5), at + Vector2(0.5, 0.5), Color(INK, 0.85), 1.0)
			canvas.draw_rect(Rect2(spot - Vector2(1, 1), Vector2(3, 3)), INK)
			canvas.draw_rect(Rect2(spot, Vector2(1, 1)), CREAM)
	for group: Dictionary in _groups:
		var members: Array = group.members
		var first: Dictionary = members[0]
		var at: Vector2 = _map_point(first.lonlat) + first.get("fan", Vector2.ZERO)
		if members.size() == 1:
			MapMarkers.draw_badge(canvas, at, first.kind, bool(first.get("done", false)), _same_marker(first, _hover))
		else:
			var hovered: bool = _hover.get("kind", "") == "cluster" and str(_hover.get("id", "")) == _cluster_id(members)
			MapMarkers.draw_group(canvas, font, at, members, hovered)


## Where the places' badges are on the canvas, for the hubs' names to keep off.
func _place_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for group: Dictionary in _groups:
		var first: Dictionary = group.members[0]
		var at: Vector2 = _map_point(first.lonlat) + first.get("fan", Vector2.ZERO)
		out.append(Rect2(at - Vector2(6, 6), Vector2(12, 12)))
	return out


func _cluster_id(members: Array) -> String:
	var ids := PackedStringArray()
	for member: Dictionary in members:
		ids.append("%s:%s" % [member.kind, member.id])
	return ",".join(ids)


## [E] on a gathered badge zooms in on it, so its places come apart.
func _zoom_into(cluster: Dictionary) -> void:
	_cursor_at = ParkAtlas.geo_to_map(cluster.lonlat, PARK_MAP.get_size())
	Sound.play("ui_select", -6.0)
	_zoom_to(mini(_zoom + 1, ZOOM_MAX), _cursor_at)


## The legend and filters, over the note ([L], or the right stick).
func _open_legend() -> void:
	var counts := {"stamp": MapFog.stamps.size(), "area": 0}
	for id: String in MapFog.visited:
		if Park.get_hub(id) == null:
			counts.area += 1
	for place: Dictionary in _known_places:
		counts[place.kind] = int(counts.get(place.kind, 0)) + 1
	for entry: Dictionary in MapMarkers.KINDS:
		if not counts.has(entry.kind):
			counts[entry.kind] = 0
	Sound.play("ui_open", -6.0)
	_legend.open(counts, "[%s] Show or hide   [%s] Back" % [_button("E"), _button("L")])


func _on_filters_changed() -> void:
	_hover_nearest()
	_refresh()


## The note for a place under the cursor (MapMarkers' kinds).
func _place_info(kind: String) -> void:
	_name_label.text = _hover.label
	var done := bool(_hover.get("done", false))
	var where := MapFog.region_name(str(_hover.get("region", "")))
	match kind:
		"trailhead":
			_sub_label.text = "A trailhead you've found."
			_desc_label.text = "Walk up to its sign to set out from here, or to any other trailhead you've found."
		"parking":
			_sub_label.text = "A car park you've found."
			_desc_label.text = "Drive here from any trailhead sign or road out of an area."
		"camp":
			_sub_label.text = "A camp. You've stayed the night." if done else "A camp."
			_desc_label.text = "Somewhere to sleep out under the stars, in %s." % where if where != "" else "Somewhere to sleep out under the stars."
		"shuttle":
			_sub_label.text = "Valley shuttle stop."
			_desc_label.text = "Wait at its sign and ride to any other stop on the Valley's loop."
		"climb":
			var route := load("res://data/routes/%s.tres" % _hover.id) as RouteData if ResourceLoader.exists("res://data/routes/%s.tres" % _hover.id) else null
			var grade := route.grade if route else ""
			_sub_label.text = ("Climb, %s. " % grade if grade != "" else "Climb. ") + ("You've sent it." if done else "Not sent yet.")
			_desc_label.text = "Its start is in %s." % where if where != "" else "A route's start."
		"vista":
			_sub_label.text = "A vista. You've surveyed it." if done else "A vista."
			_desc_label.text = "Look round from the top: what you see fills in on your map." if not done else "Everything you saw from here is on your map."
		"shop":
			_sub_label.text = str(_hover.get("sub", "A shop."))
			_desc_label.text = str(_hover.get("about", "Buy, sell and swap here%s." % (", in %s" % where if where != "" else "")))
		"giver":
			_sub_label.text = "Has a new quest for you."
			_desc_label.text = "\"%s\"%s." % [str(_hover.get("quest", "")), " in %s" % where if where != "" else ""]
		"cluster":
			var members: Array = _hover.members
			_name_label.text = "%d places here" % members.size()
			var kinds := PackedStringArray()
			var names := PackedStringArray()
			for member: Dictionary in members:
				var name := MapMarkers.kind_name(member.kind).to_lower()
				if not kinds.has(name):
					kinds.append(name)
				if names.size() < 5:
					names.append(str(member.label))
			var kinds_text := ", ".join(kinds)
			_sub_label.text = kinds_text.left(1).to_upper() + kinds_text.substr(1) + "."
			_desc_label.text = ", ".join(names) + ("..." if members.size() > 5 else ".")

