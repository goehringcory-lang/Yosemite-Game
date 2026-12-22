shader_type canvas_item;
// A river's cascade seen from above (Glen Aulin, the Grand Canyon of the
// Tuolumne; see SeasonalFalls.CASCADES): the river breaking white down steps
// of polished granite. The drawing gives the shape and its wet rocks; the
// water is drawn here, running from [from] to [to] (texture pixels):
// each step has a bright lip, a hollow of green water under it, and long
// tongues of foam running out over the slab to the next.

#include "res://assets/shaders/falling_water.gdshaderinc"

uniform vec2 from = vec2(0.0);
uniform vec2 to = vec2(100.0, 0.0);
// half the water's width where it comes in and where it lands, texture pixels
uniform vec2 half_width = vec2(28.0, 40.0);
// how far apart the steps are, art pixels
uniform float step_length = 22.0;
uniform float flow : hint_range(0.0, 1.0) = 1.0;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

// The river's own colours (river_flow.gdshaderinc paints it either side), from
// deep green water to foam.
vec3 ramp(float v) {
	return v < 0.2 ? vec3(0.05, 0.42, 0.53)
		: v < 0.38 ? vec3(0.10, 0.60, 0.66)
		: v < 0.55 ? vec3(0.36, 0.80, 0.81)
		: v < 0.74 ? vec3(0.74, 0.93, 0.94)
		: vec3(0.97, 1.0, 0.99);
}

void fragment() {
	vec4 paint = texture(TEXTURE, UV);
	vec2 p = floor(UV * vec2(textureSize(TEXTURE, 0))) * 0.5;
	vec2 a = from * 0.5;
	vec2 axis = to * 0.5 - a;
	float len = length(axis);
	vec2 dir = axis / len;
	vec2 rel = p + 0.25 - a;
	float along = dot(rel, dir);
	float across = dot(rel, vec2(-dir.y, dir.x));
	float u = clamp(along / len, 0.0, 1.0);
	float wide = mix(half_width.x, half_width.y, pow(u, 1.2)) * 0.5;
	float edge = abs(across) / wide;
	vec3 c = paint.rgb;
	if (paint.a > 0.0) {
		float t = TIME * mix(14.0, 26.0, flow);
		// The steps lie across the flow, each bowed and broken its own way.
		float bow = (fw_noise(vec2(across * 0.11, 4.0)) - 0.5) * 15.0 - edge * edge * 3.0;
		float down = (along + bow) / step_length;
		float n = floor(down);
		float f = down - n;
		// steps break unevenly: here a full pour, there hardly a riffle
		float strength = smoothstep(0.2, 0.55, fw_noise(vec2(across * 0.13 + n * 17.0, n * 3.7)));
		// foam running downhill in long tongues, side by side; the spread of
		// the slab is followed, so the tongues fan out with it
		float lane = across / wide * mix(half_width.x, half_width.y, 0.5) * 0.5;
		float tongues = fw_noise(vec2(lane * 0.42, (along - t) * 0.075));
		float threads = fw_noise(vec2(lane * 0.95 + 50.0, (along - t * 1.35) * 0.06));
		float v = 0.12 + 0.55 * tongues + 0.34 * threads;
		// white off the lip, thinning to green over the slab
		v += strength * (0.42 * smoothstep(0.62, 0.14, f) - 0.2 * smoothstep(0.55, 0.95, f));
		// the hollow right under the lip, then the curl of white after it
		if (f < 0.1) {
			v -= 0.55 * strength;
		} else if (f > 0.93) {
			v += 0.5 * strength;
		}
		// less water, less white; thinner at the sides
		v += (flow - 0.6) * 0.3 - edge * edge * 0.24;
		// it all boils together where it lands
		float land = smoothstep(0.8, 0.98, u);
		v = mix(v, 0.05 + fw_noise(p * 0.22 + vec2(TIME * 0.9, -TIME * 1.3)) * 0.75 + tongues * 0.35, land * 0.8);
		c = ramp(v);
	}
	COLOR = vec4(fw_unlift(c), paint.a) * tint;
	NORMAL = vec3(0.0, 0.0, 1.0);
}
