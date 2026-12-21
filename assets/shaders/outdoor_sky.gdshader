shader_type canvas_item;
// The sky over the cliffs (scripts/world/outdoor_sky.gd). The wall and
// skyline paintings have a flat blue sky painted along their tops; laid over
// one of them, this draws the hour's own sky wherever the painting is one of
// those sky blues, and nothing anywhere else, so the skyline stays exactly as
// painted: a stepped gradient that follows the sun, the glow on the side it
// sets or rises, clouds drifting over, and stars after dark.
//
// The colours are what should show on the screen, not paint under the day's
// tint: a blue sky multiplied by the evening's orange came out olive. So the
// tint (and the sun's lift, see lit.gdshaderinc) is taken back out here.

#include "res://assets/shaders/seam_keeps.gdshaderinc"

#include "res://assets/shaders/outdoor_sky.gdshaderinc"

// How far down the painting its sky goes, in the picture's pixels.
uniform float sky_rows = 90.0;
// Cut out where the sky is (white there, for CloudShadows) and draw no sky.
uniform bool mask_only = false;
// An overlook's drop (vista.gdshader), for the cut-out only: everything it
// shows its far view through counts, not just sky.
uniform bool drop = false;
uniform vec3 marker : source_color = vec3(0.137, 0.337, 0.475);
// True while the painting thins out over an open seam (seam_keeps).
uniform bool seam_on = false;
// As in backdrop_unlit.gdshader, copied from the painting's own material.
uniform vec4 hide = vec4(0.0);
uniform float hide_soft = 0.0;
uniform float lag = 0.0;
uniform float anchor = 0.0;
uniform vec2 screen_size = vec2(960.0, 540.0);

varying vec2 local;
varying vec2 world;

const int SKIES = 15;
const vec3 SKY_BLUES[15] = vec3[15](
	vec3(86.0, 147.0, 188.0), vec3(103.0, 162.0, 199.0), vec3(122.0, 175.0, 206.0),
	vec3(140.0, 188.0, 210.0), vec3(159.0, 200.0, 214.0), vec3(180.0, 210.0, 219.0),
	vec3(201.0, 220.0, 224.0), vec3(98.0, 156.0, 195.0), vec3(112.0, 165.0, 200.0),
	vec3(124.0, 173.0, 205.0), vec3(135.0, 182.0, 208.0), vec3(93.0, 156.0, 198.0),
	vec3(107.0, 165.0, 204.0), vec3(120.0, 173.0, 209.0), vec3(131.0, 182.0, 211.0));

bool is_sky(vec3 c) {
	vec3 b = c * 255.0;
	for (int i = 0; i < SKIES; i++) {
		vec3 d = abs(b - SKY_BLUES[i]);
		if (max(d.r, max(d.g, d.b)) < 0.75) {
			return true;
		}
	}
	return false;
}

void vertex() {
	local = VERTEX;
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 uv = UV;
	float shift = 0.0;
	if (lag > 0.0) {
		float cam = local.x - (SCREEN_UV.x - 0.5) * screen_size.x;
		shift = round((cam - anchor) * lag * 2.0) / 2.0;
		uv.x -= shift * TEXTURE_PIXEL_SIZE.x;
	}
	vec4 paint = texture(TEXTURE, uv);
	vec2 texel = uv / TEXTURE_PIXEL_SIZE;
	if (drop) {
		if (paint.a < 0.5 || distance(paint.rgb, marker) > 0.03) {
			discard;
		}
	} else if (uv.x < 0.0 || uv.x > 1.0 || texel.y > sky_rows + 1.0 || paint.a < 0.9 || !is_sky(paint.rgb)) {
		discard;
	}
	if (seam_on && !seam_keeps(texel)) {
		discard;
	}
	if (hide_soft > 0.0) {
		vec2 q = floor(UV / TEXTURE_PIXEL_SIZE / 2.0) * 2.0 + 1.0;
		vec4 e = vec4(q.x - hide.x, q.y - hide.y, hide.z - q.x, hide.w - q.y);
		float inside = min(min(e.x, e.y), min(e.z, e.w));
		if (inside > 0.0 && sky_bayer4(floor(q / 2.0)) < clamp(inside / hide_soft, 0.0, 1.0)) {
			discard;
		}
	}
	if (mask_only) {
		COLOR = vec4(0.0, 0.0, 0.0, 1.0);
	} else {
		// whole art pixels (two of the picture's), like everything painted
		vec2 p = vec2(floor((world.x - shift) / 2.0), floor(texel.y / 2.0));
		float down = texel.y / max(sky_rows, 1.0);
		vec3 c = sky_lit(p, down, SCREEN_UV.x);
		float cover = sky_look.y;
		vec2 cp = p + floor(sky_drift / 2.0);
		float n = cloud(cp);
		float edge = 0.78 - cover * 0.34;
		float body = n - edge;

		if (body < 0.0) {
			c = sky_stars(c, p, down);
		}
		if (body > 0.0) {
			// three flat tones: a lit top, the body, and a shaded base
			float under = n - cloud(cp + vec2(0.0, -4.0));
			vec3 lit = mix(mix(sky_low, sky_side.rgb, abs(sky_side.a) * 0.6), vec3(1.0), 0.45 * (1.0 - sky_look.x));
			vec3 mid = mix(sky_low, sky_mid, 0.3);
			vec3 base = mix(sky_mid, sky_low, 0.25) * vec3(0.94, 0.94, 0.98);
			vec3 cc = under > 0.02 ? lit : (under > -0.03 ? mid : base);
			// ragged, see-through edges
			float a = body > 0.035 ? 1.0 : 0.5;
			c = mix(c, cc, a * 0.85);
		}
		c = sky_overcast(c, cp);
		COLOR = vec4(c * sky_undo, 1.0);
	}
}

void light() {
	LIGHT = vec4(0.0);
}
