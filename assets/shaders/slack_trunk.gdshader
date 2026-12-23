shader_type canvas_item;
// A tree trunk at any distance, its bark painted in the shader so it stays one
// texel to one game pixel from the far end of the line until you can slap it.
// The rect is the trunk with room for the flare of its roots; [height] metres
// tall, its foot at the bottom.

uniform vec4 ink : source_color = vec4(0.16, 0.1, 0.08, 1.0);
uniform vec4 lit : source_color = vec4(0.85, 0.65, 0.23, 1.0);
uniform vec4 base : source_color = vec4(0.68, 0.48, 0.13, 1.0);
uniform vec4 shade : source_color = vec4(0.42, 0.28, 0.16, 1.0);
uniform vec4 dark : source_color = vec4(0.28, 0.19, 0.12, 1.0);
uniform int bark = 0;        // 0 plates, 1 furrowed, 2 scaly, 3 smooth
uniform vec2 size = vec2(40.0, 400.0); // the rect in game pixels
uniform float ppm = 40.0;    // game pixels to a metre
uniform float half_w = 0.4;  // metres
uniform float tall = 24.0;     // metres to the very top
uniform float seed = 0.0;
uniform float snow = 0.0;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx + seed) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	p += 0.0005; // off the cells' edges (see vnoise in seasonal_ground)
	vec2 i = floor(p);
	vec2 f = p - i;
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 px = floor(UV * size) + 0.5;
	float x = (px.x - size.x * 0.5) / ppm;
	float up = (size.y - px.y) / ppm;
	float one = 1.0 / ppm;
	// the roots flare out at the foot, in lobes; the trunk thins going up
	float flare = exp(-up * 4.2) * half_w * (0.75 + 0.5 * noise(vec2(x * 5.0 + 9.0, 0.5)));
	float w = half_w * (1.0 - 0.8 * up / tall) + flare + (noise(vec2(up * 3.0, sign(x) * 4.0)) - 0.5) * half_w * 0.12;
	if (abs(x) > w || up < one * 1.5 * abs(sin(x * 14.0))) {
		discard;
	}
	if (abs(x) > w - one * 1.2) {
		COLOR = ink;
	} else {
		float u = x / w;
		// round: the light from the right, wandering a little with the bark
		float tone = -u + (noise(vec2(u * 5.0, up * 2.2)) - 0.5) * 0.3;
		vec3 c = tone < -0.5 ? lit.rgb : (tone < 0.22 ? base.rgb : shade.rgb);
		vec3 lift = tone < -0.5 ? mix(lit.rgb, vec3(1.0), 0.22) : (tone < 0.22 ? lit.rgb : base.rgb);
		// the bark wraps round, so its pattern crowds toward the edges
		float turn = asin(clamp(u, -1.0, 1.0)) * w;
		if (bark == 0) {
			// long plates like a jigsaw: furrows that wander up the trunk and
			// join across it here and there on a slant
			vec2 cell = vec2(half_w * 0.44, half_w * 1.5);
			if (cell.x * ppm > 2.6) {
				float k = turn / cell.x + (noise(vec2(up * 0.8, 5.0)) - 0.5) * 1.3 + (noise(vec2(up * 3.6, floor(turn / cell.x) * 0.3)) - 0.5) * 0.5;
				float col = floor(k);
				float f = k - col;
				float slant = hash(vec2(col, 8.0)) > 0.5 ? 0.3 : -0.3;
				float along = up / cell.y + hash(vec2(col, 1.0)) + f * slant + (noise(vec2(turn * 16.0, up * 3.0)) - 0.5) * 0.12;
				float row = floor(along);
				float across = along - row;
				bool joined = hash(vec2(col * 3.0, row)) > 0.3;
				float gap = clamp(one * 1.4 / cell.x, 0.13, 0.36);
				float seam = one * 1.4 / cell.y;
				if (f < gap || (joined && across < seam)) {
					c = dark.rgb;
				} else if (cell.x * ppm > 5.0 && (f > 1.0 - one / cell.x || (joined && across > 1.0 - seam))) {
					c = lift;
				} else if (cell.x * ppm > 7.0 && hash(floor(vec2(turn, up) * vec2(0.5, 0.25) * ppm)) > 0.82) {
					c = mix(c, dark.rgb, 0.3);
				}
			}
		} else if (bark == 1) {
			float k = turn / (half_w * 0.34) + (noise(vec2(up * 1.6, 2.0)) - 0.5) * 1.6;
			float f = fract(k);
			float broken = noise(vec2(floor(k) * 7.0, up * 2.4));
			if (half_w * 0.34 * ppm > 2.4 && broken > 0.24) {
				float gap = clamp(one * 1.4 / (half_w * 0.34), 0.2, 0.45);
				if (f < gap) {
					c = dark.rgb;
				} else if (f > 1.0 - gap * 0.8) {
					c = lift;
				}
			}
		} else if (bark == 2) {
			vec2 g = vec2(turn, up) / vec2(0.075, 0.095);
			g.x += floor(g.y) * 0.5;
			if (0.075 * ppm > 2.4 && hash(floor(g)) > 0.3) {
				vec2 f = fract(g);
				if (f.y < 0.34) {
					c = dark.rgb;
				} else if (f.y > 0.72) {
					c = lift;
				}
			}
		} else {
			vec2 g = vec2(turn / (half_w * 0.9), up / 0.26);
			float r = hash(floor(g));
			vec2 f = fract(g);
			if (r > 0.55 && f.y < max(one / 0.26 * 1.5, 0.12) && f.x > r - 0.4) {
				c = ink.rgb;
			}
		}
		// snow plastered on the windward side
		if (snow > 0.2 && u < -0.55 && noise(vec2(up * 5.0, 1.0)) < snow) {
			c = vec3(0.9, 0.95, 0.98);
		}
		COLOR = vec4(c, 1.0);
	}
}
