shader_type canvas_item;
// A tree trunk at any distance, its bark coloured in the shader so it stays one
// texel to one game pixel from the far end of the line until you can slap it.
// The bark itself is modelled (tools/blender/slack_woods.py): the light on a
// patch of each kind, in grey, wrapped round the trunk and cut into flat tones.
// The rect is the trunk with room for the flare of its roots; [height] metres
// tall, its foot at the bottom.

uniform vec4 ink : source_color = vec4(0.16, 0.1, 0.08, 1.0);
uniform vec4 lit : source_color = vec4(0.85, 0.65, 0.23, 1.0);
uniform vec4 base : source_color = vec4(0.68, 0.48, 0.13, 1.0);
uniform vec4 shade : source_color = vec4(0.42, 0.28, 0.16, 1.0);
uniform vec4 dark : source_color = vec4(0.28, 0.19, 0.12, 1.0);
uniform int bark = 0;        // 0 plates, 1 furrowed, 2 scaly, 3 smooth
// a patch of bark 2 m across by 4 m up: plates, furrows and scales, a channel each
uniform sampler2D relief : filter_linear_mipmap, repeat_enable;
uniform vec2 size = vec2(40.0, 400.0); // the rect in game pixels
uniform float ppm = 40.0;    // game pixels to a metre
uniform float half_w = 0.4;  // metres
uniform float tall = 24.0;     // metres to the very top
uniform float seed = 0.0;
uniform float snow = 0.0;

const float TEXELS = 128.0; // of the relief to a metre
// each kind's middling light, and how strongly its relief shows
const float EVEN[3] = {0.62, 0.61, 0.69};
const float DEEP[3] = {3.4, 2.9, 4.6};

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx + seed) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	p += 0.0005; // off the cells' edges (see vnoise in seasonal_ground)
	vec2 i = floor(p);
	vec2 f = p - i;
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 px = floor(UV * size) + 0.5;
	float x = (px.x - size.x * 0.5) / ppm;
	float up = (size.y - px.y) / ppm;
	float one = 1.0 / ppm;
	// the roots flare out at the foot, in lobes; the trunk thins going up
	float flare = exp(-up * 4.2) * half_w * (0.75 + 0.5 * noise(vec2(x * 5.0 + 9.0, 0.5)));
	float w = half_w * (1.0 - 0.8 * up / tall) + flare + (noise(vec2(up * 3.0, sign(x) * 4.0)) - 0.5) * half_w * 0.12;
	if (abs(x) > w || up < one * 1.5 * abs(sin(x * 14.0))) {
		discard;
	}
	if (abs(x) > w - one * 1.2) {
		COLOR = ink;
	} else {
		float u = x / w;
		// round: the light from the right, wandering a little with the bark
		float tone = -u + (noise(vec2(u * 5.0, up * 2.2)) - 0.5) * 0.3;
		// the bark wraps round, so its pattern crowds toward the edges
		float turn = asin(clamp(u, -1.0, 1.0)) * w;
		if (bark < 3) {
			// a stouter tree has bigger plates; a lodgepole's scales are all one size
			float fine = bark == 2 ? 1.0 : clamp(0.42 / half_w, 0.6, 1.6);
			vec2 at = vec2(turn * fine / 2.0 + fract(seed * 0.37), -up * fine / 4.0 + fract(seed * 0.61));
			// far off it blurs to nothing, so only the round of the trunk is left
			vec3 light = textureLod(relief, at, max(log2(TEXELS * fine / ppm) - 0.6, 0.0)).rgb;
			float ridge = (bark == 0 ? light.r : (bark == 1 ? light.g : light.b)) - EVEN[bark];
			tone -= ridge * DEEP[bark];
		}
		vec3 c = tone < -1.1 ? mix(lit.rgb, vec3(1.0), 0.22) : (tone < -0.5 ? lit.rgb : (tone < 0.25 ? base.rgb : (tone < 1.05 ? shade.rgb : dark.rgb)));
		if (bark == 3) {
			vec2 g = vec2(turn / (half_w * 0.9), up / 0.26);
			float r = hash(floor(g));
			vec2 f = fract(g);
			if (r > 0.55 && f.y < max(one / 0.26 * 1.5, 0.12) && f.x > r - 0.4) {
				c = ink.rgb;
			}
		}
		// snow plastered on the windward side
		if (snow > 0.2 && u < -0.55 && noise(vec2(up * 5.0, 1.0)) < snow) {
			c = vec3(0.9, 0.95, 0.98);
		}
		COLOR = vec4(c, 1.0);
	}
}
