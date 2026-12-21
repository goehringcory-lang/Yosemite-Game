shader_type canvas_item;
// A cliff wall painting (a region's "...Wall" sprite, drawn over the top of
// its map) while a seam with the next area is open across it: it thins out
// over the seam's band by the same blotchy dither as the painted ground
// there (seasonal_ground.gdshader's seam_keeps), so the next map's ground
// shows through where this map's ground gives way, and the wall's top meets
// the next area in a ragged blend rather than along a ruled line. Otherwise
// it is lit_sprite.gdshader (Seam swaps this in on open, and back on close).

#include "res://assets/shaders/lit.gdshaderinc"

#include "res://assets/shaders/seam_keeps.gdshaderinc"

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
