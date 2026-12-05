shader_type canvas_item;
// The near things DepthLayers draws between the camera and the player: the
// tips of a clump of firs, a bank of ferns, sedge standing just in front of
// the view and slipping past faster than the ground. They stand in the
// shade: the art's own colours, darker and cooler, pulled toward three shade
// tones keyed off the art's shading so their form still reads, with a one-
// pixel rim of light along their top and left edges where the sky catches
// them. No Light2D lights them, and the sun's lift on the canvas comes back
// out (as for the hung skylines), so they stay in shade at noon; the day's
// tint still darkens them at night. The sprite's alpha (its modulate) fades
// the whole of one in or out: DepthLayers only turns it quickly, never holds
// it half-way.

#include "res://assets/shaders/sway.gdshaderinc"

global uniform vec3 sun_light;

// The shade tones, darkest to lightest, and snow lying on them.
uniform vec3 tone_dark : source_color = vec3(0.13, 0.2, 0.19);
uniform vec3 tone_mid : source_color = vec3(0.2, 0.3, 0.27);
uniform vec3 tone_light : source_color = vec3(0.3, 0.41, 0.35);
uniform vec3 tone_snow : source_color = vec3(0.55, 0.62, 0.72);
// How much of the art's own colour is kept, and how dark it is drawn.
uniform float keep = 0.4;
uniform vec3 art_shade = vec3(0.5, 0.57, 0.6);
// The rim's light: this share of the art's own lit colour.
uniform float rim = 0.6;

void vertex() {
	SWAY_VERTEX
}

void fragment() {
	vec2 uv = sway_uv(UV, TEXTURE_PIXEL_SIZE, sway_foot, TIME);
	vec4 tex = texture(TEXTURE, uv) * sway_inside(uv);
	if (tex.a < 0.5) {
		discard;
	}
	float lum = dot(tex.rgb, vec3(0.3, 0.55, 0.15));
	vec3 c = lum < 0.28 ? tone_dark : (lum < 0.5 ? tone_mid : tone_light);
	bool snow = lum > 0.68 && tex.b >= tex.r;
	c = snow ? tone_snow : mix(c, tex.rgb * art_shade, keep);
	// the rim: open sky above or to the left of this pixel
	vec2 up = uv - vec2(0.0, TEXTURE_PIXEL_SIZE.y);
	vec2 left = uv - vec2(TEXTURE_PIXEL_SIZE.x, 0.0);
	float above = up.y < 0.0 ? 0.0 : texture(TEXTURE, up).a;
	float beside = left.x < 0.0 ? 0.0 : texture(TEXTURE, left).a * sway_inside(left);
	if (!snow && (above < 0.5 || beside < 0.5)) {
		c = max(c, tex.rgb * rim);
	}
	COLOR = vec4(c * sway_modulate.rgb / (1.0 + sun_light), sway_modulate.a);
}

void light() {
	LIGHT = vec4(0.0);
}
