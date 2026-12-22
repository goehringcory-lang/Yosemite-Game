class_name LookLight
extends RefCounted
## The light on the v2 climbing wall at an hour and in a kind of weather: pure
## arithmetic, no nodes, so the wall's shader, the climber, the valley behind
## and the tests all take it from one place.
##
## The rock keeps its own midday colours; light is two colours laid over them.
## [code]sun[/code] is what direct sun does to it (white at noon, gold late,
## rose at the very end) and [code]shade[/code] what open sky does (blue by
## day, violet at dusk, moonlit at night). Where the one stops and the other
## starts is the light line: the sun reaches the top of a face first and works
## down it, and in the evening the shade climbs from the ground and the top of
## the route keeps the last of it. When it does is the route's own aspect
## (ClimbProfiles "sun"), the same hours the climbing rules use.

## hour, sun (r, g, b), shade (r, g, b).
const KEYS := [
	[0.0, Color(0.9, 0.5, 0.42), Color(0.25, 0.29, 0.47)],
	[4.8, Color(0.9, 0.5, 0.42), Color(0.27, 0.3, 0.48)],
	[5.7, Color(0.96, 0.6, 0.5), Color(0.42, 0.42, 0.6)],
	[6.4, Color(1.0, 0.72, 0.58), Color(0.59, 0.57, 0.76)],
	[7.5, Color(1.03, 0.88, 0.72), Color(0.65, 0.69, 0.86)],
	[9.0, Color(1.02, 0.97, 0.9), Color(0.69, 0.76, 0.92)],
	[12.0, Color(1.0, 1.0, 1.0), Color(0.72, 0.79, 0.94)],
	[16.0, Color(1.02, 0.97, 0.88), Color(0.7, 0.76, 0.92)],
	[17.5, Color(1.04, 0.87, 0.67), Color(0.66, 0.68, 0.85)],
	[18.5, Color(1.04, 0.74, 0.55), Color(0.58, 0.57, 0.77)],
	[19.2, Color(1.0, 0.63, 0.55), Color(0.45, 0.43, 0.63)],
	[19.8, Color(0.85, 0.46, 0.46), Color(0.36, 0.36, 0.56)],
	[20.6, Color(0.7, 0.4, 0.46), Color(0.27, 0.31, 0.49)],
	[24.0, Color(0.9, 0.5, 0.42), Color(0.25, 0.29, 0.47)],
]
## The sun is over the horizon between these hours, coming and going over FADE.
const SUNRISE := 6.0
const SUNSET := 19.6
const FADE := 0.35
## Hours the light line takes to pass down (or up) a whole route.
const LINE_HOURS := 1.4
## A face still in the sun this late in the day keeps it until it sets.
const WEST_FACING := 17.0


## The two lights at [param h] under [param cover] cloud (0 clear .. 1 a lid of
## it): {"sun", "shade" (Color), "direct" (0..1, how much sun gets through),
## "low" (0..1, how near the horizon the sun is)}.
static func at(h: float, cover := 0.0) -> Dictionary:
	h = fposmod(h, 24.0)
	var sun: Color = KEYS[0][1]
	var shade: Color = KEYS[0][2]
	for i in KEYS.size() - 1:
		if h >= KEYS[i][0] and h <= KEYS[i + 1][0]:
			var t := (h - float(KEYS[i][0])) / (float(KEYS[i + 1][0]) - float(KEYS[i][0]))
			sun = (KEYS[i][1] as Color).lerp(KEYS[i + 1][1], t)
			shade = (KEYS[i][2] as Color).lerp(KEYS[i + 1][2], t)
			break
	var up := smoothstep(SUNRISE - FADE, SUNRISE + FADE, h) * (1.0 - smoothstep(SUNSET - FADE, SUNSET + FADE, h))
	var direct := up * (1.0 - smoothstep(0.45, 0.85, cover))
	# Under cloud the light is grey and comes from everywhere: colder than sun,
	# flatter and less blue than clear shade, and dimmer the thicker it gets.
	var grey := shade.get_luminance()
	var flat := Color(grey * 1.02, grey * 1.05, grey * 1.13) * lerpf(1.08, 0.86, clampf((cover - 0.6) / 0.4, 0.0, 1.0))
	shade = shade.lerp(flat, smoothstep(0.35, 0.9, cover) * 0.85)
	shade.a = 1.0
	return {"sun": sun, "shade": shade, "direct": direct,
		"low": maxf(1.0 - smoothstep(6.2, 8.6, h), smoothstep(16.6, 18.6, h))}


## Where the light line stands at [param h] on a face the sun is on between
## the hours [param span]: the share of the route's height (0 foot, 1 top)
## above which it's in the sun. Below 0 the whole route is lit, above 1 none.
static func line(h: float, span: Array) -> float:
	h = fposmod(h, 24.0)
	if span.size() < 2 or float(span[1]) <= float(span[0]):
		return 2.0
	var from := float(span[0])
	var to := float(span[1])
	if to >= WEST_FACING:
		to = SUNSET - 0.2
	var half := LINE_HOURS * 0.5
	# A little past each end, so the ragged edge clears the route too.
	var coming := lerpf(1.15, -0.15, clampf((h - from + half) / LINE_HOURS, 0.0, 1.0))
	var going := lerpf(-0.15, 1.15, clampf((h - to + half) / LINE_HOURS, 0.0, 1.0))
	var at_line := maxf(coming, going)
	return -1.0 if at_line <= -0.15 else (2.0 if at_line >= 1.15 else at_line)


## The light standing at height share [param f] of the route with the line at
## [param at_line]: 0 in shade .. 1 in sun.
static func lit(f: float, at_line: float) -> float:
	return smoothstep(-0.03, 0.03, f - at_line)
