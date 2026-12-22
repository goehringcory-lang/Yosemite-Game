shader_type canvas_item;
// The rock in the gear view (TradGearOverlay): granite split by a crack, seen
// from arm's length. The crack's half-width comes in row by row at true
// millimetres; the stone is the wall's own (ClimbRock's ramp for the hour),
// stepped onto that ramp with a dither so it stays pixel art. Nothing here
// says whether a piece is good: it is only rock.

const int ROWS = 41;
uniform vec2 size = vec2(224.0, 200.0);
uniform float halves[ROWS];
uniform float centre_x = 112.0;
// how far the picture has slid along the crack, pixels
uniform float slide = 0.0;
// width of the rounded lip, pixels (more on a flare)
uniform float lip = 5.0;
uniform vec3 ramp[24];
uniform int ramp_count = 20;
// which way the light travels across the face
uniform vec2 sun = vec2(0.6, 0.8);
// 0 day .. 1 headlamp: a pool of light, dark past it
uniform float lamp = 0.0;
// 0..1: you're at full stretch and can't see in
uniform float murk = 0.0;
uniform float seed = 0.0;

const int BAYER[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21) + seed);
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float half_at(float y) {
	float r = clamp(y / size.y, 0.0, 1.0) * float(ROWS - 1);
	int i = min(int(floor(r)), ROWS - 2);
	return mix(halves[i], halves[i + 1], r - float(i));
}

void fragment() {
	vec2 px = floor(UV * size / 2.0) * 2.0 + 1.0;
	vec2 rock = vec2(px.x - centre_x, px.y + slide);
	float h = half_at(px.y);
	float side = rock.x < 0.0 ? -1.0 : 1.0;
	// the edges are broken a little, but never by enough to mislead
	float rough = (noise(vec2(side * 9.0, rock.y * 0.16)) - 0.5) * 2.4;
	float d = abs(rock.x) - h - (h > 1.0 ? max(rough, -0.8) : 0.0);
	float tone;
	if (h > 0.5 && d < 0.0) {
		// inside: the wall that faces the light shows for a few pixels, then dark
		float facing = side * sun.x;
		float reach = mix(5.0, 11.0, clamp(facing + 0.5, 0.0, 1.0));
		float in_ = clamp(-d / reach, 0.0, 1.0);
		tone = mix(0.36 + 0.14 * facing, 0.0, sqrt(in_));
		tone += (noise(rock * vec2(0.3, 0.09)) - 0.5) * 0.12 * (1.0 - in_);
	} else {
		float broad = noise(rock * 0.022 + 7.0) * 0.6 + noise(rock * 0.06) * 0.4;
		tone = 0.52 + (broad - 0.5) * 0.42;
		// crystals: pale feldspar, black mica
		float c = hash(floor(rock / 2.0));
		float clump = noise(rock * 0.19 + 31.0);
		tone += c > 0.965 - 0.07 * clump ? 0.10 : 0.0;
		tone -= c < 0.012 + 0.045 * clump ? 0.17 : 0.0;
		tone += (noise(rock * 0.34) - 0.5) * 0.07;
		if (h > 0.5) {
			// the lip rolls into the crack
			float roll = 1.0 - clamp(d / lip, 0.0, 1.0);
			tone += roll * roll * (side * sun.x * 0.42 - 0.12);
			// and a thin shade where the far lip is out of the light
			tone -= side * sun.x < 0.0 ? 0.08 * (1.0 - smoothstep(lip, lip + 12.0, d)) : 0.0;
			tone += d < 2.0 ? 0.10 * (0.4 + side * sun.x) : 0.0;
		}
	}
	vec2 q = (px - size * 0.5) / size;
	float pool = smoothstep(0.62, 0.18, length(q));
	tone *= mix(1.0, 0.18 + 0.95 * pool, lamp);
	tone = tone * (1.0 - 0.62 * murk);
	ivec2 b = ivec2(mod(floor(px / 2.0), 4.0));
	float dither = (float(BAYER[b.y * 4 + b.x]) + 0.5) / 16.0;
	float step_ = clamp(tone, 0.0, 1.0) * float(ramp_count - 1);
	int idx = int(floor(step_)) + (fract(step_) > 0.4 + 0.2 * dither ? 1 : 0);
	vec3 col = ramp[clamp(idx, 0, ramp_count - 1)];
	if (h > 0.5 && d < 0.0) {
		col *= mix(0.75, 0.32, clamp(-d / 12.0, 0.0, 1.0));
	}
	COLOR = vec4(col, 1.0);
}
