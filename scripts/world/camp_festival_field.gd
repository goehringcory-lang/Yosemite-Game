class_name CampFestivalField
extends Node
## Dresses the High Sierra Camp you're in for its festival (World adds one
## beside HappeningField): whatever CampFestivalSite.state_for says the camp
## looks like now, put out by the dining tent, and put away again when that
## changes or you leave.

## Where each festival is set up: a camp marker (HighSierraCamps roles) and
## an offset from it.
const ANCHORS := {
	# west of the tent cabins by the beach fire ring, out in the open where
	# the whole camp can see him burn (by the dining tent, a lodgepole
	# stood in front of him)
	"megatron": ["camp", Vector2(-160, -28)],
	"sunrise_prom": ["dining_tent", Vector2(0, 96)],
	"beach_party": ["dining_tent", Vector2(0, 96)],
	"space_camp": ["dining_tent", Vector2(96, 80)],
	# High Camp Christmas, the same tree at each of the five (at Glen Aulin
	# most of the open ground is up on the rocks behind the dining tent; this
	# is the one place in camp with the room, between the first two cabins)
	"camp_christmas": ["dining_tent", Vector2(0, 96)],
	"camp_christmas:glen_aulin": ["camp", Vector2(-220, -20)],
	# (nearer the door, clear of the lodgepoles by the tent cabins)
	"camp_christmas:may_lake": ["dining_tent", Vector2(0, 48)],
	# the setup crew at work (CampSetupCrew), in front of the dining tent
	"setup": ["dining_tent", Vector2(0, 96)],
	# the crews' traditions (CrewTraditionsField): the Fletcher Creek Classic
	# on the sandy flat across the trail from camp, under the north wall
	# (the yard is the volleyball court's, the lakeshore and the meadow
	# are too green to run on), the sack-lunch table on the cookhouse's
	# side of the yard away from the court, the closing string at the
	# corral, someone walking home by the dining tent
	"classic": ["dining_tent", Vector2(-220, -420)],
	"sandwiches": ["kitchen", Vector2(-190, 40)],
	"pack_out": ["corral", Vector2(40, 40)],
	"crew_walk": ["dining_tent", Vector2(-64, 52)],
}
## The open ground each needs round its middle (left, top, right, bottom),
## so nobody dances through a tent cabin. The big pieces stand at the top.
const FOOTPRINTS := {
	"megatron": Rect2(-56, -16, 112, 64),
	"sunrise_prom": Rect2(-104, -24, 208, 104),
	"beach_party": Rect2(-84, -24, 168, 96),
	"space_camp": Rect2(-64, -24, 128, 96),
	"camp_christmas": Rect2(-84, -24, 168, 88),
	"setup": Rect2(-100, -24, 200, 96),
	"classic": Rect2(-92, -4, 184, 76),
	"sandwiches": Rect2(-36, -40, 72, 56),
	"pack_out": Rect2(-128, -24, 256, 84),
	"crew_walk": Rect2(-12, -8, 24, 16),
}
## How far from the anchor to look for that much open ground, and in what
## steps.
## Ground kept clear for things already standing in a camp: a marker and
## the size round it (the Merced Lake volleyball court, VolleyballCourt).
const KEEP_CLEAR := {"volleyball_court": Vector2(256, 128)}
## ...and the same by place, in the region's own pixels, for when the marker
## is in a dressing overlay get_spawn doesn't look in.
const KEEP_CLEAR_AT := {"merced_lake": Rect2(2126, 946, 260, 132)}
## The crews' pieces that also want sky over them: no tree's crown or
## cabin's roof drawn across the field, the table or the string (a trunk
## only blocks its foot, so open walking ground can still sit under a
## lodgepole), and a little
## more room round kept-clear ground, so talking to the cook doesn't pick
## the volleyball court instead.
const OPEN_SKY := ["classic", "sandwiches", "pack_out"]
const CROWN := Vector2(30, 120)
const CLEAR_MARGIN := 40.0
const SEARCH := 360.0
const SEARCH_STEP := 16.0
const CHECK_EVERY := 0.5

var site: CampFestivalSite
var _region: Region
var _check := 0.0


func _ready() -> void:
	# Megatron lit: put the fire on him now, not at the next look
	Festivals.changed.connect(_on_festivals_changed)


func _on_festivals_changed() -> void:
	_check = 0.0


func _world() -> Node:
	return get_parent()


func _process(delta: float) -> void:
	var world := _world()
	var region: Region = world.region if world and "region" in world else null
	if region != _region:
		_region = region
		_clear()
		refresh()
		return
	_check -= delta
	if _check <= 0.0:
		_check = CHECK_EVERY
		refresh()


## Puts out (or changes, or takes away) the dressing for the camp here.
func refresh() -> void:
	if _region == null or not is_instance_valid(_region) or not _region.is_inside_tree() or _region.indoors:
		_clear()
		return
	var camp := HighSierraCamps.camp_in(_region.region_id)
	var want := CampFestivalSite.state_for(camp) if camp != "" else ""
	if site and is_instance_valid(site) and site.state == want:
		return
	_clear()
	if want == "":
		return
	var at := spot(_region, camp, want.get_slice(":", 0))
	if at == Vector2.INF:
		return
	site = CampFestivalSite.new()
	_region.entities.add_child(site)
	site.setup(_region, _region.to_local(at), want)


## Where [param festival_id] is set up at [param camp] in [param region]
## (world position, on open ground), or INF.
static func spot(region: Region, camp: String, festival_id: String) -> Vector2:
	var anchor: Array = ANCHORS.get("%s:%s" % [festival_id, camp], ANCHORS.get(festival_id, ["camp", Vector2.ZERO]))
	var marker := region.get_spawn(HighSierraCamps.marker(camp, anchor[0]))
	if marker == null:
		marker = region.get_spawn(HighSierraCamps.marker(camp, "camp"))
	if marker == null:
		return Vector2.INF
	var grid := WalkGrid.of(region)
	var want: Vector2 = marker.global_position + anchor[1]
	var foot: Rect2 = FOOTPRINTS.get(festival_id, Rect2(-48, -16, 96, 64))
	var clear: Array[Rect2] = []
	for keep: String in KEEP_CLEAR:
		var other := region.get_spawn(keep)
		if other:
			clear.append(Rect2(other.global_position - KEEP_CLEAR[keep] / 2.0, KEEP_CLEAR[keep]))
	if KEEP_CLEAR_AT.has(region.region_id):
		var r: Rect2 = KEEP_CLEAR_AT[region.region_id]
		clear.append(Rect2(region.to_global(r.position), r.size))
	var ground := region.find_child("Ground", true, false) as TileMapLayer
	var crowns: Array[Vector2] = []
	if festival_id in OPEN_SKY:
		clear.assign(clear.map(func(r: Rect2) -> Rect2: return r.grow(CLEAR_MARGIN)))
		# trees' crowns, roofs, signs: anything standing drawn up from its
		# foot, the story overlays' too
		for body in region.find_children("*", "StaticBody2D", true, false):
			crowns.append((body as Node2D).global_position)
	var best := _search(grid, ground, want, foot, clear, crowns)
	if best == Vector2.INF and not crowns.is_empty():
		# nowhere under open sky: open ground will do
		best = _search(grid, ground, want, foot, clear, [])
	return best if best != Vector2.INF else grid.nearest_open(want)


## The open spot nearest [param want] with room for [param foot], off the
## [param clear] ground and with no crown from [param crowns] over it, or INF.
static func _search(grid: WalkGrid, ground: TileMapLayer, want: Vector2, foot: Rect2, clear: Array[Rect2], crowns: Array[Vector2]) -> Vector2:
	var best := Vector2.INF
	var best_d := INF
	var steps := int(SEARCH / SEARCH_STEP)
	for gy in range(-steps, steps + 1):
		for gx in range(-steps, steps + 1):
			var at := want + Vector2(gx, gy) * SEARCH_STEP
			var d := at.distance_squared_to(want)
			if d >= best_d or d > SEARCH * SEARCH:
				continue
			var area := Rect2(at + foot.position, foot.size)
			if clear.any(func(r: Rect2) -> bool: return r.intersects(area)):
				continue
			if not crowns.is_empty() and _under_crown(crowns, area):
				continue
			if _room(grid, at, foot, ground):
				best = at
				best_d = d
	return best


## True if a tree or building standing at one of [param crowns] (its feet)
## draws its crown or roof over [param area]: a trunk within CROWN.x of it
## side to side, at
## or up to CROWN.y below its top.
static func _under_crown(crowns: Array[Vector2], area: Rect2) -> bool:
	for at in crowns:
		if at.x > area.position.x - CROWN.x and at.x < area.end.x + CROWN.x \
				and at.y > area.position.y and at.y < area.end.y + CROWN.y:
			return true
	return false


## True if every spot of [param foot] round [param at] is open ground (and,
## given the region's [param ground], dry: a pool you can wade is no place
## for a party, or a bonfire).
static func _room(grid: WalkGrid, at: Vector2, foot: Rect2, ground: TileMapLayer = null) -> bool:
	var y := foot.position.y
	while y <= foot.end.y:
		var x := foot.position.x
		while x <= foot.end.x:
			if not grid.is_open(at + Vector2(x, y)):
				return false
			if ground and Fishing.is_water(ground, at + Vector2(x, y)):
				return false
			x += 8.0
		y += 8.0
	return true


func _clear() -> void:
	if site and is_instance_valid(site):
		site.queue_free()
	site = null
