shader_type canvas_item;
// The park map's fog (MapFog.fog_image) shows the brochure print where the
// park hasn't been seen yet: the fog keeps its shape and ragged edge (its
// alpha), and the print, drawn at the map's zoom, gives it the land.

uniform sampler2D print_tex : filter_nearest;
// The fog picture's 0..1 across the park map, onto the print's 0..1 (the
// print runs on past the map's edges).
uniform vec2 print_scale = vec2(1.0);
uniform vec2 print_offset = vec2(0.0);

void fragment() {
	float fog = texture(TEXTURE, UV).a;
	vec3 land = texture(print_tex, UV * print_scale + print_offset).rgb;
	COLOR = vec4(land, fog);
}
