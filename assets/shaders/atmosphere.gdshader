shader_type canvas_item;
render_mode blend_disabled;
// The outdoor grade; the body is in atmosphere.gdshaderinc. (By night and in
// golden hour Atmosphere swaps to atmosphere_glow.gdshader, the same grade
// with AirGlow's glow laid in first.)

#include "res://assets/shaders/atmosphere.gdshaderinc"
