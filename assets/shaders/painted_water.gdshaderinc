// The painted water, as both shaders that draw it know it: the ground
// (seasonal_ground), which lays it out in clean bands, and the water's
// surface (water_surface), which finds it again on the screen by its colour.

// Is it water (1) or not (0)? Cyan and blue, and the Merced's teal, blue
// nearly as strong as green and both well above red.
float waterness(vec3 c) {
	float w = clamp((c.b - c.g) * 10.0, 0.0, 1.0) * step(c.r, c.g);
	return max(w, clamp((c.b / max(c.g, 0.001) - 0.8) * 8.0, 0.0, 1.0) * step(c.r + 0.06, c.g) * step(c.r + 0.04, c.b));
}

const float WA_RICH = 1.32;
const float WA_LIFT = 1.04;

// The painted water [g] as it is drawn, away from its shores. The painting
// lies in flat steps already (its bed of cobbles, the depth over it), so they
// are kept; only the colour is brought out, greener over the shallow bed and
// bluer where the water is deep enough to swallow the red and then the green.
vec3 water_rich(vec3 g) {
	float l = dot(g, vec3(0.299, 0.587, 0.114));
	vec3 c = clamp(mix(vec3(l), g, WA_RICH), 0.0, 1.0);
	float shoal = smoothstep(0.24, 0.6, l);
	return c * mix(vec3(0.82, 0.93, 1.06), vec3(1.05, 1.02, 0.95), shoal) * WA_LIFT;
}

// The light of the sun in small waves, worked out beforehand (tools/blender/
// water_light.py) as 16 pictures of 256 px that follow on from one another:
// at a world pixel [wpx], x the bright net thrown on the bed (0 none .. 1 its
// threads), y how the surface leans (0.5 flat, 1 toward the sky, 0 away).
vec2 water_light_at(sampler2D tex, vec2 wpx, float t) {
	int f = int(mod(floor(t * 7.0), 16.0));
	ivec2 at = ivec2(mod(floor(wpx), 256.0)) + ivec2(f % 4, f / 4) * 256;
	return texelFetch(tex, at, 0).rg;
}
