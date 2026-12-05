shader_type canvas_item;
// The near things DepthLayers draws between the camera and the player: the
// tips of a clump of firs, a bank of ferns, sedge standing just in front of
// the view and slipping past faster than the ground. They stand in the
// shade: the art's own colours, darker and cooler, pulled toward three shade
// tones keyed off the art's shading so their form still reads, with a one-
// pixel rim of light along their tops where the sky catches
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
uniform vec3 tone_snow : source_color = vec3(0.6, 0.67, 0.78);
uniform vec3 tone_snow_lit : source_color = vec3(0.78, 0.84, 0.9);
// How much of the art's own colour is kept, and how dark it is drawn.
uniform float keep = 0.3;
uniform vec3 art_shade = vec3(0.5, 0.57, 0.6);
// The rim's light: this much brighter than the lightest shade tone.
uniform float rim_lift = 1.45;
// Snow on the branches (DepthLayers sets it while it lies on the trees):
// the top three pixels of the clump and the lit tops of its boughs go white.
uniform float snow_cap = 0.0;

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
	// snow lying on the boughs: pale and bluer than any needle
	bool snow = lum > 0.5 && tex.b > tex.r + 0.08;
	c = snow ? (lum > 0.75 ? tone_snow_lit : tone_snow) : mix(c, tex.rgb * art_shade, keep);
	// the rim: open sky above this pixel catches the light
	vec2 up = uv - vec2(0.0, TEXTURE_PIXEL_SIZE.y);
	float above = up.y < 0.0 ? 0.0 : texture(TEXTURE, up).a * sway_inside(up);
	vec2 up2 = uv - vec2(0.0, 2.0 * TEXTURE_PIXEL_SIZE.y);
	float above2 = up2.y < 0.0 ? 0.0 : texture(TEXTURE, up2).a * sway_inside(up2);
	vec2 up3 = uv - vec2(0.0, 3.0 * TEXTURE_PIXEL_SIZE.y);
	float above3 = up3.y < 0.0 ? 0.0 : texture(TEXTURE, up3).a * sway_inside(up3);
	// what catches the light (snow, the rim) keeps the sun's lift
	float shade = 1.0 / (1.0 + dot(sun_light, vec3(0.333)));
	bool lit = snow;
	if (snow_cap > 0.2 && (above < 0.5 || above2 < 0.5 || above3 < 0.5)) {
		// snow lying thick along the top of the clump while it lies on the
		// trees: its edge a shade darker, so the white still has an outline
		c = above < 0.5 ? tone_snow : tone_snow_lit;
		lit = true;
	} else if (snow_cap > 0.2 && lum >= 0.5) {
		// and on every bough the art lights from above
		c = tone_snow;
		lit = true;
	} else if (!snow && above < 0.5) {
		c = max(c, mix(tone_light * rim_lift, tex.rgb * 0.7, 0.4));
	}
	COLOR = vec4(c * sway_modulate.rgb * (lit ? 1.0 : shade), sway_modulate.a);
}

void light() {
	LIGHT = vec4(0.0);
}
