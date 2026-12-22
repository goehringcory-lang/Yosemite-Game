shader_type canvas_item;
// The mist at a waterfall's foot (SeasonalFalls): billows that swell up out
// of the plunge, roll over and drift off with the wind, lit on top and blue
// underneath. The drawing only says where the mist stands; the cloud is drawn
// here, in art pixels and a few tones, over a quad GROW times the picture's
// size (keep in step with SeasonalFalls.MIST_GROW).

#include "res://assets/shaders/falling_water.gdshaderinc"

// today's flow, 0 to 1: how high and thick it stands
uniform float flow : hint_range(0.0, 1.0) = 1.0;
global uniform float wind_strength;

const vec2 GROW = vec2(1.7, 2.0);

// from the cloud's foot, in art pixels: x to the right, y up
varying vec2 at;
varying vec4 tint;

void vertex() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	// grown sideways from the middle, and up from the foot
	vec2 grown = vec2((UV.x - 0.5) * GROW.x + 0.5, 1.0 - (1.0 - UV.y) * GROW.y) * size;
	VERTEX += grown - UV * size;
	at = vec2(grown.x - size.x * 0.5, size.y - grown.y) * 0.5;
	tint = COLOR;
}

// How thick the cloud is at [p], over 0 where there is any.
float cloud(vec2 p, vec2 reach, float lean) {
	float up = p.y / reach.y;
	vec2 q = vec2((p.x - lean * up * up) / (reach.x * (0.62 + 0.38 * smoothstep(0.0, 0.5, up))), up);
	// widest a little above its foot, and rounded underneath
	float rise = q.y - 0.2;
	float body = 1.0 - length(vec2(q.x, rise > 0.0 ? rise * 1.25 : rise * 4.4));
	float t = TIME;
	float big = fw_noise(vec2(p.x * 0.085 - lean * 0.02 * t, p.y * 0.1 - t * 0.55));
	float small = fw_noise(vec2(p.x * 0.21 + 30.0, p.y * 0.23 - t * 1.05));
	return body * 0.95 + (big - 0.5) * 0.95 + (small - 0.5) * 0.36 - 0.08;
}

void fragment() {
	vec2 p = floor(at * 2.0) * 0.5;
	vec2 reach = vec2(textureSize(TEXTURE, 0)) * 0.5 * GROW * vec2(0.48, 0.95) * mix(0.55, 1.0, flow);
	float lean = 5.0 + wind_strength * 14.0;
	float d = cloud(p, reach, lean);
	COLOR = vec4(0.0);
	if (d > 0.0) {
		// Lit where the cloud thins just above: the top of a billow.
		float above = cloud(p + vec2(-1.0, 4.0), reach, lean);
		float light = clamp(0.5 + (d - above) * 2.4 + 0.22 * p.y / reach.y, 0.0, 1.0);
		vec3 c = light > 0.72 ? vec3(0.98, 1.0, 1.0) : (light > 0.45 ? vec3(0.86, 0.94, 0.98) : vec3(0.68, 0.83, 0.93));
		// Thick at heart, thinning in steps to nothing, never an outline.
		float thick = floor(clamp(d * 2.3, 0.0, 1.0) * 3.0 + fw_bayer(p) * 0.8) / 3.0;
		COLOR = vec4(fw_unlift(c), min(thick, 1.0) * 0.78) * tint;
	}
	NORMAL = vec3(0.0, 0.0, 1.0);
}
