shader_type canvas_item;
// The gallery's lights turned low, but for one soft round lamp on the display
// you're looking at (MuseumView), and half light on the rest of it. In the
// box's own units, as spot and piece (left, top, right, bottom) are.
uniform vec2 box = vec2(480.0, 270.0);
uniform vec2 spot = vec2(240.0, 100.0);
uniform float across = 60.0;
uniform vec4 piece = vec4(0.0);
uniform float dark = 0.5;

void fragment() {
	vec2 at = floor(UV * box * 2.0) / 2.0;
	float far = length((at - spot) * vec2(1.0, 1.1)) / across;
	// four even steps, as the rooms' lamplight falls
	float shade = floor(smoothstep(0.82, 1.5, far) * 4.0 + 0.5) / 4.0;
	vec2 off = max(max(piece.xy - at, at - piece.zw), vec2(0.0));
	shade *= mix(0.42, 1.0, floor(clamp(max(off.x, off.y) / 14.0, 0.0, 1.0) * 4.0) / 4.0);
	COLOR = vec4(0.055, 0.04, 0.07, dark * shade);
}
