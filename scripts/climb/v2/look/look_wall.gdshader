shader_type canvas_item;
// The v2 climbing wall, lit (thread 10's look). The picture it draws is the
// rock's features (LookWallPaint: L8 at DENSITY, flat rock = FLAT); the swells,
// sheets, broken facets, stains and marks come in as textures of their own.
// Light is worked out here every frame from the hour, the weather and the
// headlamp, so the paint never has to be redone:
//   - each exfoliation sheet and each facet of broken rock is a plane that
//     faces the sun or turns from it, with a crisp step at its edge;
//   - holds, ledges and cracks are lit by their slopes and throw a shadow
//     away from the sun, so they read the way real ones do;
//   - the result is stepped onto the rock's own ramp (ClimbRock.colors),
//     dithered only mid-step, so the face keeps the game's pixel-art tones;
//   - then crystals, stains, chalk, lichen, wet sheen, the night and the lamp.
// It covers most of the screen, so it reads as few textures a pixel as it can:
// flat rock (relief_tex) skips the height's neighbours and the shadow, and
// only broken rock reads the facets. None of the textures has mipmaps, so
// they are read with textureLod.
// With ice on, the same pictures light a glacier: wind-carved snow, blue ice
// where the snow is thin, no crystals, stains or lichen.

uniform sampler2D forms_tex : filter_linear, repeat_enable;
// the slope of forms_tex, worked out once by the painter (LookWallPaint._slope)
uniform sampler2D swell_tex : filter_linear, repeat_enable;
// 1 where a height pixel within reach isn't flat rock (LookWallPaint._relief)
uniform sampler2D relief_tex : filter_nearest;
const int RELIEF_CELL = 8;
uniform sampler2D plates_tex : filter_nearest;
uniform sampler2D chips_tex : filter_nearest;
uniform sampler2D stains_tex : filter_linear, repeat_enable;
uniform sampler2D mottle_tex : filter_linear;
uniform sampler2D marks_tex : filter_nearest;
uniform sampler2D edge_tex : filter_nearest;
// 0 granite, 1 snow and ice; blue is how much bare ice shows (0..1)
uniform float ice = 0.0;
uniform float blue_ice = 0.0;
// 0..1: big pale feldspar crystals standing in the stone (Cathedral Peak)
uniform float crystals = 0.0;
// how strongly the sheets, the broken facets and the streaks show
uniform float plate_relief = 1.0;
uniform float chip_relief = 1.0;
uniform float stain_amount = 1.0;
// 1 on a dike pitch: edge_tex carries the dike's line
uniform float dike = 0.0;
// a boulder's rounded top: its highest row and the column it's over (pixels);
// far above the picture on a cliff
uniform float crown = -99999.0;
uniform float crown_x = 0.0;
// The rock's ramp for this hour, dark to light (ClimbRock.colors(...).ramp).
uniform vec3 ramp[24];
uniform int ramp_count = 20;
// The same rock at midday: what the headlamp shows (its light is white,
// whatever the hour has done to the ramp).
uniform vec3 ramp_day[24];
// the sun's light as it travels across the picture (+y down), its colour
// and strength (0 = shade or night)
uniform vec2 sun_travel = vec2(0.6, 0.8);
uniform vec3 sun_color : source_color = vec3(1.0);
uniform float sun_strength = 0.7;
// 0 day .. 1 full night (moonlight only outside the lamp)
uniform float night = 0.0;
uniform float night_floor = 0.22;
// the headlamp, in this picture's pixels, and its radius in pixels
uniform vec2 lamp_pos = vec2(-9999.0);
uniform float lamp_radius = 312.0;
uniform vec3 lamp_color : source_color = vec3(1.0, 0.95, 0.86);
// rain on the rock, 0..1, on top of the painted wet streaks
uniform float wet = 0.0;
uniform vec3 chalk_color : source_color = vec3(0.96, 0.94, 0.88);
uniform vec3 lichen_color : source_color = vec3(0.62, 0.68, 0.36);
uniform vec3 streak_color : source_color = vec3(0.13, 0.12, 0.14);
uniform vec3 rust_color : source_color = vec3(0.72, 0.48, 0.24);
uniform float time = 0.0;

const int BAYER[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
const float FLAT = 128.0 / 255.0;

float hash(vec2 p) {
	vec3 q = fract(p.xyx * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// A sheet's or facet's tilt, from its cell value: x right, y up the picture.
vec2 tilt(float cell) {
	return vec2(fract(cell * 37.7) - 0.5, fract(cell * 91.3) - 0.5);
}

void fragment() {
	vec2 tsize = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 d = TEXTURE_PIXEL_SIZE;
	// Zoomed out, several texels share a screen pixel: work in those blocks,
	// so the fine grain doesn't shimmer.
	float block = clamp(floor(fwidth(UV.x) * tsize.x + 0.5), 1.0, 4.0);
	vec2 px = floor(UV * tsize / block) * block;
	vec2 uv = (px + 0.5) * d;
	vec4 edge = textureLod(edge_tex, vec2(0.5, uv.y), 0.0);
	// Past the arete: sky (the backdrop shows through).
	if (px.x >= edge.g) {
		discard;
	}
	// A boulder's top rounds off to either side, in blunt steps.
	float over = (floor(px.x / 26.0) + 0.5) * 26.0 - crown_x;
	float brow = crown + over * over * 0.00034 + hash(vec2(floor(px.x / 26.0), 9.0)) * 7.0;
	if (px.y < brow) {
		discard;
	}
	ivec2 bp = ivec2(px / block) & ivec2(3);
	float bayer = (float(BAYER[bp.y * 4 + bp.x]) + 0.5) / 16.0;

	// --- the planes of the face
	vec2 swell = textureLod(swell_tex, uv, 0.0).rg;
	float mottle = textureLod(mottle_tex, uv, 0.0).r;
	float plate = textureLod(plates_tex, uv, 0.0).r;
	float plate_l = textureLod(plates_tex, uv - vec2(2.0 * d.x, 0.0), 0.0).r;
	float plate_u = textureLod(plates_tex, uv - vec2(0.0, 2.0 * d.y), 0.0).r;
	// Broken rock comes in belts, along with the mottling, and on some sheets.
	float broken = smoothstep(0.52, 0.66, mottle * 0.6 + fract(plate * 17.3) * 0.4) * chip_relief * (1.0 - ice);
	float chip = 0.0;
	float chip_u = 0.0;
	if (broken > 0.0) {
		chip = textureLod(chips_tex, uv, 0.0).r;
		chip_u = textureLod(chips_tex, uv - vec2(0.0, 2.0 * d.y), 0.0).r;
	}
	vec2 slope = swell * mix(1.1, 2.0, ice);
	slope += tilt(plate) * 0.42 * plate_relief;
	slope += tilt(chip) * 0.36 * broken;

	// --- what is cut into it and stands out of it
	float h = FLAT;
	vec2 cut = vec2(0.0);
	float shadow = 0.0;
	if (texelFetch(relief_tex, ivec2(px) / RELIEF_CELL, 0).r > 0.5) {
		h = textureLod(TEXTURE, uv, 0.0).r;
		float hl = textureLod(TEXTURE, uv - vec2(d.x * block, 0.0), 0.0).r;
		float hr = textureLod(TEXTURE, uv + vec2(d.x * block, 0.0), 0.0).r;
		float hu = textureLod(TEXTURE, uv - vec2(0.0, d.y * block), 0.0).r;
		float hd = textureLod(TEXTURE, uv + vec2(0.0, d.y * block), 0.0).r;
		cut = vec2(hl - hr, hd - hu) * 7.5;
		// Shadows: is there something standing between this spot and the sun?
		// (Reach further than RELIEF_REACH in the painter and it must grow too.)
		vec2 back = -normalize(sun_travel) * d;
		shadow = max(shadow, textureLod(TEXTURE, uv + back * 3.0, 0.0).r - h - 0.05);
		shadow = max(shadow, textureLod(TEXTURE, uv + back * 6.0, 0.0).r - h - 0.11);
		shadow = max(shadow, textureLod(TEXTURE, uv + back * 10.0, 0.0).r - h - 0.19);
		shadow = max(shadow, textureLod(TEXTURE, uv + back * 15.0, 0.0).r - h - 0.28);
		shadow = smoothstep(0.0, 0.08, shadow);
	}
	vec3 n = normalize(vec3(slope + cut, 1.0));
	vec3 sun = normalize(vec3(-sun_travel.x, sun_travel.y, 0.9));
	float facing = dot(n, sun);
	float sunlit = sun_strength;

	// --- how light it is, 0..1 along the ramp
	float level = mix(0.6, 0.76, ice) + (mottle - 0.5) * mix(0.12, 0.08, ice);
	float bite = mix(0.55, 0.85, clamp(sunlit / 0.8, 0.0, 1.0));
	level += (facing - sun.z) * bite * mix(0.62, 0.5, ice);
	// The step at a sheet's edge: a bright arris over a dark line.
	float step_p = (plate - plate_u) + (plate_l - plate) * sign(sun_travel.x);
	level += clamp(step_p * 3.0, -1.0, 1.0) * mix(0.13, 0.07, ice) * plate_relief;
	level += clamp((chip - chip_u) * 3.0, -1.0, 1.0) * 0.07 * broken;
	level -= shadow * mix(0.4, 0.28, ice) * mix(0.6, 1.0, clamp(sunlit / 0.5, 0.0, 1.0));
	// Cracks, pockets and crevasses hold the dark whatever the sun does.
	float cavity = smoothstep(FLAT - 0.06, 0.06, h);
	level = mix(level, level * 0.12 + 0.02, cavity * mix(1.0, 0.62, ice));

	// The side face past the corner, turned to or from the sun.
	float side = step(edge.r, px.x);
	float side_lit = sun_travel.x < -0.12 ? 0.1 : -0.26;
	level += side * side_lit * (1.0 - night * 0.5);
	level += (1.0 - side) * step(edge.r - 2.0 * block, px.x) * 0.16 * (1.0 - night);

	// Sun along the brow of a boulder.
	level += step(px.y, brow + 5.0) * 0.2 * (1.0 - night);

	// A dike: a paler band standing a little proud, finer grained.
	float on_dike = 0.0;
	if (dike > 0.5) {
		float across = (px.x - edge.b) / max(edge.a, 1.0);
		on_dike = step(abs(across), 1.0);
		level += on_dike * 0.12;
		float rim = step(abs(abs(across) - 1.0) * edge.a, 2.5);
		level += rim * (across * sun_travel.x > 0.0 ? -0.22 : 0.12);
	}

	// --- stains: black where winter melt runs, gold beside it
	vec4 marks = textureLod(marks_tex, uv, 0.0);
	float black = 0.0;
	float gold = 0.0;
	if (ice < 0.5) {
		// Water shifts across at every sheet's edge, and frays into threads.
		vec2 run = vec2(uv.x + tilt(plate).x * 0.012, uv.y);
		float thread = textureLod(stains_tex, vec2(run.x * 5.0, run.y * 0.5 + 0.2), 0.0).r;
		// Only some sheets carry water, and it dries out as it runs.
		float carries = (fract(plate * 53.9) - 0.5) * 0.16 + (mottle - 0.5) * 0.3;
		float stain = textureLod(stains_tex, run, 0.0).r + (thread - 0.5) * 0.22 + carries + (bayer - 0.5) * 0.09;
		black = smoothstep(0.74, 0.86, stain) * stain_amount * (1.0 - ice);
		gold = smoothstep(0.66, 0.76, stain) * (1.0 - black) * stain_amount * (1.0 - ice);
	}
	black = max(black, marks.r * 0.9);
	level -= black * 0.17;

	// --- blue ice where the snow is thin: glassy, banded with old layers
	float bare = 0.0;
	if (ice > 0.5) {
		float thin = mottle * 0.7 + fract(plate * 17.3) * 0.3;
		bare = step(1.0 - blue_ice, thin + (bayer - 0.5) * 0.02);
		float layer = hash(vec2(floor((px.y + px.x * 0.14 + tilt(plate).y * 90.0) / 19.0), 3.0));
		level -= bare * (0.15 + 0.12 * layer * layer);
		// Wind packs the snow into low shingles, each with a soft shaded foot.
		vec2 wind = vec2(uv.x * 2.0 + 0.13, uv.y * 7.0);
		float drift = textureLod(forms_tex, wind, 0.0).r - textureLod(forms_tex, wind - vec2(0.004, 0.022), 0.0).r;
		level += clamp(drift * 1.5, -0.075, 0.04) * (1.0 - bare * 0.6);
	}

	float wetness = clamp(marks.a + wet * 0.8, 0.0, 1.0);
	level *= 1.0 - wetness * mix(0.3, 0.12, ice);

	// --- onto the ramp: the two tones either side, dithered mid-step
	float idx = clamp(level, 0.0, 1.0) * float(ramp_count - 1);
	int lo = int(floor(idx));
	int hi = min(lo + 1, ramp_count - 1);
	float f = clamp((fract(idx) - 0.3) / 0.4, 0.0, 1.0);
	int tone = f > bayer ? hi : lo;
	// Granite's salt and pepper: dark mica, pale quartz and feldspar.
	float speck = hash(px / block + 7.1);
	if (ice < 0.5 && cavity < 0.3) {
		if (speck > 0.972) {
			tone = max(tone - 3, 0);
		} else if (speck < 0.035) {
			tone = min(tone + 2, ramp_count - 1);
		} else if (speck < 0.12) {
			tone = max(tone - 1, 0);
		}
		if (crystals > 0.0) {
			// Feldspar crystals as long as a thumb, standing out of the stone.
			vec2 cell = floor(px / 17.0);
			float pick = hash(cell + 3.7);
			if (pick < crystals * 0.34) {
				vec2 at = px - cell * 17.0 - vec2(2.0 + 8.0 * hash(cell + 11.0), 2.0 + 8.0 * hash(cell + 23.0));
				vec2 size = hash(cell + 31.0) < 0.5 ? vec2(3.0, 5.0) : vec2(5.0, 3.0);
				if (at.x >= 0.0 && at.y >= 0.0 && at.x < size.x && at.y < size.y) {
					tone = min(tone + (at.y < 1.0 ? 5 : 3), ramp_count - 1);
				} else if (at.x >= 0.0 && at.x < size.x + 1.0 && at.y >= size.y && at.y < size.y + 1.0) {
					tone = max(tone - 3, 0);
				}
			}
		}
	} else if (ice > 0.5 && speck > 0.994 && facing > sun.z) {
		// The odd grain of snow glitters.
		tone = ramp_count - 1;
	}
	vec3 col = ramp[tone];
	vec3 day_col = ramp_day[tone];
	col *= mix(vec3(1.0), sun_color, clamp(sun_strength * max(facing, 0.0), 0.0, 1.0) * 0.35 * (1.0 - shadow));
	// Skylight fills the shadows blue.
	col = mix(col, col * vec3(0.9, 0.95, 1.12), max(shadow, cavity) * 0.6 * (1.0 - night));
	float lum = dot(col, vec3(0.3, 0.55, 0.15));
	col = mix(col, streak_color * (0.6 + lum), black * 0.3);
	col = mix(col, rust_color * (0.35 + lum * 1.05), gold * 0.2);
	day_col = mix(day_col, rust_color * (0.35 + dot(day_col, vec3(0.3, 0.55, 0.15)) * 1.05), gold * 0.2);
	if (ice > 0.5) {
		// Light comes back out of a crevasse and bare ice blue-green.
		col = mix(col, col * vec3(0.8, 0.98, 1.06), max(bare * 0.6, cavity * 0.7));
		// Snow is white, and its shade is the sky's.
		col *= mix(vec3(0.84, 0.93, 1.08), vec3(0.96, 0.99, 1.04), smoothstep(0.55, 0.85, level));
	}
	// Lichen grows in crusts: solid at the heart, crumbs at the rim.
	float crust = step(0.42, marks.g + (hash(floor(px / (2.0 * block)) + 5.0) - 0.5) * 0.5) * step(0.05, marks.g);
	col = mix(col, lichen_color * (0.45 + 0.6 * lum), crust * 0.5 * (1.0 - cavity));
	// Chalk rubs onto the high grains first.
	float chalk = step(bayer * 0.75 + 0.12, marks.b) * (1.0 - cavity);
	col = mix(col, chalk_color * clamp(0.5 + level * 0.55, 0.4, 1.05), chalk * 0.72);
	// wet rock glints where it faces the light
	if (wetness > 0.0) {
		float glint = pow(max(facing, 0.0), 24.0) * wetness * (0.5 + 0.5 * sin(time * 2.0 + px.y * 0.15));
		col += vec3(glint) * 0.35 * (1.0 - night);
	}
	// night: moonlight outside the lamp, the lamp's warm pool inside
	if (night > 0.0) {
		float r = length(px - lamp_pos) / lamp_radius;
		float pool = clamp(1.0 - r * r, 0.0, 1.0);
		float keep = mix(1.0, night_floor, night);
		vec3 moon = col * vec3(0.75, 0.82, 1.1);
		vec3 dark = mix(col, moon, night) * keep;
		vec3 lamp = day_col * lamp_color * (0.75 + 0.3 * max(facing, 0.0) + 0.15 * max(n.z, 0.0));
		lamp = mix(lamp, chalk_color, chalk * 0.6);
		col = mix(dark, lamp, pool * night);
	}
	COLOR = vec4(col, 1.0);
}
