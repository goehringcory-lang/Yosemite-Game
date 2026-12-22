// Fades the park map's print outside the map itself as map_fog.gdshader fades
// never-seen country inside it (the same paper and hatching, in the same
// places), so the map's edge doesn't show as a line.
shader_type canvas_item;
render_mode unshaded;

uniform vec2 size = vec2(200.0, 256.0);
uniform vec2 pad = vec2(0.0);

const vec3 PAPER = vec3(0.851, 0.769, 0.604);
const vec3 HATCH = vec3(0.769, 0.671, 0.486);

void fragment() {
	ivec2 c = ivec2(floor(UV * size - pad));
	// PAPER over the print at 0.7, then HATCH over both at 0.6
	COLOR = vec4(PAPER, 0.7);
	if ((c.x + 2 * c.y) % 6 == 0) {
		COLOR = vec4((PAPER * 0.28 + HATCH * 0.6) / 0.88, 0.88);
	}
}
