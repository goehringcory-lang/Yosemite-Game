shader_type canvas_item;
// Soft shadows of clouds drifting over the ground (see scripts/world/cloud_shadows.gd).
// A cloud's shadow is as wide as a meadow and its edge is a wide, soft one
// (the sun isn't a point, and the cloud is a mile up). The noise is smooth
// and broad, so it is sampled once per 2x2 world pixels, and
// cloud_shadows_show reads between those samples.
//
// This works out the shade's depth once per 2x2 cell, into a small picture
// (one texel a cell, the depth in red) that CloudShadows renders off screen
// and lays over the world with cloud_shadows_show.gdshader: the same picture
// as working it out for every pixel of the screen, at a sixteenth of the work.

uniform vec2 drift = vec2(0.0);
// 0 clear sky .. 1 overcast
uniform float coverage : hint_range(0.0, 1.0) = 0.4;
uniform float scale = 400.0;

// world pixels of the first cell's corner (even numbers)
uniform vec2 origin = vec2(0.0);

varying vec2 cell;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float vnoise(vec2 p) {
	p += 0.0005; // off the cells' edges (see vnoise in seasonal_ground)
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	// one texel a cell: the rect is drawn in texels
	cell = VERTEX;
}

void fragment() {
	vec2 px = origin + floor(cell) * 2.0 + 1.0;
	vec2 p = (px + drift) / scale;
	// stretched along the wind, like real cumulus shadows
	p.y *= 1.4;
	float n = vnoise(p) * 0.66 + vnoise(p * 2.3 + 7.1) * 0.26 + vnoise(p * 5.1 + 3.7) * 0.08;
	// The noise sits around 0.5, so the edge is set to shade about half of
	// the ground at half cover, and leave sunlit gaps between the clouds.
	float edge = 0.66 - 0.24 * coverage;
	float d = smoothstep(edge - 0.1, edge + 0.16, n);
	COLOR = vec4(d, 0.0, 0.0, 1.0);
}
