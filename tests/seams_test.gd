extends Node
## Checks the seams where one outdoor region's road runs off the map edge
## onto the next (see Seam): every walking seam on the Valley floor lines up
## edge to edge, the next region is laid beside this one as the player comes
## near, and walking over the edge carries on into it with no fade, no pause
## and nothing jumping on screen, and back again. Also the woods past the
## maps' edges (SeamBackdrop): trees stand off the maps, only brush and
## treetops reach over an edge and only a little, the woods darken away from
## the maps and turn with the seasons, and the birds keep to the ground.
## Run: godot --headless --path . res://tests/seams_test.tscn
## Exit code is the number of failed checks.

## Every road and trail that walks straight from one Valley floor area into
## the next: region -> its exits that are seams.
const SEAMS := {
	"yosemite_village": ["NorthsideWest", "NorthsideEast", "SouthsideWest", "SouthsideEast"],
	"leidig_meadow": ["ToVillage", "ToElCapitan"],
	"el_capitan_meadow": ["ToLeidigMeadow", "NorthsideDriveWest", "ToElCapBridge", "ToPohonoBridge"],
	"big_oak_flat_junction": ["ToElCapitan"],
	# The west end: El Capitan Bridge and Pohono Bridge over the Merced, and
	# Wawona Road up to Tunnel View.
	"bridalveil_fall": ["ToFourMile", "ToTunnelView", "ToElCapitan", "ToPohonoBridge"],
	"tunnel_view": ["ToBridalveil"],
	"four_mile_trailhead": ["ToVillage", "ToBridalveil"],
	"housekeeping_camp": ["ToVillage", "ToCurry"],
	"curry_village": ["WestRoad", "EastRoad", "HomesteadGate", "ToAhwahnee"],
	"upper_pines": ["ToCurry", "ToHappyIsles"],
	"happy_isles": ["ToUpperPines", "ToTenayaCreek"],
	"tenaya_creek": ["ToHappyIsles", "ToMirrorLake"],
	"mirror_lake": ["ToTenayaCreek", "ToTenayaCanyon", "ToTenayaCanyonSouth"],
	# The Mirror Lake loop's two sides go on up Tenaya Canyon, and past the
	# cairn at the end of its trail a faint path goes on to Crow's Camp.
	"tenaya_canyon": ["ToMirrorLake", "ToMirrorLakeSouth", "ToCrowsCamp"],
	"crows_camp": ["ToTenayaCanyon"],
	"ahwahnee_meadow": ["ToVillage", "ToAhwahnee"],
	"the_ahwahnee": ["ToStonemanBridge", "NorthsideDriveWest"],
	"lamon_homestead": ["ToCurryVillage"],
	# The high country: the Tioga Road along Tenaya Lake into Tuolumne
	# Meadows, the John Muir Trail south to Cathedral Lakes, and the trail
	# north from Soda Springs to Glen Aulin, and Rafferty Creek south to
	# Vogelsang, the John Muir Trail east up Lyell Canyon, and the Tioga Road east.
	"tuolumne_meadows": ["TiogaRoadWest", "JMTSouth", "GlenAulinTrail", "RaffertyCreekTrail", "LyellCanyonTrail", "TiogaRoadEast"],
	"tenaya_lake": ["TiogaRoadEast", "MayLakeRoad"],
	"cathedral_lakes": ["JMTNorth", "JMTSouth"],
	# The John Muir Trail on over Cathedral Pass and down Long Meadow to Sunrise.
	"upper_long_meadow": ["ToCathedralLakes", "ToSunriseCamp"],
	"sunrise_camp": ["JMTNorth", "MercedLakeTrail", "SunriseLakesTrail"],
	# West from Sunrise past the three Sunrise Lakes to the Clouds Rest junction.
	"sunrise_lakes": ["ToCloudsRest", "ToSunriseCamp"],
	"clouds_rest": ["SunriseLakesTrail"],
	# East from Sunrise over the ridge, down Echo Creek and up the Merced.
	"echo_creek": ["ToSunriseCamp", "ToMercedLake", "MercedRiverTrail"],
	# Up the Merced from Little Yosemite Valley past Bunnell Cascade.
	"merced_river": ["ToEchoValley"],
	"glen_aulin": ["ToTuolumne", "ToGrandCanyon", "MayLakeTrail"],
	# South-west from Glen Aulin past McGee Lake and up to May Lake.
	"mcgee_lake": ["ToGlenAulin", "ToMayLake"],
	# West from Glen Aulin down the Grand Canyon of the Tuolumne.
	"grand_canyon_tuolumne": ["ToGlenAulin"],
	"vogelsang": ["ToTuolumne", "MercedLakeTrail"],
	# Down Fletcher Creek from Vogelsang to Merced Lake.
	"fletcher_creek": ["ToVogelsang", "ToMercedLake"],
	"merced_lake": ["FletcherCreekTrail", "MercedRiverTrail"],
	# Up Lyell Canyon to its head, and up the headwall toward Donohue Pass.
	"lyell_canyon": ["ToTuolumne", "ToDonohuePass"],
	"donohue_pass": ["ToLyellCanyon"],
	# East up the Tioga Road beside the Dana Fork to Tioga Pass.
	"tioga_pass": ["TiogaRoadWest"],
	# Up the old Tioga Road from Olmsted Point to May Lake.
	"may_lake": ["MayLakeRoad", "GlenAulinTrail"],
	# Down the old roads from Crane Flat into its sequoia groves.
	"crane_flat": ["OldBigOakFlatRoad", "CoultervilleRoad"],
	"tuolumne_grove": ["ToCraneFlat"],
	"merced_grove": ["ToCraneFlat"],
	# The south rim: Glacier Point walks on west into Union Point (the Four
	# Mile Trail) and Taft Point (the Pohono Trail), and south into
	# Illilouette Gorge (the Panorama Trail) and Bridalveil Creek (the road).
	"glacier_point": ["FourMileTrailWest", "PohonoTrailWest", "PanoramaTrailSouth", "GlacierPointRoad"],
	"union_point": ["FourMileTrailEast"],
	"taft_point": ["PohonoTrailEast"],
	"illilouette": ["PanoramaNorth"],
	"bridalveil_creek": ["GlacierPointRoadNorth", "GlacierPointRoadSouth", "McGurkMeadowTrail"],
	# Glacier Point Road on down to Badger Pass, and the McGurk Meadow trail
	# out to the rim at Dewey Point.
	"badger_pass": ["GlacierPointRoadNorth"],
	"dewey_point": ["McGurkMeadowTrail"],
	# The north rim: the Yosemite Falls Trail tops out into the top of the
	# falls, which walks on west to Eagle Peak and east to North Dome.
	"yosemite_falls_trail": ["ToYosemitePoint"],
	"yosemite_point": ["ToFallsTrail", "ToEaglePeak", "ToNorthDome"],
	"eagle_peak": ["ToYosemitePoint"],
	"north_dome": ["ToYosemitePoint"],
}

var failures := 0


## How far the view lags the drawn player, as of the last frame drawn.
var _lag := Vector2.ZERO
var _camera: Camera2D


## Notes the lag once everything has moved this frame (this runs last).
func _process(_delta: float) -> void:
	if is_instance_valid(_camera):
		_lag = _camera.get_screen_center_position() - _camera.global_position


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	process_priority = 1 << 30
	SaveManager.save_path = "user://seams_test_save.json"
	SaveManager.delete_save()
	# midsummer: the high country's trail and road seams are shut while the
	# Tioga Road is snowed in (Park.SEASONAL), open world or not
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 14
	_check_all_seams()
	_check_backdrop()
	_check_vistas()
	_check_mountain_woods()
	_check_joints()
	_check_overlook_curtain()
	_check_rims()
	Engine.time_scale = 4.0
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame

	await world.go_to_region("yosemite_village", "west_road")
	# Arriving by a fade beside an edge, the camera is already settled there.
	var camera: Camera2D = world.player.get_node("Camera")
	var settled := camera.get_screen_center_position()
	for i in 10:
		await get_tree().process_frame
	check(camera.get_screen_center_position().distance_to(settled) < 2.0,
			"the camera doesn't drift after arriving by the edge (%s -> %s)" % [settled, camera.get_screen_center_position()])
	check(world.seam != null and world.seam.neighbor.region_id == "leidig_meadow", "arriving by the edge lays the next region out at once")
	check(camera.limit_left < 0, "and the camera can look over the edge")
	_check_blend(world, true)
	_check_critters(world)
	await _walk_across(world, "move_left", "leidig_meadow")
	await _walk_across(world, "move_right", "yosemite_village")
	# Off the road: the whole stretch of edge two maps share is open, so you
	# can wander over Leidig Meadow into El Capitan Meadow, well north of
	# Northside Drive, and back over the grass further south.
	await world.go_to_region("leidig_meadow", "arrival")
	for i in 30:
		await get_tree().process_frame
	world.player.global_position = world.region.to_global(Vector2(200, 96))
	await _walk_across(world, "move_left", "el_capitan_meadow")
	var off_road: Seam = world.seam
	check(off_road != null and absf(world.region.to_local(world.player.global_position).y - off_road.point.y) > Seam.CORRIDOR,
			"el_capitan_meadow: crossed well away from the road")
	_check_spans()
	# The high country: on along the Tioga Road from Tuolumne into Tenaya
	# Lake, down the John Muir Trail into Cathedral Lakes, and up the trail
	# from Soda Springs into Glen Aulin, and up Rafferty Creek from the
	# Lodge toward Vogelsang, each with no trip.
	for walk: Array in [["west", "move_left", "tenaya_lake"], ["cathedral_lakes_trail", "move_down", "cathedral_lakes"],
			["glen_aulin_trail", "move_up", "glen_aulin"], ["rafferty_creek_trail", "move_down", "vogelsang"],
			["lyell_canyon_trail", "move_right", "lyell_canyon"]]:
		await world.go_to_region("tuolumne_meadows", walk[0])
		for i in 30:
			await get_tree().process_frame
		await _walk_across(world, walk[1], walk[2])
	# South over Cathedral Pass into Upper Long Meadow, and from the foot of
	# Long Meadow into Sunrise High Sierra Camp.
	await world.go_to_region("cathedral_lakes", "south")
	for i in 30:
		await get_tree().process_frame
	await _walk_across(world, "move_down", "upper_long_meadow")
	await world.go_to_region("upper_long_meadow", "south")
	for i in 30:
		await get_tree().process_frame
	await _walk_across(world, "move_down", "sunrise_camp")
	# West from Vogelsang down into Fletcher Creek, and from the foot of
	# Fletcher Creek down into Merced Lake.
	await world.go_to_region("vogelsang", "merced_lake_trail")
	for i in 30:
		await get_tree().process_frame
	await _walk_across(world, "move_left", "fletcher_creek")
	await world.go_to_region("fletcher_creek", "south")
	for i in 30:
		await get_tree().process_frame
	await _walk_across(world, "move_down", "merced_lake")
	# East from Sunrise into Echo Creek, and from Echo Valley up the river
	# into Merced Lake.
	await world.go_to_region("sunrise_camp", "merced_lake_trail")
	for i in 30:
		await get_tree().process_frame
	await _walk_across(world, "move_right", "echo_creek")
	await world.go_to_region("echo_creek", "east")
	for i in 30:
		await get_tree().process_frame
	await _walk_across(world, "move_right", "merced_lake")
	# Up the Merced past Bunnell Cascade into Echo Valley.
	await world.go_to_region("merced_river", "east")
	for i in 30:
		await get_tree().process_frame
	await _walk_across(world, "move_right", "echo_creek")
	# From the head of Lyell Canyon up the headwall toward Donohue Pass.
	await world.go_to_region("lyell_canyon", "south")
	for i in 30:
		await get_tree().process_frame
	await _walk_across(world, "move_down", "donohue_pass")
	# West from Glen Aulin's glen into the Grand Canyon of the Tuolumne.
	await world.go_to_region("glen_aulin", "grand_canyon_trail")
	for i in 30:
		await get_tree().process_frame
	await _walk_across(world, "move_left", "grand_canyon_tuolumne")
	# South-west from Glen Aulin into McGee Lake, and from McGee Lake over
	# the rise down to May Lake.
	await world.go_to_region("glen_aulin", "may_lake_trail")
	for i in 30:
		await get_tree().process_frame
	await _walk_across(world, "move_down", "mcgee_lake")
	await world.go_to_region("mcgee_lake", "south")
	for i in 30:
		await get_tree().process_frame
	await _walk_across(world, "move_down", "may_lake")
	# North up the May Lake Road from the Tioga Road at Olmsted Point.
	await world.go_to_region("tenaya_lake", "may_lake_road")
	for i in 30:
		await get_tree().process_frame
	await _walk_across(world, "move_up", "may_lake")
	# The north rim: up out of the falls gully onto the rim, and along it
	# west toward Eagle Peak and east toward North Dome.
	for walk: Array in [["yosemite_falls_trail", "north", "move_up", "yosemite_point"],
			["yosemite_point", "west", "move_left", "eagle_peak"], ["yosemite_point", "east", "move_right", "north_dome"]]:
		await world.go_to_region(walk[0], walk[1])
		for i in 30:
			await get_tree().process_frame
		await _walk_across(world, walk[2], walk[3])
	# A north-south seam: from the hotel down over Stoneman Bridge to Curry Village.
	await world.go_to_region("the_ahwahnee", "south_entry")
	# stepping in through a gate there's no fade to settle behind
	for i in 30:
		await get_tree().process_frame
	await _walk_across(world, "move_down", "curry_village")
	_check_blend(world, true)
	var ahwahnee: Region = world.seam.neighbor
	world.seam.close()
	check(Seam._grounds(ahwahnee).all(func(g: Sprite2D) -> bool: return not g.material.get_shader_parameter("seam_on")),
			"closing a seam puts the ground's edge back")
	world.seam.open(world.region)

	# A drive that takes clock time still fades.
	check(Seam.candidates(load("res://scenes/regions/big_oak_flat_junction.tscn").instantiate()).all(
			func(e: RegionExit) -> bool: return e.minutes == 0), "roads that take clock time aren't seams")

	# Doors step straight in and out, with no dark screen.
	for into in [["welcome_center", "door"], ["yosemite_village", "welcome_center_door"]]:
		var faded := false
		world.go_to_region(into[0], into[1])
		for i in 60:
			faded = faded or world.hud.fade.color.a > 0.0
			if world.region.region_id == into[0] and world.player.can_act:
				break
			await get_tree().process_frame
		check(world.region.region_id == into[0] and world.player.can_act and not faded,
				"going through the door into %s steps straight in, with no fade" % into[0])

	world.queue_free()
	await get_tree().process_frame
	SaveManager.delete_save()
	print("%d failure(s)" % failures)
	get_tree().quit(failures)


## Each listed exit meets the next map edge to edge, and the seam back the
## other way lines up with it.
func _check_all_seams() -> void:
	var regions := {}
	for id in SEAMS:
		regions[id] = (load("res://scenes/regions/%s.tscn" % id) as PackedScene).instantiate()
	for id in SEAMS:
		var region: Region = regions[id]
		var found := Seam.candidates(region).map(func(e: RegionExit) -> String: return e.name)
		for exit_name in SEAMS[id]:
			var exit: RegionExit = region.find_child(exit_name, true, false)
			check(exit != null and exit_name in found, "%s: %s is a walking exit on the map edge" % [id, exit_name])
			if exit == null or not regions.has(exit.target_region):
				continue
			var seam := Seam.make(region, exit, regions[exit.target_region])
			check(seam != null, "%s: %s meets %s edge to edge" % [id, exit_name, exit.target_region])
			if seam:
				# the neighbor's edge tucks under this one by the overlap,
				# and the way back lands on the same spot
				check(is_equal_approx(seam._overlap(), Seam.OVERLAP), "%s: %s overlaps by %d px" % [id, exit_name, Seam.OVERLAP])
				var back := seam.reversed(region)
				check(back.offset == -seam.offset and is_equal_approx(back._overlap(), Seam.OVERLAP),
						"%s: %s lines up with the seam back" % [id, exit_name])
	for region: Region in regions.values():
		region.free()


## Glacier Point's far view and Union Point's and Illilouette's, which show
## the same painting: across each seam both slide to one framing, so the sky
## is one picture at the seam line, whichever map the player is on; each
## keeps its own framing away from it; and their falls shimmer in the same
## places.
func _check_vistas() -> void:
	var gp: Region = (load("res://scenes/regions/glacier_point.tscn") as PackedScene).instantiate()
	var gp_mat := Seam.vista_material(gp)
	for pair: Array in [["union_point", "FourMileTrailWest"], ["illilouette", "PanoramaTrailSouth"]]:
		var other: Region = (load("res://scenes/regions/%s.tscn" % pair[0]) as PackedScene).instantiate()
		var other_mat := Seam.vista_material(other)
		check(other_mat.get_shader_parameter("falls") == gp_mat.get_shader_parameter("falls") and other_mat.get_shader_parameter("fall_widths") == gp_mat.get_shader_parameter("fall_widths"),
				"%s's falls shimmer where Glacier Point's do" % pair[0])
		var away: Vector2 = _pan(other_mat, Vector2(1200, 1200))
		var seam := Seam.make(gp, gp.find_child(pair[1], true, false), other)
		seam.link_vistas(gp)
		check(gp_mat.get_shader_parameter("linked") == 1.0 and other_mat.get_shader_parameter("linked") == 1.0, "Glacier Point's view links with %s's" % pair[0])
		# the camera centred on the seam line, in each map's own pixels
		var view := Vector2(960, 540)
		var cam: Vector2 = seam.point - view * 0.5
		var mine := _pan(gp_mat, cam)
		var theirs := _pan(other_mat, cam - seam.offset)
		check(mine.distance_to(theirs) < 1.0, "at the seam with %s both show the same part of the painting (%s / %s)" % [pair[0], mine, theirs])
		# well into the other map it keeps its own framing
		var deep := cam + Vector2(seam.side) * 1200.0
		check(_pan(other_mat, deep - seam.offset).distance_to(_pan(gp_mat, deep)) < 1.0, "past the seam both agree on %s's framing" % pair[0])
		seam.close()
		check(gp_mat.get_shader_parameter("linked") == 0.0 and other_mat.get_shader_parameter("linked") == 0.0, "and unlink when the seam closes")
		check(_pan(other_mat, Vector2(1200, 1200)) == away, "%s unlinked frames its view as before" % pair[0])
		other.free()
	gp.free()


## The painting's pixel at the screen's top-left (vista.gdshader's pan) for a
## camera whose top-left is [param cam] in the overlook's own pixels.
static func _pan(mat: ShaderMaterial, cam: Vector2) -> Vector2:
	var own: Vector2 = mat.get_shader_parameter("offset") + (cam - mat.get_shader_parameter("anchor")) * mat.get_shader_parameter("parallax")
	var linked = mat.get_shader_parameter("linked")
	if linked == null or linked < 0.5:
		return own
	var theirs: Vector2 = mat.get_shader_parameter("other_offset") + (cam - mat.get_shader_parameter("other_anchor")) * mat.get_shader_parameter("other_parallax")
	var d: float = (cam + Vector2(960, 540) * 0.5 - mat.get_shader_parameter("seam_point")).dot(mat.get_shader_parameter("seam_normal"))
	return own.lerp(theirs, smoothstep(-320.0, 320.0, d))


## The woods past each map are its own height's, whichever map the player
## is on: Glacier Point's firs, Tuolumne's lodgepoles, the Valley's cedars.
func _check_mountain_woods() -> void:
	var gp: Array = SeamBackdrop.woods_for(Climate.elevation("glacier_point", "glacier_point"))[0]
	check(gp == SeamBackdrop.TREES_FIR, "the woods past Glacier Point are the fir belt's (%s)" % [gp])
	var tm: Array = SeamBackdrop.woods_for(Climate.elevation("tuolumne_meadows", "tuolumne"))[0]
	check(tm == SeamBackdrop.TREES_HIGH, "past Tuolumne Meadows, lodgepoles and whitebarks (%s)" % [tm])
	var yv: Array = SeamBackdrop.woods_for(Climate.elevation("yosemite_village", "yosemite_valley"))[0]
	check(yv == SeamBackdrop.TREES, "on the Valley floor, the Valley's woods")


## The woods past the maps' edges, with two maps laid side by side as at a
## seam: A, and B to its west, 200 px lower and overlapping it by 64.
## Where two maps side by side end their tops in different cliff paintings
## (Tunnel View's view down the Valley beside El Capitan's wall),
## woods stand over the join instead of one picture cut off against the other.
func _check_joints() -> void:
	var tunnel: Region = (load("res://scenes/regions/tunnel_view.tscn") as PackedScene).instantiate()
	var el_cap: Region = (load("res://scenes/regions/el_capitan_meadow.tscn") as PackedScene).instantiate()
	var meadow: Region = (load("res://scenes/regions/housekeeping_camp.tscn") as PackedScene).instantiate()
	check(SeamBackdrop.painting_depth(tunnel) > 0.0 and SeamBackdrop.painting_depth(el_cap) > 0.0,
			"Tunnel View and El Capitan Meadow have cliff paintings along their tops")
	check(SeamBackdrop.painting_depth(meadow) == 0.0, "Housekeeping Camp has none")
	var west := Rect2(0, 0, 2048, 1600)
	var east := Rect2(2048 - Seam.OVERLAP, 352, 2048, 1152)
	var depths := [SeamBackdrop.painting_depth(tunnel), SeamBackdrop.painting_depth(el_cap)]
	var joints := SeamBackdrop.joints_of([west, east] as Array[Rect2], depths)
	check(joints.size() == 2, "a column of woods on each painted side of the join (%d)" % joints.size())
	for joint in joints:
		check(joint.position.x < 2048 - Seam.OVERLAP / 2.0 + SeamBackdrop.JOINT and joint.end.x > 2048 - Seam.OVERLAP / 2.0 - SeamBackdrop.JOINT,
				"each by the join (%s)" % joint)
	check(SeamBackdrop.joints_of([west, east] as Array[Rect2], [0.0, 0.0]).is_empty(), "and none where neither has a painting")
	check(SeamBackdrop.joints_of([west, Rect2(4000, 0, 100, 100)] as Array[Rect2], depths).is_empty(), "nor between maps not side by side")
	# a rim's drop along a map's foot (Eagle Peak's, clear above the cliff)
	# gets no column: woods hung down a sheer face stood over the rim's
	# walkable ground and the cliff alike
	var eagle: Region = (load("res://scenes/regions/eagle_peak.tscn") as PackedScene).instantiate()
	check(SeamBackdrop.painting_top(eagle) > 1000.0, "Eagle Peak's drop starts well down the map (%d)" % SeamBackdrop.painting_top(eagle))
	check(SeamBackdrop.painting_top(tunnel) == 0.0, "Tunnel View's painting starts at its top")
	var rims := SeamBackdrop.joints_of([west, east] as Array[Rect2], [SeamBackdrop.painting_depth(eagle), SeamBackdrop.painting_depth(eagle)],
			[SeamBackdrop.painting_top(eagle), SeamBackdrop.painting_top(eagle)])
	check(rims.is_empty(), "no woods column between two rims' drops (%d)" % rims.size())
	eagle.free()
	for r: Region in [tunnel, el_cap, meadow]:
		r.free()


## Tunnel View's far view seen from beside it (Bridalveil, to its east and
## 192 px higher, as in the atlas): the camera sees past its top, so the woods
## come down over the drop there instead of the painting hanging cut off
## along a ruled line, the further the more it sees; the painting is told
## where its drop ends, so it never smears its last rows on.
func _check_overlook_curtain() -> void:
	var tunnel: Region = (load("res://scenes/regions/tunnel_view.tscn") as PackedScene).instantiate()
	var drop := SeamBackdrop.drop_of(tunnel)
	check(drop.has_area() and drop.position.y <= 0.0 and drop.end.y > 500.0 and drop.end.y < 700.0,
			"Tunnel View's far view is the top of its map (%s)" % drop)
	SeamBackdrop.fit_vista(tunnel)
	var mat := Seam.vista_material(tunnel)
	check(mat.get_shader_parameter("drop_max") == drop.end, "and its painting knows where the drop ends")
	var art := SeamBackdrop.vista_sprite(tunnel)
	var map := Rect2(0, 0, 2048, 1408)
	var east := Rect2(2048 - Seam.OVERLAP, -192, 2048, 1536)
	var woods := SeamBackdrop.new()
	add_child(woods)
	var maps: Array[Rect2] = [map, east]
	woods.cover(map.merge(east), maps, [], [], false, [], [[map, drop, art.texture, art.position, art.texture.get_size()]], [drop.end.y, 0.0])
	check(woods._curtains.size() == 1, "woods wait to come down over the drop (%d)" % woods._curtains.size())
	if woods._curtains.size() == 1:
		var curtain: Array = woods._curtains[0]
		check(curtain[2] == [1.0, 0.0, 0.0, 0.0], "from its top, the only edge facing the woods (%s)" % [curtain[2]])
		check((curtain[0] as Node2D).material.get_shader_parameter("other_count") == 1
				and (curtain[0] as Node2D).material.get_shader_parameter("other")[0] == Vector4(east.position.x, east.position.y, east.end.x, east.end.y),
				"thinning out over Bridalveil's ground at its east edge")
		check((curtain[4] as Array).size() > 10, "with trees standing on it (%d)" % (curtain[4] as Array).size())
	check(woods._rims.is_empty(), "and no rim along a far view's top")
	# seen only from inside the map, no curtain
	woods.cover(map, [map] as Array[Rect2], [], [], false, [], [[map, drop, art.texture, art.position, art.texture.get_size()]], [drop.end.y])
	check(woods._curtains.is_empty(), "none when the camera never sees past the map")
	woods.queue_free()
	tunnel.free()


## A cliff painting's top that the woods face (the camera sees above it from
## a higher map beside it) gets a ragged rim of forest floor, not a ruled
## line: deeper and shallower by turns.
func _check_rims() -> void:
	var low := Rect2(0, 200, 2048, 1152)
	var high := Rect2(-1984, 0, 2048, 1152)
	var woods := SeamBackdrop.new()
	add_child(woods)
	var maps: Array[Rect2] = [low, high]
	woods.cover(low.merge(high), maps, [], [], false, [], [], [300.0, 300.0])
	var low_rims := woods._rims.filter(func(rim: Array) -> bool: return float(rim[1]) == low.position.y)
	check(low_rims.size() == 1, "a rim along the lower painting's top (%d)" % low_rims.size())
	if low_rims.size() == 1:
		var depths: PackedFloat32Array = low_rims[0][2]
		var lo := 1000.0
		var hi := 0.0
		for d in depths:
			lo = minf(lo, d)
			hi = maxf(hi, d)
		check(lo >= SeamBackdrop.RIM_MIN and hi <= SeamBackdrop.RIM_MAX and hi - lo >= 10.0,
				"ragged, %d to %d px deep" % [lo, hi])
		check(float(low_rims[0][0]) <= 64.0 and float(low_rims[0][0]) + depths.size() * SeamBackdrop.RIM_COLUMN >= 2040.0,
				"along all of it that faces the woods")
	woods.queue_free()


func _check_backdrop() -> void:
	var was_season := GameClock.season
	var was_day := GameClock.day
	GameClock.season = GameClock.Season.SUMMER
	var a := Rect2(0, 0, 2048, 1152)
	var b := Rect2(-1984, 200, 2048, 1152)
	var maps: Array[Rect2] = [a, b]
	var merged := a.merge(b)
	var woods := SeamBackdrop.new()
	add_child(woods)
	var start := Time.get_ticks_usec()
	woods.cover(merged, maps)
	var first := (Time.get_ticks_usec() - start) / 1000.0
	start = Time.get_ticks_usec()
	woods._lay_out()
	print("      the woods laid out in %.1f ms (%.1f ms with their pictures loaded): %d under the maps, %d over them, %d strips of shade" % [
			first, (Time.get_ticks_usec() - start) / 1000.0, woods._under.size(), woods._fringe.size(), woods._shade_rects.size()])
	check(woods._under.size() > 100 and woods._fringe.size() > 20, "woods stand past the maps' edges, and some reach over them")
	# nothing that reaches over a map hides more than its last couple of tiles
	var most := 0.0
	for item: Array in woods._fringe:
		var rect := Rect2(item[1], (item[0] as Texture2D).get_size())
		for map in maps:
			var on_map := rect.intersection(map)
			most = maxf(most, minf(on_map.size.x, on_map.size.y))
	check(most <= SeamBackdrop.TIP_OVER + 2.0, "what stands over a map's edge reaches at most %d px onto it (%d)" % [SeamBackdrop.TIP_OVER, most])
	# a tree's place by where it stands: below a map with only its top over
	# the edge it is drawn over the map, further up the map hides its top,
	# and hard against a map's side there is none
	var crown := Rect2(-40, -212, 80, 220)
	var below := Vector2(1000, a.end.y + 200)
	check(woods._standing(below, Rect2(below + crown.position, crown.size)) == 2, "a treetop just over a map's bottom edge is drawn over the map")
	below.y = a.end.y + 60
	check(woods._standing(below, Rect2(below + crown.position, crown.size)) == 1, "a tree close under a map has its top hidden by the map")
	var beside := Vector2(a.end.x + 4, 600)
	check(woods._standing(beside, Rect2(beside + crown.position, crown.size)) == 0, "no tree stands hard against a map's side, where the edge would slice it")
	beside.x = a.end.x + 30
	check(woods._standing(beside, Rect2(beside + crown.position, crown.size)) == 2, "a crown beside a map hangs over its edge")
	check(not woods._in_woods(Vector2(100, 100)) and woods._in_woods(Vector2(-900, 100)), "trees stand off the maps, in the corner between them")
	# beside A's ground and above B the corner is all woods, never a flat
	# slab of sky (that read as a lake west of Camp 4, above Leidig Meadow)
	check(woods._under.any(func(item: Array) -> bool:
		var at: Vector2 = item[1]
		return at.x < -400.0 and at.y + (item[0] as Texture2D).get_height() < b.position.y), "woods fill the corner above the lower map, not sky")
	# and where B's cliff painting ends in sky, the woods run on down over it
	# to the cliff tops, not leaving a strip of blue that reads as a river
	var sky: Array[Rect2] = [Rect2(-1984, b.position.y, 1200, 80), Rect2(-784, b.position.y, 848, 40)]
	woods.cover(merged, maps, [[], sky])
	check(woods._bands.size() == 2 and is_equal_approx(woods._bands[1].end.x, b.end.x), "the woods cover the painted sky along B's top, on into where A overlaps it")
	check(woods._in_woods(Vector2(-900, b.position.y + 60)) and not woods._in_woods(Vector2(-500, b.position.y + 60)), "trees stand on that sky as far down as it goes")
	check(not woods._on_bands.is_empty(), "and some do")
	woods.cover(merged, maps)
	# the shade and the brush line the edges that face the woods (A's west
	# edge above B, B's top edge west of A), not the stretch the two maps
	# share nor the edges the camera can't look past
	check(woods._faces_woods(a, Vector2i.LEFT, 100.0) and woods._faces_woods(b, Vector2i.UP, -900.0), "the edges facing the corner between the maps face the woods")
	check(not woods._faces_woods(a, Vector2i.LEFT, 600.0), "the stretch of edge the two maps share doesn't")
	check(not woods._faces_woods(a, Vector2i.RIGHT, 600.0) and not woods._faces_woods(a, Vector2i.UP, 1000.0), "nor an edge the camera can't look past")
	var shaded := woods._shade_rects.all(func(item: Array) -> bool:
		var rect: Rect2 = item[0]
		return (a.encloses(rect) or b.encloses(rect)) and minf(rect.size.x, rect.size.y) <= 12.0)
	check(not woods._shade_rects.is_empty() and shaded, "the woods' shade lies a few pixels onto the maps' ground along those edges")
	# darker the deeper in
	check(woods._shade(0.0).get_luminance() > woods._shade(150.0).get_luminance() and woods._shade(150.0).get_luminance() > woods._shade(600.0).get_luminance(),
			"the woods darken away from the maps")
	# the year turns them: snow on the firs while it lies (not by the
	# calendar alone) and a white floor in late winter
	var summer_fir := SeamBackdrop._picture("tree_white_fir", GameClock.Season.SUMMER)
	check(summer_fir != SeamBackdrop._picture("tree_white_fir", GameClock.Season.WINTER, true), "the woods' firs carry snow while it lies")
	check(summer_fir == SeamBackdrop._picture("tree_white_fir", GameClock.Season.WINTER, false), "and stand green in a winter with none yet")
	var summer_floor := woods._floor
	GameClock.season = GameClock.Season.WINTER
	GameClock.day = 26
	check(Seasons.snow_cover() > SeamBackdrop.SNOW_FLOOR, "snow lies late in winter (%.2f)" % Seasons.snow_cover())
	woods._process(0.0)
	for i in 1000:
		if woods._job.is_empty():
			break
		woods._process(0.0)
	check(woods._floor != summer_floor and woods._snowy, "and the woods' floor whitens with it")
	check(woods._under.any(func(item: Array) -> bool: return item[0] == SeamBackdrop._picture("tree_white_fir", GameClock.Season.WINTER, true)), "with the snowy firs standing on it")
	woods.cover(Rect2())
	check(not woods.visible and not woods.is_processing(), "no seam, no woods")
	GameClock.season = GameClock.Season.SUMMER
	_check_backdrop_moves(woods, merged, maps)
	GameClock.season = was_season
	GameClock.day = was_day
	woods.queue_free()


## Hiding the woods (no seam open) keeps them, so the same seam laid again
## (walking off and back) brings them back without working them out again, and
## so are the last few sets of them; walking up to a new seam they're worked
## out a few rows a frame, the last ones standing till then, and come out the
## same as all at once.
func _check_backdrop_moves(woods: SeamBackdrop, merged: Rect2, maps: Array[Rect2]) -> void:
	woods.cover(merged, maps)
	var laid := woods.layouts
	var under := woods._under.duplicate()
	woods.cover(Rect2())
	var start := Time.get_ticks_usec()
	woods.cover(merged, maps)
	var took := (Time.get_ticks_usec() - start) / 1000.0
	check(woods.layouts == laid and woods.visible and woods._under == under,
			"the same seam laid again brings the same woods back (%.2f ms)" % took)
	# a new seam, walking up to it: a few rows a frame
	var other: Array[Rect2] = [maps[0], Rect2(maps[0].end.x - 64, 300, 1600, 900)]
	var other_rect := other[0].merge(other[1])
	woods.cover(other_rect, other)
	var whole := woods._under.duplicate()
	# the ones before are kept a while: walking back they're there at once
	laid = woods.layouts
	woods.cover(merged, maps, [], [], true)
	check(woods.layouts == laid and woods._job.is_empty() and woods._under == under and woods._last == null,
			"the woods laid before those stand again at once, too")
	# laid for the first time (a row a frame, so a fast computer still takes
	# more than one)
	woods._kept.clear()
	woods.layout_budget_usec = 0
	woods.cover(other_rect, other, [], [], true)
	laid = woods.layouts
	while not woods._job.is_empty() and woods._job.under.size() < whole.size() / 2:
		woods._process(0.0)
	check(not woods._job.is_empty() and woods._last.standing and not woods._drawn.standing, "until new ones are done, the last woods stand")
	# turning back before they are: the last ones stand on, and the new ones
	# are gone on with the next time, not begun again
	var half: int = woods._job.under.size()
	woods.cover(merged, maps, [], [], true)
	check(woods._job.is_empty() and woods._under == under and woods._drawn.standing and woods._drawn.ground_on, "turning back halfway, the last woods are still there")
	woods.cover(other_rect, other, [], [], true)
	check(woods.layouts == laid and half > 0 and woods._job.under.size() == half and woods._last.standing, "and the new ones are gone on with the next time (%d of %d trees)" % [half, whole.size()])
	var frames := 0
	var worst := 0.0
	while not woods._job.is_empty() and frames < 1000:
		var t := Time.get_ticks_usec()
		woods._process(0.0)
		worst = maxf(worst, (Time.get_ticks_usec() - t) / 1000.0)
		frames += 1
	check(frames > 1 and woods._under == whole, "walking up to a new seam its woods are worked out over %d frames (slowest %.1f ms), the same as all at once" % [frames, worst])
	check(woods._last == null and woods._drawn.standing and woods._drawn.ground_on, "and then they stand and the last ones are gone")


## The birds and squirrels keep to the ground: none out in the woods or the
## sky past the maps' edges, in the middle of a river or up a cliff.
func _check_critters(world: Node) -> void:
	var critters: Critters = null
	for child in world.get_children():
		if child is Critters:
			critters = child
	if critters == null:
		check(false, "the world has its critters")
		return
	var region: Region = world.region
	var ground := region.get_ground()
	var merged: Rect2 = region.get_bounds().merge(world.seam.neighbor_bounds())
	check(not critters._on_land(region.to_global(merged.position - Vector2(300, 300))), "no bird lands in the woods past the maps' edges")
	var river := Vector2.INF
	var grass := Vector2.INF
	for cell in ground.get_used_cells():
		if ground.get_cell_source_id(cell) != 1:
			continue
		var kind := ground.get_cell_atlas_coords(cell).y
		var at := ground.to_global(ground.map_to_local(cell))
		if kind == 11 and river == Vector2.INF and [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN].all(
				func(d: Vector2i) -> bool: return ground.get_cell_atlas_coords(cell + d).y == 11):
			river = at
		if kind in [0, 1] and grass == Vector2.INF and critters._open(at):
			grass = at
	check(river != Vector2.INF and not critters._open(river), "nor in the middle of the river")
	check(grass != Vector2.INF, "but they do on open grass and forest floor")


## Each seam opens more of its edge than the road's corridor, and where one
## edge meets two regions (the Village's west and east edges, Curry
## Village's east edge) their stretches don't overlap.
func _check_spans() -> void:
	var village: Region = (load("res://scenes/regions/yosemite_village.tscn") as PackedScene).instantiate()
	var spans := {}
	for exit_name in SEAMS["yosemite_village"]:
		var exit: RegionExit = village.find_child(exit_name, true, false)
		var neighbor: Region = (load("res://scenes/regions/%s.tscn" % exit.target_region) as PackedScene).instantiate()
		var seam := Seam.make(village, exit, neighbor)
		spans[exit_name] = seam.span
		# Southside Drive runs off near the map's foot, so there the stretch
		# is the road's corridor, cut by the map's corner.
		var least := 2.0 * Seam.CORRIDOR + 64.0 if exit_name.begins_with("Northside") else village.get_bounds().end.y - seam.point.y + Seam.CORRIDOR
		# On the south side the ValleyAtlas puts the river's north bank
		# (Leidig or Ahwahnee Meadow) right above the road's area, so the
		# road's stretch runs from where that one ends down to the foot.
		var north: String = exit_name.replace("Southside", "Northside")
		if exit_name.begins_with("Southside") and ValleyAtlas.has(exit.target_region) and spans.has(north):
			least = village.get_bounds().end.y - (spans[north] as Vector2).y
		check(seam.span.y - seam.span.x >= least,
				"yosemite_village: %s opens %d px of edge (at least %d)" % [exit_name, seam.span.y - seam.span.x, least])
		neighbor.free()
	check(spans.NorthsideWest.y <= spans.SouthsideWest.x and spans.NorthsideEast.y <= spans.SouthsideEast.x,
			"yosemite_village: the two areas off each side get their own stretch of edge")
	village.free()


## The grounds on both sides of the open seam blend into each other.
func _check_blend(world: Node, on: bool) -> void:
	var grounds := Seam._grounds(world.region) + Seam._grounds(world.seam.neighbor)
	check(grounds.size() >= 2 and grounds.all(func(g: Sprite2D) -> bool: return g.material.get_shader_parameter("seam_on") == on),
			"%s and %s: the grounds blend over the seam" % [world.region.region_id, world.seam.neighbor.region_id])


## Walks [param action] from where the player stands until they're in
## [param into], checking the walk never stops or fades.
func _walk_across(world: Node, action: String, into: String) -> void:
	var from: String = world.region.region_id
	var player: Player = world.player
	var camera: Camera2D = player.get_node("Camera")
	_camera = camera
	for i in 600:
		if world.seam and world.seam.neighbor.region_id == into:
			break
		await get_tree().process_frame
	check(world.seam != null and world.seam.neighbor.region_id == into and world.seam.neighbor.is_inside_tree(),
			"%s: %s is laid beside it near the edge" % [from, into])
	if world.seam == null:
		return
	var shift: Vector2 = -world.seam.offset
	var faded := false
	var stopped := false
	var jump := 0.0
	# The view's move and the share step are measured against the player's
	# own walk over the same frames: on a slow machine a frame holds more
	# physics ticks, so everything goes further in one frame without anything
	# jumping (CI saw the view go 40-59 px, and the share step 0.11, with no
	# change in the view's lag on the player).
	# How far the hand-over moves the player on the map, beyond its own walk
	# over those frames (velocity x ticks).
	var moved := 0.0
	# Most the share can change for the player's walk in the crossing frame
	# (the steepest the blend gets, SEAM_BLEND: 1.5 / blend of a half share
	# per pixel), on top of a little.
	var share_most := 0.1
	var crossed := false
	# How far the view lags the player, and how much that changes from one
	# frame to the next walking along before the seam, and over it.
	var lag := Vector2.INF
	var lag_before := Vector2.INF
	var settled := 0.0
	var lurch := 0.0
	# What changes in the look as the player crosses: the woods past the maps
	# (they move with the maps, and nothing in them changes), and the share
	# of the next area's whole-screen look (half and half at the edge).
	var woods_moved := INF
	var woods_same := false
	var share_step := INF
	Input.action_press(action)
	for i in 900:
		var before: Vector2 = camera.get_screen_center_position()
		var player_before: Vector2 = player.global_position
		var ticks_before := Engine.get_physics_frames()
		var was: String = world.region.region_id
		var woods_at: Vector2 = world.backdrop.position
		var woods: Array = world.backdrop._under.duplicate()
		var share_was: float = world.seam_share()
		await get_tree().process_frame
		faded = faded or world.hud.fade.color.a > 0.0
		stopped = stopped or not player.can_act or GameClock.paused
		if world.region.region_id != was:
			crossed = true
			woods_moved = (world.backdrop.position - (woods_at + shift)).length()
			woods_same = world.backdrop._under == woods
			share_step = absf(world.seam_share() - share_was)
			share_most = 0.07 + 0.75 / world.SEAM_BLEND * (player.global_position - (player_before + shift)).length()
			# The camera hands over as this frame is drawn (after this
			# signal), so look a frame on: two frames' steps, in its new
			# pixels.
			await get_tree().process_frame
			var walk: Vector2 = player.global_position - (player_before + shift)
			var view_move: Vector2 = camera.get_screen_center_position() - (before + shift)
			var ahead := walk.normalized() if walk.length() > 0.5 else Vector2.ZERO
			var along := view_move.dot(ahead)
			# how far the view goes back against the way the player walked,
			# past where the player got to, or off to the side of its line
			# (a view still easing off sideways goes further in a longer
			# frame, so a fifth of the walk is allowed on top there)
			jump = maxf(absf(view_move.cross(ahead)) - 0.2 * walk.length(), maxf(-along, along - walk.length())) if ahead != Vector2.ZERO else view_move.length()
			moved = (walk - player.velocity * get_physics_process_delta_time() * float(Engine.get_physics_frames() - ticks_before)).length()
			# the camera's lag on the player carries over (two frames on)
			lurch = (_lag - lag).length()
			# walk on a little way into the new region
			for j in 20:
				await get_tree().physics_frame
			break
		var now := _lag
		# over two frames, as the lurch is: how many physics ticks a frame
		# gets varies, so one frame's change undersells the walk's own wobble
		if lag_before != Vector2.INF and i > 2:
			settled = maxf(settled, (now - lag_before).length())
		lag_before = lag
		lag = now
	Input.action_release(action)
	check(crossed and world.region.region_id == into, "%s: walking on leads into %s" % [from, into])
	check(not faded, "%s -> %s: no fade" % [from, into])
	check(not stopped, "%s -> %s: the player never stops and the clock runs on" % [from, into])
	check(jump < 24.0, "%s -> %s: the view doesn't jump over the seam (%.1f px beyond the player's own walk)" % [from, into, jump])
	check(moved < 12.0, "%s -> %s: the hand-over doesn't move the player on the map (%.1f px)" % [from, into, moved])
	check(woods_moved < 0.5 and woods_same, "%s -> %s: the woods past the maps move with them and don't change (%.1f px off)" % [from, into, woods_moved])
	check(share_step < share_most, "%s -> %s: the next area's share of the mist and air doesn't jump (%.2f, up to %.2f for the walk)" % [from, into, share_step, share_most])
	check(lurch < 2.0 * settled + 3.0, "%s -> %s: the view glides on without a lurch (its lag on the player changes by %.1f px over the seam, up to %.1f over two frames before)" % [from, into, lurch, settled])
	check(player.get_parent() == world.region.entities and world.region.position == Vector2.ZERO,
			"%s: the player is in its Entities and it sits at the origin" % into)
	check(world.seam != null and world.seam.neighbor.region_id == from and world.seam.neighbor.is_inside_tree(),
			"%s: %s stays laid out behind" % [into, from])
	check(world.region.get_bounds().has_point(world.region.to_local(player.global_position)), "%s: the player stands on its map" % into)
