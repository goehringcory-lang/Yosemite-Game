shader_type canvas_item;
// A cliff wall painting (a region's "...Wall" sprite, drawn over the top of
// its map) while a seam with the next area is open across it: it thins out
// over the seam's band by the same blotchy dither as the painted ground
// there (seasonal_ground.gdshader's seam_keeps), so the next map's ground
// shows through where this map's ground gives way, and the wall's top meets
// the next area in a ragged blend rather than along a ruled line. Otherwise
// it is lit_sprite.gdshader (Seam swaps this in on open, and back on close).

#include "res://assets/shaders/lit.gdshaderinc"

uniform vec2 seam_band = vec2(0.0);
uniform int seam_axis = 0;
uniform vec2 seam_span = vec2(0.0);
uniform vec2 seam_origin = vec2(0.0);
uniform bool seam_flip = false;

float seam_hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float seam_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(seam_hash(i), seam_hash(i + vec2(1.0, 0.0)), f.x), mix(seam_hash(i + vec2(0.0, 1.0)), seam_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// The same test as seasonal_ground.gdshader's seam_keeps.
bool seam_keeps(vec2 tpx) {
	float across = seam_axis == 0 ? tpx.x : tpx.y;
	float along = seam_axis == 0 ? tpx.y : tpx.x;
	if (along < seam_span.x || along >= seam_span.y) return true;
	float f = (across - seam_band.x) / (seam_band.y - seam_band.x);
	if (f >= 1.0) return true;
	if (f < 0.0) return false;
	vec2 ap = floor((tpx - seam_origin) * 0.5);
	float t = clamp(seam_noise(ap / 5.0) * 0.65 + seam_hash(ap) * 0.35, 0.0, 0.999);
	return (seam_flip ? 1.0 - t : t) < f;
}

void vertex() {
	LIT_SUN_VERTEX
}

void fragment() {
	if (!seam_keeps(UV / TEXTURE_PIXEL_SIZE)) {
		discard;
	}
	COLOR = texture(TEXTURE, UV);
	NORMAL_MAP = texture(normal_map, UV).rgb;
	lit_sun_gain = lit_sun(NORMAL_MAP);
	COLOR.rgb *= lit_sun_gain;
}

void light() {
	LIGHT = lit_light(NORMAL, LIGHT_DIRECTION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, LIGHT_ENERGY, vec4(COLOR.rgb / lit_sun_gain, COLOR.a));
}
