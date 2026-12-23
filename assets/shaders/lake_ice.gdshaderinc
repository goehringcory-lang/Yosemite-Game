// The ice on a mountain lake (Seasons.ice_cover), shared by two shaders. The
// painted ground (seasonal_ground) draws it, so whoever walks out on it, the
// trees on the shore and the shade of both lie on top of it. The water's
// surface (water_surface), which is drawn over all of those and knows the
// water by its colour, leaves the same pixels alone: when it drew the ice
// itself, it iced over a hiker's blue jeans and the dark side of every fir.
// Include it after waterness().

float ice_hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float ice_noise(vec2 p) {
	p += 0.0005; // off the cells' edges (see vnoise in seasonal_ground)
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(ice_hash(i), ice_hash(i + vec2(1.0, 0.0)), f.x), mix(ice_hash(i + vec2(0.0, 1.0)), ice_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Snow blown over the ice at [ap]: long, low drifts lying across it.
float ice_drift(vec2 ap) {
	vec2 q = ap * vec2(0.55, 1.2);
	return ice_noise(q / 24.0 + 91.0) * 0.74 + ice_noise(q / 8.0 + 5.0) * 0.26;
}

// A crack in the ice at [p] (noise cells of [size] art pixels): the line, a
// pixel wide, where the noise crosses its middle.
bool ice_crack(vec2 p, float size) {
	float h = 0.5 / size;
	bool here = ice_noise(p) > 0.5;
	return here != (ice_noise(p + vec2(h, 0.0)) > 0.5) || here != (ice_noise(p + vec2(0.0, h)) > 0.5);
}

// How near the bank is at [uv] of the painted ground [ground], whose pixels
// are [texel] big: 1 beside it, 0 some 30 art pixels out.
float ice_shore(sampler2D ground, vec2 uv, vec2 texel) {
	float land = 0.0;
	for (int r = 0; r < 3; r++) {
		float out_to = 10.0 * pow(2.45, float(r));
		for (int i = 0; i < 8; i++) {
			float a = float(i) * 0.7853982 + float(r) * 0.4;
			vec2 at = uv + vec2(cos(a), sin(a)) * out_to * texel;
			// (the map's own edge is no bank)
			bool past = at.x < 0.0 || at.y < 0.0 || at.x > 1.0 || at.y > 1.0;
			land += past || waterness(texture(ground, at).rgb) > 0.5 ? 0.0 : 1.0 / 24.0;
		}
	}
	return clamp(land * 1.7, 0.0, 1.0);
}

// How the ice lies at [ap] (art pixels of the world): 0 and up is frozen,
// the more the further in from its lip, below 0 is open water. [cover] is how
// much of the lake is frozen (0 to 1), [run] how far this is in a stream's
// cell (the flow map's alpha), [shore] is ice_shore.
float ice_lies(vec2 ap, float cover, float run, float shore) {
	float n = ice_noise(ap / 27.0 + 4.0) * 0.72 + ice_noise(ap / 9.0 + 19.0) * 0.28;
	float score = n * 0.72 + shore * 0.28;
	// a creek keeps its mouth open, on a worn edge bitten in and out of the
	// line between its cells and the lake's
	float bite = (n - 0.5) * 0.5 + (ice_noise(ap / 5.0 + 61.0) - 0.5) * 1.3;
	score -= 1.4 * smoothstep(0.36, 0.54, run + bite * min(1.0, 5.0 * run * (1.0 - run)));
	// closed from shore to shore by the time it bears you (LakeIce.SOLID)
	return score - mix(1.0, -0.02, clamp(cover / 0.8, 0.0, 1.0));
}

// The ice at [ap], [lip] (ice_lies) in from its edge: broad plates in flat
// tones, dark and clear or paler where frost has bloomed on them, a few long
// cracks across, and the lying snow ([drifted]) in the same smooth drifts as
// on the ground. Still, so nothing in it moves with the clock.
vec3 ice_look(vec2 ap, float lip, float shore, float drifted) {
	float bloom = ice_noise(ap / 23.0 + 31.0) * 0.74 + ice_noise(ap / 7.5 + 2.0) * 0.26;
	bool frosted = bloom > 0.53;
	vec3 c = frosted ? vec3(0.72, 0.85, 0.92) : (bloom > 0.47 ? vec3(0.58, 0.76, 0.86) : (bloom > 0.3 ? vec3(0.42, 0.63, 0.76) : vec3(0.34, 0.55, 0.70)));
	if (ice_crack(ap / 34.0 + 53.0, 34.0) || ice_crack(ap / 19.0 + 71.0, 19.0) && bloom < 0.42) {
		c = frosted ? vec3(0.52, 0.70, 0.82) : vec3(0.82, 0.92, 0.97);
	}
	// a bright lip where it ends in open water
	if (lip < 0.02) c = vec3(0.93, 0.97, 1.0);
	if (drifted > 0.0) {
		float bar = 0.84 - drifted * 0.46;
		float lie = ice_drift(ap) + shore * 0.12;
		if (lie > bar) {
			float lower = ice_drift(ap + vec2(0.0, 1.0)) + shore * 0.12;
			c = lower <= bar ? vec3(0.62, 0.74, 0.86) : (lie - bar < 0.018 ? vec3(0.78, 0.85, 0.94) : vec3(0.95, 0.97, 1.0));
		} else if (ice_drift(ap - vec2(0.0, 1.0)) + shore * 0.12 > bar) {
			c *= vec3(0.78, 0.83, 0.9);
		}
	}
	return c;
}
