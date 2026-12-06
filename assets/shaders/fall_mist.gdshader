shader_type canvas_item;
// A waterfall's mist cloud (SeasonalFalls): the picture breathes. Its edge
// is eaten away and put back in 2 px cells that drift slowly, so the cloud
// seems to boil and rise instead of sitting still. Only arithmetic on top of
// the drawing.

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
	// a gentle swell in strength
	COLOR.a *= 0.88 + 0.12 * sin(TIME * 0.9 + cell.x * 0.15);
}
