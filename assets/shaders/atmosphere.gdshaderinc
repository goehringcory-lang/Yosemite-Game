// The outdoor grade (scripts/world/atmosphere.gd): the light of the valley over
// the whole picture, changing through the day. Shadows lean cool and lights
// lean warm, a gentle S-curve gives the midtones body, and the corners fall
// off a little, as through a lens. On top of that, from the sun's place in the
// sky (scripts/world/sun.gd):
//  - golden hour warms and richens the colour;
//  - alpenglow turns bare granite and snow pink and lifts it, after sunset;
//  - at night the unlit world goes silver-blue (the eye loses colour in the
//    dark), while lamplight keeps its warmth;
//  - haze (summer heat, fall smoke) softens the blacks.
// In the high country (alpine = 1, scripts/world/high_country.gd) the thin air
// is clearer: colour a touch richer, shade lit by a deep blue sky, alpenglow
// stronger on the domes, nights darker and bluer; and before the afternoon
// storm (gloom) the light goes slate grey under the clouds.
// (This is the body of atmosphere.gdshader and, with AIR_GLOW defined, of
// atmosphere_glow.gdshader, which lays AirGlow's glow in first.)
// It reads the screen pixel for pixel, so the art stays crisp. (The halos
// round lamps and fires are NightLight's own.)

uniform sampler2D screen : hint_screen_texture, filter_nearest;
#ifdef AIR_GLOW
#include "res://assets/shaders/air_glow.gdshaderinc"
#endif
uniform float strength : hint_range(0.0, 1.0) = 1.0;
uniform vec3 warm : source_color = vec3(1.0, 0.93, 0.8);
uniform vec3 cool : source_color = vec3(0.78, 0.86, 1.0);
uniform float vignette : hint_range(0.0, 1.0) = 0.22;
// The day and night tint (DayNight) right now, so the shader can tell a
// grey rock from a grey dusk.
uniform vec3 tint : source_color = vec3(1.0);
uniform float golden : hint_range(0.0, 1.0) = 0.0;
// Strength of the daylight palette, set per season. The focus follows the
// player in viewport coordinates, including when the camera tilts up a wall.
uniform vec2 player_uv = vec2(0.5);
uniform float vivid : hint_range(0.0, 1.0) = 1.0;
// How much the shade cools under a low, warm sun (0 leaves the old wash).
uniform float low_sun : hint_range(0.0, 1.0) = 0.6;
uniform float alpenglow : hint_range(0.0, 1.0) = 0.0;
uniform vec3 alpen_color : source_color = vec3(1.0, 0.66, 0.58);
uniform float night : hint_range(0.0, 1.0) = 0.0;
uniform vec3 moon_color : source_color = vec3(0.62, 0.72, 1.0);
uniform float haze : hint_range(0.0, 1.0) = 0.0;
uniform vec3 haze_color : source_color = vec3(0.78, 0.82, 0.9);
uniform float alpine : hint_range(0.0, 1.0) = 0.0;
uniform float gloom : hint_range(0.0, 1.0) = 0.0;
// A storm overhead (Storm.dark): the sun gone, the light flat and slate
// under the cloud; [snowy] 1 makes it a snowstorm's pale light instead.
uniform float storm : hint_range(0.0, 1.0) = 0.0;
uniform float snowy : hint_range(0.0, 1.0) = 0.0;
// Lightning: for a moment everything not already lit by a lamp is thrown
// into cold white light.
uniform float flash : hint_range(0.0, 1.0) = 0.0;
// A big fire going up (GreaseBomb): for a few seconds everything round it is
// lit warm by it, the brighter the nearer, and the night air over it glows.
// [fire_pos] is where its heart is on screen (UV), [fire_reach] how far its
// light carries (a share of the screen's height).
uniform float fire_light : hint_range(0.0, 1.0) = 0.0;
uniform vec2 fire_pos = vec2(0.5);
uniform float fire_reach = 0.8;
uniform vec3 fire_color : source_color = vec3(1.0, 0.62, 0.3);

// The player's headlamp: where it is and how far its beam reaches (screen
// UV: from xy, by zw), and how bright (0 off). Its light is a white LED's, so
// what it lights keeps its own colour instead of turning to lamp gold.
uniform vec4 head_beam = vec4(0.0);
uniform float head_level : hint_range(0.0, 1.0) = 0.0;

float luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

// Each step below only runs when its uniform is on (most are off at any one
// hour: no golden hour at noon, no night by day, no alpine air in the
// Valley); a step that is off would leave the colour exactly as it was, so
// skipping it changes nothing but the cost.
void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	// How much of this pixel is lamp or fire glow in the air (High only):
	// the night keeps its colour, as it does for the lamp-lit ground.
	float glow_lit = 0.0;
#ifdef AIR_GLOW
	// the lamps' glow in the air comes first, as it did when it was the
	// world's own (AirGlow): the grade then colours it with the night. The
	// cores it blooms from are nearly white, but what lights the night
	// air is lamp and fire light, so the glow leans warm amber.
	if (glow_intensity > 0.0) {
		vec3 ag = clamp(air_glow(SCREEN_UV), vec3(0.0), vec3(1.0));
		ag = mix(ag, vec3(luma(ag)) * vec3(1.22, 0.93, 0.6), 0.5);
		glow_lit = clamp(luma(ag) * 4.0, 0.0, 1.0);
		c = vec3(1.0) - (vec3(1.0) - c) * (vec3(1.0) - clamp(ag, vec3(0.0), vec3(1.0)));
	}
#endif
	float lum = luma(c);
	float tint_lum = max(luma(tint), 0.05);
	float day = 1.0 - night;
	// How warm the day's tint is now (0 white or blue, 1 amber or orange).
	float warmth = smoothstep(0.12, 0.45, (tint.r - tint.b) / max(tint.r, 0.05));
	// Before sunrise and after sunset: the tint dim and not warm.
	float dusk = (1.0 - warmth) * day * (1.0 - smoothstep(0.7, 0.85, tint_lum));
	bool low = warmth * low_sun > 0.0;
	bool high = alpine * day > 0.0;
	bool pale_light = warmth > 0.0 || dusk > 0.0;
	// The colour of the thing itself, with today's light taken back out, and
	// whether a lamp or fire lights it (much brighter than the light around
	// it); only the steps below that need them work them out.
	vec3 base = vec3(0.0);
	float base_lum = 0.0;
	float base_sat = 0.0;
	float lit = 0.0;
	if (pale_light || low || high || alpenglow > 0.0 || gloom > 0.0 || night > 0.0 || storm > 0.0 || flash > 0.0 || fire_light > 0.0) {
		base = c / max(tint, vec3(0.05));
		base_lum = luma(base);
		base_sat = max(base.r, max(base.g, base.b)) - min(base.r, min(base.g, base.b));
		lit = smoothstep(1.15, 1.7, lum / tint_lum);
	}

	// Ease the contrast curve in full daylight to keep detail in the shade.
	float mid = smoothstep(0.85, 0.97, tint_lum) * day;
	// Bright skin (peach: red over green over blue, mid saturation) is kept
	// out of the contrast curve and the warm split, which pushed lit faces to
	// pale yellow at midday.
	float skin_sat = max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b));
	float skin_ratio = (c.g - c.b) / max(c.r - c.b, 0.001);
	float skin = smoothstep(0.45, 0.62, luma(c)) * smoothstep(0.12, 0.2, skin_sat) * (1.0 - smoothstep(0.42, 0.55, skin_sat))
		* step(c.g, c.r) * step(c.b, c.g) * smoothstep(0.3, 0.42, skin_ratio) * (1.0 - smoothstep(0.62, 0.78, skin_ratio));
	vec3 g = mix(c, c * c * (3.0 - 2.0 * c), (0.18 - 0.05 * mid) * (1.0 - 0.7 * skin));
	vec3 tone = mix(cool, warm, smoothstep(0.15, 0.75, lum));
	g = mix(g, g * tone * 1.04, (0.32 + 0.08 * mid) * (1.0 - 0.8 * skin));

	// Pale, nearly colourless things (paving, sand, granite, white paint) take
	// a coloured light most plainly, so they show what the light is like.
	if (pale_light) {
		float pale = smoothstep(0.45, 0.8, base_lum) * (1.0 - smoothstep(0.15, 0.35, base_sat)) * (1.0 - lit);

		// Golden hour: the low sun turns pale things cream and gold, not salmon.
		// The tint's orange stays in the midtones; the pale surfaces keep its
		// brightness but take a gold light (luma about 1, so nothing dims).
		g = mix(g, base * tint_lum * vec3(1.2, 1.06, 0.82), pale * warmth * 0.45);

		// After sunset and before sunrise, the light is the blue of the sky:
		// pale things go a dim cool blue rather than lilac or mauve.
		g = mix(g, base * tint_lum * vec3(0.9, 1.02, 1.24), pale * dusk * 0.7);
	}

	// Group the sunlit colours into broad values. The grade works on a
	// single sample so the pixel edges and the lettering on signs stay sharp.
	float sunlight = vivid * day * smoothstep(0.52, 0.88, tint_lum)
		* (1.0 - storm) * (1.0 - gloom) * (1.0 - 0.65 * warmth);
	if (sunlight > 0.0) {
		// Keep the player's surroundings in focus, even at the edge of a map.
		vec2 delta = (SCREEN_UV - player_uv) * vec2(1.78, 1.0);
		float focus = 1.0 - smoothstep(0.04, 0.38, length(delta));
		float far_air = (1.0 - smoothstep(0.0, 0.46, SCREEN_UV.y)) * (1.0 - focus);
		float value = luma(g);
		float shade = 1.0 - smoothstep(0.16, 0.52, value);
		// Quiet the yellows in green foliage, leaving the turquoise Merced
		// and the gold of autumn outside the green ramp.
		float leaf = smoothstep(0.01, 0.14, g.g - max(g.r, g.b));
		vec3 paint = mix(vec3(value), g, 1.12 + 0.06 * focus - 0.17 * leaf);
		paint *= mix(vec3(1.0), vec3(0.96, 1.01, 1.10), leaf);

		// Cool skylight in the shade, warm reflected light on the ochre
		// tread of paths. Lift midtones near the player without a white halo.
		float earth = smoothstep(0.06, 0.2, g.r - g.b) * smoothstep(0.02, 0.1, g.g - g.b)
			* (1.0 - smoothstep(0.12, 0.27, g.r - g.g));
		paint = mix(paint, vec3(0.10, 0.19, 0.30), shade * 0.18);
		paint += paint * (1.0 - paint) * vec3(1.0, 0.88, 0.59)
			* (0.06 + 0.18 * earth + 0.24 * focus);
		// Roll off bright stone, roofs and painted metal. Distant silhouettes
		// lose contrast to blue air, less so in the clear high country.
		paint -= max(paint - vec3(0.68), vec3(0.0)) * (0.36 - 0.16 * focus);
		paint = mix(paint, vec3(0.61, 0.75, 0.88) * tint, far_air * (0.16 - 0.05 * alpine));
		g = mix(g, paint, sunlight * (1.0 - 0.65 * skin));
	}

	// Blue hour: the minutes after sunset and before sunrise are dim but not
	// dull. The sky's blue light keeps the colour in the grass and trees
	// (they were going olive-grey), a little richer and lifted, with the
	// darks leaning cool.
	if (dusk > 0.0) {
		float dl = luma(g);
		float bh = dusk * (1.0 - warmth) * (1.0 - lit) * smoothstep(0.3, 0.55, tint_lum);
		vec3 rich = mix(vec3(dl), g, 1.28);
		rich = rich * vec3(0.96, 1.0, 1.08) * 1.06;
		g = mix(g, clamp(rich, vec3(0.0), vec3(1.0)), bh * 0.7);
	}

	// Golden hour: warmer and a little richer.
	if (golden > 0.0) {
		float gl = luma(g);
		g = mix(g, mix(vec3(gl), g, 1.1) * vec3(1.03, 1.0, 0.96), golden * 0.4);
	}

	// Leaves let the low sun through: grass and trees glow a yellow-green in
	// it. The orange tint alone turned them mustard, so they take back part
	// of their own green.
	if (warmth > 0.0) {
		float leafy = smoothstep(0.02, 0.16, base.g - max(base.r, base.b)) * (1.0 - lit);
		vec3 sunlit = base * tint_lum * vec3(1.1, 1.06, 0.7);
		g = mix(g, sunlit, leafy * warmth * 0.55);
	}

	// Low sun: the day's tint lays its orange over everything alike, but the
	// low sun only reaches what stands in its light. What it doesn't (the
	// dark of the trees, asphalt, the long shadows) is lit by the blue sky
	// overhead, so the darks give the orange back and lean cool, and the
	// evening reads as warm light and cool shade, not as a pink wash.
	if (low) {
		float shade = 1.0 - smoothstep(0.12, 0.5, base_lum);
		vec3 sky_lit = base * tint_lum * vec3(0.88, 0.95, 1.16);
		g = mix(g, mix(sky_lit, sky_lit * sky_lit * (3.0 - 2.0 * sky_lit), 0.18), warmth * shade * low_sun * (1.0 - lit));
	}

	// High country by day: clear air, so colour is a touch richer, and the
	// shade (lit by the deep blue sky overhead, not the sun) leans blue.
	if (high) {
		float al = luma(g);
		// (less in golden light, which richens the colour already)
		g = mix(g, mix(vec3(al), g, 1.1), alpine * day * (1.0 - gloom) * (1.0 - 0.7 * warmth));
		float shadow = 1.0 - smoothstep(0.1, 0.42, base_lum);
		g = mix(g, g * vec3(0.88, 0.95, 1.14), alpine * shadow * day * 0.4 * (1.0 - lit));
	}

	// Alpenglow on pale, colourless things: granite, snow, pale sand. It takes
	// the place of the tint's own colour rather than multiplying it (pink on
	// a mauve dusk made magenta), and in the valley it is only a blush on the
	// paving; up high the domes and snow catch it strongly.
	if (alpenglow > 0.0) {
		// (meadow sand, a little warmer than granite, stays out of it)
		float rock = smoothstep(0.5, 0.72, base_lum) * (1.0 - smoothstep(0.06, 0.16, base_sat)) * (1.0 - lit);
		// the glowing rock is brighter than the shaded ground around it: the
		// last sun is still on it when the floor has lost it
		g = mix(g, base * max(tint_lum, 0.62) * alpen_color * 1.38, rock * alpenglow * (0.25 + alpine * 0.2));
	}

	// Storm light: under the thunderheads the colour goes out of the meadow
	// and the light turns slate.
	if (gloom > 0.0) {
		float sl = luma(g);
		g = mix(g, vec3(sl) * vec3(0.82, 0.88, 0.97), gloom * 0.38 * (1.0 - lit));
		g *= 1.0 - gloom * 0.1 * (1.0 - lit);
	}

	// A rain or snow day: no sun, so no hard light and no warm and cool
	// sides; everything sits in the same soft grey. Rain light is dim and
	// slate, and the wet greens stay deep rather than washing out; a
	// snowstorm is brighter and nearly colourless. The darkest darks lift a
	// little, as they do through falling water.
	if (storm > 0.0) {
		float sl = luma(g);
		vec3 rainy = mix(vec3(sl), g, 0.78) * vec3(0.8, 0.87, 0.95) * 0.84;
		vec3 snowing = mix(vec3(sl), g, 0.62) * vec3(0.93, 0.96, 1.0) * 0.95;
		vec3 under = mix(rainy, snowing, snowy);
		under = mix(under, vec3(0.34, 0.37, 0.42) * tint_lum, 0.08);
		g = mix(g, under, storm * (1.0 - lit) * (1.0 - gloom * 0.6));
	}

	// Night: colour drains from what the lamps don't reach. Up high the
	// starlight is darker and bluer, with no valley haze to lift it.
	if (night > 0.0) {
		float nl = luma(g);
		vec3 moon = moon_color * mix(vec3(1.0), vec3(0.88, 0.95, 1.12), alpine);
		// Moonlight has contrast: the mids lift so shapes read, the lightest
		// things go silver, and the deepest shade stays blue-black.
		float nm = pow(clamp(nl, 0.0, 1.0), 0.8) * 1.16;
		vec3 silver = mix(vec3(1.0), vec3(1.06, 1.03, 0.97), smoothstep(0.25, 0.6, nm));
		vec3 moonlit = vec3(nm) * moon * silver * (1.0 - alpine * 0.1) + vec3(0.012, 0.016, 0.03);
		// Nothing the moon lights can be brighter than white under the
		// night tint, so anything over that is lamp or fire light (the faint
		// edges of a lamp's pool too) and keeps its warmth.
		float lamp = max(smoothstep(1.03, 1.45, lum / tint_lum), glow_lit);
		g = mix(g, moonlit, night * (0.55 + alpine * 0.15) * (1.0 - lamp));
		float head = 0.0;
		if (head_level > 0.0) {
			vec2 aspect = vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
			vec2 axis = head_beam.zw * aspect;
			vec2 rel = (SCREEN_UV - head_beam.xy) * aspect;
			float u = clamp(dot(rel, axis) / max(dot(axis, axis), 0.00001), 0.0, 1.0);
			head = head_level * (1.0 - smoothstep(0.7, 1.3, length(rel - axis * u) / (length(axis) * (0.18 + 0.5 * u))));
		}
		// Lamp and fire light is amber, so what it lights takes its colour:
		// green grass in a lamp's pool kept its full daytime green, and with
		// the amber lean below it went acid lime. Strong colours under the
		// lamp turn toward the lamp's own gold (a lit face or plank, already
		// warm and soft, hardly moves).
		float lamp_sat = max(g.r, max(g.g, g.b)) - min(g.r, min(g.g, g.b));
		float greenish = smoothstep(0.0, 0.12, g.g - max(g.r, g.b) * 0.9);
		g = mix(g, vec3(luma(g)) * vec3(1.3, 1.02, 0.62), lamp * night * (1.0 - head) * smoothstep(0.12, 0.45, lamp_sat) * mix(0.3, 0.75, greenish));
		// (the green is held back in a white beam too, or it goes neon)
		g = mix(g, vec3(luma(g)) * vec3(1.0, 1.02, 0.94), lamp * night * head * 0.45 * greenish);
		// and lamplight on the blue night reads neutral unless it leans amber
		g *= mix(vec3(1.0), mix(vec3(1.12, 1.0, 0.8), vec3(1.05, 1.0, 0.92), head), lamp * night);
	}

	// Haze: the air softens the colour and lifts the deepest blacks a little,
	// without greying the whole picture.
	if (haze > 0.0) {
		g = mix(g, max(g, haze_color * 0.18 * tint_lum), haze * 0.5);
		g = mix(g, vec3(luma(g)), haze * 0.12);
		g = mix(g, haze_color * tint, haze * 0.06);
	}

	// Lightning lights the whole scene at once, cold and without shadow.
	if (flash > 0.0) {
		vec3 struck = mix(vec3(luma(base)), base, 0.45) * vec3(0.86, 0.92, 1.0) * 0.9 + vec3(0.03, 0.035, 0.05);
		g = mix(g, max(g, struck), flash * (1.0 - lit));
	}

	// A fireball's light: what's near it takes its own colour back, warm, as
	// in a lamp's pool (cliffs, trees, tents and faces alike), falling off
	// with distance; and the smoke and night air round it glow orange.
	if (fire_light > 0.0) {
		vec2 fd = (SCREEN_UV - fire_pos) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0) / max(fire_reach, 0.001);
		float fr2 = dot(fd, fd);
		float fall = fire_light / (1.0 + fr2 * 7.0) * (1.0 - smoothstep(0.55, 1.0, sqrt(fr2)));
		vec3 by_fire = base * fire_color * 1.3;
		g = mix(g, max(g, by_fire), clamp(fall, 0.0, 1.0) * (1.0 - lit));
		g += fire_color * fire_light * 0.14 * exp(-fr2 * 8.0);
		// the flames and the fireball keep the colours they're drawn in
		// (the night's silver turned its cooling reds pink)
		float fiery = smoothstep(0.12, 0.3, c.r - c.b) * smoothstep(0.25, 0.45, c.r);
		g = mix(g, c * vec3(1.04, 0.98, 0.9), fiery * smoothstep(0.0, 0.15, fire_light) * exp(-fr2 * 2.5));
	}

	vec2 d = (SCREEN_UV - 0.5) * vec2(1.0, 0.78);
	float v = smoothstep(0.28, 0.72, length(d));
	g *= 1.0 - v * vignette * (1.0 + night * 0.6);

	COLOR = vec4(mix(c, g, strength), 1.0);
}
