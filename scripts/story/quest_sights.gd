class_name QuestSights
extends Node
## Things a quest sends you to go and see: stand by a sign or a railing
## while the quest is open and the sight is marked (a QuestLog unlock an
## "unlocked" step waits on), with a line on the HUD saying what you saw.
##
## StoryContent adds one of these to every region that has a sight in it
## (attach). John Salathé's "The Lost Arrow" asks for the spire from
## Yosemite Point; François Matthes's "An Inch a Day" for John Muir's stake
## line on the Maclure Glacier, which wants an ice axe and crampons in your
## gear bag; and his "The Little Ice Age" for a round of three (ROUNDS): the
## kettle ponds in Dana Meadows, Upper Gaylor Lake and Mono Pass, in any
## order. A round's own ability is marked when the last of its sights is.
##
## A sight can also be a night out ("night": true, with "regions" it counts
## in): a night at a backcountry camp or a clean camp of your own there,
## while the quest is open (World.sleep calls night()). John Muir's canyon
## trip and the other summer trips are rounds with a night in them.
##
## The map's pin follows the next sight of a round still to see
## (QuestTarget.ability_region, Tracker._step_spot), and the quest list
## counts them (QuestLog.objective_text).

## Every sight: the unlock it marks, the quest that asks for it, the region
## and the node there to stand by, what the HUD says, and optionally the
## gear you must be carrying ("needs", with "lacking" said once a visit
## when you aren't), the round it's part of, and the seasonal closure that
## shuts the only way to it ("closure": Gaylor Lakes and Ten Lakes are
## reached only from the Tioga Road).
const SIGHTS: Array[Dictionary] = [
	{"event": "saw_lost_arrow", "quest": "salathe_lost_arrow", "region": "yosemite_point", "node": "YosemitePointSign",
		"note": "Below the railing the Lost Arrow stands clear of the wall, a blade of granite with the whole Valley under it. Far down, a notch joins it to the cliff. Tell John Salathé what you saw."},
	{"event": "maclure_line_sighted", "quest": "matthes_inch_a_day", "region": "donohue_pass", "node": "MaclureSign",
		"needs": ["ice_axe", "crampons"],
		"lacking": "The Maclure ice is hard and steep. Sighting John Muir's line wants an ice axe and crampons in your gear bag.",
		"note": "You kick steps out onto the Maclure ice and sight across it. Where John Muir's stakes stood, the cracks in the ice bend downhill in the middle like a drawn bow. Tell François Matthes."},
	{"event": "saw_dana_kettles", "quest": "matthes_little_ice_age", "region": "tioga_pass", "node": "DanaMeadowsSign", "round": "old_ice_round",
		"name": "Dana Meadows",
		"note": "Kettle ponds in the meadow, each one a hollow where a block of the old ice melted. Sedge crowds every shore, and the boulders around them are gray with lichen."},
	{"event": "saw_gaylor_basin", "quest": "matthes_little_ice_age", "region": "gaylor_lakes", "node": "UpperGaylorSign", "round": "old_ice_round",
		"name": "Upper Gaylor Lake",
		"note": "Upper Gaylor Lake fills a bowl the old ice scooped out of the rock. Whitebark pines have had time to root all along its shore."},
	{"event": "saw_mono_pass_ice", "quest": "matthes_little_ice_age", "region": "mono_pass", "node": "MonoPassSign", "round": "old_ice_round",
		"name": "Mono Pass",
		"note": "From Mono Pass the old ice went east, down Bloody Canyon toward Mono Lake. The stones it left up here are rounded and gray with lichen, and old pines are rooted among them."},
	# The Tioga mines (Michael Kochakji).
	{"event": "saw_gaylor_trailhead", "quest": "kochakji_dead_letter", "region": "tioga_pass", "node": "GaylorTrailheadSign", "round": "dana_letter_round",
		"note": "The Gaylor Lakes trailhead, by the Tioga Pass gate. The miners' camp is over the saddle and up the far hill: short, steep, and above 10,000 feet all the way."},
	{"event": "saw_great_sierra_cabin", "closure": "tioga_road", "quest": "kochakji_dead_letter", "region": "gaylor_lakes", "node": "GreatSierraCabin", "round": "dana_letter_round",
		"note": "Stone walls on a bare hill at 10,700 feet, the roof long gone, and fenced shafts behind. Nobody has taken a letter here in a long time."},
	{"event": "saw_wagon_grade", "quest": "kochakji_wagon_road", "region": "tioga_pass", "node": "TiogaRoadSign", "round": "wagon_road_round",
		"note": "Beside the pavement the old grade still shows: a narrow bench cut by hand in 1883, just wide enough for a freight wagon."},
	{"event": "saw_golden_crown", "quest": "kochakji_wagon_road", "region": "mono_pass", "node": "GoldenCrownCabin0", "round": "wagon_road_round",
		"note": "The Golden Crown's cabins: squared whitebark logs gone silver, at 10,600 feet. The rush began on this side of the hill, in 1879, and the road was built for what came of it."},
	{"event": "saw_white_wolf_road", "quest": "kochakji_wagon_road", "region": "white_wolf", "node": "OldTiogaRoadSign", "round": "wagon_road_round",
		"note": "The gravel road toward Harden Lake is the wagon road itself, never straightened or paved. The mine's freight came by here, forty miles short of the mine."},
	{"event": "slept_old_road", "quest": "kochakji_wagon_road", "night": true, "regions": ["may_lake"], "round": "wagon_road_round",
		"note": "You slept at May Lake, where the last unbroken stretch of the old wagon road gives out below the camp."},
	# Down the Grand Canyon of the Tuolumne (John Muir).
	{"event": "saw_waterwheels", "quest": "muir_tuolumne_canyon", "region": "grand_canyon_tuolumne", "node": "WaterwheelFallsSign", "round": "tuolumne_canyon_trip",
		"note": "Waterwheel Falls: the whole river going down a long granite slide. You are well below Glen Aulin now, and the cañon walls have closed in."},
	{"event": "slept_in_canyon", "quest": "muir_tuolumne_canyon", "night": true, "regions": ["grand_canyon_tuolumne", "pate_valley"], "round": "tuolumne_canyon_trip",
		"note": "A night in the Grand Canyon of the Tuolumne: a strip of stars between the walls, and the river loud until morning."},
	{"event": "saw_pate_valley", "quest": "muir_tuolumne_canyon", "region": "pate_valley", "node": "PateValleySign", "round": "tuolumne_canyon_trip",
		"note": "Pate Valley, 4,400 feet: black oaks, dry grass, and heat coming off the walls. This morning's lodgepoles are 3,400 feet above you. The way out climbs the south wall."},
	{"event": "out_at_white_wolf", "quest": "muir_tuolumne_canyon", "region": "white_wolf", "node": "WhiteWolfSign", "round": "tuolumne_canyon_trip",
		"note": "White Wolf, and level ground. Behind you the trail drops out of sight into the cañon you climbed from."},
	{"event": "saw_tuolumne_dammed", "quest": "muir_tuolumne_canyon", "region": "hetch_hetchy", "node": "DamSign",
		"note": "On O'Shaughnessy Dam the river you followed lies still against the concrete. Upstream, the cañon you walked. Downstream, a pipe. Tell John Muir."},
	# The frogs and the trout (Greg, then Joseph Grinnell).
	{"event": "saw_ten_lakes", "closure": "tioga_road", "quest": "greg_high_lakes", "region": "ten_lakes", "node": "TenLakesSign", "round": "high_lakes_round",
		"note": "Ten Lakes. Rings spread on the biggest lake where trout are rising. You walk the shore, and nothing jumps in ahead of you."},
	{"event": "saw_mcgee_lake", "quest": "greg_high_lakes", "region": "mcgee_lake", "node": "McGeeLakeSign", "round": "high_lakes_round",
		"note": "McGee Lake, shallow and warm under its dome. Small trout scatter from the bank. The mud at the edge is quiet."},
	{"event": "saw_sunrise_lakes", "quest": "greg_high_lakes", "region": "sunrise_lakes", "node": "UpperLakeSign", "round": "high_lakes_round",
		"note": "The upper Sunrise Lake. A trout cruises the shallows along the grass. The mudflats are bare: no tadpoles, nothing sunning on the rocks."},
	{"event": "saw_ostrander_lake", "quest": "greg_high_lakes", "region": "ostrander_lake", "node": "OstranderLakeSign", "round": "high_lakes_round",
		"note": "Ostrander Lake in its cirque. Trout dimple the still water under Horse Ridge. The shoreline is silent."},
	{"event": "slept_high_lake", "quest": "greg_high_lakes", "night": true, "regions": ["ten_lakes", "sunrise_lakes", "ostrander_lake"], "round": "high_lakes_round",
		"note": "A night by a high lake. Fish rose until dark. You listened for frogs and heard none."},
	{"event": "saw_frog_tarn", "quest": "grinnell_silent_shore", "region": "sunrise_lakes", "node": "wild_mountain_tarn",
		"note": "The tarn's edge is alive. Yellow-legged frogs slide off the rocks ahead of you, a dozen and more, and fat tadpoles of several sizes hang in the shallows. There are no fish. Tell Joseph Grinnell."},
	# Through the Scope (Warren Harding, 5.12a rung).
	{"event": "el_cap_line_sighted", "quest": "harding_scope_check", "region": "el_capitan_meadow", "node": "ElCapitanSign",
		"note": "From the meadow sign the Nose splits El Capitan straight up the prow, three thousand feet of granite catching the low sun. Tell Warren Harding."},
	# The Other Side of the Rim (Dick Leonard, 5.9 rung: North Dome & Eagle Peak).
	{"event": "saw_north_dome", "quest": "leonard_north_rim", "region": "north_dome", "node": "NorthDomeSign", "round": "north_rim_round",
		"name": "North Dome",
		"note": "From North Dome the whole face of Half Dome sits straight across Tenaya Canyon, and every crack on the rim reads like a drawn map."},
	{"event": "saw_eagle_peak", "quest": "leonard_north_rim", "region": "eagle_peak", "node": "EaglePeakSign", "round": "north_rim_round",
		"name": "Eagle Peak",
		"note": "From Eagle Peak the Valley drops clear away behind El Capitan's east shoulder, with wind pushing up off the granite."},
	{"event": "saw_indian_rock", "quest": "leonard_north_rim", "region": "north_dome", "node": "IndianRockSign", "round": "north_rim_round",
		"name": "Indian Rock",
		"note": "Indian Rock spans the ridge in a clean granite arch above the creek, with the high country rising pale behind it."},
	# The Granite Mirror (François Matthes: Tenaya Canyon & Tenaya Lake).
	{"event": "saw_tenaya_canyon_bridges", "quest": "matthes_tenaya_polish", "region": "tenaya_canyon", "node": "TenayaCreekBridgesSign", "round": "tenaya_polish_round",
		"name": "Tenaya Canyon",
		"note": "Up Tenaya Canyon the granite walls are grooved straight down-canyon where the Tenaya glacier ground toward the Valley."},
	{"event": "saw_tenaya_exfoliation", "closure": "tioga_road", "quest": "matthes_tenaya_polish", "region": "tenaya_lake", "node": "ExfoliationSign", "round": "tenaya_polish_round",
		"name": "Tenaya Lake sheets",
		"note": "Above Tenaya Lake the granite peels back in broad flat sheets, polished smooth where the ice rode over the domes."},
	{"event": "saw_tenaya_erratics", "closure": "tioga_road", "quest": "matthes_tenaya_polish", "region": "tenaya_lake", "node": "ErraticsSign", "round": "tenaya_polish_round",
		"name": "Tenaya erratics",
		"note": "Foreign boulders perch square on bare granite slabs above the lake, set down cleanly when the ice finally retreated."},
	# What the Melt Brings (François Matthes, the spring after the snow course).
	{"event": "melt_happy_isles", "quest": "matthes_snowmelt", "region": "happy_isles", "node": "HappyIslesSign", "round": "melt_round",
		"name": "Happy Isles",
		"note": "At Happy Isles the Merced comes down brown and loud, carrying sticks, and the spray wets the sign."},
	{"event": "melt_mirror_lake", "quest": "matthes_snowmelt", "region": "mirror_lake", "node": "MirrorLakeSign", "round": "melt_round",
		"name": "Mirror Lake",
		"note": "Mirror Lake is full to the grass, and Half Dome sits in it upside down."},
	{"event": "melt_el_capitan", "quest": "matthes_snowmelt", "region": "el_capitan_meadow", "node": "MercedSign", "round": "melt_round",
		"name": "El Capitan Meadow",
		"note": "By El Capitan Meadow the river is over its low bank and into the sedge, cold enough to ache."},
	# The Long Glide to Ostrander (Marit Solberg).
	{"event": "saw_ostrander_hut", "quest": "solberg_ostrander_tour", "region": "ostrander_lake", "node": "OstranderHut",
		"note": "The Ostrander Ski Hut, squared stone under a steep roof, with the lake a white flat below Horse Ridge. Tell Marit Solberg."},
	# The Volunteer's First Walk (Galen Clark).
	{"event": "walk_mist_trail", "quest": "clark_first_walk", "region": "happy_isles", "node": "MistTrailSign", "round": "first_walk_round",
		"name": "Mist Trail",
		"note": "Your volunteer tries the bottom step with one boot, then the other. It doesn't rock. You don't say who set it."},
	{"event": "walk_cooks_meadow", "quest": "clark_first_walk", "region": "yosemite_village", "node": "CooksMeadowSign", "round": "first_walk_round",
		"name": "Cook's Meadow",
		"note": "You show them where the old shortcut ran. They can't find it, which is the point."},
	{"event": "walk_homestead", "quest": "clark_first_walk", "region": "lamon_homestead", "node": "LamonHomesteadSign", "round": "first_walk_round",
		"name": "the homestead",
		"note": "At the homestead you tell them about Lamon's orchard, and that somebody has to keep grafting it."},
]
## A round of sights seen in any order: its ability, and what the HUD adds
## when the last one is seen.
const ROUNDS := {
	"old_ice_round": "That's all three. Tell François Matthes what has grown on the old ice's work.",
	"dana_letter_round": "Nobody's home at Dana. Tell Michael Kochakji.",
	"wagon_road_round": "That's the whole road, pass to White Wolf. Tell Michael Kochakji.",
	"tuolumne_canyon_trip": "You've walked the Grand Canyon of the Tuolumne. Tell John Muir.",
	"high_lakes_round": "That's all four lakes and a night out. Tell Greg what was rising.",
	"north_rim_round": "That's all three rim points. Tell Dick Leonard what you saw.",
	"tenaya_polish_round": "That's the canyon and the lake. Tell François Matthes how the polish reads.",
	"melt_round": "That's all three waters. Tell François Matthes what the melt is doing.",
	"first_walk_round": "That's the walk. Tell Galen Clark how your volunteer did.",
}
## How near the node you stand for the sight to count, in pixels.
const REACH := 112.0

var region: Region
var _wait := 0.0
## Sights whose "lacking" line has been said this visit.
var _told: Dictionary = {}


## The sights you stand at in [param region_id] (not its nights out).
static func in_region(region_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for sight: Dictionary in SIGHTS:
		if not sight.get("night", false) and sight.region == region_id:
			out.append(sight)
	return out


## A night out in [param region_id] (a backcountry camp, or a clean camp of
## your own): marks every open quest's night that counts there, and returns
## what the morning adds ("" if nothing did, else a line starting with a
## space).
static func night(region_id: String) -> String:
	var said := ""
	for sight: Dictionary in SIGHTS:
		if not sight.get("night", false) or not region_id in sight.get("regions", []):
			continue
		if not QuestLog.active.has(sight.quest) or QuestLog.is_unlocked(sight.event):
			continue
		var round_id := str(sight.get("round", ""))
		var last := round_id != "" and round_seen(round_id) == round_sights(round_id).size() - 1
		QuestLog.mark_event(sight.event)
		said += " " + str(sight.note)
		if last:
			QuestLog.mark_event(round_id)
			said += " " + str(ROUNDS[round_id])
	return said


## Where the map should point for [param sight]: its region, or for a night
## out the first region it counts in.
static func region_of(sight: Dictionary) -> String:
	if sight.get("night", false):
		return str(sight.get("regions", [""])[0])
	return str(sight.get("region", ""))


## Adds a watcher to [param region] if anything in it is a sight.
static func attach(region: Region) -> void:
	if in_region(region.region_id).is_empty() or region.has_node("QuestSights"):
		return
	var sights := QuestSights.new()
	sights.name = "QuestSights"
	sights.region = region
	region.add_child(sights)


## The sights of the round [param ability] names (none if it isn't one).
static func round_sights(ability: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for sight: Dictionary in SIGHTS:
		if str(sight.get("round", "")) == ability:
			out.append(sight)
	return out


## How many of a round's sights you've seen.
static func round_seen(ability: String) -> int:
	var seen := 0
	for sight: Dictionary in round_sights(ability):
		if QuestLog.is_unlocked(sight.event):
			seen += 1
	return seen


## The next sight of a round not yet seen, {} when they all are (or
## [param ability] isn't a round).
## One you can get to comes before one shut in by snow ("closure").
static func next_in_round(ability: String) -> Dictionary:
	var shut := {}
	for sight: Dictionary in round_sights(ability):
		if QuestLog.is_unlocked(sight.event):
			continue
		if snowed_in(sight):
			if shut.is_empty():
				shut = sight
			continue
		return sight
	return shut


## Whether [param sight] can't be reached today: its area is only got to
## from a road that's shut for the season ("closure", a Park.SEASONAL id).
static func snowed_in(sight: Dictionary) -> bool:
	return sight.has("closure") and not SkiTouring.way_open(str(sight.closure))


## Whether the step waiting on [param ability] has nowhere to send you
## today: its sight, or every sight left of its round, is snowed in. The
## map then points at whoever gave the quest, who says when to come back.
static func waits_on_snow(ability: String) -> bool:
	var left: Array[Dictionary] = []
	for sight: Dictionary in SIGHTS:
		if (str(sight.get("round", "")) == ability or sight.event == ability) and not QuestLog.is_unlocked(sight.event):
			left.append(sight)
	return not left.is_empty() and left.all(snowed_in)


## " (1 of 3)" for a round's step in the quest list, "" for anything else.
static func progress_text(ability: String) -> String:
	var sights := round_sights(ability)
	if sights.is_empty():
		return ""
	return " (%d of %d)" % [round_seen(ability), sights.size()]


## Marks [param sight] seen, as standing by it does: true the first time.
## The last sight of a round marks the round too.
static func see(sight: Dictionary) -> bool:
	var note: String = sight.note
	var round_id := str(sight.get("round", ""))
	var last := round_id != "" and round_seen(round_id) == round_sights(round_id).size() - 1 and not QuestLog.is_unlocked(sight.event)
	if last:
		note += " " + str(ROUNDS[round_id])
	if not QuestLog.mark_event(sight.event, note):
		return false
	if last:
		QuestLog.mark_event(round_id)
	return true


## Whether you carry everything [param sight] asks for.
static func equipped(sight: Dictionary) -> bool:
	for id: String in sight.get("needs", []):
		if Gear.carried(id) <= 0:
			return false
	return true


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.4
	if region == null:
		return
	var world := get_tree().get_first_node_in_group("world")
	if world == null or world.get("player") == null:
		return
	for sight: Dictionary in in_region(region.region_id):
		if not QuestLog.active.has(sight.quest) or QuestLog.is_unlocked(sight.event):
			continue
		var node := region.find_child(str(sight.node), true, false) as Node2D
		if node == null or (world.player.global_position - node.global_position).length() > REACH:
			_told.erase(sight.event)
			continue
		if not equipped(sight):
			if not _told.has(sight.event):
				_told[sight.event] = true
				get_tree().call_group("hud", "show_message", str(sight.lacking))
			continue
		see(sight)
