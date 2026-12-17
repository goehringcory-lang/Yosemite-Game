shader_type canvas_item;
// A waterfall's mist cloud (SeasonalFalls): the picture breathes. Its edge
// is eaten away and put back in 2 px cells that drift slowly, so the cloud
// seems to boil and rise instead of sitting still. Only arithmetic on top of
// the drawing.

global uniform float wind_strength;
global uniform vec3 sun_light;

float hash2(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

void fragment() {
	ivec2 size = textureSize(TEXTURE, 0);
	vec2 cell = floor(UV * vec2(size) * 0.5);
	// slow lift: the cells drift upward as time goes by
	float t = floor(TIME * 2.0);
	float n = hash2(cell + vec2(0.0, t));
	// the rim of the cloud flickers; the heart stays
	float inner = texture(TEXTURE, UV + vec2(2.0, 0.0) / vec2(size)).a * texture(TEXTURE, UV - vec2(2.0, 0.0) / vec2(size)).a * texture(TEXTURE, UV + vec2(0.0, 2.0) / vec2(size)).a * texture(TEXTURE, UV - vec2(0.0, 2.0) / vec2(size)).a;
	float rim = 1.0 - inner;
	COLOR.a *= 1.0 - step(0.55, n) * rim * 0.8;
	// Rolling spray lifts away from the impact. The outer wisps
	// shear downwind faster than the dense spray at the base.
	float drift = TIME * (0.35 + wind_strength * (1.0 - UV.y));
	float plume = sin(cell.x * 0.24 - drift + sin(cell.y * 0.31 + TIME * 1.9));
	float billow = smoothstep(-0.65, 0.85, plume + sin(cell.y * 0.18 + TIME * 1.2));
	// How deep in the cloud this is, 0 at its rim to 1 at its heart: the
	// painted shape is one flat cream, so the body comes from here. Taken
	// at three reaches, in whole art pixels, so the steps stay crisp.
	vec2 px = 1.0 / vec2(size);
	float core = 0.0;
	for (int r = 0; r < 3; r++) {
		float reach = 4.0 + 6.0 * float(r);
		float ring = 0.0;
		for (int i = 0; i < 4; i++) {
			float a = float(i) * 1.5708 + 0.4;
			ring += texture(TEXTURE, UV + vec2(cos(a), sin(a)) * reach * px).a;
		}
		core += ring * 0.25 / 3.0;
	}
	// a pixel-art cloud: a few tones, bright where the sun reaches the
	// billows' tops, bluer and cooler deep in and low down in its own shade
	float tone = clamp(0.36 + 0.62 * billow - 0.42 * core * (0.4 + UV.y) + 0.2 * (0.5 - UV.y), 0.0, 1.0);
	tone = floor(tone * 4.0 + 0.5) / 4.0;
	vec3 shade = vec3(0.58, 0.74, 0.92);
	vec3 lit = vec3(1.0, 0.995, 0.97);
	vec3 body = COLOR.rgb * mix(shade, lit, tone);
	COLOR.rgb = body + sun_light * (0.05 + tone * 0.12);
	// thin at the rim, dense at the heart, with an ordered dither between so
	// the cloud fades out in pixels rather than ending on an outline
	float bayer = fract(dot(mod(cell, vec2(2.0)), vec2(0.5, 0.25)) * 2.0 + 0.125);
	float body_a = mix(0.35, 1.0, smoothstep(0.15, 0.85, core));
	COLOR.a *= body_a * mix(0.7, 1.0, billow);
	if (core < 0.5 && bayer > core * 2.0 + 0.2) {
		COLOR.a *= 0.4;
	}
}
