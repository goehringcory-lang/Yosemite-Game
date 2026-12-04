shader_type canvas_item;
// For a node that draws its animals frame by frame off a sheet in _draw()
// (Critters, the Wanderers, Falcons) rather than as Sprite2Ds: the sheet's
// frames are shaded by its normal map like any lit sprite (lit.gdshaderinc),
// and everything else the node draws (its shadows, a dipper's rock, a
// butterfly off another sheet) just has the sun's canvas lift taken back
// out, so it sits in the light the same as the painted ground.
//
// Without this, an animal was one of the few unlit things left in the world,
// and in the sun stood up to half again as bright as the ground and trees
// round it (SunLight lifts the whole canvas by 1 + the sun, and only the lit
// shaders take that back out): a gray squirrel came out nearly white.
//
// The frames are mirrored with draw_set_transform, which Godot bakes into the
// vertices, not MODEL_MATRIX, so lit_sun_local can't see it; a mirrored frame
// is told by its UVs running backward across the screen, and its normals are
// turned round to match.

#include "res://assets/shaders/lit.gdshaderinc"

// The sheet's size in pixels, to tell its frames from everything else.
uniform vec2 sheet_size = vec2(0.0);

varying float on_sheet;

void vertex() {
	LIT_SUN_VERTEX
}

void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	bool sheet = abs(size.x - sheet_size.x) < 0.5 && abs(size.y - sheet_size.y) < 0.5;
	// (COLOR comes in as the texture times the modulate already)
	vec3 nmap = vec3(0.5, 0.5, 1.0);
	if (sheet) {
		nmap = texture(normal_map, UV).rgb;
		if (dFdx(UV.x) < 0.0) {
			nmap.x = 1.0 - nmap.x;
		}
	}
	NORMAL_MAP = nmap;
	lit_sun_gain = lit_sun(nmap);
	COLOR.rgb *= lit_sun_gain;
}

void light() {
	LIGHT = lit_light(NORMAL, LIGHT_DIRECTION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, LIGHT_ENERGY, vec4(COLOR.rgb / lit_sun_gain, COLOR.a));
}
