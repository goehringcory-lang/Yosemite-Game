shader_type canvas_item;
// A waterfall (see scripts/world/seasonal_falls.gd). The drawing gives the
// shape: where the ribbon runs in each row. The water in it is drawn here:
//
// - ropes of white water falling side by side, stretching out as they gain
//   speed, over blue shade where the curtain thins;
// - a veil of spray blowing off both sides, wider the further it has fallen,
//   leaning with the wind;
// - the granite beside it dark with wet, or hung with ice in the winter;
// - the foot boiling where it lands, spilling out past the drawing.
//
// The ribbon thins with the season's flow, and a dry fall leaves the dark
// streak that years of water have stained down the granite.
// The quad is drawn larger than the picture (SPREAD and FOOT) to fit the veil
// and the foot; seasonal_falls.gd tells the renderer so (grown_rect).

#include "res://assets/shaders/falling_water.gdshaderinc"

// 1 is the full spring fall, 0 the thinnest trickle
uniform float flow : hint_range(0.0, 1.0) = 1.0;
uniform bool dry = false;
// How fast the water falls at full flow, in art pixels a second.
uniform float fall_speed = 34.0;
uniform float wind_response = 1.0;
// Where the fall starts, in texture pixels down the drawing, for one whose
// drawing reaches above the cliff it pours over.
uniform float lip = 0.0;
// How much ice hangs beside it, 0 to 1.
uniform float frost : hint_range(0.0, 1.0) = 0.0;
// 0 for a far-off fall on a backdrop: just the water, no veil or foot.
uniform float near = 1.0;
global uniform vec2 sun_toward;
global uniform float wind_strength;

// Texture pixels added on each side and below. Keep in step with
// SeasonalFalls.SPREAD and FOOT.
const float SPREAD = 64.0;
const float FOOT = 36.0;
const vec4 STAIN = vec4(0.16, 0.15, 0.15, 0.42);
const vec3 WET = vec3(0.13, 0.15, 0.21);

// the art pixel, from the drawing's top left
varying vec2 at;
varying vec4 tint;

void vertex() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 grown = UV * vec2(size.x + 2.0 * SPREAD, size.y + FOOT) - vec2(SPREAD, 0.0);
	VERTEX += grown - UV * size;
	at = grown * 0.5;
	tint = COLOR;
}

void fragment() {
	vec2 size = vec2(textureSize(TEXTURE, 0));
	vec2 p = floor(at * 2.0) * 0.5;
	float height = floor(size.y * 0.5);
	float width = floor(size.x * 0.5);
	float top = floor(lip * 0.5);
	float row = min(p.y, height - 1.0);
	float v = (row + 0.5) / height;
	// the ribbon in this row of the drawing
	float left = 1e4;
	float right = -1.0;
	for (float i = 0.0; i < width; i += 1.0) {
		if (texture(TEXTURE, vec2((i + 0.5) / width, v)).a > 0.5) {
			left = min(left, i);
			right = max(right, i);
		}
	}
	vec4 color = vec4(0.0);
	float fallen = p.y - top;
	if (right >= left && fallen >= 0.0) {
		float mid = floor((left + right) * 0.5);
		float half_width = (right - left) * 0.5;
		float side = p.x - mid;
		float off = abs(side);
		// 0 at the lip, 1 at the foot
		float down = clamp(fallen / max(height - top, 1.0), 0.0, 1.0);
		if (dry) {
			color = off <= max(half_width * 0.18, 1.0) && p.y < height ? STAIN : vec4(0.0);
		} else {
			float t = TIME * fall_speed * mix(0.6, 1.0, flow);
			// The water gains speed: the further down, the longer its ropes.
			float s = height * 0.9 * pow(fallen / height + 0.04, 0.8);
			// a full fall swells as it breaks up on the way down
			float run = half_width * mix(0.14, 1.0 + 0.3 * down * near, flow);
			// its edge bulges and nips in, and the bulges fall with the water
			float ragged = fw_noise(vec2(sign(side) * 7.0, (s - t * 0.85) * 0.13)) - 0.45;
			run = max(run + ragged * min(run * 0.55, 5.0), 1.0);
			// --- beside the water ---
			// Granite dark with wet, in streaks of different lengths.
			float streak = fw_hash(vec2(p.x, 5.0));
			float wet_reach = run + (2.0 + 9.0 * down) * mix(0.4, 1.0, flow) * (0.35 + streak) * (1.0 + frost * 0.9);
			if (off < wet_reach && p.y < height && near > 0.0) {
				color = vec4(WET, 0.36);
				if (frost > 0.0 && fw_noise(vec2(p.x * 0.45, p.y * 0.07)) < frost * 0.95) {
					// curtains of ice, ribbed, brighter toward the sun
					float rib = fw_hash(vec2(p.x, floor(p.y * 0.06 + streak * 3.0)));
					color = vec4(rib > 0.66 ? vec3(0.95, 0.99, 1.0) : (rib > 0.3 ? vec3(0.75, 0.89, 0.97) : vec3(0.52, 0.72, 0.88)), 0.95);
				}
			}
			// The veil: gauze blowing off the ribbon in folds.
			float blow = sin(TIME * 0.7 + down * 5.0) * 0.5 + 0.5;
			float lean = wind_strength * wind_response * down * down * 9.0 * (0.4 + blow);
			float reach = run * 0.6 + 3.0 + 16.0 * down * down * min(wind_response, 1.3);
			float gauze = 1.0 - max(abs(side - lean) - run * 0.7, 0.0) / reach;
			if (gauze > 0.0 && near > 0.0 && p.y < height) {
				float fold = fw_noise(vec2((p.x - lean) * 0.17, (s - t * 0.45) * 0.055));
				float thick = gauze * (0.25 + 0.95 * down) * (fold * 1.5 - 0.15) * mix(0.25, 1.0, flow);
				// three steps of thickness, dithered into each other
				thick = floor(thick * 3.0 + fw_bayer(p) * 0.6) / 3.0;
				float a = clamp(thick, 0.0, 1.0) * 0.6;
				color.rgb = mix(color.rgb, vec3(0.86, 0.95, 1.0), a / max(a + color.a * (1.0 - a), 0.001));
				color.a = a + color.a * (1.0 - a);
			}
			// --- the water ---
			if (off <= run && p.y < height) {
				float edge = off / max(run, 1.0);
				// Ropes: long shapes a few art pixels wide sliding down, two
				// sets at different speeds so they pass each other.
				float sway = floor(fw_noise(vec2(s * 0.05 - TIME * 0.6, 2.0)) * 6.0) * 0.5;
				float x = p.x + sway;
				float lane = floor(x * 0.5);
				float quick = 0.85 + 0.3 * fw_hash(vec2(lane, 11.0));
				float ropes = fw_noise(vec2(x * 0.42, (s - t * quick) * 0.085 + fw_hash(vec2(lane, 3.0)) * 0.9));
				float strands = fw_noise(vec2(x * 0.9 + 40.0, (s - t * 1.25) * 0.05));
				float body = 0.1 + 0.72 * ropes + 0.36 * strands;
				// Round: lit on the sun's side, in shade on the other.
				float turn = side / max(run, 1.0);
				float sunward = sun_light.r > 0.0 ? sun_toward.x : -0.6;
				body += turn * sunward * 0.16 - edge * edge * 0.2;
				// Surges: every so often a front of white water comes down.
				float surge = fw_noise(vec2(x * 0.12, (s - t) * 0.03 + 9.0));
				body += smoothstep(0.58, 0.85, surge) * 0.28 * flow;
				// white where it pours over the lip, and more and more so
				// as it breaks up toward the foot
				body += 0.3 * smoothstep(5.0, 0.0, fallen) + 0.22 * smoothstep(0.55, 1.0, down) * flow;
				vec3 c = fw_ramp(body);
				// The outline, on the shaded side and where the curtain is
				// thin; the bright side breaks straight into spray.
				if (off > run - 0.5 && run > 3.0 && body < 0.62) {
					c = vec3(0.13, 0.34, 0.53);
				}
				float a = mix(0.78, 1.0, flow);
				color.rgb = c * a + color.rgb * (1.0 - a) * step(0.001, color.a) + c * (1.0 - a) * step(color.a, 0.001);
				color.a = max(color.a, a);
			}
			// Winter's ice cone: frozen spray heaped up around the plunge.
			if (frost > 0.0 && near > 0.0) {
				float heap = (run * 1.5 + 13.0) * frost;
				float cone = 1.0 - off / heap;
				float crown = height - cone * 22.0 * frost + fw_noise(vec2(p.x * 0.3, 8.0)) * 6.0;
				float skirt = height + 5.0 + 6.0 * sqrt(max(cone, 0.0));
				if (cone > 0.0 && p.y > crown && p.y < skirt && off > run * 0.55) {
					float facet = fw_noise(vec2(p.x * 0.35, p.y * 0.12)) + (side * (sun_light.r > 0.0 ? sun_toward.x : -0.6) > 0.0 ? 0.16 : -0.1);
					color = vec4(p.y < crown + 0.75 || facet > 0.62 ? vec3(0.96, 0.99, 1.0) : (facet > 0.36 ? vec3(0.78, 0.90, 0.97) : vec3(0.55, 0.74, 0.88)), 1.0);
				}
			}
			// --- the foot ---
			// Lobes of white water heaving up and rolling outward.
			if (near > 0.0) {
				float wide = run * 1.15 + 5.0 + 8.0 * flow;
				vec2 q = vec2(side / wide, (p.y - height + 3.0) / (5.0 + 8.0 * flow));
				q.y *= q.y < 0.0 ? 0.75 : 1.0;
				float r = length(q);
				if (r < 1.3) {
					float roll = fw_noise(vec2(side * 0.24 - sign(side) * TIME * 1.6, p.y * 0.34 + TIME * 1.5));
					float churn = fw_noise(vec2(side * 0.5 + 20.0, p.y * 0.6 + TIME * 3.1));
					float mound = 1.12 - r + (roll - 0.5) * 0.75 + (churn - 0.5) * 0.3;
					if (mound > 0.16) {
						color = vec4(fw_ramp(0.3 + mound * 0.62 - q.y * 0.22), 1.0);
					} else if (mound > 0.04 && fw_bayer(p) < 0.5) {
						color = vec4(0.86, 0.95, 1.0, 0.7);
					}
				}
			}
		}
	}
	COLOR = vec4(dry ? color.rgb : fw_unlift(color.rgb), color.a) * tint;
	NORMAL = vec3(0.0, 0.0, 1.0);
}
