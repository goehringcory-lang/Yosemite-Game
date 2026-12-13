shader_type canvas_item;
// A waterfall's ribbon thinned to the season's flow (see
// scripts/world/seasonal_falls.gd). Each row of the drawing is cut down to
// the middle part of its own ribbon, so the fall keeps its shape and its
// animation and just carries less water. A dry fall leaves the dark streak
// that years of water have stained down the granite.

//
// The water falls, too: bright streaks of it slide down the ribbon in each
// column of art pixels, faster in a full fall, and the ribbon's edges fray
// and flicker where it breaks into spray. Only arithmetic on top of the
// drawing, so the falls cost what they did.

// 1 is the full spring fall, 0 the thinnest trickle
uniform float flow : hint_range(0.0, 1.0) = 1.0;
uniform bool dry = false;
global uniform vec2 sun_toward;
global uniform vec3 sun_light;
global uniform float wind_strength;
// How fast the streaks fall at full flow, in art pixels a second.
uniform float fall_speed = 34.0;
uniform float wind_response = 1.0;
const vec4 STAIN = vec4(0.16, 0.15, 0.15, 0.42);

float hash2(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

void fragment() {
	// COLOR comes in as the texture times the sprite's modulate
	int w = textureSize(TEXTURE, 0).x;
	float left = 2.0;
	float right = -1.0;
	for (int i = 0; i < w; i += 2) {
		float x = (float(i) + 1.0) / float(w);
		if (texture(TEXTURE, vec2(x, UV.y)).a > 0.1) {
			left = min(left, x);
			right = max(right, x);
		}
	}
	float mid = (left + right) * 0.5;
	float half_width = (right - left) * 0.5;
	// whole art pixels (2 texture pixels), so the edge stays crisp
	float art = 2.0 / float(w);
	float off = floor(abs(UV.x - mid) / art) * art;
	if (dry) {
		COLOR = right >= left && off <= max(half_width * 0.18, art) ? STAIN : vec4(0.0);
	} else if (right < left || off > max(half_width * mix(0.12, 1.0, flow), art)) {
		// A pale halo of spray one or two art pixels off the ribbon's edge,
		// flickering, so the fall reads as throwing mist into the air.
		float reach = max(half_width * mix(0.12, 1.0, flow), art);
		float outside = (off - reach) / art;
		COLOR = vec4(0.0);
		if (right >= left && half_width > art * 2.0 && outside < 2.5) {
			float hcol = floor(UV.x * float(textureSize(TEXTURE, 0).x) * 0.5);
			float hrow = floor(UV.y * float(textureSize(TEXTURE, 0).y) * 0.5);
			float on = step(hash2(vec2(hcol * 3.1 + hrow, floor(TIME * 5.0) + hrow * 0.61)), 0.34 - outside * 0.1);
			COLOR = vec4(0.86, 0.95, 1.0, on * 0.42 * mix(0.3, 1.0, flow));
		}
	} else {
		COLOR.a *= mix(0.6, 1.0, flow);
		ivec2 size = textureSize(TEXTURE, 0);
		// whole art pixels: the column, and the row from the top
		float col = floor(UV.x * float(size.x) * 0.5);
		float row = floor(UV.y * float(size.y) * 0.5);
		float edge = off / max(max(half_width * mix(0.12, 1.0, flow), art), 0.0001);
		// Streaks: each column carries a few comets of white water, a
		// bright head and a paler tail, at its own speed and spacing.
		float h = hash2(vec2(col, 3.0));
		float speed = fall_speed * mix(0.55, 1.0, flow) * (0.8 + 0.4 * h);
		float len = 7.0 + 7.0 * h;
		float seg = (row - TIME * speed) / len + h * 13.0;
		float cell = floor(seg);
		float f = fract(seg);
		float lit = step(hash2(vec2(col, cell)), 0.5);
		float head = step(f, 0.3) * lit;
		float tail = step(0.3, f) * step(f, 0.6) * lit;
		// and gaps of shade between, where the water thins
		float gap = (1.0 - lit) * step(hash2(vec2(col + 17.0, cell)), 0.7) * step(0.3, f);
		vec3 c = COLOR.rgb;
		// The painting's pale cream and mint, laid out on a richer, cooler
		// ramp of falling water (white, ice, aqua, blue, deep blue), and the
		// ribbon drawn in strands: some columns of art pixels a step darker,
		// so the water reads as ropes of it falling side by side.
		vec2 px = vec2(art, 0.0);
		float al = texture(TEXTURE, UV - px).a;
		float ar = texture(TEXTURE, UV + px).a;
		float al2 = texture(TEXTURE, UV - px * 2.0).a;
		float ar2 = texture(TEXTURE, UV + px * 2.0).a;
		// a drop or two of spray off the ribbon (not three art pixels of
		// water in a row) keeps its own pale paint
		bool spray = !(al > 0.1 && al2 > 0.1) && !(ar > 0.1 && ar2 > 0.1) && !(al > 0.1 && ar > 0.1);
		if (!spray && c.r - c.b < 0.12 && c.g >= c.r - 0.05) {
			float l = dot(c, vec3(0.299, 0.587, 0.114));
			l -= step(hash2(vec2(col, 41.0)), 0.3) * 0.06;
			c = l > 0.925 ? vec3(0.88, 0.96, 1.0) : (l > 0.85 ? vec3(0.64, 0.85, 0.95) : (l > 0.7 ? vec3(0.43, 0.71, 0.88) : (l > 0.53 ? vec3(0.26, 0.54, 0.76) : vec3(0.15, 0.35, 0.55))));
		}
		c = mix(c, vec3(1.0), head * 0.6 + tail * 0.25);
		c = mix(c, c * vec3(0.7, 0.77, 0.86), gap * 0.8 * (1.0 - 0.6 * edge));
		// a crisp deep-blue line down each side of the ribbon, its outline:
		// an art pixel with open air on one side and water on the other (a
		// lone drop of spray is left as it is)
		bool rim_l = al < 0.1 && ar > 0.1 && ar2 > 0.1;
		bool rim_r = ar < 0.1 && al > 0.1 && al2 > 0.1;
		bool cut = off + art > max(half_width * mix(0.12, 1.0, flow), art) && flow < 0.95;
		if ((rim_l || rim_r || cut) && half_width > art * 2.0) {
			c = mix(c, vec3(0.12, 0.27, 0.44), 0.8);
		}
		// A second, broad curtain accelerates as it falls. The wind
		// breaks it into long folds, then white spray at the plunge.
		float travel = sqrt(UV.y + 0.08) * float(size.y);
		float curl = sin(row * 0.08 - TIME * 1.8) * wind_strength * wind_response * UV.y;
		float fold = sin(col * 0.59 + curl + sin(travel * 0.09 - TIME * 2.8));
		float surge = sin(travel * 0.22 - TIME * speed * 0.22 + fold);
		float foam = smoothstep(0.68, 1.0, UV.y) * (0.65 + 0.35 * surge);
		c *= 1.0 - 0.12 * smoothstep(0.28, 0.95, fold) * flow;
		c = mix(c, vec3(0.95, 0.99, 1.0), (foam * 0.58 + smoothstep(0.76, 1.0, surge) * 0.22) * flow);
		// Cross-light turns with the sun. Keep the painted bias on Low.
		float side = (UV.x - mid) / max(half_width, art);
		if (sun_light.r > 0.0) {
			side *= -sun_toward.x;
		}
		c = mix(c, vec3(1.0), clamp(-side, 0.0, 1.0) * 0.16);
		c = mix(c, c * vec3(0.8, 0.88, 1.0), clamp(side, 0.0, 1.0) * 0.28);
		float band = 0.5 + 0.5 * sin(row * 0.11 - TIME * speed * 0.05 + h * 6.0);
		c = mix(c, c * vec3(0.86, 0.92, 1.0), step(0.78, band) * 0.35);
		COLOR.rgb = c;
		// Frayed edges: the outer art pixels come and go eight times a
		// second, as the ribbon breaks into spray.
		float fray = smoothstep(0.72, 1.0, edge);
		if (hash2(vec2(col * 7.0 + row, floor(TIME * 8.0) + row * 0.37)) < fray * 0.55) {
			COLOR.a *= 0.25;
		}
	}
}
