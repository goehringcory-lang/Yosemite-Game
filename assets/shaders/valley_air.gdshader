shader_type canvas_item;
render_mode blend_premul_alpha;
// What hangs in the valley air (scripts/world/valley_air.gd): banks of morning
// mist drifting low over the ground, and shafts of low sun slanting through
// it. Works in world pixels like the cloud shadows, so it stays put on the
// ground as you walk, and comes in flat steps of whole 2x2 pixels to match the
// art. The mist is laid over the picture; the light shafts are added to it.

uniform vec2 drift = vec2(0.0);
uniform float mist : hint_range(0.0, 1.0) = 0.0;
uniform vec3 mist_color : source_color = vec3(0.86, 0.9, 0.96);
uniform float rays : hint_range(0.0, 1.0) = 0.0;
uniform vec3 ray_color : source_color = vec3(1.0, 0.86, 0.6);
// The way the light travels across the ground (away from the sun).
uniform vec2 ray_dir = vec2(-1.0, -0.3);
uniform float time = 0.0;
uniform vec4 beam = vec4(0.0);
uniform float lamp = 0.0;
// A storm in the air (Storm.murk): sheets of rain sweeping across on the
// gusts, or (veil_snow 1) the white of falling snow thickening and thinning.
uniform float veil : hint_range(0.0, 1.0) = 0.0;
uniform float veil_snow : hint_range(0.0, 1.0) = 0.0;
uniform vec3 veil_color : source_color = vec3(0.74, 0.8, 0.88);
// Where the world's origin was when the air was laid down: World moves the
// world under it at a seam, and the air moves with it, so the mist and the
// shafts don't change all at once as you walk over the edge.
uniform vec2 anchor = vec2(0.0);
// On High graphics: smooth layered volumetric shafts and silky drifting mist.
uniform bool high_quality = false;

varying vec2 world;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	return vnoise(p) * 0.55 + vnoise(p * 2.1 + 5.3) * 0.28 + vnoise(p * 4.3 + 1.7) * 0.17;
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 px = high_quality ? (world - anchor) : floor((world - anchor) * 0.5) * 2.0;

	// Mist: long, low banks stretched east-west, thinning at their edges, with
	// slower wisps rolling through them.
	float mist_a = 0.0;
	if (mist > 0.001) {
		vec2 mp = (px + drift) / vec2(420.0, 190.0);
		float bank = fbm(mp);
		float wisp = fbm((px + drift * 1.7) / vec2(150.0, 70.0) + 11.0);
		float m = smoothstep(0.55 - mist * 0.35, 0.85 - mist * 0.2, bank * 0.75 + wisp * 0.35);
		if (!high_quality) {
			m = floor(m * 4.0 + 0.5) / 4.0;
		}
		mist_a = m * min(mist * 1.1, 0.6);
	}

	// Light shafts: bands along the light's direction, slowly breathing, that
	// fade in and out along their length.
	float ray_a = 0.0;
	if (rays > 0.001) {
		vec2 dir = normalize(ray_dir);
		vec2 across = vec2(-dir.y, dir.x);
		float a = dot(px, across);
		float along = dot(px, dir);
		float band = vnoise(vec2(a / 38.0, time * 0.05)) * 0.65 + vnoise(vec2(a / 14.0 + 3.1, time * 0.08)) * 0.35;
		float shaft = smoothstep(0.58, 0.85, band);
		shaft *= smoothstep(0.25, 0.7, vnoise(vec2(a / 90.0, along / 260.0 + time * 0.02)));
		if (!high_quality) {
			shaft = floor(shaft * 3.0 + 0.5) / 3.0;
		} else {
			// Secondary broad atmospheric beam for rich volumetric depth.
			float broad = smoothstep(0.45, 0.85, vnoise(vec2(a / 96.0 + 7.2, time * 0.03)));
			// Thin fingers split and reunite as the canopy moves.
			float twig = vnoise(vec2(a / 5.0 + sin(time * 0.65 + a * 0.04) * 0.24, along / 200.0));
			shaft = clamp(shaft * (0.62 + twig * 0.84) + broad * 0.35, 0.0, 1.25);
			// Pollen drifts through the lit part of the shaft only.
			vec2 dust = (px - vec2(time * 5.0, -time * 2.5)) / 28.0;
			vec2 seed = floor(dust);
			vec2 spot = 0.16 + 0.68 * vec2(hash(seed), hash(seed + 34.0));
			float speck = 1.0 - smoothstep(0.015, 0.057, distance(fract(dust), spot));
			shaft *= 1.0 + speck * 3.2;
		}
		// Shafts show best through mist.
		ray_a = shaft * rays * ((high_quality ? 0.11 : 0.065) + mist_a * 0.42);
	}

	// Storm: the far rain is too fine to see drop by drop; it shows as pale
	// sheets, slanted the way the rain falls, that sweep through on each
	// gust with clearer air between. Snow has no streaks, only a soft white
	// that comes and goes.
	float veil_a = 0.0;
	if (veil > 0.001) {
		vec2 fall = normalize(vec2(0.16, 1.0));
		vec2 across = vec2(fall.y, -fall.x);
		float a = dot(px, across);
		float along = dot(px, fall);
		float gust = vnoise(vec2(a / 260.0 - time * 0.35, along / 340.0 - time * 0.5));
		float gust_k = smoothstep(0.3, 0.75, gust);
		float streak = vnoise(vec2(a / 5.0, along / 110.0 - time * 4.5)) * 0.6 + vnoise(vec2(a / 13.0 + 9.0, along / 170.0 - time * 3.2)) * 0.4;
		float sheet = smoothstep(0.5, 0.82, streak) * gust_k;
		float soft = 0.45 + 0.55 * vnoise(vec2(px.x / 300.0 + time * 0.06, px.y / 180.0 + time * 0.02));
		float rain_v = sheet * 0.13 + gust_k * 0.05 + 0.035;
		float snow_v = soft * 0.16 + 0.04;
		veil_a = mix(rain_v, snow_v, veil_snow) * veil;
		if (!high_quality) {
			veil_a = floor(veil_a * 24.0 + 0.5) / 24.0;
		}
	}

	vec3 rgb = mist_color * mist_a + ray_color * ray_a + veil_color * veil_a;
	if (lamp > 0.01) {
		// Aim from the lens down to the pool of light on the ground.
		vec2 axis = beam.zw;
		vec2 rel = world - beam.xy;
		float u = clamp(dot(rel, axis) / dot(axis, axis), 0.0, 1.0);
		float width = 2.0 + u * 47.0;
		float cone = 1.0 - smoothstep(0.08, 1.0, length(rel - axis * u) / width);
		if (cone > 0.0) {
			float fog = vnoise((px + drift) / 26.0);
			float dust = step(0.996, hash(floor((px + vec2(time * 3.0, time * 6.0)) * 0.5)));
			float amount = 0.065 + fog * (0.06 + mist_a * 0.4 + veil * 0.2) + dust * 0.56;
			rgb += vec3(0.74, 0.87, 1.0) * lamp * amount * cone * (1.0 - smoothstep(0.2, 1.0, u));
		}
	}
	COLOR = vec4(rgb, clamp(mist_a + veil_a, 0.0, 1.0));
}
