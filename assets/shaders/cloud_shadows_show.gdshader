shader_type canvas_item;
// Lays the cloud shadows over the world (scripts/world/cloud_shadows.gd): each
// texel of the picture cloud_shadows.gdshader worked out is the shade's depth
// for one 2x2 cell of world pixels, read with linear filtering. It deepens in
// steps too fine to see: three hard ones, as it had, drew every cloud as a
// stack of dark stains on the ground.

uniform float strength : hint_range(0.0, 1.0) = 0.14;
uniform vec3 shade : source_color = vec3(0.06, 0.09, 0.2);

void fragment() {
	float level = floor(texture(TEXTURE, UV).r * 16.0 + 0.5) / 16.0;
	COLOR = vec4(shade, level * strength);
}
