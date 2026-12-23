// Where a map's own picture still shows across an open seam's band (Seam):
// torn patches that thin out across it, the same test as
// seasonal_ground.gdshader's seam_keeps, so a wall, its sky and the ground
// all give way to the next map along the same ragged edge.

uniform vec2 seam_band = vec2(0.0);
uniform int seam_axis = 0;
uniform vec2 seam_span = vec2(0.0);
uniform vec2 seam_origin = vec2(0.0);
uniform bool seam_flip = false;

float seam_hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float seam_noise(vec2 p) {
	p += 0.0005; // off the cells' edges (see vnoise in seasonal_ground)
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(seam_hash(i), seam_hash(i + vec2(1.0, 0.0)), f.x), mix(seam_hash(i + vec2(0.0, 1.0)), seam_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// solid patches with torn edges (seasonal_ground.gdshader's torn)
float seam_torn(vec2 ap) {
	float n = seam_noise(ap / 11.0) * 0.6 + seam_noise(ap / 4.0 + 31.0) * 0.28 + seam_noise(ap / 1.7 + 7.0) * 0.12;
	return clamp((n - 0.5) * 1.9 + 0.5, 0.0, 0.999);
}

bool seam_keeps(vec2 tpx) {
	float across = seam_axis == 0 ? tpx.x : tpx.y;
	float along = seam_axis == 0 ? tpx.y : tpx.x;
	if (along < seam_span.x || along >= seam_span.y) return true;
	float f = (across - seam_band.x) / (seam_band.y - seam_band.x);
	if (f >= 1.0) return true;
	if (f < 0.0) return false;
	float t = seam_torn(floor(tpx - seam_origin) * 0.5);
	return (seam_flip ? 1.0 - t : t) < f;
}
