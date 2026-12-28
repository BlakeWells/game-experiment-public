shader_type canvas_item;
// A mimic never quite holds its shape: rows of pixels slip sideways, small blocks sit in the wrong place,
// the face runs, and a faint second outline hangs beside it. Everything holds still for a moment
// between changes, at most HZ times a second, and nothing gets brighter: fast flashing can cause seizures.

const float HZ = 2.6;

uniform vec2 grid = vec2(8.0, 7.0);
/** 0 is a plain picture, 1.4 is as bad as it gets. */
uniform float amount : hint_range(0.0, 1.4) = 0.8;
/** The rows of one picture that hold the head. */
uniform vec2 head = vec2(6.0, 58.0);
/** And how much of its width, from 0 to 1. */
uniform vec2 across = vec2(0.5, 1.0);
/** 1 if the white eyes stay where they are, whatever happens to the rest of the face. */
uniform float eyes_stay : hint_range(0.0, 1.0) = 0.0;
/** What of one picture is seen, as left, top, right, bottom: the rest is in a hole already. Near that edge it gets dark. */
uniform vec4 seen = vec4(-9999.0, -9999.0, 9999.0, 9999.0);

/** How much of it is there: below 1 it lacks blocks, the same ones for as long as the number stays. For turning from one thing into another. */
uniform float there : hint_range(0.0, 1.0) = 1.0;

/** How far its face sinks into the dark: 1 for the Mimic, whose face nobody may ever see well. */
uniform float sinks : hint_range(0.0, 1.0) = 1.0;

float dice(vec2 at) {
	return fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453);
}

vec4 pixel(sampler2D from, vec2 at, vec2 cell, vec2 size, vec2 sheet) {
	if (any(lessThan(at, vec2(0.0))) || any(greaterThanEqual(at, size))) {
		return vec4(0.0);
	}
	return textureLod(from, (cell * size + floor(at) + 0.5) / sheet, 0.0);
}

void fragment() {
	vec2 sheet = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 size = sheet / grid;
	vec2 cell = floor(UV * grid);
	vec2 at = floor(UV * sheet - cell * size);
	float tick = floor(TIME * HZ);
	vec2 from = at;

	// The face runs: slowly longer and shorter from the brow down.
	float brow = head.x + 14.0;
	float runs = 1.0 + (0.10 + 0.16 * sin(TIME * 0.9) + 0.10 * sin(TIME * 2.3)) * amount;
	bool in_head = at.y < head.y && at.y >= head.x && at.x > size.x * across.x && at.x <= size.x * across.y;
	if (in_head && at.y > brow) {
		from.y = brow + (at.y - brow) / runs;
	}
	// Bands of rows slip sideways, some for a while.
	float band = floor((at.y + dice(vec2(tick, 3.0)) * 9.0) / (3.0 + floor(dice(vec2(tick, 7.0)) * 6.0)));
	float slips = dice(vec2(band, tick));
	if (slips < 0.05 + 0.24 * amount) {
		from.x += floor((dice(vec2(band, tick + 40.0)) - 0.5) * (6.0 + 16.0 * amount));
	} else if (slips > 1.0 - 0.10 * amount) { // others are pulled wide
		from.x = floor(size.x * 0.5 + (at.x - size.x * 0.5) * 0.55);
	}
	// Blocks from somewhere else on the body, mostly at the head.
	vec2 block = floor(at / vec2(7.0, 4.0));
	if (dice(block + tick * 1.7) < (in_head ? 0.55 : 0.08) * amount) {
		from += floor((vec2(dice(block + tick), dice(block - tick)) - 0.5) * vec2(16.0, 12.0));
	}

	vec4 color = pixel(TEXTURE, from, cell, size, sheet);
	if (in_head && color.a > 0.0) { // no face to remember: it smears along its rows and sinks into the dark
		vec4 aside = pixel(TEXTURE, from + vec2(floor((dice(vec2(floor(at.y / 2.0), tick + 5.0)) - 0.5) * 12.0), 0.0), cell, size, sheet);
		if (aside.a > 0.0) {
			color.rgb = mix(color.rgb, aside.rgb, 0.75 * min(amount, 1.0));
		}
		color.rgb *= 1.0 - 0.45 * min(amount, 1.0) * sinks;
		if (at.y > brow - 4.0 && dice(vec2(floor(at.y / 2.0), tick + 21.0)) < 0.30 * amount) { // whole rows of it drag to one side
			vec4 dragged = pixel(TEXTURE, from + vec2(floor((dice(vec2(floor(at.y / 2.0), tick + 27.0)) - 0.5) * 22.0), 0.0), cell, size, sheet);
			color = dragged.a > 0.0 ? vec4(dragged.rgb * 0.5, 1.0) : color;
		}
	}
	if (dice(block * 1.3 - tick) < (in_head ? 0.24 : 0.06) * amount) { // and some are missing
		color.a = 0.0;
	}
	// The outline frays.
	float beside = min(pixel(TEXTURE, from + vec2(2.0, 0.0), cell, size, sheet).a, pixel(TEXTURE, from - vec2(2.0, 0.0), cell, size, sheet).a);
	if (color.a > 0.0 && beside < 0.5 && dice(at + tick) < 0.55 * amount) {
		color.a = 0.0;
	}
	// Some of it is only noise.
	float grain = dice(at + tick * 3.1);
	if (color.a > 0.0) {
		float lost = in_head ? mix(0.14, 0.46, sinks) : 0.14;
		color.rgb *= grain < lost * amount ? 0.35 : 1.0 - 0.16 * grain * amount;
	} else {
		// A second outline beside it, in a cold and a warm colour.
		float off = 2.0 + floor(3.0 * amount * dice(vec2(tick, 11.0)));
		vec4 left = pixel(TEXTURE, from + vec2(off, 0.0), cell, size, sheet);
		vec4 right = pixel(TEXTURE, from - vec2(off, 0.0), cell, size, sheet);
		if (mod(at.y + tick, 3.0) > 0.5) {
			if (left.a > 0.5) {
				color = vec4(0.05, 0.12, 0.13, 0.5 * amount);
			} else if (right.a > 0.5) {
				color = vec4(0.13, 0.05, 0.05, 0.5 * amount);
			}
		}
	}
	if (in_head && eyes_stay > 0.5) {
		vec4 eye = pixel(TEXTURE, at, cell, size, sheet);
		if (eye.a > 0.0 && min(eye.r, min(eye.g, eye.b)) > 0.93) {
			color = eye;
		}
	}
	if (dice(floor(at / vec2(5.0, 3.0)) * 0.7 + 9.0) >= there) {
		color.a = 0.0;
	}
	float inside = min(min(at.x - seen.x, seen.z - at.x), min(at.y - seen.y, seen.w - at.y));
	if (inside < 0.0) {
		color.a = 0.0;
	}
	color.rgb *= mix(0.25, 1.0, clamp(inside / 22.0, 0.0, 1.0));
	COLOR = color * COLOR;
}
