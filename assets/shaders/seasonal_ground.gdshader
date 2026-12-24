shader_type canvas_item;
// Seasonal grade for a region's painted ground (see scripts/world/seasonal_dressing.gd).
// Works per texture pixel, so the art stays crisp: grass is pulled toward the
// tint (gold in fall, cool blue-grey in winter), everything else is nudged,
// water is left alone, frost whitens scattered pixels, and lying snow
// (0 bare to 1 white, from Seasons.snow_cover) covers the ground in drifts
// that grow together as it deepens, leaving the ploughed asphalt and the
// open water dark.
//
// The painted water is redrawn here in clean steps of depth (water_art_color),
// the same in every area, so a river keeps its colour from one map to the
// next. What moves on it (currents, reflections, ice) is water_surface's.

// With a normal map (tools/normals), real lights shade the painted ground's
// relief too (see lit.gdshaderinc). Without one the normal is flat and the
// ground is lit as before.
#include "res://assets/shaders/lit.gdshaderinc"
// Gusts cross the grass: a band of blades catching the light, moving with
// the wind (scripts/world/wind.gd). gust_grass is how bright (0 none).
#include "res://assets/shaders/wind.gdshaderinc"

uniform float gust_grass : hint_range(0.0, 1.0) = 1.0;
// where in the world this pixel of ground lies
varying vec2 world_px;

uniform vec3 tint : source_color = vec3(1.0);
uniform float tint_amount : hint_range(0.0, 1.0) = 0.0;
uniform float desaturate : hint_range(0.0, 1.0) = 0.0;
uniform float frost : hint_range(0.0, 1.0) = 0.0;
// the painted wildflower dots are painted over with this colour (alpha 0 keeps them)
uniform vec4 flower_fill : source_color = vec4(0.0);
uniform vec3 frost_color : source_color = vec3(0.9, 0.94, 0.97);
uniform float snow : hint_range(0.0, 1.0) = 0.0;
// Water that dries up as the snowmelt runs out (see seasonal_falls.gd): in
// dry_rect (texture pixels), dry_amount of the painted water gives way to a
// bed of pale cobbles (dry_kind 0, a creek) or to sand and sedge meadow
// (dry_kind 1, Mirror Lake in late summer), leaving pools in the deepest spots.
uniform vec4 dry_rect = vec4(0.0);
uniform float dry_amount : hint_range(0.0, 1.0) = 0.0;
uniform int dry_kind = 0;
// A seam with the next area (see scripts/world/seam.gd): the two maps overlap
// in a band along the edge, and there each pixel of ground belongs to one map
// or the other, in torn patches (torn()) that give this map less of the band
// the nearer its own edge, so the two grounds mingle instead of meeting on a
// line.
// seam_band: x the coordinate across the edge (texture pixels) of this map's
// own edge, y of the band's inner side; seam_axis 0 for an east or west edge
// (x across), 1 for north or south. seam_span: where along the edge the other
// map has ground. seam_origin: one spot both maps agree on, so their patches
// line up; seam_flip: one map takes them as they are, the other inverted.
uniform bool seam_on = false;
uniform vec2 seam_band = vec2(0.0);
uniform int seam_axis = 0;
uniform vec2 seam_span = vec2(0.0);
uniform vec2 seam_origin = vec2(0.0);
uniform bool seam_flip = false;
// The edges this map, drawn over the areas laid out round it (World's atlas
// extras), lets them show through: per edge x its own edge and y the band's
// inner side across it, z..w where along it the other map has ground (all in
// texture pixels); edge_axis 0 for an east or west edge. Only this map thins
// out (the other lies whole beneath), so corners where three meet stay whole.
uniform int edge_count = 0;
uniform vec4 edge_band[8];
uniform int edge_axis[8];
// The lying snow near an edge this map shares with an area laid out beside
// it eases halfway to that area's snow (snow_edge_other) by the edge, so a
// high area's snow doesn't end on a straight line against a lower one's bare
// ground (scripts/world/seasonal_dressing.gd). Per edge, in the region's own
// pixels (world_px - snow_origin): x the edge, y the way into this map (+1 or
// -1), z..w where along it the other area lies; snow_edge_axis 0 for an east
// or west edge.
uniform int snow_edge_count = 0;
uniform vec4 snow_edge[8];
uniform int snow_edge_axis[8];
uniform float snow_edge_other[8];
uniform vec2 snow_origin = vec2(0.0);
// The ground carried on past the map's edges under the woods there (see
// scripts/world/ground_apron.gd), when apron_reach is over 0: only what lies
// off the map, as far as that many pixels, and only where this map's edge is
// the nearest (apron_other: the other maps' left, top, right and bottom).
uniform float apron_reach = 0.0;
// (the open part of its top, right, bottom and left edge, from and to along
// it; none where they are the same)
uniform vec2 apron_open[4];
uniform int apron_count = 0;
uniform vec4 apron_other[8];
// how far in from the edge (world pixels) the snow eases
const float SNOW_EDGE_REACH = 720.0;
// Hot, dry afternoons. Zero outside summer and on Low graphics.
uniform float heat : hint_range(0.0, 1.0) = 0.0;

// Rain on the ground (Seasons.wetness, 0 dry to 1 soaked): paving, dirt and
// sand darken and deepen in colour, puddles gather in blotches on the bare
// ground (never on grass) holding a dull sky, and while it is still raining
// (rain, how hard) rings spread on the puddles and on open water. Puddles
// linger the morning after a rainy day and dry out by late morning.
uniform float wet : hint_range(0.0, 1.0) = 0.0;
uniform float rain : hint_range(0.0, 1.0) = 0.0;
uniform vec3 puddle_sky : source_color = vec3(0.6, 0.63, 0.66);
const vec3 SNOW = vec3(0.95, 0.97, 1.0);
const vec3 SNOW_SHADE = vec3(0.76, 0.83, 0.93);
// Refracted light on the painted bed (0 leaves the water still).
uniform float water_shimmer : hint_range(0.0, 1.0) = 0.0;

// dark, grey paving: asphalt (Tuolumne's sun-faded Tioga Road is paler: grey up to 0.42)
float paved(vec3 c) {
	float lum = dot(c, vec3(0.299, 0.587, 0.114));
	float mx = max(c.r, max(c.g, c.b));
	float sat = (mx - min(c.r, min(c.g, c.b))) / max(mx, 0.001);
	return max(step(lum, 0.32) * step(sat, 0.18), step(lum, 0.422) * step(sat, 0.08));
}

// A trail's tread: the painted ground's trail colours (the "trail" ramp in
// tools/art32/ground32/ramps.py, used for nothing else but road shoulders).
const vec3 TRAIL_RAMP[8] = vec3[8](vec3(91.0, 63.0, 47.0), vec3(118.0, 84.0, 60.0), vec3(143.0, 108.0, 71.0), vec3(166.0, 134.0, 86.0), vec3(189.0, 157.0, 105.0), vec3(210.0, 178.0, 128.0), vec3(228.0, 198.0, 153.0), vec3(241.0, 215.0, 177.0));
bool trail_tread(vec3 c) {
	vec3 q = floor(c * 255.0 + 0.5);
	for (int i = 0; i < 8; i++) {
		if (distance(q, TRAIL_RAMP[i]) < 0.5) return true;
	}
	return false;
}

// A bike path's asphalt and dashes: the "path" ramp in the same file, the only
// one whose every step has two more red than green and two more green than blue.
bool path_tread(vec3 c) {
	vec3 q = floor(c * 255.0 + 0.5);
	return (abs(q.r - q.g - 2.0) < 0.5 && abs(q.g - q.b - 2.0) < 0.5)
			|| distance(q, vec3(205.0, 167.0, 90.0)) < 0.5 || distance(q, vec3(171.0, 143.0, 92.0)) < 0.5;
}

// A footbridge's decking and rails: the "wood" ramp in the same file, used
// for nothing else on the ground.
const vec3 WOOD_RAMP[7] = vec3[7](vec3(42.0, 27.0, 20.0), vec3(71.0, 48.0, 31.0), vec3(95.0, 65.0, 41.0), vec3(120.0, 84.0, 52.0), vec3(143.0, 106.0, 68.0), vec3(166.0, 129.0, 86.0), vec3(185.0, 152.0, 104.0));
bool wood_deck(vec3 c) {
	vec3 q = floor(c * 255.0 + 0.5);
	for (int i = 0; i < 7; i++) {
		if (distance(q, WOOD_RAMP[i]) < 0.5) return true;
	}
	return false;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float hue_of(vec3 c) {
	float mx = max(c.r, max(c.g, c.b));
	float d = mx - min(c.r, min(c.g, c.b));
	if (d < 0.0001) return 0.0;
	float h = mx == c.r ? mod((c.g - c.b) / d, 6.0) : (mx == c.g ? (c.b - c.r) / d + 2.0 : (c.r - c.g) / d + 4.0);
	return fract(h / 6.0);
}

// Is it water? How is it drawn? (waterness, water_rich)
#include "res://assets/shaders/painted_water.gdshaderinc"

#include "res://assets/shaders/lake_ice.gdshaderinc"
// How much of the area's lakes is frozen over (Seasons.ice_cover), and the
// flow map (WaterFlow) that tells a stream, which never freezes, from them.
uniform float ice : hint_range(0.0, 1.0) = 0.0;
uniform bool has_flow = false;
uniform sampler2D flow_tex : filter_linear, repeat_disable;
uniform vec2 flow_size = vec2(1.0);

// A wildflower dot's colour: vivid, and neither green, water nor the
// browns of paths and bark.
float flowery(vec3 c) {
	float mx = max(c.r, max(c.g, c.b));
	float sat = (mx - min(c.r, min(c.g, c.b))) / max(mx, 0.001);
	float grass = clamp((c.g - max(c.r, c.b)) * 10.0, 0.0, 1.0);
	float water = waterness(c);
	return step(0.4, sat) * step(0.035, abs(hue_of(c) - 0.09)) * step(0.5, 1.0 - grass) * (1.0 - water);
}

// smooth value noise, for drifts with soft edges
float vnoise(vec2 p) {
	// off the cells' edges by a hair: a pixel lying right on one could take
	// its cell from this side of it and its place in the cell from the other,
	// and the noise jumped there: a thin straight line down through the snow
	p += 0.0005;
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// how deep the snow drifts lie at an art pixel (see the snow in fragment):
// broad, smooth banks a few strides across, lying wider than they are tall
// (small, quick noise here tore the thin snow of early summer into scraps)
float drift(vec2 px) {
	vec2 q = px * vec2(0.84, 1.2);
	return vnoise(q / 29.0) * 0.72 + vnoise(q / 10.5 + 17.0) * 0.28;
}

// Painted rivers, lakes, ponds and creeks, drawn the way hand-made pixel water
// is. The water was painted as a fine checker of two close colours with soft
// ramps toward the shore, which reads grey and fuzzy; here, per art pixel:
// - the checker is averaged out (a 1-2-1 weighting each way takes it out
//   exactly), the colour made richer, and its brightness laid out in a few
//   clean steps, so the depth shows in crisp bands from the shore out;
// - under a bank above the water, its lip throws a dark line and a half-
//   dark one (the edge that stands the bank up out of the water);
// - by the other shores, a pale band of shallows and a rim of white water
//   lapping at the edge, breaking in and out along it.
// The neighbour areas' grounds draw this too, from their own paint, so the
// water matches across an area's edge; and the map's own edge is never
// taken for a shore.
uniform bool water_art = true;
uniform sampler2D lake_wall : filter_linear, repeat_disable;
uniform vec4 basin = vec4(0.0);
uniform vec4 second_basin = vec4(0.0);

// Reflections live in ground coordinates, even with the cliff offscreen.
// The mirrored cliff lies in the water in a few flat tones, cut into level
// bands that slide a pixel or a few to either side, further the nearer they
// lie to you. Gusts break it up more, and rain roughens it further. The
// surface pass still owns nearby sprites, ice and fish rings.
vec3 reflected_wall(vec3 water, vec2 p, vec4 bounds, float t) {
	vec2 uv = (p - bounds.xy) / bounds.zw;
	if (any(lessThan(uv, vec2(0.0))) || any(greaterThan(uv, vec2(1.0)))) {
		return water;
	}
	vec2 edge = min(uv, 1.0 - uv);
	float fade = smoothstep(0.0, 0.16, min(edge.x, edge.y));
	float chop = clamp(wind_strength * 0.5 + rain, 0.0, 1.0);
	float swell = sin(p.y * 0.047 + p.x * 0.006 - t * 0.6);
	float row = sin(p.y * 0.21 + swell * 2.2 + sin(p.x * 0.011 + t * 0.25) * 1.6 - t * 0.9);
	// (in whole pixels, so a slope mirrored in it steps like drawn water)
	float push = floor(row * (0.8 + uv.y * 2.4 + chop * 3.0) + 0.5);
	vec2 at = vec2(uv.x + push / bounds.z, 1.0 - uv.y + swell * 1.5 / bounds.w);
	// Small things (a branch, a crack in the rock) blur away: water keeps
	// only the big shapes, drawn out downward.
	vec2 sx = vec2(3.0 / bounds.z, 0.0);
	vec2 sy = vec2(0.0, 5.0 / bounds.w);
	vec4 wall = texture(lake_wall, at) * 0.28;
	wall += (texture(lake_wall, at - sx) + texture(lake_wall, at + sx)) * 0.18;
	wall += (texture(lake_wall, at - sy) + texture(lake_wall, at + sy)) * 0.18;
	float l = dot(wall.rgb, vec3(0.299, 0.587, 0.114));
	wall.rgb *= floor(l * 7.0 + 0.5) / 7.0 / max(l, 0.05);
	vec3 image_color = water * 0.35 + wall.rgb * vec3(0.36, 0.64, 0.78);
	vec3 c = mix(water, image_color, wall.a * fade * (0.55 - 0.30 * chop) * (1.0 - rain * 0.65));
	// however green the wood it mirrors, it is water, and has to read as
	// water to the surface drawn over it (waterness)
	c.b = max(c.b, c.g);
	c.r = min(c.r, c.g - 0.08);
	return c;
}

bool wa_land(sampler2D tex, vec2 ap, vec2 tp) {
	vec2 uv = (ap * 2.0 + 0.5) * tp;
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) return false;
	vec4 g = texture(tex, uv);
	return g.a > 0.5 && waterness(g.rgb) < 0.5;
}

vec3 water_art_color(sampler2D tex, vec2 uv, vec2 tp, vec3 here, float t) {
	vec2 ap = floor(uv / tp) * 0.5;
	vec3 sum = here * 4.0;
	float n = 4.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			if (x == 0 && y == 0) continue;
			// neighbours a pixel off, weighted 1-2-1 each way: a one pixel
			// checker in the paint cancels exactly
			vec2 q = ap * 2.0 + vec2(float(x), float(y)) + 0.5;
			vec2 quv = q * tp;
			if (quv.x < 0.0 || quv.y < 0.0 || quv.x > 1.0 || quv.y > 1.0) continue;
			vec4 g = texture(tex, quv);
			if (g.a < 0.5 || waterness(g.rgb) < 0.5) continue;
			float k = (x == 0 || y == 0) ? 2.0 : 1.0;
			sum += g.rgb * k;
			n += k;
		}
	}
	vec3 g = sum / n;
	float l = dot(g, vec3(0.299, 0.587, 0.114));
	vec3 c = water_rich(g);
	// a bank right above: its lip's shadow
	if (wa_land(tex, ap - vec2(0.0, 1.0), tp)) {
		return c * vec3(0.56, 0.62, 0.7);
	}
	if (wa_land(tex, ap - vec2(0.0, 2.0), tp)) {
		return c * vec3(0.8, 0.84, 0.88);
	}
	// the other shores: how far to land, every way
	float sd = 4.0;
	vec2 dirs[8] = vec2[](vec2(1.0, 0.0), vec2(-1.0, 0.0), vec2(0.0, 1.0), vec2(0.0, -1.0), vec2(1.0, 1.0), vec2(-1.0, 1.0), vec2(1.0, -1.0), vec2(-1.0, -1.0));
	for (int r = 1; r <= 3; r++) {
		for (int i = 0; i < 8; i++) {
			vec2 d = i < 4 ? dirs[i] * float(r) : dirs[i] * max(float(r) - 1.0, 1.0);
			if (wa_land(tex, ap + d, tp)) {
				sd = float(r);
				break;
			}
		}
		if (sd < 4.0) break;
	}
	// The painting already marks deep channels in darker colours. Let
	// sunlight reveal a jade shelf around every bank and lose the warm
	// wavelengths in deeper water. Keep the bands on the art pixel grid.
	if (sun_light.r > 0.0) {
		float shelf = 1.0 - smoothstep(1.0, 4.0, sd);
		float bed = smoothstep(0.26, 0.58, l);
		float depth = (1.0 - bed) * (1.0 - shelf);
		float light = clamp(sun_light.r * 3.2, 0.0, 1.0);
		c *= mix(vec3(1.0), vec3(0.70, 0.84, 1.04), light * depth);
		// Small pools of refracted light visible through the shallows.
		float ripple = sin(ap.y * 0.68 + sin(ap.x * 0.16 + t) * 1.6 - t * 1.3);
		float glint = smoothstep(0.62, 0.98, ripple);
		c += vec3(0.035, 0.12, 0.085) * light * max(shelf, bed * 0.65) * (0.6 + glint);
	}
	if (sd < 3.5) {
		vec3 shallow = c + (vec3(0.62, 0.9, 0.86) - c) * 0.3;
		c = mix(c, shallow, sd < 2.5 ? 1.0 : 0.5);
		if (sd < 1.5) {
			float lap = sin(ap.x * 0.31 + ap.y * 0.23 + t * 1.6 + 2.0 * sin(ap.x * 0.07 - t * 0.4));
			c = mix(c, vec3(0.9, 0.97, 0.98), lap > 0.25 ? 0.8 : 0.3);
		}
	}
	return c;
}

// The lying snow here: this map's own, eased toward the areas beside it near
// their shared edges (see snow_edge).
float snow_here(vec2 wpx) {
	float s = snow;
	if (snow_edge_count == 0) {
		return s;
	}
	vec2 p = wpx - snow_origin;
	float pull = 0.0;
	float toward = 0.0;
	for (int i = 0; i < snow_edge_count; i++) {
		vec4 e = snow_edge[i];
		float across = snow_edge_axis[i] == 0 ? p.x : p.y;
		float along = snow_edge_axis[i] == 0 ? p.y : p.x;
		float inside = max((across - e.x) * e.y, 0.0);
		// past either end of the shared stretch it fades out as well, so
		// no line runs inward from the corner
		float beyond = max(max(e.z - along, along - e.w), 0.0);
		float w = (1.0 - smoothstep(0.0, SNOW_EDGE_REACH, inside)) * (1.0 - smoothstep(0.0, SNOW_EDGE_REACH * 0.5, beyond));
		pull += w;
		toward += w * 0.5 * (snow + snow_edge_other[i]);
	}
	if (pull <= 0.0) {
		return s;
	}
	// one edge counts in full at its edge; where two meet they share it
	return mix(s, toward / pull, min(pull, 1.0));
}

// 0..1: where one ground gives way to another across a band, in patches with
// torn edges, each a few dozen pixels, so grass and sand meet as they do
// anywhere else on a map (single pixels of one on the other read as static).
float torn(vec2 ap) {
	float n = vnoise(ap / 11.0) * 0.6 + vnoise(ap / 4.0 + 31.0) * 0.28 + vnoise(ap / 1.7 + 7.0) * 0.12;
	return clamp((n - 0.5) * 1.9 + 0.5, 0.0, 0.999);
}

// Does this map keep this pixel of a seam's band (see the uniforms)?
bool seam_keeps(vec2 tpx) {
	float across = seam_axis == 0 ? tpx.x : tpx.y;
	float along = seam_axis == 0 ? tpx.y : tpx.x;
	if (along < seam_span.x || along >= seam_span.y) return true;
	float f = (across - seam_band.x) / (seam_band.y - seam_band.x);
	if (f >= 1.0) return true;
	if (f < 0.0) return false;
	float t = torn(floor(tpx - seam_origin) * 0.5);
	return (seam_flip ? 1.0 - t : t) < f;
}

// Does this map keep this pixel, thinning out over the edges in edge_band?
bool edges_keep(vec2 tpx) {
	for (int i = 0; i < edge_count; i++) {
		vec4 e = edge_band[i];
		float across = edge_axis[i] == 0 ? tpx.x : tpx.y;
		float along = edge_axis[i] == 0 ? tpx.y : tpx.x;
		if (along < e.z || along >= e.w) continue;
		float f = (across - e.x) / (e.y - e.x);
		if (f >= 1.0) continue;
		if (f < 0.0) return false;
		if (torn(floor(tpx) * 0.5) >= f) return false;
	}
	return true;
}

// How far past a box (left, top, right, bottom) a point lies.
float past_box(vec2 p, vec4 box) {
	return length(max(max(box.xy - p, p - box.zw), vec2(0.0)));
}

// The light left on the ground past the edge under the trees there (the same
// fall-off as SeamBackdrop._shade gives them), or -1 where it has given way
// to the woods' own floor. How far past the edge is measured from the parts
// of it that are open.
float apron_light(vec2 tpx, vec2 size) {
	if (past_box(tpx, vec4(0.0, 0.0, size)) <= 0.0) {
		return -1.0;
	}
	float off = 1e6;
	for (int i = 0; i < 4; i++) {
		vec2 span = apron_open[i];
		if (span.y > span.x) {
			vec4 edge = i == 0 ? vec4(span.x, 0.0, span.y, 0.0) : i == 1 ? vec4(size.x, span.x, size.x, span.y)
					: i == 2 ? vec4(span.x, size.y, span.y, size.y) : vec4(0.0, span.x, 0.0, span.y);
			off = min(off, past_box(tpx, edge));
		}
	}
	vec2 ap = floor(tpx) * 0.5;
	float ragged = vnoise(ap / 17.0) * 0.6 + vnoise(ap / 6.0) * 0.4;
	if (off > apron_reach * (0.45 + 0.55 * ragged)) {
		return -1.0;
	}
	for (int i = 0; i < apron_count; i++) {
		if (past_box(tpx, apron_other[i]) + (ragged - 0.5) * 40.0 < off) {
			return -1.0;
		}
	}
	float t = clamp((off - 10.0) / (apron_reach * 0.72) + (ragged - 0.5) * 0.24, 0.0, 1.0);
	return 1.0 - floor(t * 7.0 + 0.5) / 7.0;
}

void vertex() {
	world_px = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	LIT_SUN_VERTEX
}

void fragment() {
	float under_trees = 1.0;
	if (apron_reach > 0.0) {
		under_trees = apron_light(UV / TEXTURE_PIXEL_SIZE, 1.0 / TEXTURE_PIXEL_SIZE);
		if (under_trees < 0.0) {
			discard;
		}
	}
	if (seam_on && !seam_keeps(UV / TEXTURE_PIXEL_SIZE)) {
		discard;
	}
	if (edge_count > 0 && !edges_keep(UV / TEXTURE_PIXEL_SIZE)) {
		discard;
	}
	NORMAL_MAP = texture(normal_map, UV).rgb;
	vec4 c = texture(TEXTURE, UV);
	if (dry_amount > 0.0) {
		vec2 tpx = UV / TEXTURE_PIXEL_SIZE;
		if (tpx.x >= dry_rect.x && tpx.y >= dry_rect.y && tpx.x < dry_rect.x + dry_rect.z && tpx.y < dry_rect.y + dry_rect.w && waterness(c.rgb) > 0.5) {
			// how far this is from the shore: the share of water around it at
			// three distances (shallows dry first, the deepest middle last)
			float depth = 0.0;
			for (int r = 0; r < 3; r++) {
				float reach = 12.0 * pow(2.6, float(r));
				for (int i = 0; i < 8; i++) {
					float a = float(i) * 0.785398 + float(r) * 0.4;
					vec2 at = UV + vec2(cos(a), sin(a)) * reach * TEXTURE_PIXEL_SIZE;
					depth += waterness(texture(TEXTURE, at).rgb) > 0.5 ? 1.0 / 24.0 : 0.0;
				}
			}
			vec2 ap = floor(tpx) * 0.5;
			float wobble = vnoise(ap / 6.0) * 0.16 - 0.08;
			// open water all round reads about 1, the shallows by the shore about
			// a half; and the drying fades out toward the area's edges, so a
			// creek running in narrows instead of stopping at a line
			float inner = clamp((depth - 0.45) / 0.55, 0.0, 1.0);
			vec2 to_edge = min(tpx - dry_rect.xy, dry_rect.xy + dry_rect.zw - tpx);
			float fade = clamp(min(to_edge.x, to_edge.y) / 64.0, 0.0, 1.0);
			float exposed = dry_amount * fade * 1.1 - (inner + wobble);
			if (exposed > 0.0) {
				float h = hash(floor(ap / 2.0));
				if (dry_kind == 0) {
					c.rgb = h < 0.4 ? vec3(0.63, 0.61, 0.56) : (h < 0.75 ? vec3(0.52, 0.5, 0.47) : vec3(0.74, 0.72, 0.66));
				} else if (exposed < 0.14) {
					// a band of damp sand and mud along the shrinking pool
					c.rgb = exposed < 0.05 ? vec3(0.55, 0.49, 0.37) : (h < 0.6 ? vec3(0.76, 0.69, 0.52) : vec3(0.69, 0.62, 0.46));
				} else {
					// sedge meadow, with the odd patch of sand
					c.rgb = vnoise(ap / 5.0) > 0.78 ? vec3(0.72, 0.65, 0.49) : (h < 0.5 ? vec3(0.42, 0.55, 0.27) : vec3(0.36, 0.49, 0.23));
				}
			}
		}
	}
	bool on_water = waterness(c.rgb) > 0.5;
	// the lake's ice: under 0 is open water
	float frozen = -1.0;
	float bank = 0.0;
	if (ice > 0.0 && on_water) {
		bank = ice_shore(TEXTURE, UV, TEXTURE_PIXEL_SIZE);
		frozen = ice_lies(floor(world_px) * 0.5, ice, has_flow ? texture(flow_tex, UV / TEXTURE_PIXEL_SIZE / flow_size).a : 0.0, bank);
	}
	if (water_art && on_water && frozen < 0.0) {
		c.rgb = water_art_color(TEXTURE, UV, TEXTURE_PIXEL_SIZE, c.rgb, TIME);
		if (basin.z > 0.0) {
			vec2 point = floor(UV / TEXTURE_PIXEL_SIZE) + 0.5;
			c.rgb = reflected_wall(c.rgb, point, basin, TIME);
			if (second_basin.z > 0.0) {
				c.rgb = reflected_wall(c.rgb, point, second_basin, TIME);
			}
		}
	}
	float lum = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	float grass = clamp((c.g - max(c.r, c.b)) * 10.0, 0.0, 1.0);
	float water = waterness(c.rgb);
	vec3 rgb = c.rgb;
	float mx = max(c.r, max(c.g, c.b));
	float sat = (mx - min(c.r, min(c.g, c.b))) / max(mx, 0.001);
	// grass takes the tint at full strength, paths and rock at a third
	float k = tint_amount * (0.3 + 0.7 * grass) * (1.0 - water);
	rgb = mix(rgb, tint * (0.35 + lum * 1.05), k);
	rgb = mix(rgb, vec3(dot(rgb, vec3(0.299, 0.587, 0.114))), desaturate * (1.0 - water * 0.7));
	// (green shallows are not grass: streaked, the lake's ice left them bare)
	if (gust_grass > 0.0 && wind_strength > 0.0 && grass > 0.5 && !on_water) {
		// in whole art pixels of the world, so the band is the same one on
		// both sides of a seam; the blades that turn are short streaks lying
		// along the wind, more of them the harder it blows
		vec2 wp = floor(world_px) * 0.5;
		float gust = wind_gust(wp * 2.0, TIME) * min(wind_strength, 1.5);
		float blade = hash(vec2(floor((wp.x + mod(wp.y, 2.0)) / 3.0), wp.y));
		float turned = step(1.0 - gust * 0.38, blade);
		rgb = mix(rgb, rgb * vec3(1.22, 1.18, 1.0) + vec3(0.02, 0.03, 0.0), turned * gust_grass);
		rgb *= 1.0 + 0.06 * gust * gust_grass;
	}
	vec2 px = vec2(0.0);
	float snow_px = snow_here(world_px);
	bool has_px = frost > 0.0 || snow_px > 0.0 || flower_fill.a > 0.0;
	if (has_px) {
		// sized in units of two pixels, cut a pixel at a time
		px = floor(UV / TEXTURE_PIXEL_SIZE) * 0.5;
	}
	if (frost > 0.0) {
		// frost: small clumps of whitened pixels, mostly on grass, hardly on paving
		float n = hash(floor(px / 3.0)) * 0.65 + hash(px) * 0.35;
		float cover = frost * (0.08 + 0.92 * grass) * (1.0 - water);
		float f = step(1.0 - cover, n);
		rgb = mix(rgb, frost_color * (0.85 + lum * 0.25), f * 0.6);
		// Only a few stationary frost crystals catch the moving sun.
		float crystal = hash(px + 83.0);
		float wink = smoothstep(0.93, 1.0, sin(TIME * 1.7 + crystal * 913.0));
		rgb += sun_light * f * step(0.94, crystal) * wink;
	}
	bool snowed = false;
	if (snow_px > 0.0) {
		// drifts lie deepest on bare ground and duff (open meadow melts out
		// first in spring, the snow lasting in the shade); asphalt (dark and grey) is ploughed, and
		// so are the lines painted on it (asphalt an art pixel either side)
		// (Tuolumne's sun-faded Tioga Road is paler: grey up to 0.42)
		float asphalt = paved(c.rgb);
		if (asphalt > 0.5) {
			// a road, not a dark speck: paving reaches a few pixels on both
			// sides one way or the other (the dark corner notches and outlines
			// of lawns and beds used to poke black through the snow)
			vec2 tq = TEXTURE_PIXEL_SIZE * 6.0;
			float across = paved(texture(TEXTURE, UV - vec2(tq.x, 0.0)).rgb) * paved(texture(TEXTURE, UV + vec2(tq.x, 0.0)).rgb);
			float down = paved(texture(TEXTURE, UV - vec2(0.0, tq.y)).rgb) * paved(texture(TEXTURE, UV + vec2(0.0, tq.y)).rgb);
			asphalt = max(across, down);
		}
		if (asphalt < 0.5) {
			vec2 tp = TEXTURE_PIXEL_SIZE * 4.0;
			vec3 a = texture(TEXTURE, UV - vec2(0.0, tp.y)).rgb;
			vec3 b = texture(TEXTURE, UV + vec2(0.0, tp.y)).rgb;
			// (paving both sides, not just something dark: dark turf and
			// duff passed for a road line wherever they were even, and the
			// snow on them broke up into static)
			asphalt = paved(a) * paved(b) * step(distance(a, b), 0.08);
		}
		// A ploughed road is bare while the snow is thin (the late patches of
		// a high-country summer used to lie on the Tioga Road and its
		// bridges); a drift or two creeps back onto it once the snow is deep.
		float ploughed = asphalt * mix(1.0, 0.94, smoothstep(0.55, 0.9, snow_px));
		// (the same on grass and bare ground: weighed per pixel, the tufts
		// of a meadow freckled every drift's edge)
		float lie = snow_px * (1.0 - water) * (1.0 - ploughed);
		bool tread = trail_tread(c.rgb) || path_tread(c.rgb);
		if (tread) {
			// A trail through the snow is a trodden track, never buried, so
			// the way stays plain to follow: open and damp between the late
			// drifts, then a blue-grey trough of packed snow, first in
			// stretches and in deep snow from end to end.
			float deep = smoothstep(0.42, 0.72, snow_px);
			float worn = vnoise(px / 17.0) * 0.75 + vnoise(px / 5.0) * 0.25;
			float packed = step(worn, deep * 1.16 - 0.08);
			vec3 trough = mix(SNOW_SHADE * 0.82, SNOW_SHADE * 0.9, step(0.6, lum));
			rgb = mix(rgb * mix(1.0, 0.92, smoothstep(0.0, 0.3, snow_px)), trough, packed * 0.9);
			snowed = packed > 0.5;
			lie = 0.0;
		}
		if (wood_deck(c.rgb)) {
			// A footbridge stays a bridge: swept planks and rails, with only
			// a dusting of snow caught along the edges of the boards, so the
			// dark wood reads clearly against the drifts on both banks.
			float dust = step(0.62, vnoise(px / 3.0) * 0.6 + hash(px + 7.0) * 0.4) * snow_px * 0.5;
			rgb = mix(rgb * 0.92, SNOW * (0.9 + lum * 0.1), dust);
			snowed = dust > 0.5;
			lie = 0.0;
		}
		// Drifts as clean shapes in whole art pixels (no per-pixel grain), so
		// they read like the rest of the ground's chunky edges.
		float d = drift(px);
		// about a fifth of the ground at 0.2, half at 0.5, and in the depth of
		// winter all of it, with no specks of bare ground left poking through
		float level = 0.78 - 0.62 * lie - 0.24 * smoothstep(0.7, 0.92, lie);
		float edge = d - level;
		if (lie > 0.0 && edge > 0.0) {
			// a bank of snow has a thickness: its lower lip stands in shade,
			// darkest at the foot (the light comes from above), a blue rim
			// runs round the rest of it, and the top lies in broad, faint
			// steps; and the odd glint
			vec3 s;
			if (drift(px + vec2(0.0, 0.5)) <= level) {
				s = SNOW_SHADE * 0.72;
			} else if (drift(px + vec2(0.0, 1.5)) <= level) {
				s = SNOW_SHADE * 0.9;
			} else {
				s = edge < 0.012 ? SNOW_SHADE : mix(SNOW, SNOW_SHADE, floor(clamp(0.62 - d, 0.0, 0.6) * 5.0) / 3.0 * 0.4);
			}
			if (hash(px + 17.0) > 0.994) s = vec3(1.0);
			rgb = s * (0.96 + lum * 0.04);
			snowed = true;
		} else if (lie > 0.0 && drift(px - vec2(0.0, 1.0)) > level) {
			// and it throws a thin shadow on the ground below it
			rgb *= vec3(0.72, 0.76, 0.86);
		}
	}
	// soaked ground (not on a snowy day; and drying toward the snow eased in
	// from a snowy area beside this one, see snow_here, so the wet ground
	// fades out instead of stopping on a line)
	// A ripple in the air above hot exposed stone. Refract just the
	// painted ground so hikers, labels and water stay perfectly stable.
	if (heat > 0.01 && snow_px < 0.01 && sat < 0.24 && water < 0.1 && grass < 0.1 && lum > 0.45) {
		vec2 rock = floor(world_px) * 0.5;
		float wave = sin(rock.y * 0.42 + TIME * 2.1 + sin(rock.x * 0.11 + TIME));
		vec2 offset = vec2(sign(wave), 0.0) * TEXTURE_PIXEL_SIZE * 2.0;
		vec4 nearby = texture(TEXTURE, UV + offset);
		float strength = heat * smoothstep(0.45, 0.8, lum) * smoothstep(0.42, 1.0, abs(wave));
		rgb += clamp(nearby.rgb - c.rgb, vec3(-0.12), vec3(0.12)) * nearby.a * strength * 0.62;
	}
	float wet_here = wet * (1.0 - smoothstep(0.05, 0.35, snow_px));
	if (wet_here > 0.0 && snow < 0.05) {
		float bare = (1.0 - grass) * (1.0 - water);
		// soaked ground: darker and a little richer (grass hardly)
		float soak = wet_here * (0.35 + 0.65 * bare);
		float l2 = dot(rgb, vec3(0.299, 0.587, 0.114));
		rgb = mix(vec3(l2), rgb, 1.0 + 0.25 * soak) * (1.0 - 0.2 * soak);
		// puddles: rounded pools in whole art pixels of the world (so they
		// line up across a seam), on bare, not-too-vivid ground, more of them
		// the wetter it is; a darker rim of mud round each, and the top row
		// of a pool catches the sky (that bright edge is what reads as water)
		vec2 wpx = floor(world_px) * 0.5;
		float pd = vnoise(wpx * vec2(1.0, 1.5) / 12.0) * 0.97 + vnoise(wpx / 4.0) * 0.03;
		float level = 0.88 - 0.1 * wet_here;
		// Smooth wet granite catches the sky in broken horizontal
		// streaks. Rough soil absorbs the rain and stays matte.
		float stone = bare * (1.0 - smoothstep(0.08, 0.33, sat)) * smoothstep(0.26, 0.6, lum);
		float gloss = smoothstep(0.45, 0.79, vnoise(wpx / vec2(15.0, 2.0) + pd));
		rgb = mix(rgb, max(rgb, puddle_sky), stone * wet_here * gloss * 0.42);
		bool can_pool = grass < 0.3 && water < 0.3 && sat < 0.5;
		if (can_pool && pd > level) {
			float pd_up = vnoise((wpx - vec2(0.0, 1.0)) * vec2(1.0, 1.5) / 12.0) * 0.97 + vnoise((wpx - vec2(0.0, 1.0)) / 4.0) * 0.03;
			vec3 deepened = rgb * 0.7;
			float sky = vnoise(wpx / vec2(32.0, 8.0) + vec2(TIME * 0.025, 0.0));
			vec3 pool = mix(deepened, puddle_sky * (0.65 + sky * 0.5), 0.42);
			if (pd_up <= level) pool = mix(pool, puddle_sky, 0.6);
			rgb = pool;
			// rain rings: in each 8 art pixel cell now and then a drop lands and
			// a one-pixel ring spreads out from it
			if (rain > 0.0) {
				vec2 cell = floor(wpx / 8.0);
				float ph = hash(cell + 3.1);
				float cycle = floor(TIME * 1.6 + ph);
				float t = fract(TIME * 1.6 + ph);
				vec2 drop = cell * 8.0 + 3.0 + floor(vec2(hash(cell + cycle), hash(cell + cycle + 9.0)) * 2.0);
				float d = length(wpx - drop);
				if (hash(cell + cycle * 1.37) < 0.35 + 0.5 * rain && abs(d - t * 2.5) < 0.3 && t < 0.85) {
					rgb = mix(rgb, puddle_sky * 1.15, 0.6 * (1.0 - t));
				}
			}
		} else if (can_pool && pd > level - 0.025) {
			// a dark wet rim of mud round each puddle
			rgb *= 0.85;
		}
		if (rain > 0.0 && water > 0.5) {
			vec2 wpx = floor(world_px) * 0.5;
			vec2 cell = floor(wpx / 8.0);
			float ph = hash(cell + 5.7);
			float cycle = floor(TIME * 1.3 + ph);
			float t = fract(TIME * 1.3 + ph);
			vec2 drop = cell * 8.0 + 3.0 + floor(vec2(hash(cell + cycle), hash(cell + cycle + 4.0)) * 2.0);
			float r = t * 2.5;
			float d = length(wpx - drop);
			if (hash(cell + cycle * 1.71) < 0.25 + 0.45 * rain && abs(d - r) < 0.3 && t < 0.85) {
				rgb += vec3(0.09, 0.11, 0.12) * (1.0 - t);
			}
		}
	}
	if (water_shimmer > 0.0 && water > 0.5 && sun_light.r > 0.0 && frozen < 0.0) {
		// Crossing ripples focus the light into thin, wandering lines on
		// the pale stones. In the dark channel only surface reflections show.
		vec2 ap = floor(world_px) * 0.5;
		float swell = sin(ap.x * 0.057 + ap.y * 0.073 + TIME * 0.48);
		float a = sin(ap.x * 0.17 + ap.y * 0.12 + swell * 2.3 - TIME * 0.85);
		float b = sin(ap.y * 0.32 - ap.x * 0.09 + swell * 1.7 + TIME * 0.63);
		float caustic = 1.0 - smoothstep(0.055, 0.23, abs(a + b * 0.76));
		float bed = smoothstep(0.27, 0.62, lum);
		rgb += sun_light * vec3(0.19, 0.21, 0.16) * caustic * bed * water_shimmer;
	}
	if (flower_fill.a > 0.0 && !snowed) {
		float flower = flowery(c.rgb);
		if (flower > 0.5) {
			// a dot, not a patch: olive dry-turf pockets and sedge flats are
			// the same colour, and filled whole they showed as green blots
			// lying on top of winter snow
			vec2 tq = TEXTURE_PIXEL_SIZE * 6.0;
			float around = flowery(texture(TEXTURE, UV + vec2(tq.x, 0.0)).rgb) + flowery(texture(TEXTURE, UV - vec2(tq.x, 0.0)).rgb)
				+ flowery(texture(TEXTURE, UV + vec2(0.0, tq.y)).rgb) + flowery(texture(TEXTURE, UV - vec2(0.0, tq.y)).rgb);
			flower *= step(around, 1.5);
		}
		// a season turning over fills the dots one by one (flower_fill.a
		// eases from 0 to 1 over the last week)
		if (flower > 0.5 && hash(px + vec2(17.0, 5.0)) < flower_fill.a) {
			rgb = flower_fill.rgb * (0.9 + 0.2 * hash(px));
		}
	}
	if (frozen >= 0.0) {
		vec2 ap = floor(world_px) * 0.5;
		rgb = ice_look(ap, frozen, bank, snow_px);
		// the sun glitters on the frost
		rgb += sun_light * 0.4 * step(0.9965, ice_hash(ap + floor(TIME * 0.7)));
	}
	rgb *= mix(vec3(0.2, 0.27, 0.3), vec3(1.0), under_trees);
	lit_sun_gain = lit_sun(NORMAL_MAP);
	COLOR = vec4(rgb * lit_sun_gain, c.a);
}


void light() {
	LIGHT = lit_light(NORMAL, LIGHT_DIRECTION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, LIGHT_ENERGY, vec4(COLOR.rgb / lit_sun_gain, COLOR.a));
}
