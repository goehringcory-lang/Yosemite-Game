shader_type canvas_item;
// Light on the things fixed to the wall and the ground under it: the hour's
// own light everywhere, and the headlamp's only where its pool falls.

uniform vec3 light = vec3(1.0);
uniform vec3 lamp_light = vec3(1.0, 0.94, 0.83);
// in this node's own pixels
uniform vec2 lamp_pos = vec2(0.0);
uniform float lamp_radius = 156.0;
uniform float lamp_on = 0.0;

varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float pool = clamp(1.0 - distance(floor(at) + 0.5, lamp_pos) / lamp_radius, 0.0, 1.0);
	COLOR.rgb *= mix(light, lamp_light, smoothstep(0.0, 0.5, pool) * lamp_on);
}
