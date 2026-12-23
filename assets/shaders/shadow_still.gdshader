shader_type canvas_item;
// The still shadows' baked picture (scripts/world/sun_shadows.gd), laid on the
// ground: alpha for coverage, green for trees. Drawn in the shade colour, as strong
// as the sprite's alpha (the hour's shadow strength).
//
// On High graphics (high_quality = true): softens shadow edges with a 9-tap
// penumbra kernel that widens when the sun is low, and adds subtle wind-dappled
// light variation inside deep canopy shade.

global uniform float wind_strength;
global uniform vec3 sun_light;
global uniform vec2 sun_toward;
uniform vec3 shade : source_color = vec3(0.1, 0.11, 0.22);
uniform bool high_quality = false;
// Penumbra filter radius in baked texture pixels (grows at low sun).
uniform float penumbra = 1.6;
// Region-local origin of the baked texture, stable across seam crossings.
uniform vec2 bake_origin = vec2(0.0);
uniform vec2 bake_size = vec2(1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	p += 0.0005; // off the cells' edges (see vnoise in seasonal_ground)
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void fragment() {
	if (!high_quality) {
		COLOR = vec4(shade, COLOR.a);
	} else {
		// 9-tap soft penumbra filter over the baked shadow mask.
		vec2 step_uv = TEXTURE_PIXEL_SIZE * penumbra;
		float a = texture(TEXTURE, UV).a * 0.28;
		a += texture(TEXTURE, UV + vec2(step_uv.x, 0.0)).a * 0.11;
		a += texture(TEXTURE, UV - vec2(step_uv.x, 0.0)).a * 0.11;
		a += texture(TEXTURE, UV + vec2(0.0, step_uv.y)).a * 0.11;
		a += texture(TEXTURE, UV - vec2(0.0, step_uv.y)).a * 0.11;
		a += texture(TEXTURE, UV + vec2(step_uv.x, step_uv.y) * 0.72).a * 0.07;
		a += texture(TEXTURE, UV + vec2(-step_uv.x, step_uv.y) * 0.72).a * 0.07;
		a += texture(TEXTURE, UV + vec2(step_uv.x, -step_uv.y) * 0.72).a * 0.07;
		a += texture(TEXTURE, UV + vec2(-step_uv.x, -step_uv.y) * 0.72).a * 0.07;

		if (a <= 0.001) {
			COLOR = vec4(shade, 0.0);
		} else {
			// Local to the region so crossing a seam carries the sunlight
			// along with the trees. A breeze stirs the gaps in the canopy.
			vec3 shadow = shade;
			if (COLOR.g > 0.0 && sun_light.r > 0.0) {
				vec2 wp = bake_origin + UV * bake_size;
				vec2 sway = vec2(sin(TIME * 1.1), cos(TIME * 0.7)) * wind_strength * 0.09;
				float leaves = vnoise(wp * 0.047 + sway) * 0.7 + vnoise(wp * 0.13 - sway) * 0.3;
				float gap = smoothstep(0.48, 0.77, leaves);
				float sun = smoothstep(0.0, 0.30, sun_light.r);
				a *= mix(1.0, 1.30 - 0.97 * gap, sun);
				// Integrate breaks in the baked canopy toward the sun.
				// Long pools of warm light reach into the shadow wherever
				// the branches leave a gap. Solid structures stay opaque.
				vec2 ray = sun_toward * 7.0 / bake_size;
				float opening = 0.0;
				for (int i = 1; i <= 4; i++) {
					opening += (1.0 - texture(TEXTURE, UV + ray * float(i)).a) * 0.25;
				}
				float shaft = opening * sun * (0.32 + 0.68 * gap);
				a *= 1.0 - 0.52 * shaft;
				shadow += vec3(0.0, 0.05, 0.12) * sun + vec3(0.32, 0.20, 0.04) * shaft;
			}
			COLOR = vec4(shadow, a * COLOR.a);
		}
	}
}
