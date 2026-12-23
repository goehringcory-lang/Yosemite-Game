// The painted water, as both shaders that draw it know it: the ground
// (seasonal_ground), which lays it out in clean bands, and the water's
// surface (water_surface), which finds it again on the screen by its colour.

// Is it water (1) or not (0)? Cyan and blue, and the Merced's teal, blue
// nearly as strong as green and both well above red.
float waterness(vec3 c) {
	float w = clamp((c.b - c.g) * 10.0, 0.0, 1.0) * step(c.r, c.g);
	return max(w, clamp((c.b / max(c.g, 0.001) - 0.8) * 8.0, 0.0, 1.0) * step(c.r + 0.06, c.g) * step(c.r + 0.04, c.b));
}

const float WA_STEPS = 13.0;
const float WA_RICH = 1.8;
const float WA_LIFT = 1.08;

// The painted water [g] as it is drawn, away from its shores: the colour made
// richer (grey teals gain the most; water already painted vivid only a
// little), and its brightness laid out in a few clean steps.
vec3 water_rich(vec3 g) {
	float l = dot(g, vec3(0.299, 0.587, 0.114));
	float mx = max(g.r, max(g.g, g.b));
	float sat = (mx - min(g.r, min(g.g, g.b))) / max(mx, 0.001);
	vec3 c = clamp(mix(vec3(l), g, mix(WA_RICH, 1.2, smoothstep(0.55, 0.8, sat))), 0.0, 1.0);
	return c * ((floor(l * WA_STEPS + 0.5) / WA_STEPS) / max(l, 0.02) * WA_LIFT);
}
