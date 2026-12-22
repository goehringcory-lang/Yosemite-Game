shader_type canvas_item;
// The title logo's glint: now and then a narrow band of light sweeps across
// the letters, slanted, in whole pixels, brightening only the cream fill
// (the outline, the gold shade and the emblem stay as drawn).

uniform vec2 logo_size = vec2(234.0, 168.0);
// Seconds between sweeps, and how long one takes to cross.
uniform float every = 9.0;
uniform float sweep = 0.9;
// Seconds into the cycle (set by the title, so it starts after the logo lands).
uniform float clock = 0.0;
uniform vec3 key = vec3(0.98, 0.941, 0.839);
uniform vec3 glint = vec3(1.0, 1.0, 0.96);

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 px = floor(UV * logo_size);
	float t = mod(clock, every) / sweep;
	if (t < 1.0 && distance(c.rgb, key) < 0.03) {
		// the band's left edge, moving from before the logo to past it
		float edge = mix(-logo_size.y - 8.0, logo_size.x + 8.0, t);
		float d = px.x + px.y * 0.6 - edge;
		if (d >= 0.0 && d < 6.0) {
			c.rgb = glint;
		}
	}
	COLOR = c;
}
