// Where a map's own picture still shows across an open seam's band (Seam):
// a blotchy dither that thins it out, the same test as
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
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(seam_hash(i), seam_hash(i + vec2(1.0, 0.0)), f.x), mix(seam_hash(i + vec2(0.0, 1.0)), seam_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

bool seam_keeps(vec2 tpx) {
	float across = seam_axis == 0 ? tpx.x : tpx.y;
	float along = seam_axis == 0 ? tpx.y : tpx.x;
	if (along < seam_span.x || along >= seam_span.y) return true;
	float f = (across - seam_band.x) / (seam_band.y - seam_band.x);
	if (f >= 1.0) return true;
	if (f < 0.0) return false;
	vec2 ap = floor((tpx - seam_origin) * 0.5);
	float t = clamp(seam_noise(ap / 5.0) * 0.65 + seam_hash(ap) * 0.35, 0.0, 0.999);
	return (seam_flip ? 1.0 - t : t) < f;
}
