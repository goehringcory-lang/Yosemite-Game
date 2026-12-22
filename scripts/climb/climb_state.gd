class_name ClimbState
extends RefCounted
## The rules of the climbing minigame, with no drawing or input, so tests can
## play a climb directly.
##
## A pitch is a grid of holds [member COLUMNS] wide. Row 0 is the belay ledge
## at the bottom, and the last row is the ledge at the top. Each move goes up
## one row: straight up, up-left, or up-right, onto a hold. Moves cost stamina.
## Some holds are cracks, where you can place a cam. On bolted pitches there
## are bolts beside the line instead, and old pitons on some cam routes, and
## you clip each with a quickdraw. If stamina runs out you fall to your last
## piece (or the belay). A short fall only costs time; a long one ends the
## climb, and you lower off safely.
##
## The kit helps too: climbing shoes make every move a little cheaper, a chalk
## bag lets you chalk up once a pitch for a couple of easier moves, a belay
## device makes your partner's catches soft and the belay restful, aiders let
## you pull through a hard move on a wall, ascenders let you jug fixed ropes,
## and on snow an ice axe stops a slide.
##
## Each pitch comes from ClimbProfiles: its style (slab, crack, chimney, roof,
## dike, knobs, snow, ice), where its crux points and rests and fixed pieces
## are. A crux asks for a short skill check when the screen sets [member
## interactive]; otherwise (tests, bots) it resolves as an average move. Miss
## the check and you're pumped: you eat something from the pack before you can
## try the move again, and with nothing to eat you come off. Harder pitches
## have more crux points and a faster meter. Some cruxes are longer games of
## their own (a swing, a layback; see [method make_check]), and on the screen
## an aid move means nailing a pin and a big wall's belays mean hauling the
## bag: those wait in [member pending] the same way.
##
## Holds have a grip: a jug, an edge or a crimp. Crimps (and cruxes) pump your
## forearms, and every couple of points of [member pump] adds to what each
## move costs and narrows the crux meter. A jug lets your arms recover a
## little, shaking out on one (or reaching a stance) recovers a lot, and
## placing gear is cheap from a jug and strenuous from a crimp. So the line
## matters: string the crimps together and you'll be paying double by the
## crux; break them up with jugs and place your gear from good holds.
##
## The rack (ClimbRack): every crack hold has a width, from thin fingers to
## offwidth, and each cam or nut on your rack fits one or two. On the screen
## placing a piece is a skill check of its own (PlaceCheck): pick the size,
## then seat it while your grip lasts. It goes in "solid", "good", "over"
## (over-cammed: it holds, but takes cleaning) or "marginal" (tipped out, a
## piece a size off seated badly, or a slung horn). A marginal piece holds a
## short fall but rips out of a longer one, and the piece below catches you,
## further down. Clipping a bolt off a crimp, or pumped, is a quick check too
## (ClipCheck). With the right size from a jug or a stance the piece just
## goes in, so long walls don't drag. Tests and bots place every piece
## "good", as before. Some cracks hold booty, a stuck piece somebody left:
## work it free (BootyCheck) and it's yours to keep.

enum Status { CLIMBING, TOPPED_OUT, RETREATED }

const COLUMNS := 5
const MAX_STAMINA := 100
## Stamina regained resting at each belay ledge.
const BELAY_REST := 10
## ...and a belay device makes the hanging belay much more restful.
const DEVICE_REST := 6
## Stamina you have back after hanging on the rope following a fall.
const AFTER_FALL_STAMINA := 30
## ...or after a soft catch from a belay device.
const DEVICE_CATCH := 10
## Falling from this many moves above your protection (or more) ends the climb.
const DANGEROUS_RUNOUT := 4
## After this many falls on one pitch, your arms are done and you lower off.
const MAX_FALLS_PER_PITCH := 3
## A night on the wall needs a meal worth at least this much energy.
const BIVY_MEAL_ENERGY := 30
## Stamina a night in a portaledge gives (a ledge gives a full night too).
const COLD_NIGHT_STAMINA := 70
## A night on the wall ends at 6:30 the next morning, whenever it began.
const WAKE_MINUTES := 6 * 60 + 30
## In-game minutes each action takes.
const MINUTES_PER_MOVE := 6
const MINUTES_PER_CAM := 2
const MINUTES_PER_FALL := 20
const MINUTES_TO_EAT := 5
const MINUTES_PER_CLIP := 2
const MINUTES_TO_CHALK := 2
const MINUTES_PER_AID := 12
const MINUTES_PER_JUG := 8
const MINUTES_PER_HAUL := 10
## On bolted routes: the first bolt is this many moves up, then one every
## BOLT_SPACING moves below the top ledge.
const BOLT_FIRST := 2
const BOLT_SPACING := 2
## Climbing shoes take this much off every move.
const SHOE_BONUS := 1
## Chalking up takes this much off each of the next CHALK_MOVES moves.
const CHALK_BONUS := 3
const CHALK_MOVES := 2
## A good stance (a rest hold) gives this much stamina back.
const REST_STANCE := 6
## Pump: what moving onto each grip does to your forearms (see [member pump]).
const PUMP_MAX := 6
const PUMP_JUG := -1
const PUMP_EDGE := 1
const PUMP_CRIMP := 3
## Pitches this grade or under are gentle on the arms (see [method pump_change]).
const EASY_GRADE := 2
## A crux hold pumps you this much on top of its grip.
const PUMP_CRUX := 1
## The screen warns you when pump reaches this.
const PUMP_WARN := 3
## Every this many points of pump add 1 to each move.
const PUMP_PER_COST := 1
## Each point of pump takes this much off the crux meter's green.
const PUMP_WINDOW := 0.02
## Shaking out on a jug or a stance takes this much pump off, once a hold.
const SHAKE_PUMP := 5
const MINUTES_TO_SHAKE := 3
## Stamina it takes to place a cam or clip a draw, by the hold you're on.
const PROTECT_COST := {"jug": 1, "edge": 2, "crimp": 5}
## Reaching and grabbing (the screen's ClimbReach, see [method move]).
const PRECISE_SAVING := 1
const SLOPPY_COST := 1
const SLOPPY_PUMP := 1
const JAM_REST := 1
## Pitch styles where a crack hold is a hand jam, and where edges are slopers.
const JAM_STYLES := ["crack", "flake", "chimney", "roof"]
const SLOPER_STYLES := ["slab", "dike"]
## Seconds your grip gives you to place a piece (PlaceCheck) or clip from a
## bad hold (ClipCheck), by the hold you hang on, less GRIP_PER_PUMP for each
## point of pump; never under GRIP_MIN. A stance gives GRIP_REST.
const GRIP_SECONDS := {"jug": 6.0, "edge": 4.5, "crimp": 3.0, "step": 6.0}
const GRIP_REST := 8.0
const GRIP_PER_PUMP := 0.3
const GRIP_WET := 0.5
const GRIP_MIN := 1.5
## A marginal piece holds a fall from this many moves above it, and rips out
## of anything longer.
const MARGINAL_HOLDS := 1
## Minutes your second spends cleaning each over-cammed piece.
const STUCK_MINUTES := 4
## Fumbling a clip costs this much stamina.
const CLIP_FUMBLE := 2
## Working booty loose takes these minutes, whether it comes or not.
const BOOTY_MINUTES := 3
## After this many solid placements on a pitch, the right size goes straight
## in from an edge too (you've found your rhythm).
const QUICK_AFTER_SOLID := 3
## How often each grip comes up, by pitch style: [jug, edge] (the rest are
## crimps). The guaranteed line is drawn from the same mix.
const GRIPS := {
	"slab": [0.15, 0.5],
	"crack": [0.25, 0.45],
	"flake": [0.3, 0.45],
	"chimney": [0.3, 0.55],
	"roof": [0.15, 0.4],
	"knobs": [0.45, 0.35],
	"dike": [0.25, 0.45],
}
## Each step up the grades adds this much to what a hold costs.
const COST_PER_GRADE := 1.0
## A crux point that isn't the pitch's named crux adds this much to its holds.
const CRUX_POINT_COST := 2
## Missing a crux costs this much stamina, plus PUMP_PER_GRADE a grade.
const PUMP_BASE := 3
const PUMP_PER_GRADE := 2
## The crux meter's marker crosses the bar this many times a second, plus a
## little for the pitch's grade and for the hardest grade on the route.
const CRUX_SPEED := 0.85
const CRUX_SPEED_PER_GRADE := 0.12
const CRUX_SPEED_PER_ROUTE_GRADE := 0.06
## ...but never so fast that it crosses the green in less than this.
const CRUX_MIN_GREEN_SECONDS := 0.1
## The widest the Timing assist (Settings) makes the green, so it stays on the bar.
const ASSIST_MAX_WINDOW := 0.6
## Each miss on a crux makes the next try a little easier: a wider green and
## a slower marker, up to CRUX_MERCY_TRIES misses.
const CRUX_MERCY_WINDOW := 0.03
const CRUX_MERCY_SLOWDOWN := 0.9
const CRUX_MERCY_TRIES := 4
## Seconds for a rhythm or a mash crux on the easiest pitch, less a grade.
const CRUX_RHYTHM_SECONDS := 5.6
const CRUX_MASH_SECONDS := 4.6
const CRUX_SECONDS_PER_GRADE := 0.2
## Seconds for a swing or a layback crux (SwingCheck, LaybackCheck) on the
## easiest pitch, less CRUX_SECONDS_PER_GRADE a grade.
const CRUX_SWING_SECONDS := 11.0
const CRUX_LAYBACK_SECONDS := 9.0
## Aiding a hard move, and jugging a fixed rope, cost this much stamina.
const AID_STAMINA := 3
const JUG_STAMINA := 3
## Nailing a pin for an aid move on the screen (NailCheck): seconds to do it,
## the green's width (less a little a grade), and the minutes the move takes
## with the pin dead on and over-driven (a fight to clean). A pin that pops
## costs stamina and minutes, but you're still on your last piece.
const NAIL_SECONDS := 9.0
const NAIL_WINDOW := 0.24
const NAIL_WINDOW_PER_GRADE := 0.01
const MINUTES_PER_AID_PERFECT := 8
const MINUTES_PER_AID_OVER := 16
const POP_STAMINA := 3
const MINUTES_PER_POP := 6
## Hauling the bag on the screen (HaulCheck): minutes for a clean haul and a
## sloppy one (a fair one is MINUTES_PER_HAUL), and what a sloppy one takes
## out of you. Pitches this hard have a second snag.
const MINUTES_PER_HAUL_CLEAN := 6
const MINUTES_PER_HAUL_SLOPPY := 15
const SLOPPY_HAUL_STAMINA := 4
const HAUL_SECOND_SNAG := 5
## The checks a ClimbCheck plays (see make_check), rather than the screen's
## own meters.
const CHECK_KINDS := ["swing", "nail", "haul", "layback", "place", "clip", "booty", "save", "throw"]
## A throw (ThrowCheck): a leap past a row of holds. It costs what the hold
## you land on costs and this much more, and a point of pump; miss it and you
## lose THROW_MISS and your feet. The green is the crux meter's, a bit narrower.
const THROW_ROWS := 2
const THROW_COST := 2
const THROW_PUMP := 1
const THROW_MISS := 4
const THROW_WINDOW := 0.05
## Hanging on by one hand (SaveCheck): what you have left after a catch, and
## the most pump you're left with.
const SAVE_STAMINA := 16
const SAVE_PUMP := 4
## Climbing a chimney: alternate sides, or lose the rhythm.
const CHIMNEY_BONUS := 1
const CHIMNEY_PENALTY := 2
## Weather and snow: wet rock and slush make every move cost more.
const STORM_PENALTY := 1
const STORM_HOUR := 14.5
const SLUSH_HOUR := 12.0
## Wall weather (see WallWeather and [member conditions]). Wet rock narrows
## the crux meter's green and makes friction cost more; wind narrows the green
## on the upper pitches of long routes; the midday sun on a hot face costs a
## little more each move; an hour after a high-country storm builds, lightning
## sends you down.
const WET_WINDOW := 0.04
const WET_FRICTION := 1
const FRICTION_STYLES := ["slab", "dike", "knobs"]
const WIND_WINDOW := 0.03
## Wind blows from this pitch (counting from 0) on routes this long.
const WIND_FROM_PITCH := 2
const WIND_MIN_PITCHES := 4
const HEAT_PENALTY := 1
const HEAT_FROM := 12.0
const HEAT_TO := 16.0
const LIGHTNING_AFTER := 1.0
## The route card tells you to start high-country routes before this hour.
const ALPINE_START_BEFORE := 10
## For the route card's late-start warning: extra minutes a pitch takes beyond
## its moves (the belay, a clip or two, and a fall now and then), and more
## for each grade (shaking out, and the falls a hard pitch brings).
const ESTIMATE_PER_PITCH := 20
const ESTIMATE_PER_GRADE := 6
## A Keen meal (see Cooking) widens the crux meter's green this much.
const KEEN_WINDOW := 0.06
## Boulder problems: tries in a session before your fingertips are done.
const BOULDER_TRIES := 5
## Each fall onto the pad leaves you this much short of full stamina for the
## next try, and more for one off the top moves (a high, hard landing).
const BOULDER_FATIGUE := 8
const BOULDER_HIGH_FALL := 6
## Minutes on the pad between tries: brush the holds, chalk, breathe.
const MINUTES_BETWEEN_TRIES := 6

var route: RouteData
var status := Status.CLIMBING
var pitch := 0
var row := 0
var col := COLUMNS / 2
var stamina := MAX_STAMINA
## How pumped your forearms are, 0 to [constant PUMP_MAX]. Cleared at a belay,
## a stance and after a fall; shaking out on a jug takes most of it off.
var pump := 0
var cams_per_pitch := 0
var cams_left := 0
var quickdraws_per_pitch := 0
var quickdraws_left := 0
## Row of the highest piece placed this pitch (the belay ledge counts as row 0).
var protection_row := 0
## Cells with a placed cam this pitch, for drawing.
var placed_cams: Array[Vector2i] = []
## Bolts clipped this pitch (their cells).
var clipped_bolts: Array[Vector2i] = []
## Every piece the rope runs through this pitch, lowest first:
## {"cell": Vector2i, "kind": "cam" or "draw", "hw": "cam", "nut", "sling",
## "bolt" or "pin"}, and for a placed piece its "quality" ("solid", "good",
## "over", "marginal"), "color" and "key" (ClimbRack.key).
var protection: Array[Dictionary] = []
## The cams and nuts you carry (ClimbRack pieces), and how many of each are
## still on your harness this pitch: ClimbRack.key -> count.
var rack: Array[Dictionary] = []
var rack_left: Dictionary = {}
## Pieces placed this climb, how many went in solid, and how many ripped.
var placements := 0
var solid_placements := 0
var rips := 0
var solid_this_pitch := 0
## Booty left on this route that hasn't been found (WallBooty sets it):
## {"pitch", "row", "id", "name", "text"...}. Taken ones go to booty_taken.
var booty: Array[Dictionary] = []
var booty_taken: Array[Dictionary] = []
## Row -> column of the bolt (or old piton) on that row.
var bolts: Dictionary = {}
## Row -> "bolt" or "pin", for the fixed pieces in [member bolts].
var bolt_kinds: Dictionary = {}
## What meals cooked in the pot are doing for you: effect ("steady", "keen",
## "warming", "nimble") -> moves left. See Cooking.EFFECTS.
var boosts: Dictionary = {}
var has_shoes := false
var has_chalk := false
var has_device := false
var has_aiders := false
var has_ascenders := false
var has_haul_bag := false
var has_portaledge := false
var has_axe := false
var has_crampons := false
## The Mountain Shop's down puffy (quest "shop_puffy"): it keeps you warm
## through a cold bivy and an afternoon of slush, like a Warming meal does.
## It does nothing for a storm's wet and wind.
var has_puffy := false
## You wear the Golden Slippers (Wardrobe perk "smear"): friction moves cost 1 less.
var smearing := false
## Moves left that get the chalk bonus.
var chalk_moves := 0
var chalked_this_pitch := false
var falls := 0
var falls_this_pitch := 0
var nights_spent := 0
var minutes := 0
## Hard moves pulled through on aiders, and fixed-rope moves jugged.
var aid_moves := 0
var jug_moves := 0
## Crux moves done well, and missed.
var perfect_cruxes := 0
var slipped_cruxes := 0
## How each move was grabbed on the screen (see ClimbReach): "perfect" moves
## cost a point less, "sloppy" ones a point more and a point of pump. Bots and
## tests grab every hold "good", so their numbers are the same as before.
var precise_moves := 0
var sloppy_moves := 0
var free_moves := 0
## Leaps thrown and stuck, and slips caught at the last moment.
var throws := 0
var stuck_throws := 0
var saves := 0
## The hand that made the last move: "left", "right", or "" at a belay, after
## a match (straight up) or a fall. Reaching with the same hand twice is a bump.
var last_hand := ""
## Added to the crux meter's green by a flow of clean moves on the screen.
var flow_window := 0.0
## What just happened, for the UI.
var message := ""
## Row -> {column -> hold} for the current pitch. A hold has "cost" and
## "crack", and sometimes "crux", "rest", "fixed", "hard", "dike", "kind".
var holds: Dictionary = {}
## Row -> column of the pitch's guaranteed line, the way the guidebook's topo
## draws it (the screen chalks it and sketches it when you read the pitch).
## Empty on a boulder problem.
var line: Dictionary = {}
## The current pitch's spec (see ClimbProfiles).
var spec: Dictionary = {}
## The screen sets this to get a skill check at the crux; without it a crux
## resolves as an average move.
var interactive := false
## The screen sets this for the live side of a climb: a last chance to hang on
## when you slip ([method peel]) and throws. Tests and bots climb without.
var live := false
## A crux waiting on the player: {"kind", "name", "window", "row", "cell",
## "index", "count", "tries", "pumped"}. "pumped" is set after a miss, until
## you eat.
var pending: Dictionary = {}
## The in-game hour the climb started, for weather and snow.
var start_minutes := 8 * 60
## The day's weather on the wall (see WallWeather). Tests and bots climb in
## [constant WallWeather.CALM]; the screen sets today's.
var conditions: Dictionary = WallWeather.CALM.duplicate()
## Things that happened since the screen last looked: {"type": String, ...}.
var events: Array[Dictionary] = []
var top_row := 8
var last_dx := 0

var _rng := RandomNumberGenerator.new()
## Crack widths roll on their own, so a seed's wall is the same as it was.
var _width_rng := RandomNumberGenerator.new()
## The guaranteed line of this pitch: row -> column.
var _path: Dictionary = {}
## The ClimbCheck the pending check is played by (make_check), for its choice.
var _check: ClimbCheck
var _clean_note := ""
## The row you last failed to work booty free on (protect places gear there next).
var _booty_tried_row := -1
var _rested_rows := {}
var _shaken_rows := {}
## 1 once [method route_has_fixed_pieces] has found some, 0 if none, -1 unasked.
var _has_fixed := -1
var _storm_warned := false
## You get one save a pitch.
var _saved_this_pitch := false


## [param seed] makes the wall the same every time (tests use this).
## [param kit] is the rest of the player's gear (gear id -> count, like
## Gear.owned): quickdraws, climbing shoes, and a chalk bag, and the big-wall
## and glacier gear.
func _init(p_route: RouteData, cams: int, seed := -1, kit := {}) -> void:
	route = p_route
	cams_per_pitch = 99 if route.top_rope else (0 if route.boulder else cams)
	quickdraws_per_pitch = 99 if route.top_rope else (0 if route.boulder else int(kit.get("quickdraw", 0)))
	has_shoes = int(kit.get("climbing_shoes", 0)) > 0
	has_chalk = int(kit.get("chalk_bag", 0)) > 0
	has_device = int(kit.get("belay_device", 0)) > 0
	has_aiders = int(kit.get("aiders", 0)) > 0
	has_ascenders = int(kit.get("ascenders", 0)) > 0
	has_haul_bag = int(kit.get("haul_bag", 0)) > 0
	has_portaledge = int(kit.get("portaledge", 0)) > 0
	has_axe = int(kit.get("ice_axe", 0)) > 0
	has_crampons = int(kit.get("crampons", 0)) > 0
	has_puffy = int(kit.get("puffy_jacket", 0)) > 0
	smearing = bool(kit.get("smear", false))
	if seed >= 0:
		_rng.seed = seed
	else:
		_rng.randomize()
	if not route.top_rope and not route.boulder:
		rack = ClimbRack.from_count(cams)
	_start_pitch()


## Climbs with the rack [param pieces] (ClimbRack pieces, as ClimbRack.from_gear
## gives them): every cam and nut, by size. The screen calls this; tests and
## bots climb with the rack their cam count makes.
func set_rack(pieces: Array) -> void:
	if route.top_rope or route.boulder:
		return
	rack.clear()
	var total := 0
	for piece: Dictionary in pieces:
		rack.append(piece.duplicate())
		total += int(piece.get("count", 0))
	cams_per_pitch = total
	_refill_rack()


## Puts every piece back on your harness (your second brings them up).
func _refill_rack() -> void:
	rack_left.clear()
	var total := 0
	for piece in rack:
		rack_left[ClimbRack.key(piece)] = int(rack_left.get(ClimbRack.key(piece), 0)) + int(piece.count)
		total += int(piece.count)
	if not route.top_rope and not route.boulder and not rack.is_empty():
		cams_left = total


## What the cracks on this pitch take, for the belay: "Cracks: hands to
## fists." and a warning when nothing on your rack fits the widest or the
## thinnest of them. Empty with no rack or no cracks.
func crack_note() -> String:
	if rack.is_empty() or _crack_chance() <= 0.0 or is_snow():
		return ""
	var widths: Array = ClimbRack.pitch_widths(spec)
	var note := "Cracks: %s." % ClimbRack.range_text(widths)
	for w: int in [int(widths[1]), int(widths[0])]:
		if not has_fit(w):
			return note + " Nothing on your rack fits the %s: sling what you can." % ClimbRack.width_name(w)
	return note


## The width of the crack at ([param r], [param c]) (ClimbRack.WIDTHS).
func crack_width(r: int, c: int) -> int:
	return int(hold_at(r, c).get("width", 4))


## The rack with what's left of each piece this pitch ("left").
func rack_now() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for piece in rack:
		var p := piece.duplicate()
		p["left"] = int(rack_left.get(ClimbRack.key(piece), 0))
		out.append(p)
	return out


## The piece on your harness that best fits a crack [param width] wide (of
## two, the one you have more of), or {} if your harness is empty.
func best_piece(width: int) -> Dictionary:
	var best := {}
	var best_off := 99
	var best_left := -1
	for piece in rack_now():
		if int(piece.left) <= 0:
			continue
		var off := ClimbRack.misfit(piece, width)
		if off < best_off or (off == best_off and int(piece.left) > best_left):
			best = piece
			best_off = off
			best_left = int(piece.left)
	return best


## True if your rack has a piece within one size of [param width].
func has_fit(width: int) -> bool:
	var best := best_piece(width)
	return not best.is_empty() and ClimbRack.misfit(best, width) <= 1


## Seconds your grip gives you to place gear from where you hang.
func grip_seconds() -> float:
	var seconds: float = GRIP_REST if hold_at(row, col).get("rest", false) else float(GRIP_SECONDS.get(grip(), 4.5))
	seconds -= GRIP_PER_PUMP * pump
	if is_wet():
		seconds -= GRIP_WET
	return maxf(seconds, GRIP_MIN) * Settings.room()


func runout() -> int:
	return maxi(row - protection_row, 0)


func hold_at(r: int, c: int) -> Dictionary:
	return holds.get(r, {}).get(c, {})


func is_at_belay() -> bool:
	return row == 0


## Bolted pitch: bolts sit on the line.
func is_bolted() -> bool:
	return spec.get("bolts", "") == "line"


func style() -> String:
	return spec.get("style", "crack")


func is_snow() -> bool:
	return style() == "snow" or style() == "ice"


## The in-game hour right now.
func hour() -> float:
	return fposmod((start_minutes + minutes) / 60.0, 24.0)


## True when it's raining on you: a rainy day, or a storm over the high
## country in the afternoon.
func is_stormy() -> bool:
	return is_raining() or is_alpine_storm()


## True on a rainy day.
func is_raining() -> bool:
	return float(conditions.get("rain", 0.0)) > 0.0


func is_alpine() -> bool:
	return ClimbProfiles.get_profile(route.id).get("weather", "valley") == "alpine"


## True while the afternoon storm is over a high-country route.
func is_alpine_storm() -> bool:
	var storm := float(conditions.get("storm_hour", -1.0))
	return is_alpine() and storm >= 0.0 and hour() >= storm and hour() < 20.0


## True once the storm has been building for [constant LIGHTNING_AFTER] hours:
## lightning, and you go down.
func lightning_due() -> bool:
	return conditions.get("lightning", false) and is_alpine_storm() \
		and hour() >= float(conditions.storm_hour) + LIGHTNING_AFTER


## True while the rock is wet: rain, a storm, or yesterday's rain not dried
## off yet. Snow and ice are their own thing (see slush).
func is_wet() -> bool:
	if is_snow():
		return false
	return is_stormy() or hour() < float(conditions.get("dry_hour", 0.0))


## True when the wind blows on this pitch.
func is_windy() -> bool:
	if not conditions.get("wind", false) or route.boulder:
		return false
	return is_alpine() or (route.pitches.size() >= WIND_MIN_PITCHES and pitch >= WIND_FROM_PITCH)


## True when the face is in the sun now ("sun" in the route's profile).
func in_sun() -> bool:
	var sun: Array = ClimbProfiles.get_profile(route.id).get("sun", [10, 16])
	return sun.size() >= 2 and hour() >= float(sun[0]) and hour() < float(sun[1])


## True when the midday sun is on a hot face.
func is_hot() -> bool:
	return conditions.get("hot", false) and not is_snow() and not is_stormy() and in_sun() \
		and hour() >= HEAT_FROM and hour() < HEAT_TO


func pitch_name() -> String:
	return spec.get("name", "Pitch %d" % (pitch + 1))


## The pitch's named crux (0 if it has none). See [method crux_rows].
func crux_row() -> int:
	return int(spec.get("crux", 0))


## Every row of this pitch with a crux point, lowest first.
func crux_rows() -> Array:
	return spec.get("cruxes", [])


## True after missing a crux: you have to eat before you can try it again.
func is_pumped() -> bool:
	return pending.get("pumped", false)


## What moving onto the hold at ([param r], [param c]) costs right now, after
## climbing shoes, chalk, chimney rhythm and the weather. Ledges are free;
## other holds cost at least 1.
func move_cost(r: int, c: int) -> int:
	var hold := hold_at(r, c)
	if hold.is_empty():
		return 0
	var cost := int(hold.cost)
	if cost <= 0:
		return 0
	if has_shoes and not is_snow():
		cost -= SHOE_BONUS
	if chalk_moves > 0 and not is_snow():
		cost -= CHALK_BONUS
	if style() == "chimney":
		var dx := c - col
		if dx != 0 and dx == -last_dx:
			cost -= CHIMNEY_BONUS
		elif dx == last_dx and dx != 0:
			cost += CHIMNEY_PENALTY
	var warm := boosts.has("warming")
	if is_stormy() and not warm:
		cost += STORM_PENALTY
	elif is_wet() and style() in FRICTION_STYLES:
		cost += WET_FRICTION
	if is_hot():
		cost += HEAT_PENALTY
	cost += pump_cost()
	# Slush and storms don't stack: a storm already makes the snow wet.
	if is_snow() and not is_stormy() and hour() >= SLUSH_HOUR and hour() < 20.0 and not warm and not has_puffy:
		cost += 1
	if boosts.has("nimble"):
		cost -= 1
	if style() == "slab":
		cost -= int(Perks.bonus("slackliners_feet"))
	# the Golden Slippers (Wardrobe "smear"): sticky on slab and knobs
	if smearing and style() in FRICTION_STYLES and not is_snow():
		cost -= 1
	return maxi(cost, 1)


## What pump adds to every move right now.
func pump_cost() -> int:
	return pump / PUMP_PER_COST


## The grip of the hold at ([param r], [param c]): "jug", "edge", "crimp",
## or "step" (snow, and the ledges).
func grip_at(r: int, c: int) -> String:
	return hold_at(r, c).get("grip", "step")


## The grip you're hanging on now.
func grip() -> String:
	return grip_at(row, col)


## What moving onto [param hold] does to your pump. Edges on an easy pitch
## (grade 2 or under) don't pump you.
func pump_change(hold: Dictionary) -> int:
	var change := 0
	match hold.get("grip", "step"):
		"jug":
			change = PUMP_JUG
		"edge":
			change = PUMP_EDGE if int(spec.get("diff", 2)) > EASY_GRADE else 0
		"crimp":
			change = PUMP_CRIMP
	if hold.get("crux", false):
		change += PUMP_CRUX
	if boosts.has("steady") and change > 0:
		change -= 1
	if Perks.has("granite_reader") and change > 0:
		change -= 1
	return change


## Stamina it takes to place a piece from where you hang.
func protect_cost() -> int:
	if hold_at(row, col).get("rest", false):
		return 1
	return int(PROTECT_COST.get(grip(), 2))


## True on a jug or a stance you haven't shaken out on yet, with pump to lose.
func can_shake() -> bool:
	if status != Status.CLIMBING or not pending.is_empty() or is_at_belay() or pump <= 0:
		return false
	var hold := hold_at(row, col)
	return (hold.get("grip", "") == "jug" or hold.get("rest", false)) and not _shaken_rows.has(row)


## Hangs off a straight arm and shakes the other one out: most of the pump
## goes, once a hold.
func shake_out() -> bool:
	if not can_shake():
		if status != Status.CLIMBING or not pending.is_empty():
			return false
		if pump <= 0:
			message = "Your arms feel fine."
		elif _shaken_rows.has(row):
			message = "You've shaken out here already. Move on before it saps you."
		else:
			message = "You can't let go here. Shake out on a jug."
		return false
	_shaken_rows[row] = true
	var before := pump
	pump = maxi(pump - SHAKE_PUMP, 0)
	minutes += MINUTES_TO_SHAKE
	message = "You shake out on the jug. The pump drains away (%d to %d)." % [before, pump]
	events.append({"type": "shake"})
	return true


## Fixed pieces per pitch: how many quickdraws it takes to clip them all.
func bolts_per_pitch() -> int:
	return bolts.size()


## The hand technique the hold at ([param r], [param c]) asks for: "jug",
## "edge", "crimp", "jam" (a crack hold on a crack, flake, chimney or roof
## pitch), "sloper" (friction holds on slab and dike pitches), or "step"
## (ledges, snow). It sets how a reach is timed (ClimbReach), and the hand
## poses read it. A hold's "shape" (when the art tags one) refines it.
func technique_at(r: int, c: int) -> String:
	var hold := hold_at(r, c)
	var grip_name: String = hold.get("grip", "step")
	if hold.is_empty() or int(hold.get("cost", 0)) <= 0 or grip_name == "step" or is_snow():
		return "step"
	var shape: String = hold.get("shape", "")
	if shape.ends_with("_jam"):
		return "jam"
	if shape == "palm":
		return "sloper"
	if grip_name == "jug":
		return "jug"
	if hold.get("crack", false) and style() in JAM_STYLES:
		return "jam"
	if style() in SLOPER_STYLES and grip_name == "edge":
		return "sloper"
	return grip_name


## The technique of the hold you're on.
func technique() -> String:
	return technique_at(row, col)


## The hand a move with [param dx] reaches with: left for up-left, right for
## up-right, and straight up matches ("match": the low hand comes up beside
## the high one).
static func hand_for(dx: int) -> String:
	return "left" if dx < 0 else ("right" if dx > 0 else "match")


## "clean" when the reaching hand isn't the one that just moved, "bump" when
## it is (you move the same hand twice and hang off the other the whole
## time), "match" for straight up.
##
## A bump the wall forces on you (nothing else in reach but that hand's
## side) counts as a match: no penalty for the rock's shape.
func sequence_for(dx: int) -> String:
	var hand := hand_for(dx)
	if hand == "match":
		return "match"
	if hand != last_hand:
		return "clean"
	for d in [-1, 0, 1]:
		if d != dx and not hold_at(row + 1, col + d).is_empty():
			return "bump"
	return "match"


## Moves up one row. [param dx] is -1 (up-left), 0 (straight up), or 1 (up-right).
## [param grab] is how the screen's reach landed ("perfect", "good" or
## "sloppy"; see ClimbReach): a perfect grab costs 1 less (and a perfect jam
## eases the pump), a sloppy one 1 more and a point of pump.
func move(dx: int, grab := "good") -> bool:
	if status != Status.CLIMBING or not pending.is_empty():
		return false
	var target := hold_at(row + 1, col + dx)
	if target.is_empty():
		# A boulder's hand-made holds aren't pruned of dead ends (see
		# _remove_dead_ends): off the line, with nothing above in reach, you
		# let go onto the pad rather than hang there with no way on.
		if route.boulder and _nothing_in_reach():
			_fall_on_pad()
			return true
		message = "No hold there."
		return false
	var cost := move_cost(row + 1, col + dx)
	var technique_name := technique_at(row + 1, col + dx)
	if technique_name == "step":
		grab = "good" # ledges and kicked steps aren't reached for
	var extra_pump := 0
	match grab:
		"perfect":
			cost = maxi(cost - PRECISE_SAVING, 1)
			precise_moves += 1
			if technique_name == "jam":
				extra_pump = -JAM_REST
		"sloppy":
			cost += SLOPPY_COST
			extra_pump = SLOPPY_PUMP
			sloppy_moves += 1
	free_moves += 1
	var hand := hand_for(dx)
	last_hand = "" if hand == "match" else hand
	if extra_pump != 0:
		pump = clampi(pump + extra_pump, 0, PUMP_MAX)
	_step(dx, cost, MINUTES_PER_MOVE - int(Perks.bonus("light_rack")))
	return true


## A flow of clean moves on the screen eases the forearms a little.
func ease_pump(amount := 1) -> void:
	pump = maxi(pump - amount, 0)


## True when no hold is in reach above: straight up or a column either side.
func _nothing_in_reach() -> bool:
	for d in [-1, 0, 1]:
		if not hold_at(row + 1, col + d).is_empty():
			return false
	return true


## Moves up with the aiders: hard holds on a wall pitch only. Costs a cam
## (placed at the new hold), a little stamina, and a lot of time.
func can_aid(dx: int) -> bool:
	if status != Status.CLIMBING or not pending.is_empty() or not has_aiders or route.top_rope:
		return false
	var target := hold_at(row + 1, col + dx)
	return not target.is_empty() and spec.get("hard_aid", false) and (target.get("hard", false) or target.get("crux", false)) \
		and cams_left > 0 and row + 1 < top_row


## On the screen ([member interactive]) you nail a pin first: this leaves a
## "nail" check pending (NailCheck), and [method resolve_crux] makes the move
## or not. Otherwise (tests, bots) a cam goes in and the move is made.
func aid_step(dx: int) -> bool:
	if not can_aid(dx):
		message = "Aiders work on the hard moves of a wall, with a cam to stand on." if has_aiders else "You need aiders for that."
		return false
	if interactive:
		pending = {"kind": "nail", "name": "Nail a pin", "dx": dx, "row": row + 1, "cell": Vector2i(col + dx, row + 1),
			"index": 1, "count": 1, "tries": 0, "pumped": false}
		pending["window"] = nail_window()
		message = ""
		events.append({"type": "nail_start"})
		return true
	_aid(dx, MINUTES_PER_AID)
	return true


## Makes an aid move: a piece goes in at the new hold (a nailed piton, if
## [param pin]), so it catches you if the move fails, and you stand up in
## your aiders.
func _aid(dx: int, mins: int, pin := false) -> void:
	cams_left -= 1
	var target := hold_at(row + 1, col + dx)
	_take_from_rack(best_piece(int(target.width)) if target.get("crack", false) and target.has("width") else _most_plentiful())
	var cell := Vector2i(col + dx, row + 1)
	protection_row = row + 1
	placed_cams.append(cell)
	protection.append({"cell": cell, "kind": "cam", "hw": "pin" if pin else "cam", "aid": true})
	_step(dx, AID_STAMINA, mins, true)
	pump = maxi(pump - 1, 0)
	aid_moves += 1
	if status == Status.CLIMBING:
		message = ("You nail a pin" if pin else "You place a cam") + " and stand in your aiders. Pulled through (+1 aid move)."
	events.append({"type": "aid"})


## The nail check's green, as a share of the pin's depth: narrower on a
## harder pitch and in the wind, wider with the Timing assist (Settings).
func nail_window() -> float:
	var window := NAIL_WINDOW - NAIL_WINDOW_PER_GRADE * int(spec.get("diff", 2))
	if is_windy():
		window -= WIND_WINDOW
	return minf(maxf(window, 0.1) * Settings.room(), NailCheck.MAX_WINDOW)


## Finishes nailing a pin (see [method aid_step]): "perfect", "good" or
## "over" make the move, slower for "over"; "slip" means the pin popped.
func _resolve_nail(result: String) -> void:
	var dx := int(pending.get("dx", 0))
	pending = {}
	events.append({"type": "nail", "result": result})
	if result == "slip":
		stamina = maxi(stamina - POP_STAMINA, 1)
		minutes += MINUTES_PER_POP
		message = "The pin pops out as you weight it. You're still on your last piece: nail another (-%d)." % POP_STAMINA
		return
	var mins := MINUTES_PER_AID
	if result == "perfect":
		mins = MINUTES_PER_AID_PERFECT
	elif result == "over":
		mins = MINUTES_PER_AID_OVER
	_aid(dx, mins, true)
	if status == Status.CLIMBING and result == "over":
		message = "Over-driven: the pin holds, but it'll be a fight to clean (+%d min)." % (MINUTES_PER_AID_OVER - MINUTES_PER_AID)
	elif status == Status.CLIMBING and result == "perfect":
		message = "A perfect pin: it rings true. You step up fast (+1 aid move)."


## Jugs up a fixed rope with the ascenders: safe, steady, and slow.
func can_jug(dx: int) -> bool:
	if status != Status.CLIMBING or not pending.is_empty() or not has_ascenders:
		return false
	var target := hold_at(row + 1, col + dx)
	return not target.is_empty() and target.get("fixed", false)


func jug(dx: int) -> bool:
	if not can_jug(dx):
		message = "There's no fixed rope there to jug." if has_ascenders else "You need ascenders to jug a fixed rope."
		return false
	# You can't fall off a fixed rope, so jugging never takes the last stamina.
	_step(dx, maxi(mini(JUG_STAMINA, stamina - 1), 0), MINUTES_PER_JUG, true)
	pump = maxi(pump - 1, 0)
	jug_moves += 1
	events.append({"type": "jug"})
	return true


## A move's worth of every meal's effect wears off.
func _wear_off_boosts() -> void:
	for effect: String in boosts.keys():
		boosts[effect] = int(boosts[effect]) - 1
		if boosts[effect] <= 0:
			boosts.erase(effect)


## Starts the effect of meal [param item_id], if it has one, and returns a
## line about it for the message ("" if none). A Hearty meal fills you up.
func _take_effect(item_id: String) -> String:
	if not Cooking.is_meal(item_id):
		return ""
	var meal: Dictionary = Cooking.meal_effect(item_id)
	if meal.effect == "":
		return ""
	if meal.effect == "hearty":
		stamina = MAX_STAMINA
		pump = 0
		return "Hearty: you're full of energy."
	boosts[meal.effect] = maxi(int(boosts.get(meal.effect, 0)), int(meal.moves))
	return "%s for %d moves." % [Cooking.EFFECTS[meal.effect].name, boosts[meal.effect]]


## Shared by moves, aid steps and jugs.
func _step(dx: int, cost: int, mins: int, safe := false, rows := 1) -> void:
	var hold := hold_at(row + rows, col + dx)
	row += rows
	col += dx
	last_dx = signi(dx)
	stamina -= cost
	minutes += mins
	chalk_moves = maxi(chalk_moves - 1, 0)
	var pump_before := pump
	if not safe:
		pump = clampi(pump + pump_change(hold), 0, PUMP_MAX)
	_wear_off_boosts()
	message = ""
	if pump >= PUMP_WARN and pump_before < PUMP_WARN:
		message = "Your forearms are pumping (+%d a move). Shake out on a jug." % pump_cost()
		events.append({"type": "pumped"})
	if hold.get("rest", false) and row < top_row and not _rested_rows.has(row):
		_rested_rows[row] = true
		var rest := REST_STANCE + (Camp.STRING_LIGHTS_REST if Camp.has("string_lights") else 0)
		stamina = mini(stamina + rest, MAX_STAMINA)
		pump = 0
		message = "A good stance. You shake out (+%d)." % rest
		events.append({"type": "rest"})
	if hold.get("crux", false) and row < top_row and not safe:
		var crux := ClimbProfiles.crux_at(spec, row)
		pending = {
			"kind": crux.kind,
			"name": crux.name,
			"row": row,
			"cell": Vector2i(col, row),
			"index": crux_rows().find(row) + 1,
			"count": crux_rows().size(),
			"tries": 0,
			"pumped": false,
			"narrow": -float(crux.get("narrow", 0.0)),
			"need": int(crux.get("need", 0)),
		}
		pending["window"] = crux_window()
		if not interactive:
			resolve_crux("good")
		return
	_settle()


## After a move: fall, finish the pitch, or carry on. Then the weather has
## its say.
func _settle() -> void:
	if stamina <= 0:
		peel("spent")
	elif row == top_row:
		_finish_pitch()
	_check_storm()


# ---------------------------------------------------------------- hanging on

## True if slipping now leaves you one last chance to stay on (SaveCheck):
## once a pitch, on the screen, on rock with a rope.
func can_save() -> bool:
	return live and interactive and status == Status.CLIMBING and not _saved_this_pitch \
		and not route.boulder and not is_snow()


## You come off, for [param why] ("spent", "crux", "throw", "loose", "rock",
## "gust"): by one hand first, if you have a save left this pitch.
func peel(why: String) -> void:
	if not can_save():
		_fall()
		return
	_saved_this_pitch = true
	pending = {"kind": "save", "name": "Hang on!", "why": why, "row": row, "cell": Vector2i(col, row),
		"index": 1, "count": 1, "tries": 0, "pumped": false, "window": 0.0}
	message = ""
	events.append({"type": "save_start", "why": why})


func _resolve_save(result: String) -> void:
	pending = {}
	_check = null
	if result == "slip":
		_fall()
		if status == Status.CLIMBING:
			message = "Your fingers open. " + message
		return
	saves += 1
	stamina = maxi(stamina, SAVE_STAMINA)
	pump = mini(pump, SAVE_PUMP)
	message = "Caught it! Shake out as soon as you can."
	events.append({"type": "saved", "result": result})
	_settle()


## The wall hits you (WallMoments): it takes [param cost] stamina and adds
## [param pumped], and with nothing left you come off.
func take_hit(cost: int, pumped: int, why: String) -> void:
	if status != Status.CLIMBING or not pending.is_empty():
		return
	stamina -= cost
	pump = clampi(pump + pumped, 0, PUMP_MAX)
	if stamina <= 0:
		peel(why)


# ---------------------------------------------------------------- the throw

## The hold a throw toward [param dx] goes for, two rows up: straight above,
## or one or two columns over, whichever is best to land on. (-1, -1) if
## there's nothing to throw for.
func throw_target(dx: int) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_cost := 999
	var r := row + THROW_ROWS
	for c: int in ([col] if dx == 0 else [col + dx, col + 2 * dx]):
		var hold := hold_at(r, c)
		if not hold.is_empty() and int(hold.cost) < best_cost:
			best = Vector2i(c, r)
			best_cost = int(hold.cost)
	return best


## True if you can throw for the row above the next toward [param dx]: on
## rock you can spring off, with no crux to skip and the ledge not yet in reach.
func can_throw(dx: int) -> bool:
	if not live or status != Status.CLIMBING or not pending.is_empty() or route.boulder or is_at_belay():
		return false
	if is_snow() or style() in ["roof", "chimney"] or row + THROW_ROWS >= top_row:
		return false
	for r in range(row + 1, row + THROW_ROWS + 1):
		if r in crux_rows():
			return false
	return throw_target(dx) != Vector2i(-1, -1)


func throw_cost(dx: int) -> int:
	var at := throw_target(dx)
	return move_cost(at.y, at.x) + THROW_COST


## Crouches for a throw toward [param dx]: a "throw" check (ThrowCheck) is
## left pending, and [method resolve_crux] says whether you stuck it.
func start_throw(dx: int) -> bool:
	if not can_throw(dx):
		return false
	var at := throw_target(dx)
	pending = {"kind": "throw", "name": "Throw!", "dx": dx, "row": at.y, "cell": at,
		"index": 1, "count": 1, "tries": 0, "pumped": false, "window": throw_window()}
	message = ""
	events.append({"type": "throw_start"})
	return true


## The green for a throw: what a crux would give you here, a bit narrower.
## Nobody makes you throw.
func throw_window() -> float:
	return maxf(crux_window() - THROW_WINDOW * Settings.room(), 0.1)


func _resolve_throw(result: String) -> void:
	var dx := int(pending.get("dx", 0))
	var at := throw_target(dx)
	pending = {}
	_check = null
	if result == "cancel":
		return
	throws += 1
	if result == "slip":
		stamina -= THROW_MISS
		message = "Your fingers brush the hold and you're off."
		events.append({"type": "throw", "result": result, "cell": at})
		peel("throw")
		return
	stuck_throws += 1
	var cost := throw_cost(dx) - (THROW_COST if result == "perfect" else 0)
	pump = mini(pump + THROW_PUMP, PUMP_MAX)
	free_moves += 1
	last_hand = "" if dx == 0 else hand_for(dx)
	events.append({"type": "throw", "result": result, "cell": at})
	_step(at.x - col, cost, MINUTES_PER_MOVE, false, THROW_ROWS)
	if status == Status.CLIMBING and pending.is_empty() and message == "":
		message = "Stuck it!" if result == "perfect" else "You catch it, feet swinging."


## Warns once when a high-country storm builds, and sends you down when the
## lightning comes.
func _check_storm() -> void:
	if status != Status.CLIMBING or not conditions.get("lightning", false):
		return
	if lightning_due():
		events.append({"type": "lightning"})
		retreat("Lightning hits the ridge, close. You and your partner rappel off in the rain. The summit will wait for a clear morning.")
	elif is_alpine_storm() and not _storm_warned:
		_storm_warned = true
		events.append({"type": "storm"})
		message = "Thunder over the peaks. The lightning comes in about an hour: top out or get down."


## How wide the green zone of the crux meter is, 0..1 of the bar. The
## better your kit and your hands, the more forgiving the move, and every
## miss on a crux widens it a little for the next try. Pumped forearms
## narrow it.
func crux_window() -> float:
	var window := 0.30 - 0.025 * int(spec.get("diff", 2))
	if has_shoes:
		window += 0.05
	if chalk_moves > 0:
		window += 0.07
	if route.top_rope:
		window += 0.12
	window += Perks.bonus("steady_breath")
	window += Perks.bonus("granite_reader")
	if boosts.has("keen"):
		window += KEEN_WINDOW
	window += CRUX_MERCY_WINDOW * _crux_mercy()
	window -= PUMP_WINDOW * pump
	window += float(pending.get("narrow", 0.0))
	window += flow_window
	if is_wet():
		window -= WET_WINDOW
	if is_windy():
		window -= WIND_WINDOW
	# the Timing assist (Settings) widens whatever the climb came to
	return minf(clampf(window, 0.1, 0.5) * Settings.room(), ASSIST_MAX_WINDOW)


## How fast the crux meter's marker moves, in bar lengths a second: faster on
## a harder pitch and on a harder route, slower after a miss, and never too
## fast to catch the green.
func crux_speed() -> float:
	var speed := CRUX_SPEED + CRUX_SPEED_PER_GRADE * int(spec.get("diff", 2)) \
		+ CRUX_SPEED_PER_ROUTE_GRADE * int(route.pitches.max())
	speed *= pow(CRUX_MERCY_SLOWDOWN, _crux_mercy())
	return minf(speed, crux_window() / CRUX_MIN_GREEN_SECONDS) * Settings.pace()


## Seconds a "rhythm" or "mash" crux gives you: less on a harder pitch, more
## after a miss.
func crux_seconds(kind: String) -> float:
	var seconds := CRUX_MASH_SECONDS
	match kind:
		"rhythm":
			seconds = CRUX_RHYTHM_SECONDS
		"swing":
			seconds = CRUX_SWING_SECONDS
		"layback":
			seconds = CRUX_LAYBACK_SECONDS
	seconds -= CRUX_SECONDS_PER_GRADE * int(spec.get("diff", 2))
	if kind == "rhythm" and has_shoes:
		seconds += 2.0
	return (seconds + 0.5 * _crux_mercy()) * Settings.room()


## The rules of the pending check when a ClimbCheck plays it (a swing, a
## layback, a piton or the haul; see [constant CHECK_KINDS]), or null for the
## screen's own meters (timing, rhythm, mash, dyno) and when nothing's pending.
func make_check() -> ClimbCheck:
	var kind: String = pending.get("kind", "")
	match kind:
		"swing":
			return SwingCheck.new(crux_window(), crux_seconds(kind), Settings.pace(), is_windy())
		"layback":
			return LaybackCheck.new(crux_window(), crux_seconds(kind), Settings.pace())
		"nail":
			# The hammer swings a little slower than a crux meter's marker.
			return NailCheck.new(nail_window(), NAIL_SECONDS * Settings.room(), crux_speed() * 0.7)
		"haul":
			return HaulCheck.new(haul_snags(), Settings.room(), Settings.pace())
		"place":
			_check = PlaceCheck.new(rack_now(), int(pending.get("width", 4)), grip_seconds(), Settings.pace(), Settings.room())
			return _check
		"clip":
			_check = ClipCheck.new(grip_seconds(), Settings.pace(), Settings.room())
			return _check
		"booty":
			_check = BootyCheck.new(grip_seconds() + 2.0, Settings.pace(), Settings.room(), row * 31 + pitch)
			return _check
		"save":
			return SaveCheck.new(Settings.room(), 1.0, row + col + pitch)
		"throw":
			return ThrowCheck.new(float(pending.get("window", 0.24)), Settings.pace(), int(pending.cell.x) - col)
	return null


func _crux_mercy() -> int:
	return mini(int(pending.get("tries", 0)), CRUX_MERCY_TRIES)


## Finishes a try at a crux with "perfect", "good" or "slip". A slip (missing
## the green) leaves you pumped on the move: eat, then try again. With nothing
## to eat, or nothing left in your arms, you come off.
##
## A pending piton or haul (see [method aid_step], [method _finish_pitch])
## is finished the same way, so whatever answers a crux answers those too.
func resolve_crux(result: String) -> void:
	if pending.is_empty() or is_pumped():
		return
	match pending.get("kind", ""):
		"nail":
			_resolve_nail(result)
			return
		"haul":
			_resolve_haul(result)
			return
		"place":
			_resolve_place(result)
			return
		"clip":
			_resolve_clip(result)
			return
		"booty":
			_resolve_booty(result)
			return
		"save":
			_resolve_save(result)
			return
		"throw":
			_resolve_throw(result)
			return
	var name: String = pending.name
	var diff := int(spec.get("diff", 2))
	events.append({"type": "crux", "result": result, "name": name})
	if result == "slip":
		var cost := PUMP_BASE + PUMP_PER_GRADE * diff
		stamina -= cost
		slipped_cruxes += 1
		if route.boulder:
			# No hanging on to eat a snack: miss the move and you're off.
			pending = {}
			_fall()
			if status == Status.CLIMBING:
				message = "You miss %s and come off. " % name.to_lower() + message
			return
		if stamina > 0 and _has_spare_food():
			pending.tries = int(pending.get("tries", 0)) + 1
			pending.pumped = true
			message = "You miss %s and you're spent (-%d). Eat something, then try again." % [name.to_lower(), cost]
			return
		pending = {}
		if stamina > 0:
			peel("crux")
			if status == Status.CLIMBING and pending.is_empty():
				message = "Spent on %s with nothing to eat, you come off. " % name.to_lower() + message
		else:
			_settle()
		return
	pending = {}
	if result == "perfect":
		stamina = mini(stamina + 3 + diff, MAX_STAMINA)
		pump = maxi(pump - 2, 0)
		perfect_cruxes += 1
		message = "Sent! Perfect through %s (+%d)." % [name.to_lower(), 3 + diff]
	else:
		message = "You make %s." % name.to_lower()
	var fell := falls
	_settle()
	if falls > fell and status == Status.CLIMBING:
		# the move there took the last of you: say why sticking it wasn't enough
		message = "You stick %s with nothing left to hold on with. " % name.to_lower() + message


## On the screen you can always sling a horn, even with your harness empty.
func can_place_cam() -> bool:
	return not route.boulder and status == Status.CLIMBING and pending.is_empty() and not route.top_rope \
		and (cams_left > 0 or (interactive and not rack.is_empty())) \
		and hold_at(row, col).get("crack", false) and protection_row < row


## Places a piece in the crack you're on. On the screen ([member
## interactive]) that's a "place" check (PlaceCheck) left pending, unless the
## right size goes straight in (see [method quick_place]); otherwise (tests,
## bots) the best fit on your rack goes in "good".
func place_cam() -> bool:
	if not can_place_cam():
		message = "You need a crack to place a cam." if cams_left > 0 else "You're out of cams for this pitch."
		return false
	var width := crack_width(row, col)
	var best := best_piece(width)
	if not interactive:
		_place(best, "good")
		return true
	if quick_place(best, width):
		_place(best, "good", true)
		return true
	pending = {"kind": "place", "name": "Place gear", "row": row, "cell": Vector2i(col, row), "width": width,
		"index": 1, "count": 1, "tries": 0, "pumped": false, "window": 0.0}
	message = ""
	events.append({"type": "place_start", "width": width})
	return true


## True when [param piece] is the right size for a crack [param width] wide
## and you hang somewhere easy (a jug or a stance, or an edge once you've
## found your rhythm), not pumped: it just goes in.
func quick_place(piece: Dictionary, width: int) -> bool:
	if piece.is_empty() or ClimbRack.misfit(piece, width) != 0 or pump >= PUMP_WARN:
		return false
	var hold := hold_at(row, col)
	return hold.get("rest", false) or grip() == "jug" or (grip() == "edge" and solid_this_pitch >= QUICK_AFTER_SOLID)


## Finishes a "place" check: the piece you picked goes in as well as you
## seated it ("perfect" solid, "good", "over" over-cammed, "slip" marginal).
func _resolve_place(result: String) -> void:
	var check := _check as PlaceCheck
	var piece: Dictionary = check.chosen if check != null else {}
	var detail := check.detail if check != null else ""
	pending = {}
	_check = null
	if result == "cancel":
		# Nothing went in: you grabbed the rock again.
		if detail == "grip":
			_protect_effort()
			message = "Your grip goes before you pick a piece. You grab the rock: try from a better hold."
		else:
			message = "You leave the crack for now."
		events.append({"type": "place_cancel"})
		return
	var quality: String = {"perfect": "solid", "good": "good", "over": "over"}.get(result, "marginal")
	if piece.is_empty() or piece.get("kind", "") == "sling":
		piece = ClimbRack.SLING
		quality = "marginal"
	_place(piece, quality, false, detail)


## The piece you have most of on your harness, or {}.
func _most_plentiful() -> Dictionary:
	var best := {}
	for piece in rack_now():
		if int(piece.left) > int(best.get("left", 0)):
			best = piece
	return best


func _take_from_rack(piece: Dictionary) -> void:
	if piece.is_empty() or piece.get("kind", "") == "sling":
		return
	var k := ClimbRack.key(piece)
	if rack_left.has(k):
		rack_left[k] = maxi(int(rack_left[k]) - 1, 0)


## Puts [param piece] in the crack you're on, [param quality] as it went.
func _place(piece: Dictionary, quality: String, quick := false, detail := "") -> void:
	var kind: String = piece.get("kind", "cam")
	if kind != "sling":
		cams_left -= 1
		_take_from_rack(piece)
	var hw := "nut" if kind == "nut" else ("sling" if kind == "sling" else "cam")
	protection_row = row
	placed_cams.append(Vector2i(col, row))
	protection.append({"cell": Vector2i(col, row), "kind": "cam", "hw": hw, "quality": quality,
		"color": piece.get("color", CamSizes.color(0)), "key": ClimbRack.key(piece) if not piece.is_empty() else "",
		"name": piece.get("name", "Cam"), "width": int(piece.get("width_min", 4)), "size_index": int(piece.get("size_index", -1))})
	_protect_effort()
	minutes += MINUTES_PER_CAM
	placements += 1
	if quality == "solid":
		solid_placements += 1
		solid_this_pitch += 1
	message = _protect_message(_placed_line(piece, quality, quick, detail))
	events.append({"type": "cam", "quality": quality, "hw": hw, "quick": quick})


## What the screen says about a piece that just went in.
func _placed_line(piece: Dictionary, quality: String, quick: bool, detail: String) -> String:
	var name := String(piece.get("name", "Cam"))
	var crack := ClimbRack.width_name(crack_width(row, col))
	if piece.get("kind", "") == "sling":
		return "Nothing on your rack fits this %s crack. You sling a horn: it'll hold a short fall at best." % crack
	match quality:
		"solid":
			return "Bomber. The %s sits mid-range in the %s crack." % [name, crack]
		"over":
			return "Over-cammed: the %s holds, but your second will fight to clean it." % name
		"marginal":
			if detail == "grip":
				return "Your grip goes. You leave the %s half-set and grab the rock. Don't fall on it." % name
			return "Tipped out: the %s is barely in. Don't fall on it, and place another soon." % name
	if quick or detail == "":
		return "%s placed." % name if piece.get("kind", "") == "nut" else "Cam placed."
	if detail == "off_size":
		return "The %s goes in, a size off. It'll do." % name
	return "%s placed. Good enough." % name


## True if there's a bolt on this row within arm's reach (your column or the
## next one over) that you haven't clipped, and a quickdraw to clip it with.
func can_clip() -> bool:
	return status == Status.CLIMBING and pending.is_empty() and not route.top_rope and quickdraws_left > 0 \
		and bolts.has(row) and absi(int(bolts[row]) - col) <= 1 and protection_row < row


## On the screen, clipping off a crimp or with pumped forearms is a "clip"
## check (ClipCheck); anywhere easier the draw just goes on.
func clip_bolt() -> bool:
	if not can_clip():
		if not bolts.has(row):
			message = "No bolt here. They're every couple of moves: watch for the glint."
		elif absi(int(bolts[row]) - col) > 1:
			message = "The bolt's out of reach. Stay closer to the line."
		elif quickdraws_left <= 0:
			message = "You're out of quickdraws for this pitch."
		else:
			message = "You've already clipped that bolt."
		return false
	if interactive and not hold_at(row, col).get("rest", false) and (grip() == "crimp" or pump >= PUMP_WARN):
		pending = {"kind": "clip", "name": "Clip", "row": row, "cell": Vector2i(int(bolts[row]), row),
			"index": 1, "count": 1, "tries": 0, "pumped": false, "window": 0.0}
		message = ""
		events.append({"type": "clip_start"})
		return true
	_clip()
	return true


func _clip(how := "") -> void:
	var bolt := Vector2i(int(bolts[row]), row)
	var hw: String = bolt_kinds.get(row, "bolt")
	quickdraws_left -= 1
	protection_row = row
	clipped_bolts.append(bolt)
	protection.append({"cell": bolt, "kind": "draw", "hw": hw})
	_protect_effort()
	minutes += MINUTES_PER_CLIP
	message = _protect_message("Clipped the old piton." if hw == "pin" else "Clipped. The rope runs through the quickdraw.")
	if how == "perfect":
		message = "Snap. A clean clip off a bad hold."
	elif how == "good":
		message = "Clipped, just. Breathe."
	events.append({"type": "clip", "hw": hw})


## Finishes a "clip" check: clipped, or fumbled (the rope drops, and you can
## try again or climb on).
func _resolve_clip(result: String) -> void:
	pending = {}
	_check = null
	if result == "slip":
		stamina = maxi(stamina - CLIP_FUMBLE, 1)
		minutes += 1
		message = "You fumble the clip and the rope drops (-%d). Try again, or climb on." % CLIP_FUMBLE
		events.append({"type": "fumble"})
		return
	_clip(result)


## Placing a piece: cheap from a jug, strenuous off a crimp. It never takes
## the last of your stamina: you'd rather hang on than finish the placement.
func _protect_effort() -> void:
	var effort := protect_cost()
	stamina = maxi(stamina - effort, 1) if stamina > 0 else stamina
	if grip() == "crimp" and not hold_at(row, col).get("rest", false):
		pump = mini(pump + 1, PUMP_MAX)


func _protect_message(done: String) -> String:
	if grip() == "crimp" and not hold_at(row, col).get("rest", false):
		return done + " Fiddly off a crimp (-%d)." % protect_cost()
	return done


## The protect button: clips a bolt within reach, or places a cam in a crack.
func protect() -> bool:
	if route.boulder:
		message = "No rope on a boulder. The pad and your spotter are your protection."
		return false
	# The stuck piece first; after a try, the button protects you (and the
	# next press tries the booty again once you have a piece in).
	if can_take_booty() and (_booty_tried_row != row or not can_place_cam()):
		return take_booty()
	return clip_bolt() if is_bolted() or can_clip() else place_cam()


## The booty in the crack you're on, or {}.
func booty_here() -> Dictionary:
	var i := int(hold_at(row, col).get("booty", -1))
	return booty[i] if i >= 0 and i < booty.size() else {}


## True on the screen at a crack with a stuck piece in it.
func can_take_booty() -> bool:
	return interactive and status == Status.CLIMBING and pending.is_empty() and not booty_here().is_empty()


## Starts working the stuck piece out (BootyCheck).
func take_booty() -> bool:
	if not can_take_booty():
		return false
	var found := booty_here()
	pending = {"kind": "booty", "name": String(found.get("name", "Stuck cam")), "row": row, "cell": Vector2i(col, row),
		"index": 1, "count": 1, "tries": 0, "pumped": false, "window": 0.0}
	message = ""
	events.append({"type": "booty_start"})
	return true


func _resolve_booty(result: String) -> void:
	var found := booty_here()
	pending = {}
	_check = null
	if result == "slip" or found.is_empty():
		_booty_tried_row = row
		minutes += BOOTY_MINUTES
		message = "It won't budge yet. Place a piece, then try again, or leave it." if can_place_cam() else "It won't budge yet. Try again, or leave it."
		events.append({"type": "booty_stuck"})
		return
	hold_at(row, col).erase("booty")
	booty_taken.append(found)
	minutes += BOOTY_MINUTES
	_booty_tried_row = -1
	message = "Booty! %s. Finders keepers: it's yours to keep." % String(found.get("name", "A stuck cam"))
	events.append({"type": "booty", "booty": found})


## Gives this pitch's stuck pieces (WallBooty) their cracks: each sits on the
## line at its row, so you climb right past it.
func set_booty(list: Array) -> void:
	booty.clear()
	for b: Dictionary in list:
		booty.append(b)
	_place_booty()


func _place_booty() -> void:
	for i in booty.size():
		var b: Dictionary = booty[i]
		var r := int(b.get("row", 0))
		if int(b.get("pitch", 0)) != pitch or r <= 0 or r >= top_row or not _path.has(r):
			continue
		var hold: Dictionary = holds[r][_path[r]]
		if hold.get("kind", "") in ["snow", "ice"]:
			continue
		hold.crack = true
		hold["booty"] = i
		if b.has("width"):
			hold["width"] = int(b.width)
		elif not hold.has("width"):
			hold["width"] = _roll_width()


## True if chalking up would help: on rock, once a pitch, anywhere but a
## ledge. (Chalk does nothing on snow and ice.)
func can_chalk() -> bool:
	return status == Status.CLIMBING and pending.is_empty() and has_chalk and not chalked_this_pitch \
		and (not is_at_belay() or route.boulder) and not is_snow()


## Dips your hands in the chalk bag: the next CHALK_MOVES moves cost less.
## Once a pitch, anywhere but a ledge.
func chalk_up() -> bool:
	if status != Status.CLIMBING or not pending.is_empty():
		return false
	if not has_chalk:
		message = "You don't have a chalk bag."
		return false
	if is_snow():
		message = "Chalk does nothing on snow and ice."
		return false
	if is_at_belay() and not route.boulder:
		message = "Chalk up once you're off the ledge."
		return false
	if chalked_this_pitch:
		message = "You've already chalked up on this pitch. Save it for the next one."
		return false
	chalked_this_pitch = true
	chalk_moves = CHALK_MOVES
	minutes += MINUTES_TO_CHALK
	message = "You chalk up. Dry hands: the next %d moves are easier." % CHALK_MOVES
	events.append({"type": "chalk"})
	return true


## Food in the pack that is worth a night on the wall ([constant
## BIVY_MEAL_ENERGY] or more), one for each unit.
func meals_in_pack() -> int:
	var meals := 0
	for id in FoodDB.edible_in_inventory():
		if FoodDB.energy(id) >= BIVY_MEAL_ENERGY:
			meals += Inventory.count(id)
	return meals


## True if the pack holds [param recommended_energy] of food and a real meal
## for every night on the wall. The route card turns green on this.
func food_ready(recommended_energy: int) -> bool:
	return FoodDB.carried_energy() >= recommended_energy and meals_in_pack() >= route.nights


## Nights still to spend on the wall.
func nights_remaining() -> int:
	return maxi(route.nights - nights_spent, 0)


## True if [param item_id] is a night's meal the climb still needs.
func is_reserved_meal(item_id: String) -> bool:
	return FoodDB.energy(item_id) >= BIVY_MEAL_ENERGY and meals_in_pack() <= nights_remaining()


## What to eat at a belay: smaller foods first, saving the real meals for the
## nights, then a cooked meal whose effect you don't have going, and whatever
## spoils soonest among them. Empty if the pack has no food. If only reserved
## meals are left, it's one of those (and [method eat] will say to save it).
func next_food() -> String:
	var foods := FoodDB.edible_in_inventory()
	if foods.is_empty():
		return ""
	foods.sort_custom(func(a: String, b: String) -> bool:
		var meal_a := FoodDB.energy(a) >= BIVY_MEAL_ENERGY
		var meal_b := FoodDB.energy(b) >= BIVY_MEAL_ENERGY
		if meal_a != meal_b:
			return meal_b
		var lift_a := _would_boost(a)
		var lift_b := _would_boost(b)
		if lift_a != lift_b:
			return lift_a
		return _freshness(a) < _freshness(b))
	return foods[0]


## True if [param item_id] is a cooked meal whose effect isn't already going.
func _would_boost(item_id: String) -> bool:
	if not Cooking.is_meal(item_id):
		return false
	var effect: String = Cooking.meal_effect(item_id).effect
	return effect != "" and not boosts.has(effect)


## Days left before [param item_id] spoils, with food that never spoils last.
func _freshness(item_id: String) -> int:
	var days := Larder.days_left(item_id)
	return days if days > 0 else 9999


## True at a belay when there's something to eat and room to eat it, without
## touching a night's meal. Pumped on a crux, you eat right where you hang.
func can_eat() -> bool:
	if status != Status.CLIMBING:
		return false
	if is_pumped():
		return _has_spare_food()
	if not pending.is_empty() or not is_at_belay() or stamina >= MAX_STAMINA:
		return false
	return _has_spare_food()


## True if the pack has food that isn't a meal a night on the wall needs.
func _has_spare_food() -> bool:
	var id := next_food()
	return id != "" and not is_reserved_meal(id)


## Eats one of [param item_id] from the Inventory. Only at belay ledges, and
## not at full stamina, or wherever a missed crux has left you pumped. The
## meals the nights on the wall need are kept.
func eat(item_id: String) -> bool:
	var pumped := is_pumped()
	if not is_at_belay() and not pumped:
		message = "You can only eat at a belay ledge."
		return false
	if stamina >= MAX_STAMINA and not pumped:
		message = "You're not hungry."
		return false
	var energy := FoodDB.energy(item_id)
	if energy <= 0 or Inventory.count(item_id) <= 0:
		return false
	energy += int(Perks.bonus("trail_cook"))
	if is_reserved_meal(item_id):
		message = "Save this for the night on the wall."
		return false
	Inventory.remove(item_id)
	stamina = mini(stamina + energy, MAX_STAMINA)
	minutes += MINUTES_TO_EAT
	var item := ItemDB.get_item(item_id)
	message = "Ate %s (+%d)." % [item.display_name if item else item_id, energy]
	var effect := _take_effect(item_id)
	if effect != "":
		message += " " + effect
	if pumped:
		pending.pumped = false
		pending.window = crux_window()
		message += " Shake out and try %s again." % String(pending.name).to_lower()
	events.append({"type": "eat"})
	return true


## Gives up and lowers off (or rappels, with a belay device). Your gear comes
## with you.
func retreat(reason := "") -> void:
	status = Status.RETREATED
	pending = {}
	minutes += 15 + 10 * pitch
	if reason == "" and route.boulder:
		reason = "You pick up the pad and call it a session."
	if reason == "":
		reason = "You rappel down and head back." if has_device and pitch > 0 else "You lower off and head back down."
	message = reason
	events.append({"type": "retreat"})


## How the climb went: "Onsight" (no falls, no aid), "Hard-won" (falls but
## free), or "Aided" (pulled on gear).
func style_rating() -> String:
	if route.boulder:
		return "Flash" if falls == 0 else "Sent on try %d" % (falls + 1)
	if aid_moves > 0:
		return "Aided"
	if falls == 0:
		return "Onsight"
	return "Hard-won"


## True if the whole route went without pulling on gear.
func is_free() -> bool:
	return aid_moves == 0


func _fall() -> void:
	if route.boulder:
		_fall_on_pad()
		return
	falls += 1
	falls_this_pitch += 1
	minutes += MINUTES_PER_FALL
	pump = 0
	events.append({"type": "fall"})
	if falls_this_pitch >= MAX_FALLS_PER_PITCH:
		retreat("That's %d falls on this pitch. Your arms are done, so you lower off and head down." % falls_this_pitch)
		return
	var catch_stamina := AFTER_FALL_STAMINA + (DEVICE_CATCH if has_device else 0)
	if route.top_rope:
		stamina = catch_stamina
		message = "You slip, and the rope catches you right away. Rest, then keep going."
		return
	if is_snow():
		# You slide, then dig in your ice axe and stop.
		var slide := 2 if style() == "snow" else 3
		row = maxi(row - slide, 0)
		col = COLUMNS / 2 if row == 0 else _nearest_hold_column(row, col)
		stamina = catch_stamina
		chalk_moves = 0
		message = "You slide, then self-arrest with your ice axe. Catch your breath." if has_axe else "You slide a long way before you stop."
		return
	var distance := runout()
	# A marginal piece holds a short fall; from higher up it rips, and the
	# piece below has to catch you (only one rips: the next one's sound).
	var ripped := {}
	if not protection.is_empty() and protection.back().get("quality", "good") == "marginal" and distance > MARGINAL_HOLDS:
		ripped = protection.pop_back()
		placed_cams.erase(ripped.cell)
		if ripped.get("hw", "") != "sling":
			# It slides down the rope to your harness.
			cams_left += 1
			if rack_left.has(ripped.get("key", "")):
				rack_left[ripped.key] = int(rack_left[ripped.key]) + 1
		protection_row = protection.back().cell.y if not protection.is_empty() else 0
		distance = runout()
		rips += 1
		events.append({"type": "rip", "piece": ripped})
	var rip_line := ""
	if not ripped.is_empty():
		rip_line = "Your %s rips out! " % ("slung horn" if ripped.get("hw", "") == "sling" else String(ripped.get("name", "cam")))
	if distance >= DANGEROUS_RUNOUT:
		retreat(rip_line + "You fell %d moves past your last protection. Shaken, you lower off and walk back down." % (distance * 2))
		return
	if row > protection_row:
		# A leader falls twice as far as they were above their protection.
		row = maxi(protection_row - distance, 0)
	# Back on the ledge you're lowered to the belay; otherwise you grab the nearest hold.
	col = COLUMNS / 2 if row == 0 else _nearest_hold_column(row, col)
	stamina = catch_stamina
	chalk_moves = 0
	var catcher := "belay"
	if protection_row > 0 and not protection.is_empty():
		var last: Dictionary = protection.back()
		catcher = "quickdraw" if last.kind == "draw" else ("sling" if last.get("hw", "") == "sling" else ("nut" if last.get("hw", "") == "nut" else "cam"))
	message = rip_line + ("You fall, and your %s catches you. Shake it out and try again." % catcher)


## Tries left on a boulder problem, counting the one you're on.
func tries_left() -> int:
	return maxi(BOULDER_TRIES - falls, 0)


## Off a boulder problem: you land on the pad, your spotter steadies you, and
## the next try starts from the ground with a little less in your arms. Run out
## of tries and the session is over.
func _fall_on_pad() -> void:
	var high := row >= top_row - 2
	falls += 1
	falls_this_pitch += 1
	minutes += MINUTES_BETWEEN_TRIES
	events.append({"type": "fall", "pad": true, "high": high})
	if falls >= BOULDER_TRIES:
		retreat("That's %d tries. Your fingertips are raw and your arms are done. Come back another day." % falls)
		return
	var fresh := MAX_STAMINA - BOULDER_FATIGUE * falls - (BOULDER_HIGH_FALL if high else 0)
	row = 0
	col = COLUMNS / 2
	last_dx = 0
	pump = 0
	chalk_moves = 0
	chalked_this_pitch = false
	pending = {}
	_rested_rows = {}
	_shaken_rows = {}
	stamina = fresh
	var left := tries_left()
	if high:
		message = "You come off the top and land hard on the pad. The spotter keeps you off the rocks. %d %s left." % [left, "try" if left == 1 else "tries"]
	else:
		message = "You drop onto the pad. Brush the holds, chalk up, go again. %d %s left." % [left, "try" if left == 1 else "tries"]


## At the top of a pitch. On a big wall with a haul bag, the bag comes up
## before the next pitch: on the screen ([member interactive]) that's a
## "haul" check (HaulCheck) left pending, which [method resolve_crux] settles;
## otherwise it takes MINUTES_PER_HAUL.
func _finish_pitch() -> void:
	var stuck := 0
	for piece in protection:
		if piece.get("quality", "") == "over":
			stuck += 1
	_clean_note = ""
	if stuck > 0:
		minutes += STUCK_MINUTES * stuck
		_clean_note = " Your second fights the over-cammed %s out (+%d min)." % ["piece" if stuck == 1 else "pieces", STUCK_MINUTES * stuck]
		events.append({"type": "stuck", "count": stuck})
	if needs_haul() and interactive:
		pending = {"kind": "haul", "name": "Haul the bag", "row": row, "cell": Vector2i(col, row),
			"index": 1, "count": 1, "tries": 0, "pumped": false, "window": 0.0}
		message = "Belay ledge. Haul the bag up before you lead on."
		events.append({"type": "haul_start"})
		return
	_next_pitch(MINUTES_PER_HAUL if needs_haul() else 0)


## True at the top of a pitch on a big wall with a haul bag, with more
## pitches to come: the bag has to come up.
func needs_haul() -> bool:
	return route.nights > 0 and has_haul_bag and pitch + 1 < route.pitches.size()


## Snags the bag catches on, hauling up this pitch (see HaulCheck).
func haul_snags() -> int:
	return 2 if int(spec.get("diff", 2)) >= HAUL_SECOND_SNAG else 1


## Finishes a haul: "perfect" is a clean one, "good" a fair one, "slip" a
## slow, sloppy one. Then on to the next pitch (or the night).
func _resolve_haul(result: String) -> void:
	pending = {}
	events.append({"type": "haul", "result": result})
	var mins := MINUTES_PER_HAUL
	if result == "perfect":
		mins = MINUTES_PER_HAUL_CLEAN
	elif result == "slip":
		mins = MINUTES_PER_HAUL_SLOPPY
		stamina = maxi(stamina - SLOPPY_HAUL_STAMINA, 1)
	message = ""
	_next_pitch(mins)
	_check_storm()


## On to the next pitch, or the top. [param haul_minutes] is how long the
## bag took to haul (0 if there's no bag).
func _next_pitch(haul_minutes: int) -> void:
	pitch += 1
	events.append({"type": "pitch_done", "pitch": pitch})
	if pitch >= route.pitches.size():
		status = Status.TOPPED_OUT
		message = "You top out!"
		events.append({"type": "topout"})
		return
	var finished_spec := spec
	var haul_note := ""
	if haul_minutes > 0:
		minutes += haul_minutes
		haul_note = " You haul the bag (+%d min)." % haul_minutes
	haul_note += _clean_note
	_clean_note = ""
	if _night_after(finished_spec):
		if not _bivy(finished_spec.get("bivy", "ledge")):
			return
	stamina = mini(stamina + BELAY_REST + (DEVICE_REST if has_device else 0) + int(Perks.bonus("leonards_belay")) + (Camp.STRING_LIGHTS_REST if Camp.has("string_lights") else 0), MAX_STAMINA)
	_start_pitch()
	message = ("Belay ledge. Pitch %d of %d." % [pitch + 1, route.pitches.size()] + haul_note) if message == "" else message + haul_note
	var note := crack_note()
	if note != "":
		message += " " + note


func _night_after(finished_spec: Dictionary) -> bool:
	if route.nights <= 0 or nights_spent >= route.nights:
		return false
	# Routes mark where the nights fall ("bivy" in the profile); otherwise an
	# equal share of pitches.
	var marked := false
	for i in route.pitches.size():
		if ClimbProfiles.pitch_spec(route, i).has("bivy"):
			marked = true
	if marked:
		return finished_spec.has("bivy")
	var pitches_per_day := ceili(route.pitches.size() / float(route.nights + 1))
	return pitch % pitches_per_day == 0


## Spends a night on the wall, eating the smallest real meal in the pack, and
## wakes at [constant WAKE_MINUTES] the next morning. Returns false if there's
## no real meal to eat.
func _bivy(place: String) -> bool:
	var cold := not has_portaledge and place != "ledge"
	var meal_id := ""
	for id in FoodDB.edible_in_inventory():
		var energy := FoodDB.energy(id)
		if energy < BIVY_MEAL_ENERGY:
			continue
		# On a cold night, a Warming meal beats a smaller one.
		var warm := cold and _warms(id)
		var best_warm := cold and meal_id != "" and _warms(meal_id)
		if meal_id == "" or (warm and not best_warm) or (warm == best_warm and energy < FoodDB.energy(meal_id)):
			meal_id = id
	if meal_id == "":
		retreat("Night is falling and you have no real meal for the wall. You rappel down hungry.")
		return false
	var warmed := _warms(meal_id) or boosts.has("warming") or has_puffy
	Inventory.remove(meal_id)
	nights_spent += 1
	stamina = MAX_STAMINA if (not cold or warmed) else COLD_NIGHT_STAMINA
	_take_effect(meal_id)
	minutes += minutes_until_morning()
	var item := ItemDB.get_item(meal_id)
	var meal := item.display_name if item else meal_id
	message = "You spend the night on the wall and eat %s. You wake up rested." % meal
	if cold and not warmed:
		message = "You spend a long cold night on the wall and eat %s. You wake up stiff. A down jacket would help." % meal
	elif cold and has_puffy and not _warms(meal_id):
		message = "You spend the night on the wall in your puffy and eat %s. You wake up warm and rested." % meal
	events.append({"type": "bivy", "night": nights_spent, "place": place, "meal": meal})
	return true


## True if [param item_id] is a meal that keeps you warm (see Cooking).
func _warms(item_id: String) -> bool:
	return Cooking.is_meal(item_id) and Cooking.meal_effect(item_id).effect == "warming"


## Game minutes from now until 6:30 the next morning (or this morning, if it's
## still the small hours).
func minutes_until_morning() -> int:
	var now := posmod(start_minutes + minutes, 24 * 60)
	return WAKE_MINUTES - now if now < WAKE_MINUTES else 24 * 60 + WAKE_MINUTES - now


## About how long a route takes in game minutes, without any nights on the
## wall: every move, plus the belay, the shake-outs and the odd fall on each
## pitch.
static func estimate_minutes(r: RouteData) -> int:
	var total := 0
	for i in r.pitches.size():
		var pitch_spec := ClimbProfiles.pitch_spec(r, i)
		total += int(pitch_spec.rows) * MINUTES_PER_MOVE + ESTIMATE_PER_PITCH + ESTIMATE_PER_GRADE * int(pitch_spec.diff)
	return total


## True if a one-day route started at [param clock_minutes] (GameClock.minutes)
## would still be going at the 2 AM curfew.
static func starts_too_late(r: RouteData, clock_minutes: int, takes := -1) -> bool:
	# The new climbing keeps its own clock (boulders are over in minutes).
	# The old climbing screen passes its own estimate as [param takes].
	if takes < 0:
		takes = WallPlan.estimate_minutes(r) if not r.boulder and ClimbV2.enabled_for(r.id) else estimate_minutes(r)
	return r.nights == 0 and clock_minutes + takes > GameClock.PASS_OUT_HOUR * 60


## True if the route has bolts or old pitons to clip on some pitch.
func route_has_fixed_pieces() -> bool:
	if _has_fixed < 0:
		_has_fixed = 1 if route.protection == "bolts" else 0
		for i in route.pitches.size():
			var pitch_spec := ClimbProfiles.pitch_spec(route, i)
			if pitch_spec.get("bolts", "") == "line" or not pitch_spec.get("pins", []).is_empty():
				_has_fixed = 1
	return _has_fixed == 1


func _start_pitch() -> void:
	row = 0
	col = COLUMNS / 2
	last_dx = 0
	cams_left = cams_per_pitch
	_refill_rack()
	solid_this_pitch = 0
	_check = null
	quickdraws_left = quickdraws_per_pitch
	protection_row = 0
	falls_this_pitch = 0
	_saved_this_pitch = false
	placed_cams.clear()
	clipped_bolts.clear()
	protection.clear()
	chalk_moves = 0
	chalked_this_pitch = false
	pending = {}
	_booty_tried_row = -1
	_rested_rows = {}
	_shaken_rows = {}
	pump = 0
	last_hand = ""
	spec = ClimbProfiles.pitch_spec(route, pitch)
	top_row = int(spec.rows)
	_width_rng.seed = _rng.seed + 7919 * (pitch + 1)
	_generate_holds()
	_place_booty()
	# How each hold is taken by hand and foot (see HoldShape).
	HoldShape.tag(holds, style())
	events.append({"type": "pitch_start", "pitch": pitch, "name": spec.name})


## Columns that have holds on this pitch.
func allowed_cols() -> Array:
	var cols: Array = spec.get("cols", [])
	if cols.is_empty():
		cols = range(COLUMNS)
	return cols


func _crack_chance() -> float:
	if spec.has("cracks"):
		return float(spec.cracks)
	return 0.0 if is_bolted() else 0.3


func _generate_holds() -> void:
	holds = {}
	line = {}
	_path = {}
	bolts = {}
	bolt_kinds = {}
	var difficulty := int(spec.diff)
	var cols := allowed_cols()
	var path := {}
	var ledge := {}
	for c in COLUMNS:
		ledge[c] = {"cost": 0, "crack": false}
	holds[0] = ledge
	holds[top_row] = ledge.duplicate(true)
	if spec.has("problem"):
		_authored_holds(difficulty)
		return
	var path_col := clampi(COLUMNS / 2, cols.min(), cols.max())
	var st := style()
	for r in range(1, top_row):
		var rowd := {}
		if st == "dike":
			# The dike snakes across the face; the line follows it.
			var sign := -1.0 if pitch % 2 == 1 else 1.0
			var target := 2.0 + sign * 1.7 * sin(r * 0.55) * minf(r / 2.0, 1.0)
			# ...one column at a time, so it stays within reach.
			path_col = clampi(clampi(roundi(target), path_col - 1, path_col + 1), cols.min(), cols.max())
		else:
			# A guaranteed line: each row has a hold within reach of the one below.
			path_col = clampi(path_col + _rng.randi_range(-1, 1), cols.min(), cols.max())
		path[r] = path_col
		rowd[path_col] = _make_hold(difficulty, true)
		if st == "chimney":
			# Both walls close in: every column has something to push on.
			for c: int in cols:
				if not rowd.has(c):
					rowd[c] = _make_hold(difficulty, false)
		elif st == "ice" and r % 3 == 0:
			pass # a crevasse bridge: only the line crosses
		else:
			for i in _rng.randi_range(1, 2):
				var c: int = cols[_rng.randi_range(0, cols.size() - 1)]
				if not rowd.has(c):
					rowd[c] = _make_hold(difficulty, false)
		holds[r] = rowd
	line = path
	_remove_dead_ends(difficulty, cols)
	_apply_features(path, difficulty)
	_path = path
	if is_bolted():
		# Bolts sit on the line, so the easy way up passes every one of them.
		var gap := int(spec.get("bolt_gap", BOLT_SPACING))
		for r in range(BOLT_FIRST if gap == BOLT_SPACING else gap, top_row, gap):
			bolts[r] = path[r]
			bolt_kinds[r] = "bolt"
	for r: int in spec.get("pins", []):
		if r > 0 and r < top_row and path.has(r):
			bolts[r] = path[r]
			bolt_kinds[r] = spec.get("pin_kind", "pin")
	# Bolts and pitons were placed where you can let go and clip: the hold
	# beside each one is never a crimp.
	for r: int in bolts:
		var hold: Dictionary = holds[r][path[r]]
		if hold.get("grip", "step") == "crimp" and not hold.get("crux", false):
			hold.grip = "edge"
			hold.cost = _grip_cost(difficulty, "edge")
			hold.erase("hard")
	if _crack_chance() > 0.0 and not is_snow():
		_ensure_cracks(path)
	# Every crack gets its width (rolled apart from the holds, so a seed's
	# wall is the same one it always was).
	for r: int in holds:
		for c: int in holds[r]:
			if holds[r][c].get("crack", false) and not holds[r][c].has("width"):
				holds[r][c]["width"] = _roll_width()


## A boulder problem's holds are the real ones, the same every time: the
## spec's "problem" lists each row's holds, lowest first, as column ->
## {"grip", "cost", and maybe "name"}. Crux points and stances are marked on
## top as usual.
func _authored_holds(difficulty: int) -> void:
	var rows: Array = spec.problem
	for i in rows.size():
		var rowd := {}
		for c: int in rows[i]:
			var h: Dictionary = rows[i][c]
			var hold := {"cost": int(h.cost), "crack": false, "grip": h.get("grip", "edge")}
			if h.has("name"):
				hold["name"] = h.name
			if hold.grip == "crimp":
				hold["hard"] = true
			rowd[c] = hold
		holds[i + 1] = rowd
	_apply_features({}, difficulty)


## Gives every hold at least one hold within reach above it, so the player
## can never climb into a dead end.
func _remove_dead_ends(difficulty: int, cols: Array) -> void:
	for r in range(1, top_row - 1):
		for c: int in holds[r].keys():
			var reachable := false
			for dx in [-1, 0, 1]:
				reachable = reachable or holds[r + 1].has(c + dx)
			if not reachable:
				var nc := clampi(c + _rng.randi_range(-1, 1), cols.min(), cols.max())
				holds[r + 1][nc] = _make_hold(difficulty, false)


## A width for a crack on this pitch (ClimbRack.pitch_widths).
func _roll_width() -> int:
	var widths: Array = ClimbRack.pitch_widths(spec)
	return _width_rng.randi_range(int(widths[0]), int(widths[1]))


## A grip for a new hold on this pitch's style (see [constant GRIPS]).
func _roll_grip(on_line: bool) -> String:
	if style() == "dike" and not on_line:
		return "crimp"
	var mix: Array = GRIPS.get(style(), GRIPS.crack)
	var roll := _rng.randf()
	if roll < float(mix[0]):
		return "jug"
	return "edge" if roll < float(mix[0]) + float(mix[1]) else "crimp"


## What a hold of [param grip] costs on a pitch of [param difficulty].
func _grip_cost(difficulty: int, grip_name: String) -> int:
	var base := 2 + roundi(difficulty * COST_PER_GRADE)
	match grip_name:
		"jug":
			return maxi(base - 2, 2) + _rng.randi_range(0, 1)
		"crimp":
			return base + 1 + _rng.randi_range(0, 1)
	return base - 1 + _rng.randi_range(0, 1)


func _make_hold(difficulty: int, on_line: bool) -> Dictionary:
	var grip_name := _roll_grip(on_line)
	var cost := _grip_cost(difficulty, grip_name)
	var crack := _rng.randf() < _crack_chance()
	var hold := {"cost": cost, "crack": crack, "grip": grip_name}
	match style():
		"knobs":
			hold.cost = maxi(cost - 1, 2)
		"snow":
			hold.cost = 1 + difficulty + _rng.randi_range(0, 2)
			hold.crack = false
			hold["kind"] = "snow"
			hold.grip = "step"
		"ice":
			# Swinging tools is hard on the arms: every hold is an edge.
			hold.cost = 2 + difficulty + _rng.randi_range(0, 3)
			hold.crack = false
			hold["kind"] = "ice"
			hold.grip = "edge"
		"chimney":
			hold.cost = maxi(cost - 1, 3)
		"dike":
			# On the dike it's easy; off it, it's blank slab.
			hold.cost = maxi(cost - 2, 2) if on_line else cost + 2
			hold["dike"] = on_line
			hold.crack = hold.crack and not on_line
		"roof":
			hold.cost = cost
	if hold.grip == "crimp":
		hold["hard"] = true
	return hold


## Marks the crux, stances and fixed ropes the pitch's spec asks for.
func _apply_features(path: Dictionary, difficulty: int) -> void:
	# The pitch's named crux is its hardest move; the other crux points test
	# your timing more than your arms.
	for crux: int in crux_rows():
		var extra := 3 + difficulty if crux == crux_row() else CRUX_POINT_COST
		extra = int(ClimbProfiles.crux_at(spec, crux).get("extra", extra))
		for c: int in holds[crux]:
			var hold: Dictionary = holds[crux][c]
			hold.cost = int(hold.cost) + extra
			hold["crux"] = true
			hold["hard"] = true
			if hold.get("grip", "step") == "jug":
				hold.grip = "edge"
	for r: int in spec.get("rest", []):
		if r > 0 and r < top_row:
			for c: int in holds[r]:
				holds[r][c].cost = 2
				holds[r][c]["rest"] = true
				holds[r][c].erase("hard")
				if holds[r][c].get("grip", "step") != "step":
					holds[r][c].grip = "jug"
	for r: int in spec.get("fixed", []):
		if r > 0 and r < top_row and path.has(r):
			holds[r][path[r]]["fixed"] = true


## Makes sure a careful climber can protect every stretch of DANGEROUS_RUNOUT
## moves, so no pitch is impossible to climb safely: the guaranteed line has a
## crack (or a fixed piece) at least every DANGEROUS_RUNOUT - 1 moves.
func _ensure_cracks(path: Dictionary) -> void:
	var since := 0
	for r in range(1, top_row):
		since += 1
		var c: int = path[r]
		var protectable: bool = holds[r][c].crack or (bolts.has(r) and absi(int(bolts[r]) - c) <= 1)
		if not protectable and since >= DANGEROUS_RUNOUT - 1:
			holds[r][c].crack = true
			protectable = true
		if protectable:
			since = 0


func _nearest_hold_column(r: int, from_col: int) -> int:
	var best := from_col
	var best_distance := COLUMNS + 1
	for c: int in holds.get(r, {}):
		if absi(c - from_col) < best_distance:
			best = c
			best_distance = absi(c - from_col)
	return best


## Takes the events the screen hasn't seen yet.
func take_events() -> Array[Dictionary]:
	var out := events.duplicate()
	events.clear()
	return out
