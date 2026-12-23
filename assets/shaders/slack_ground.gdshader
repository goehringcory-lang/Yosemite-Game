shader_type canvas_item;
// The ground under a slackline, running away from the camera to the horizon:
// the clearing's four colours in patches, needles and pebbles, with a worn
// path under the line, patches of sun, and the detail thinning out with
// distance so nothing crawls as you walk. One texel is one game pixel.

uniform vec4 cols[4];
uniform vec2 size = vec2(960.0, 432.0); // this rect, in game pixels
uniform float top = 324.0;     // its first row on the screen
uniform float horizon = 304.0; // the horizon's row
uniform float focal = 350.0;
uniform float middle = 480.0;  // the camera's own column
uniform float side = 1.0;      // metres the camera stands right of the line
uniform float eye = 2.3;       // metres the camera is above the ground
uniform float walked = 0.0;    // metres along the line the camera stands
uniform float path = 1.0;      // how worn the path is
uniform float sun = 1.0;       // strength of the sun patches
uniform float rough = 1.0;     // needles and twigs (0 on bare rock or snow)
uniform float clock = 0.0;
uniform float wet = 0.0;
uniform vec4 sky_col : source_color = vec4(0.6, 0.8, 0.9, 1.0);

const int BAYER[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	p += 0.0005; // off the cells' edges (see vnoise in seasonal_ground)
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 px = floor(UV * size);
	float row = px.y + top - horizon + 0.5;
	float z = focal * eye / row;
	vec2 w = vec2(side + (px.x + 0.5 - middle) * z / focal, z + walked);
	// metres one pixel covers across, and away from us
	float across = z / focal;
	float away = z * z / (focal * eye);
	float v = 1.45;
	float cell = 3.1;
	for (int i = 0; i < 5; i++) {
		float seen = clamp(cell / (away * 3.0) - 0.4, 0.0, 1.0);
		v += (noise(w / cell + float(i) * 17.3) - 0.5) * seen * (i == 0 ? 1.0 : 0.85);
		cell *= 0.42;
	}
	// the worn path under the line, its edges wandering
	float edge = 0.34 + (noise(vec2(w.y * 0.7, 3.0)) - 0.5) * 0.3;
	v += path * (1.0 - smoothstep(edge * 0.5, edge * 1.4, abs(w.x + (noise(vec2(w.y * 0.35, 9.0)) - 0.5) * 0.5)));
	// sun through the canopy, drifting a little with the wind
	vec2 d = w * vec2(0.55, 0.42) + vec2(clock * 0.03, 0.0);
	float patch = noise(d) * 0.65 + noise(d * 2.7 + 4.0) * 0.35;
	v += sun * smoothstep(0.52, 0.66, patch) * 1.15;
	v -= smoothstep(9.0, 26.0, z) * 0.55;
	float b = (float(BAYER[(int(px.y) & 3) * 4 + (int(px.x) & 3)]) + 0.5) / 16.0 - 0.5;
	int k = clamp(int(floor(v + b * 0.55)), 0, 3);
	vec3 c = cols[k].rgb;
	// needles and twigs lying every way, near enough to see
	if (rough > 0.0 && away < 0.035) {
		for (int i = 0; i < 2; i++) {
			vec2 g = w / vec2(0.115, 0.075) + float(i) * 31.7;
			vec2 id = floor(g);
			float r = hash(id + 5.0);
			if (r < 0.34 * rough) {
				vec2 f = g - id - 0.5;
				float a = hash(id + 11.0) * 6.283;
				vec2 q = vec2(f.x * cos(a) + f.y * sin(a), f.y * cos(a) - f.x * sin(a));
				if (abs(q.x) < 0.42 && abs(q.y) < max(0.07, across / 0.09)) {
					c = cols[r < 0.13 * rough ? min(k + 1, 3) : max(k - 1, 0)].rgb;
				}
			}
		}
	}
	// a sheen of sky lying in the wet
	if (wet > 0.0 && noise(w * vec2(0.9, 0.5) + 40.0) > 1.0 - wet * 0.42) {
		c = mix(c, sky_col.rgb, 0.42);
	}
	COLOR = vec4(c, 1.0);
}
