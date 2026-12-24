// Shared by the park's falling water: the falls' ribbons (waterfall_flow),
// the mist at their feet (fall_mist) and the rivers' cascades (cascade_flow).
// Shapes are sized in units of two texture pixels but cut one pixel at a time,
// in a few flat tones: the same grain as the painted world, with quiet water
// between, never a scatter of specks.

// the sun's colour times its strength, which the canvas tint has already been
// lifted by (see lit.gdshaderinc)
global uniform vec3 sun_light;

float fw_hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

// Smooth value noise, 0..1.
float fw_noise(vec2 p) {
	p += 0.0005; // off the cells' edges (see vnoise in seasonal_ground)
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(fw_hash(i), fw_hash(i + vec2(1.0, 0.0)), f.x),
			mix(fw_hash(i + vec2(0.0, 1.0)), fw_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// The threshold of a 4x4 ordered dither at [p] (in two-pixel units, one step a
// pixel), 0..1.
float fw_bayer(vec2 p) {
	p = floor(p * 2.0);
	vec2 a = mod(p, 2.0);
	vec2 b = mod(floor(p * 0.5), 2.0);
	float lo = mod(2.0 * a.x + 3.0 * a.y, 4.0);
	float hi = mod(2.0 * b.x + 3.0 * b.y, 4.0);
	return (lo * 4.0 + hi + 0.5) / 16.0;
}

// Falling water's ramp, from the shade behind the curtain to white water.
vec3 fw_ramp(float v) {
	return v < 0.16 ? vec3(0.21, 0.35, 0.46)
		: v < 0.34 ? vec3(0.37, 0.55, 0.66)
		: v < 0.54 ? vec3(0.60, 0.77, 0.85)
		: v < 0.76 ? vec3(0.82, 0.92, 0.96)
		: vec3(0.97, 1.0, 1.0);
}

// Takes most of the sun's lift back out, so white water in full sun keeps its
// tones instead of burning out to one flat white.
vec3 fw_unlift(vec3 c) {
	return c / (vec3(1.0) + sun_light * 0.7);
}
