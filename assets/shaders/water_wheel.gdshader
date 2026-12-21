shader_type canvas_item;
// One of Waterwheel Falls' wheels (SeasonalFalls): the river hits a shelf in
// the granite and is flung up and back over itself in a great arc. A sheet of
// white water climbs out of the current, thins as it curls over upstream, and
// comes apart in falling drops. Drawn over the picture's quad, in art pixels.

#include "res://assets/shaders/falling_water.gdshaderinc"

uniform float flow : hint_range(0.0, 1.0) = 1.0;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 size = floor(vec2(textureSize(TEXTURE, 0)) * 0.5);
	vec2 p = floor(UV * size * 2.0) * 0.5 + 0.25;
	// the hub it turns about: up off the current on its downstream side (the
	// left), over the top, and down again behind itself
	float big = size.x * 0.36 * mix(0.6, 1.0, flow);
	vec2 q = p - vec2(size.x * 0.5, size.y * 0.86 - big * 0.72);
	// 0 where the water leaves the river, 1 where the arc has come apart
	float go = (atan(q.x, -q.y) / 6.2831853 + 0.4) / 0.68;
	float r = length(q) / big;
	COLOR = vec4(0.0);
	float t = TIME * 1.15;
	if (go > 0.0 && go < 1.0) {
		float ragged = fw_noise(vec2(go * 9.0 - t * 2.6, 3.0)) - 0.5;
		float thick = mix(0.95, 0.2, smoothstep(0.0, 0.85, go));
		// it leaves the river leaning out, wider than it lands
		float outer = 1.0 + ragged * 0.34 * (0.35 + go) + 0.35 * pow(1.0 - min(go * 2.2, 1.0), 2.0);
		float inner = outer - thick;
		float ropes = fw_noise(vec2(r * 9.0, go * 7.0 - t * 2.6));
		if (r < outer && r > inner) {
			float v = 0.32 + ropes * 0.62 + (r - inner) / thick * 0.22 - go * 0.12;
			// the sheet tears open toward the end of its arc
			if (go < 0.55 || ropes > (go - 0.55) * 1.3) {
				COLOR = vec4(fw_unlift(fw_ramp(v)), 1.0);
			}
		} else if (r <= inner) {
			// gauze hanging inside the curl
			float hang = fw_noise(vec2(p.x * 0.3, p.y * 0.14 - t * 2.0));
			if (hang * (1.0 - go * 0.35) > 0.2 + fw_bayer(p) * 0.4) {
				COLOR = vec4(fw_unlift(vec3(0.86, 0.95, 1.0)), 0.5);
			}
		}
	}
	// drops thrown clear, falling
	vec2 cell = floor(vec2(p.x / 4.0, (p.y - TIME * 26.0) / 7.0));
	if (COLOR.a == 0.0 && r < 1.45 && q.y < big * 0.8 && fw_hash(cell) > 0.88) {
		vec2 in_cell = vec2(mod(p.x, 4.0), mod(p.y - TIME * 26.0, 7.0));
		if (floor(in_cell.x * 2.0) == floor(fw_hash(cell + 7.0) * 8.0) && in_cell.y < 2.0) {
			COLOR = vec4(fw_unlift(vec3(0.9, 0.97, 1.0)), 0.85);
		}
	}
	COLOR *= tint;
	NORMAL = vec3(0.0, 0.0, 1.0);
}
