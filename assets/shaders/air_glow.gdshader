shader_type canvas_item;
render_mode blend_disabled;
// AirGlow's glow on its own, for rooms (and anywhere else the outdoor grade,
// which otherwise lays the glow in, is off). See air_glow.gdshaderinc.

uniform sampler2D screen : hint_screen_texture, filter_nearest;
#include "res://assets/shaders/air_glow.gdshaderinc"

void fragment() {
	COLOR = vec4(air_glow_over(texture(screen, SCREEN_UV).rgb, SCREEN_UV), 1.0);
}
