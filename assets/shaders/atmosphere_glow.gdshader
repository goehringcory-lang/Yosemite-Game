shader_type canvas_item;
render_mode blend_disabled;
// The outdoor grade with the glow of the lamps and fires in the night air
// laid in first (AirGlow, High graphics). Only used while something glows:
// the glow reads the screen's blurred mipmaps, which the renderer only makes
// for a shader that asks for them, so by day the plain grade skips that work.

#define AIR_GLOW
#include "res://assets/shaders/atmosphere.gdshaderinc"
