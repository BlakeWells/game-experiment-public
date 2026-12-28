shader_type canvas_item;
// A convert that shows what it is, in pieces or as a body on the floor. Nobody can get hold of the look of it: strips are torn
// far aside, others are stretched, blocks lie where they don't belong, and the face runs and is pulled long in all directions.
// After its death that stays, and in the end the body sinks into a puddle, see Melting.
// It holds still between changes, at most HZ times a second, and nothing gets brighter: fast flashing can cause seizures.

const float HZ = 2.6;

/** 0 is a plain picture, 1.4 is as bad as it gets. */
uniform float amount : hint_range(0.0, 1.4) = 0.8;
/** The middle of the face in the picture and how far it reaches, in pixels. No face when that is 0. */
uniform vec3 face = vec3(0.0);
/** So many pixels around the picture it can be torn to. */
uniform vec2 beyond = vec2(0.0);
/** So that not all pieces slip at the same time in the same way. */
uniform float number = 0.0;
/** How far it has melted, and what it melts into. The puddle lies on the lower edge of the picture, in the middle. */
uniform float melts : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D puddle : filter_nearest;
uniform float mirrored = 0.0;

bool is_picture(vec2 pixel_size) { // blood is painted on in single rectangles, without a picture
	return pixel_size.x < 0.2;
}

void vertex() {
	if (is_picture(TEXTURE_PIXEL_SIZE)) {
		vec2 side = UV * 2.0 - 1.0;
		vec2 seen = side * vec2(mix(1.0, -1.0, mirrored), 1.0);
		VERTEX += seen * beyond;
		UV += side * beyond * TEXTURE_PIXEL_SIZE;
	}
}

float dice(vec2 at) {
	return fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453);
}

vec4 pixel(sampler2D from, vec2 at, vec2 size) {
	at = floor(at);
	if (any(lessThan(at, vec2(0.0))) || any(greaterThanEqual(at, size))) {
		return vec4(0.0);
	}
	return texelFetch(from, ivec2(at), 0);
}

void fragment() {
	if (is_picture(TEXTURE_PIXEL_SIZE)) {
		vec2 size = round(1.0 / TEXTURE_PIXEL_SIZE);
		vec2 at = floor(UV * size);
		float tick = floor(TIME * HZ) + number * 17.0; // all at the same moment, so that no spot changes more often
		vec2 from = at;
		// It sinks in, and runs apart meanwhile.
		float high = mix(1.0, 0.10, melts);
		float wide = mix(1.0, 1.25, melts);
		if (melts > 0.0) {
			float runs = 1.0 - 0.35 * melts * dice(vec2(floor(at.x / 5.0), 4.0)); // some of it sooner
			from.y = size.y - (size.y - from.y) / max(high * runs, 0.05);
			from.x = size.x * 0.5 + (from.x - size.x * 0.5) / wide;
		}
		vec2 off = from - face.xy;
		float in_face = face.z > 0.0 ? smoothstep(1.0, 0.45, length(off * vec2(0.8, 1.0)) / face.z) : 0.0;
		float bad = amount * (1.0 + 0.5 * in_face);

		// The face is pulled long: columns of it run up or down, rows of it are dragged far to one side.
		if (in_face > 0.0) {
			float column = floor(at.x / (1.0 + floor(dice(vec2(tick, 1.0)) * 3.0)));
			float row = floor(at.y / (1.0 + floor(dice(vec2(tick, 8.0)) * 3.0)));
			if (dice(vec2(column, tick)) < 0.34 * bad) {
				from.y = face.y + off.y * (0.15 + 0.3 * dice(vec2(column, tick + 3.0)));
			} else if (dice(vec2(row, tick + 6.0)) < 0.34 * bad) {
				from.x = face.x + off.x * (0.15 + 0.35 * dice(vec2(row, tick + 9.0)));
			}
			from += round(vec2(sin(TIME * 1.7 + off.y * 0.24), sin(TIME * 1.2 + off.x * 0.2)) * 3.0 * amount * in_face);
		}
		// Strips are torn aside, some of them far, and others are stretched.
		float strip = floor((at.y + dice(vec2(tick, 2.0)) * 11.0) / (2.0 + floor(dice(vec2(tick, 4.0)) * 6.0)));
		float slips = dice(vec2(strip, tick));
		if (slips < 0.10 + 0.24 * bad) {
			from.x += floor((dice(vec2(strip, tick + 9.0)) - 0.5) * (8.0 + 26.0 * bad));
		} else if (slips > 1.0 - 0.12 * bad) {
			from.x = floor(size.x * 0.5 + (from.x - size.x * 0.5) * 0.45);
		}
		vec2 block = floor(at / vec2(7.0, 4.0));
		if (dice(block + tick * 1.7) < (0.10 + 0.25 * in_face) * bad) {
			from += floor((vec2(dice(block + tick), dice(block - tick)) - 0.5) * vec2(26.0, 18.0));
		}

		vec4 color = pixel(TEXTURE, from, size);
		if (in_face > 0.0 && color.a < 0.5 && dice(vec2(floor(at.y / 2.0), tick + 30.0)) < 0.6 * bad) { // it is there twice
			vec4 twice = pixel(TEXTURE, from + vec2(floor((dice(vec2(tick, 31.0)) - 0.5) * 26.0), floor((dice(vec2(tick, 32.0)) - 0.5) * 12.0)), size);
			color = twice.a > 0.5 ? vec4(twice.rgb * 0.55, 1.0) : color;
		}
		if (dice(block * 1.3 - tick) < (0.05 + 0.10 * in_face) * bad) {
			color.a = 0.0;
		}
		if (color.a > 0.0) {
			float grain = dice(at + tick * 3.1);
			color.rgb *= grain < 0.12 * bad ? 0.3 : 1.0 - 0.22 * grain * min(bad, 1.0);
			// The colors come apart.
			float apart = 1.0 + floor(3.0 * bad * dice(vec2(strip, tick + 13.0)));
			vec4 left = pixel(TEXTURE, from - vec2(apart, 0.0), size);
			vec4 right = pixel(TEXTURE, from + vec2(apart, 0.0), size);
			float much = 0.28 * min(bad, 1.0);
			color.r = mix(color.r, min(left.r * left.a, color.r + 0.12), much);
			color.b = mix(color.b, min(right.b * right.a, color.b + 0.12), much);
			color.rgb = mix(color.rgb, vec3(0.10, 0.025, 0.03) + color.rgb * 0.25, melts * 0.85);
		} else {
			float gap = 2.0 + floor(5.0 * bad * dice(vec2(tick, 11.0)));
			if (mod(at.y + tick, 3.0) > 0.5) {
				if (pixel(TEXTURE, from + vec2(gap, 0.0), size).a > 0.5) {
					color = vec4(0.05, 0.13, 0.14, 0.55 * min(bad, 1.0));
				} else if (pixel(TEXTURE, from - vec2(gap, 0.0), size).a > 0.5) {
					color = vec4(0.15, 0.05, 0.05, 0.55 * min(bad, 1.0));
				}
			}
		}
		if (melts > 0.0) {
			color.a *= step(melts, 0.999);
			if (color.a < 0.5) {
				vec2 pool = vec2(textureSize(puddle, 0));
				float grown = smoothstep(0.0, 1.0, melts) * 0.75 + 0.25;
				vec2 on = vec2(at.x - size.x * 0.5, at.y - size.y);
				float row = floor(at.y / 2.0);
				if (dice(vec2(row, tick)) < 0.4 * amount) { // even that does not hold still
					on.x += floor((dice(vec2(row, tick + 9.0)) - 0.5) * 22.0 * amount);
				}
				vec2 there = floor(vec2(on.x / grown + pool.x * 0.5, on.y / grown + pool.y));
				bool inside = all(greaterThanEqual(there, vec2(0.0))) && all(lessThan(there, pool));
				vec4 wet = inside ? texelFetch(puddle, ivec2(there), 0) : vec4(0.0);
				color = wet.a > 0.0 ? wet : color;
			}
		}
		COLOR = color * COLOR;
	} else {
		COLOR = texture(TEXTURE, UV) * COLOR;
		COLOR.a *= 1.0 - melts;
	}
}
