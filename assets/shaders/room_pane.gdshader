shader_type canvas_item;
// A room's window (RoomWindows), drawn over the view outside it: the painted
// sashes stay, and the glass between them (which the room painters save at
// alpha 250, kit.Canvas.glass) lets the view through under two soft slanting
// reflections. After dark the glass gives back a little of the lamplight.
// Stained glass is drawn whole, and just goes dark when there's no daylight
// behind it.

uniform vec2 pane_size = vec2(64.0, 64.0);
uniform bool stained = false;
// What the daylight behind stained glass is multiplied by.
uniform vec3 daylight : source_color = vec3(1.0);
// 0 by day, 1 at full night.
uniform float night = 0.0;

varying vec2 pane_px;

void vertex() {
	pane_px = VERTEX;
}

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	if (stained) {
		COLOR = vec4(base.rgb * daylight, 1.0);
	} else if (base.a > 0.99) {
		COLOR = vec4(base.rgb, 1.0);
	} else {
		vec2 at = floor(pane_px);
		float band = mod(at.x + at.y * 0.7, pane_size.x * 1.5 + 8.0) / pane_size.x;
		float shine = step(0.2, band) * step(band, 0.36) + 0.6 * step(0.42, band) * step(band, 0.48);
		COLOR = vec4(mix(vec3(1.0), vec3(1.0, 0.78, 0.5), night), shine * mix(0.14, 0.05, night) + 0.03 * night);
	}
}
