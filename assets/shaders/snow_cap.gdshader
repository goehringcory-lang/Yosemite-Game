shader_type canvas_item;
// Snow lying on the tops of things: roofs, cars, boulders, logs, signs and
// benches (see scripts/world/seasonal_dressing.gd). Every opaque pixel with
// open air a few art pixels above it is snow, so a cap follows each shape's
// upper edge and grows thicker as the snow deepens. The art is drawn at 2x,
// so it works in whole art pixels and stays crisp. The lowest two pixels of a
// shape stay bare, or a thin rail, rotor blade or bench seat would be all
// snow and vanish against the white ground.

// Lit like the sprite was before the snow came (lit.gdshaderinc), so a
// snowed-on tent or cabin isn't left standing 1 + the sun brighter under
// SunLight's lift of the canvas: the sprite's normal map if it has one, flat
// if not.
#include "res://assets/shaders/lit.gdshaderinc"

uniform float snow : hint_range(0.0, 1.0) = 0.0;
// whether the sprite was lit (had a normal map) before the snow
uniform bool lit = false;
const vec3 SNOW = vec3(0.95, 0.97, 1.0);
const vec3 SNOW_SHADE = vec3(0.77, 0.84, 0.94);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	LIT_SUN_VERTEX
}

void fragment() {
	// COLOR comes in as the texture times the sprite's modulate
	if (snow > 0.0 && texture(TEXTURE, UV).a > 0.5) {
		vec2 art = TEXTURE_PIXEL_SIZE;
		vec2 px = floor(UV / art);
		// two pixels deep in a dusting, up to six in deep snow, uneven along
		// the edge a pixel at a time
		float depth = ceil(snow * 3.0) * 2.0 - floor(hash(vec2(px.x, 1.0)) * 2.6);
		for (int k = 1; k <= 6; k++) {
			if (float(k) > depth) {
				break;
			}
			vec2 up = UV - vec2(0.0, art.y * float(k));
			if (up.y < 0.0 || texture(TEXTURE, up).a < 0.5) {
				vec2 under = UV + vec2(0.0, art.y * 2.0);
				if (under.y > 1.0 || texture(TEXTURE, under).a < 0.5 || texture(TEXTURE, UV + vec2(0.0, art.y)).a < 0.5) {
					break;
				}
				// the bottom row of a cap is in shadow
				bool bottom = depth > 2.0 && float(k) >= depth - 0.5;
				vec3 s = bottom ? SNOW_SHADE : SNOW;
				COLOR.rgb = s * (0.94 + 0.06 * hash(px));
				break;
			}
		}
	}
	NORMAL_MAP = texture(normal_map, UV).rgb;
	lit_sun_gain = lit ? lit_sun(NORMAL_MAP) : vec3(1.0);
	COLOR.rgb *= lit_sun_gain;
}

void light() {
	LIGHT = lit_light(NORMAL, LIGHT_DIRECTION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, LIGHT_ENERGY, vec4(COLOR.rgb / lit_sun_gain, COLOR.a));
}
