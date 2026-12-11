// The park map's fog (MapFogLayer), drawn over the map picture pixel for
// pixel. Each map pixel is never seen, sketched or walked (MapFog):
// - never seen: parchment with a faint print of the land and light
//   hatching, its edge toasted dark like a burnt hole in the paper;
// - sketched: the land drawn in pen and sepia wash: darker land heavier,
//   lines where the land changes, hatching in the shade;
// - walked: clear, the map's own colour, dithered into the sketch at its edge.
// What changed since the map was last open inks in: old_state is the map as
// it was, order_map says when each changed pixel turns (0..1, nearest you
// first), and a warm ink front runs ahead of it while progress goes 0 -> 1.
// MapFog.fog_image draws the same picture on the CPU, for tests and tools.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D new_state;
uniform sampler2D old_state;
uniform sampler2D base_map;
uniform sampler2D order_map;
// An optional finer print of the land (a sepia relief, drawn at the map's
// zoom): when set, sketched country shows it, and never-seen country a
// faint trace of it. print_scale/offset take the map's 0..1 onto it.
uniform sampler2D print_tex : filter_nearest;
uniform bool has_print = false;
uniform vec2 print_scale = vec2(1.0);
uniform vec2 print_offset = vec2(0.0);
uniform float progress = 1.0;
uniform vec2 map_size = vec2(200.0, 256.0);

const vec3 PAPER = vec3(0.851, 0.769, 0.604);
const vec3 HATCH = vec3(0.769, 0.671, 0.486);
const vec3 INK = vec3(0.541, 0.435, 0.290);
const vec3 RIM = vec3(0.369, 0.247, 0.133);
const vec3 TOAST = vec3(0.722, 0.600, 0.416);
const vec3 SKETCH_DARK = vec3(0.627, 0.502, 0.353);
const vec3 SKETCH_LIGHT = vec3(0.925, 0.863, 0.710);
const vec3 PEN = vec3(0.290, 0.184, 0.102);
const vec3 GLOW = vec3(0.976, 0.812, 0.400);

// 0 never seen, 1 walked, 2 sketched (stored as value * 100 in a byte)
int state_of(bool old, ivec2 c) {
	if (c.x < 0 || c.y < 0 || c.x >= int(map_size.x) || c.y >= int(map_size.y)) {
		return 0;
	}
	float v = old ? texelFetch(old_state, c, 0).r : texelFetch(new_state, c, 0).r;
	return int(v * 255.0 / 100.0 + 0.5);
}

// How far (0..3) the nearest seen pixel is (only walked ones, with walked).
int near(bool old, ivec2 c, bool walked) {
	int best = 3;
	for (int oy = -2; oy <= 2; oy++) {
		for (int ox = -2; ox <= 2; ox++) {
			int s = state_of(old, c + ivec2(ox, oy));
			bool hit = walked ? s == 1 : s != 0;
			if (hit) {
				best = min(best, max(abs(ox), abs(oy)));
			}
		}
	}
	return best;
}

vec4 fog(bool old, ivec2 c, vec2 uv) {
	int s = state_of(old, c);
	if (s == 1) {
		return vec4(0.0);
	}
	vec3 land = texelFetch(base_map, c, 0).rgb;
	float lum = dot(land, vec3(0.2126, 0.7152, 0.0722));
	vec3 print_col = has_print ? texture(print_tex, uv * print_scale + print_offset).rgb : vec3(0.0);
	if (s == 2 && has_print) {
		if (near(old, c, true) == 1) {
			if (((c.x + c.y) & 1) == 0) {
				return vec4(0.0);
			}
			return vec4(print_col, 0.75);
		}
		return vec4(print_col, 1.0);
	}
	if (s == 2) {
		// a pen-and-wash drawing of the land: a sepia wash by how dark it
		// is, inked lines where it changes (ridges, rivers, roads), and
		// hatching in the shade
		float t = smoothstep(0.0, 1.0, clamp((lum - 0.2) / 0.6, 0.0, 1.0));
		// a hint of the land's own colour, like a hand-tinted print
		vec3 col = mix(mix(SKETCH_DARK, SKETCH_LIGHT, t), land, 0.18);
		float edge = 0.0;
		for (int k = 0; k < 4; k++) {
			ivec2 o = k == 0 ? ivec2(1, 0) : (k == 1 ? ivec2(-1, 0) : (k == 2 ? ivec2(0, 1) : ivec2(0, -1)));
			ivec2 n = clamp(c + o, ivec2(0), ivec2(map_size) - 1);
			float l = dot(texelFetch(base_map, n, 0).rgb, vec3(0.2126, 0.7152, 0.0722));
			edge = max(edge, lum - l);
		}
		if (edge > 0.09) {
			col = mix(col, PEN, 0.7);
		} else if (t < 0.35 && (c.x + c.y) % 3 == 0) {
			col = mix(col, PEN, 0.35);
		}
		if (near(old, c, true) == 1) {
			if (((c.x + c.y) & 1) == 0) {
				return vec4(0.0);
			}
			return vec4(col, 0.75);
		}
		return vec4(col, 1.0);
	}
	vec3 col = mix(PAPER, INK, clamp(0.55 - lum, 0.0, 0.55) * 0.55);
	if (has_print) {
		col = mix(PAPER, print_col, 0.3);
	}
	if ((c.x + 2 * c.y) % 6 == 0) {
		col = mix(col, HATCH, 0.6);
	}
	int d = near(old, c, false);
	if (d == 1) {
		col = mix(col, RIM, 0.62);
	} else if (d == 2) {
		col = mix(col, TOAST, 0.5);
	}
	return vec4(col, 1.0);
}

void fragment() {
	ivec2 c = ivec2(floor(UV * map_size));
	vec4 now = fog(false, c, UV);
	vec4 order = texelFetch(order_map, c, 0);
	if (order.a > 0.5 && progress < 1.0) {
		// this pixel turns at "order": before, the old map; just after, a
		// warm ink front; then the new map
		float front = progress * 1.3 - order.r;
		if (front < 0.0) {
			now = fog(true, c, UV);
		} else if (front < 0.16) {
			vec4 was = fog(true, c, UV);
			float k = 1.0 - front / 0.16;
			vec4 base = mix(now, was, k * 0.35);
			now = vec4(mix(base.rgb, GLOW, k * 0.75), max(base.a, k * 0.85));
		}
	}
	COLOR = now;
}
