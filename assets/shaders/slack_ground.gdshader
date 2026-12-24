shader_type canvas_item;
// The ground under a slackline, running away from the camera: five flat steps
// of the clearing's own colour in patches, with fallen needles near enough to
// see, a worn path under the line, and the sun coming down through the trees
// in warm pools on cool shade. Past the clearing it can turn into a river or a
// lake that mirrors the country behind it, or stop at a brink. The detail
// thins out with distance so nothing crawls as you walk. One texel is one game
// pixel, and there is no dither: every edge is a clean step.

uniform vec4 cols[5];
uniform vec4 worn[2];          // the path's two colours
uniform sampler2D behind : hint_screen_texture, filter_nearest, repeat_disable;
uniform vec2 size = vec2(960.0, 432.0); // this rect, in game pixels
uniform float top = 324.0;     // its first row on the screen
uniform float horizon = 304.0; // the horizon's row
uniform float focal = 350.0;
uniform float middle = 480.0;  // the camera's own column
uniform float side = 1.0;      // metres the camera stands right of the line
uniform float eye = 2.3;       // metres the camera is above the ground
uniform float walked = 0.0;    // metres along the line the camera stands
uniform float path = 1.0;      // how worn the path is
uniform float sun = 1.0;       // how strong the sun is on the ground
uniform float shade = 0.7;     // how much of it lies in the trees' shade
uniform float grain = 1.0;     // needles and twigs (0 on bare rock or snow)
uniform float rock = 0.0;      // 1 on bare granite: joints and lichen
uniform float clock = 0.0;
uniform float wet = 0.0;
uniform float end = 60.0;      // metres along where the ground gives out
uniform float drop = 0.0;      // 1 if that is a brink
uniform float shore = 0.0;     // metres along where the water starts (0: none)
uniform float bank = 0.0;      // and where it ends
uniform float ice = 0.0;
uniform vec4 air : source_color = vec4(0.7, 0.8, 0.9, 1.0);
uniform vec4 sky_col : source_color = vec4(0.6, 0.8, 0.9, 1.0);
uniform vec4 deep : source_color = vec4(0.12, 0.3, 0.4, 1.0);
// what the sun and the shade do to a colour
uniform vec3 sunlit = vec3(1.13, 1.05, 0.9);
uniform vec3 shaded = vec3(0.62, 0.62, 0.84);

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

// 1 in the sun, 0 in the shade of the crowns, half way in the soft edge
float dapple(vec2 w, float away) {
	vec2 d = w * vec2(0.42, 0.5) + vec2(clock * 0.02, w.x * 0.12);
	float n = noise(d) * 0.6 + noise(d * 2.3 + 4.0) * 0.4;
	// leaves break up the edge of each pool, near enough to see
	float near = clamp(0.5 - away * 3.0, 0.0, 1.0);
	n += (noise(w * vec2(5.0, 7.0) + vec2(clock * 0.12, 0.0)) - 0.5) * 0.24 * near;
	float at = mix(0.2, 0.6, shade);
	return n > at + 0.035 ? 1.0 : (n > at ? 0.5 : 0.0);
}

vec3 water(vec2 px, vec2 w, float away, float row, vec2 screen_px) {
	// a flat mirror, broken by ripples that lie across the view
	float wave = noise(vec2(w.x * 0.5 + clock * 0.35, w.y * 2.2 - clock * 0.5));
	float fine = noise(vec2(w.x * 1.6 - clock * 0.5, w.y * 6.0 + clock * 0.8));
	float near = clamp(row / 110.0, 0.0, 1.0);
	vec2 from = vec2(px.x + (wave - 0.5) * (4.0 + 26.0 * near), 2.0 * horizon - (row + horizon) + (fine - 0.5) * 10.0 * near);
	vec3 c = textureLod(behind, (vec2(from.x, max(from.y, 1.0)) + 0.5) * screen_px, 0.0).rgb;
	c = mix(c * vec3(0.8, 0.9, 0.98), deep.rgb, 0.22 + 0.4 * near);
	if (wave * 0.55 + fine * 0.45 > 0.68) {
		c = mix(c, sky_col.rgb, 0.5);
	} else if (wave * 0.5 + fine * 0.5 < 0.3) {
		c *= 0.84;
	}
	if (ice > 0.5) {
		c = mix(cols[1].rgb, cols[3].rgb, step(0.45, noise(w * vec2(0.3, 0.8))));
		c = mix(c, deep.rgb, 0.16);
	}
	return c;
}

void fragment() {
	vec2 px = floor(UV * size);
	float row = px.y + top - horizon + 0.5;
	float z = focal * eye / row;
	vec2 w = vec2(side + (px.x + 0.5 - middle) * z / focal, z + walked);
	// metres one pixel covers across, and away from us
	float across = z / focal;
	float away = z * z / (focal * eye);
	float ragged = (noise(vec2(w.x * 0.7, 2.0)) - 0.5) * 1.6 + (noise(vec2(w.x * 2.6, 8.0)) - 0.5) * 0.6;
	float last = end + ragged * (drop > 0.5 ? 0.9 : 5.0);
	if (w.y > last) {
		discard;
	}
	float first = shore + ragged - 1.25 * max(-w.x - 3.5, 0.0); // SlacklineScenery.shore_at
	float over = bank + ragged * 1.4;
	vec3 c;
	if (shore > 0.0 && w.y > first && w.y < over) {
		c = water(vec2(px.x, px.y), w, away, row, SCREEN_PIXEL_SIZE);
		if (w.y < first + max(0.16, away * 1.2)) {
			c = mix(c, vec3(0.95, 0.98, 1.0), 0.45);
		}
	} else {
		float v = 2.45;
		float cell = 3.1;
		for (int i = 0; i < 5; i++) {
			float seen = clamp(cell / (away * 3.0) - 0.4, 0.0, 1.0);
			v += (noise(w / cell + float(i) * 17.3) - 0.5) * seen * (i == 0 ? 1.5 : 0.95);
			cell *= 0.44;
		}
		if (rock > 0.5) {
			// slabs, stepped along their joints
			vec2 g = w * vec2(0.34, 0.27) + vec2(noise(w * 0.3) * 0.7, noise(w * 0.27 + 9.0) * 0.7);
			vec2 id = floor(g);
			vec2 f = g - id;
			v += (hash(id) - 0.5) * 1.1;
			float seam = max(0.018, away * 0.5);
			if (f.y < seam || f.x < max(0.014, across * 0.6)) {
				v = 0.2;
			} else if (f.y < seam * 2.4) {
				v += 1.2;
			}
		}
		// the wet edge of the water
		if (shore > 0.0 && (abs(w.y - first) < 0.55 || abs(w.y - over) < 0.7)) {
			v -= 1.5;
		}
		c = cols[clamp(int(floor(v)), 0, 4)].rgb;
		// needles and twigs lying every way
		if (grain > 0.0 && away < 0.05) {
			for (int i = 0; i < 3; i++) {
				vec2 g = w / vec2(0.13, 0.085) + float(i) * 31.7;
				vec2 id = floor(g);
				float r = hash(id + 5.0);
				if (r < 0.42 * grain) {
					vec2 f = g - id - 0.5;
					float a = hash(id + 11.0) * 6.283;
					vec2 q = vec2(f.x * cos(a) + f.y * sin(a), f.y * cos(a) - f.x * sin(a));
					if (abs(q.x) < 0.44 && abs(q.y) < max(0.06, across / 0.11)) {
						c = cols[clamp(int(floor(v)) + (r < 0.2 * grain ? 1 : -1), 0, 4)].rgb;
					}
				}
			}
		}
		// the worn path under the line, its edges wandering
		float edge = 0.4 + (noise(vec2(w.y * 0.7, 3.0)) - 0.5) * 0.24 + (noise(w * vec2(7.0, 5.0)) - 0.5) * 0.3 * clamp(1.0 - away * 8.0, 0.0, 1.0);
		float off = abs(w.x + (noise(vec2(w.y * 0.35, 9.0)) - 0.5) * 0.4);
		if (path > 0.0 && off < edge) {
			c = worn[off < edge * 0.55 && noise(w * vec2(2.0, 1.1) + 3.0) > 0.36 ? 1 : 0].rgb;
			if (away < 0.05 && hash(floor(w / vec2(0.05, 0.06))) > 0.93) {
				c = worn[0].rgb * 0.82;
			}
		}
		if (drop > 0.5 && w.y > last - max(0.25, away * 2.0)) {
			c = cols[4].rgb;
		}
		// rain: everything darker, and puddles in the low spots with a muddy rim
		// and the sky broken up on them
		if (wet > 0.0) {
			c *= 1.0 - 0.14 * wet;
			float low = noise(w * vec2(0.9, 0.5) + 40.0) - (1.0 - wet * 0.3);
			if (low > 0.0) {
				float ripple = noise(vec2(w.x * 2.2, w.y * 3.0 + clock * 0.7));
				c = mix(cols[0].rgb, sky_col.rgb, low < 0.02 ? 0.22 : (ripple > 0.62 ? 0.72 : 0.48));
			} else if (low > -0.05) {
				c *= 0.8;
			}
		}
		c *= mix(vec3(0.88, 0.9, 0.95), mix(shaded, sunlit, dapple(w, away)), sun);
	}
	c = mix(c, air.rgb, 0.46 * smoothstep(12.0, 72.0, z));
	COLOR = vec4(c, 1.0);
}
