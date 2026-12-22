// The hour's sky, shared by the sky over the cliff paintings
// (outdoor_sky.gdshader) and in the overlooks' far views (vista.gdshader).
// OutdoorSky (scripts/world/outdoor_sky.gd) sets the colours each frame.

// The hour's sky, top to horizon (OutdoorSky, from ClimbSky's palette).
global uniform vec3 sky_top;
global uniform vec3 sky_mid;
global uniform vec3 sky_low;
// The low sun's glow: its colour, and which side it is on (-1 west, 1 east)
// times how strong.
global uniform vec4 sky_side;
global uniform vec3 sky_undo;
// How many stars are out, how much of the sky has cloud, how overcast it is
// (all 0..1), and the time in seconds (for the twinkle).
global uniform vec4 sky_look;
// How far the clouds have blown, in world pixels.
global uniform vec2 sky_drift;

float sky_hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float sky_vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(sky_hash(i), sky_hash(i + vec2(1.0, 0.0)), f.x), mix(sky_hash(i + vec2(0.0, 1.0)), sky_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float sky_bayer4(vec2 p) {
	ivec2 i = ivec2(mod(p * 2.0, 4.0));
	int m[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(m[i.y * 4 + i.x]) + 0.5) / 16.0;
}

// Banks of fair-weather cloud, long and low, at art pixel [p].
float cloud(vec2 p) {
	vec2 q = p / vec2(74.0, 21.0);
	return sky_vnoise(q) * 0.58 + sky_vnoise(q * 2.3 + 4.7) * 0.28 + sky_vnoise(q * 5.2 + 9.1) * 0.14;
}

vec3 sky_colour(vec2 p, float down) {
	// the gradient, in flat steps dithered into each other
	float t = clamp(down, 0.0, 1.0);
	t = clamp((floor(t * 9.0 + sky_bayer4(p) * 0.9 - 0.45) + 0.5) / 9.0, 0.0, 1.0);
	vec3 c = t < 0.55 ? mix(sky_top, sky_mid, t / 0.55) : mix(sky_mid, sky_low, (t - 0.55) / 0.45);
	return c;
}

// The gradient with the low sun's glow in it, at art pixel [p], [down] of the
// way from the top of the sky to the horizon, [across] the screen (0..1).
vec3 sky_lit(vec2 p, float down, float across) {
	vec3 c = sky_colour(p, 0.12 + down * 0.88);
	// the side the sun is on burns brighter and lower down
	float side = clamp((across - 0.5) * sign(sky_side.a) + 0.5, 0.0, 1.0);
	float glow = abs(sky_side.a) * side * side * smoothstep(0.0, 0.9, down);
	glow = floor(glow * 8.0 + sky_bayer4(p) * 0.8) / 8.0;
	return mix(c, sky_side.rgb, glow * 0.75);
}

// Stars over [c]: at most one in each 7x7 patch, most of them faint, a few
// that twinkle; fewer down in the haze by the horizon.
vec3 sky_stars(vec3 c, vec2 p, float down) {
	if (sky_look.x <= 0.01) {
		return c;
	}
	vec2 cell = floor(p / 7.0);
	float h = sky_hash(cell + 17.0);
	vec2 at = floor(vec2(sky_hash(cell + 3.1), sky_hash(cell + 8.7)) * 12.0 + 1.0) * 0.5;
	float mag = sky_hash(cell + 41.0);
	// one pixel, and the brightest with four fainter ones about it
	vec2 off = abs(p - cell * 7.0 - at);
	float arm = mag > 0.82 && off.x + off.y == 0.5 ? 0.4 : 0.0;
	float lit = off == vec2(0.0) ? 1.0 : arm;
	if (h >= 0.42 * sky_look.x || lit == 0.0) {
		return c;
	}
	float twinkle = 0.75 + 0.25 * sin(sky_look.w * (1.0 + mag * 2.0) + h * 90.0);
	vec3 star = mix(vec3(0.75, 0.85, 1.0), vec3(1.0, 0.92, 0.78), step(0.72, sky_hash(cell + 5.0)));
	return mix(c, star, (0.4 + 0.6 * mag * mag) * lit * twinkle * (1.0 - 0.6 * down) * sky_look.x);
}

// A storm's lid of cloud over [c], its folds a shade apart.
vec3 sky_overcast(vec3 c, vec2 p) {
	if (sky_look.z <= 0.0) {
		return c;
	}
	float fold = floor(cloud(p * vec2(0.6, 1.0) + 31.0) * 5.0 + sky_bayer4(p) * 0.7) / 5.0;
	float lum = dot(mix(sky_mid, sky_low, 0.5), vec3(0.3, 0.59, 0.11));
	// grey by day; at night it keeps the dark sky's blue
	vec3 lid = mix(vec3(0.93, 0.98, 1.06) * lum, mix(sky_mid, sky_low, 0.4) * vec3(1.0, 1.08, 1.12), sky_look.x);
	return mix(c, lid * (0.62 + fold * 0.4), sky_look.z);
}
