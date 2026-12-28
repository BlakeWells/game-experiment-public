shader_type canvas_item;
render_mode unshaded, blend_disabled;
#include "res://shaders/smooth_noise.gdshaderinc"
// Everything outside: sky, clouds, four rows of city, fires, smoke, and what happens to them over the days.
// The colours in the city pictures are instructions, listed at the top of art-scripts/city.py.
const int MAX_FIRES = 6;
const int MAX_HELIS = 10;
const int MAX_TRACERS = 6;
const int MAX_CAMPS = 6;
const float WIDE = 1024.0;
uniform vec2 shown; // the visible area; the city is drawn finer than the room so it can glide
uniform vec2 camera; // where the camera is in the city: walking and looking around both move it
uniform float city_y; // where the top of the city pictures sits in the room
uniform vec3 sky;
uniform float night;
uniform sampler2D far_row : filter_nearest;
uniform sampler2D mid_row : filter_nearest;
uniform sampler2D low_row : filter_nearest;
uniform sampler2D near_row : filter_nearest;
uniform float glass = 1.0; // streaks on the window; 0 outside
// Set by city_story.gd
uniform vec4 fires[MAX_FIRES]; // x and y on the middle row, flames, smoke
uniform float lights = 0.1; // share of windows with light
uniform float jam = 1.0; // share of cars that still have power
uniform float haze = 0.1;
uniform vec2 dark; // part of the city without power, from and to on the middle row
uniform float fallen; // 1 once the tower has come down
uniform vec3 blast; // x, y, strength
uniform vec4 helis[MAX_HELIS]; // x, y, how big, which way it looks
uniform float campfires; // share of the roofs with a fire on them
uniform vec4 tracers[MAX_TRACERS]; // x, y, and the way it flies
uniform vec4 glows[3]; // x, y, how bright, how wide: where shots come from
uniform float burnt; // soot on what has burned
uniform float crows;
uniform float sheets; // share of the cloths that still hang from windows
uniform float rain;
uniform float fog;
uniform vec4 blink_at; // x, y on the near row, brightness

const vec2 BURNED[5] = {vec2(120, 62), vec2(438, 110), vec2(755, 103), vec2(612, 176), vec2(545, 108)}; // SPOTS of city_story.gd
const vec3 CAMPS[MAX_CAMPS] = {vec3(350, 97, 1), vec3(682, 73, 1), vec3(172, 102, 0), vec3(204, 98, 1), vec3(515, 95, 0), vec3(872, 102, 1)}; // roofs: x, y, 1 on the middle row, 0 on the far one

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float fbm(vec2 p) { return smooth_noise(p) * 0.55 + smooth_noise(p * 2.1 + 7.3) * 0.3 + smooth_noise(p * 4.3 + 2.9) * 0.15; }
// Shortest way round, because the rows repeat.
float across(float d) { return mod(d + WIDE * 0.5, WIDE) - WIDE * 0.5; }

vec3 through_haze(vec3 c, float depth) {
	vec3 air = sky * 0.75 + vec3(0.10, 0.045, 0.015) * night * haze;
	c = mix(c, air, clamp(haze * depth, 0.0, 0.9));
	return mix(c, sky * 0.92, clamp(fog * depth * 1.1, 0.0, 0.96));
}

vec3 buildings(vec3 behind, sampler2D row, vec2 p, float fine_x, float follow, float offset, float tint, float lit_share, float depth, bool middle) {
	float x = floor(fine_x + camera.x * follow) + offset;
	ivec2 at = ivec2(int(mod(x, WIDE)), int(clamp(p.y, 0.0, 459.0)));
	if (p.y < 0.0) { return behind; }
	if (middle && fallen > 0.5 && at.x >= 590 && at.x < 640) {
		float edge = 168.0 + floor(smooth_noise(vec2(float(at.x) / 5.0, 3.0)) * 26.0) - abs(float(at.x) - 604.0) * 0.5;
		if (p.y < edge) { return behind; }
	}
	vec4 t = texelFetch(row, at, 0);
	if (t.a < 0.5) { return behind; }
	vec3 c = (sky * tint + 0.012) * (t.r * 2.0) * (1.0 - 0.18 * rain);
	if (middle && burnt > 0.0) { // black above and around every place that burned
		float soot = 0.0;
		for (int k = 0; k < 5; k++) {
			vec2 d = vec2(across(x - BURNED[k].x), p.y - BURNED[k].y);
			float ragged = smooth_noise(vec2(x / 4.0, p.y / 7.0)) * 12.0;
			soot = max(soot, step(abs(d.x) + ragged, 24.0 + max(-d.y, 0.0) * 0.1) * step(-60.0 + ragged, d.y) * step(d.y, 16.0 - ragged));
		}
		c *= 1.0 - 0.62 * soot * burnt;
	}
	float unpowered = step(dark.x, float(at.x)) * step(float(at.x), dark.y);
	if (t.b > 0.05) {
		int code = int(t.b * 255.0 + 0.5);
		float own = hash(vec2(floor(float(at.x) / 11.0), floor(float(at.y) / 30.0)));
		float alive = step(own, jam);
		float beat = step(0.5, fract(TIME * (0.75 + own * 0.12) + own * 7.0));
		if (code == 255) { // warning light on an antenna
			float on = smoothstep(0.55, 0.95, sin(TIME * 2.2 + float(at.x) * 0.37)) * (1.0 - unpowered);
			c = mix(c, vec3(1.0, 0.16, 0.10), on * (0.35 + 0.65 * night));
		} else if (code == 40) { c = mix(c, vec3(1.0, 0.95, 0.78), alive * (0.3 + 0.7 * night));
		} else if (code == 80) { c = mix(c, vec3(0.75, 0.07, 0.05), alive * (0.3 + 0.7 * night));
		} else if (code == 120) { c = mix(c, vec3(1.0, 0.5, 0.08), alive * beat * (0.4 + 0.6 * night));
		} else if (code == 160) { c = mix(c, fract(TIME * 0.7 + own) < 0.5 ? vec3(1.0, 0.08, 0.10) : vec3(0.12, 0.25, 1.0), step(0.2, jam) * (0.5 + 0.5 * night));
		} else if (code == 200) { c = mix(c, vec3(1.0, 0.78, 0.45), night * (1.0 - unpowered) * step(own, lights * 7.0)); }
		return through_haze(c, depth);
	}
	if (t.g > 0.0) {
		float block = floor(float(at.x) / 9.0);
		float r = hash(vec2(t.g * 255.0, block));
		float period = 9.0 + 25.0 * hash(vec2(block, t.g * 91.0));
		float now = hash(vec2(r * 77.0, floor(TIME / period + r * 9.0)));
		if (now < lit_share * (1.0 - unpowered)) {
			vec3 lamp = r < 0.7 ? vec3(1.0, 0.72, 0.38) : vec3(0.55, 0.85, 0.95);
			c += lamp * 0.75 * night * (r > 0.93 ? 0.6 + 0.4 * smooth_noise(vec2(TIME * 1.5, r * 50.0)) : 1.0);
		}
	}
	if (blast.z > 0.0) { c += vec3(1.0, 0.55, 0.22) * blast.z * 0.5 * exp(-abs(across(x - blast.x)) / 260.0) * t.r; }
	return through_haze(c, depth);
}

// With a searchlight at night. Those that are half as big are far away.
vec3 helicopter(vec3 c, vec2 d, float size, float which) {
	float beam = smoothstep(1.0, 0.0, abs(d.x - d.y * 0.35 * sin(TIME * (0.6 - 0.07 * which) + which * 2.0)) / (2.0 * size + d.y * 0.10)) * step(2.0 * size, d.y) * exp(-d.y / (90.0 * size));
	c += vec3(0.75, 0.85, 1.0) * beam * 0.5 * size * night;
	bool far = size < 0.9;
	bool hull = far ? (abs(d.x) <= 2.0 && d.y == 0.0) || (d.x < -1.0 && d.x > -6.0 && d.y == -1.0) : (abs(d.x) <= 4.0 && abs(d.y) <= 1.0) || (d.x < -3.0 && d.x > -10.0 && d.y == -1.0) || (d.x == -10.0 && abs(d.y + 2.0) <= 1.0);
	bool blades = far ? d.y == -2.0 && abs(d.x) < 4.0 : d.y == -3.0 && abs(d.x) < 7.0;
	if (hull || blades) { c = far ? mix(c, sky * 0.3, 0.8) : sky * 0.2; }
	if (d == (far ? vec2(-5.0, -1.0) : vec2(-10.0, -1.0)) && fract(TIME * 0.9 + which * 0.31) < 0.2) { c = mix(c, vec3(1.0, 0.2, 0.15), far ? 0.7 : 1.0); }
	if (!far && d == vec2(4.0, 1.0)) { c = mix(c, vec3(1.0), night); }
	return c;
}

// Small fires on roofs, with whoever sits at them. By day there is only a thread of smoke.
vec3 campfire_row(vec3 c, float x, float y, float row) {
	for (int i = 0; i < MAX_CAMPS; i++) {
		if (CAMPS[i].z != row || float(i) + 0.5 >= campfires * float(MAX_CAMPS)) { continue; }
		float dx = across(x - CAMPS[i].x); float up = CAMPS[i].y - y; float k = float(i);
		if (abs(dx) > 40.0 || up < -8.0 || up > 60.0) { continue; }
		float beat = 0.8 + 0.4 * smooth_noise(vec2(TIME * 1.4, k * 7.0));
		if (up > 3.0) {
			float lean = up * 0.25 + (smooth_noise(vec2(up / 11.0 - TIME * 0.5, k * 3.0)) - 0.5) * up * 0.4;
			c = mix(c, sky * mix(0.45, 0.9, night), step(abs(dx - lean), 0.6 + up * 0.05) * smoothstep(60.0, 8.0, up) * 0.4);
		}
		c += vec3(0.95, 0.42, 0.12) * exp(-(dx * dx / 50.0 + up * up / 34.0)) * beat * (0.08 + 0.55 * night);
		if (up > 0.0 && up <= 1.0 && abs(dx) <= 1.0) { c = vec3(0.98, 0.5, 0.16); }
		if (up > 1.0 && up <= 2.0 + floor(2.0 * smooth_noise(vec2(TIME * 2.2, k * 5.0))) && dx == floor(smooth_noise(vec2(TIME * 1.7, k)) * 2.0 - 0.5)) { c = vec3(1.0, 0.76, 0.4); }
		bool sits = up > 0.0 && (dx == -5.0 && up <= 3.0 || dx == -4.0 && up <= 1.0 || (i % 2 == 0) && (dx == 5.0 && up <= 3.0 || dx == 4.0 && up <= 1.0));
		if (sits) { c = sky * 0.18; }
	}
	return c;
}

void fragment() {
	vec2 fine = UV * shown;
	vec2 p = floor(fine) + vec2(0.0, camera.y - city_y);
	vec3 c = sky * mix(0.72, 1.22, clamp(p.y / 224.0, -0.4, 1.0));
	vec2 star = floor(vec2(fine.x + camera.x * 0.02, p.y));
	c += step(0.9988, hash(star)) * night * (1.0 - min(haze * 2.0, 1.0)) * 0.35 * (0.6 + 0.4 * sin(TIME * 2.0 + star.x));
	// clouds in flat steps, drifting
	float cloud = fbm(vec2((p.x + camera.x * 0.03) / 70.0 + TIME * 0.018, p.y / 20.0));
	cloud = floor(smoothstep(0.45, 0.8, cloud) * 4.0) / 4.0;
	c = mix(c, c * 1.22 + 0.015, cloud * 0.7 * smoothstep(135.0, 40.0, p.y));
	float along = floor(fine.x + camera.x * 0.14);
	if (blast.z > 0.0) {
		vec2 d = vec2(across(along - blast.x) / 190.0, (p.y - blast.y) / 120.0);
		c += vec3(1.0, 0.50, 0.20) * blast.z * exp(-dot(d, d));
	}
	c *= 1.0 - 0.22 * rain;
	c = through_haze(c, 0.35);
	c = buildings(c, far_row, p, fine.x, 0.06, 40.0, 0.70, lights * 0.5, 1.5, false);
	c = campfire_row(c, floor(fine.x + camera.x * 0.06) + 40.0, p.y, 0.0);
	for (int i = 0; i < MAX_HELIS; i++) { // between the far and the middle row
		if (helis[i].z > 0.0) { c = helicopter(c, vec2(across(along - floor(helis[i].x)) * helis[i].w, p.y - floor(helis[i].y)), helis[i].z, float(i)); }
	}
	c = buildings(c, mid_row, p, fine.x, 0.14, 0.0, 0.46, lights, 0.8, true);
	for (int i = 0; i < MAX_FIRES; i++) {
		if (fires[i].z + fires[i].w <= 0.0) { continue; }
		float dx = across(along - fires[i].x); float up = fires[i].y - p.y; float s = fires[i].z;
		if (abs(dx) > 170.0) { continue; }
		float beat = 0.82 + 0.36 * smooth_noise(vec2(TIME * 1.8, float(i) * 9.0));
		if (up > -4.0 && fires[i].w > 0.0) { // smoke leans with the wind and billows upward
			float lean = up * 0.30 + (fbm(vec2(up / 26.0 - TIME * 0.35, float(i) * 5.0)) - 0.5) * up * 0.55;
			float wide = 5.0 + up * 0.20;
			float body = 1.0 - smoothstep(0.35, 1.0, abs(dx - lean) / wide);
			float puff = fbm(vec2((dx - lean) / 9.0, up / 11.0 - TIME * 0.55));
			float smoke = floor(clamp(body * (0.35 + puff * 1.15), 0.0, 1.0) * 5.0) / 5.0 * smoothstep(-4.0, 8.0, up) * smoothstep(190.0, 70.0, up);
			vec3 under = vec3(0.62, 0.24, 0.08) * exp(-max(up, 0.0) / 34.0) * (night * 0.9 + 0.15) * beat * s;
			c = mix(c, sky * mix(0.20, 0.55, night) + under, smoke * 0.72 * fires[i].w);
		}
		c += exp(-(dx * dx / 420.0 + up * up / 210.0)) * vec3(0.95, 0.36, 0.08) * (night * 0.95 + 0.12) * s * beat;
		float tongue = smooth_noise(vec2(dx / 2.2 + float(i) * 13.0, up / 4.5 - TIME * 3.4)) + 0.45 - abs(dx) / 9.0 - max(up, 0.0) * 0.062;
		if (up > -1.5 && up < 16.0 && tongue > 0.42 + (1.0 - min(s, 1.0)) * 0.5) {
			c = mix(c, tongue > 0.72 ? vec3(1.0, 0.84, 0.50) : vec3(0.98, 0.45, 0.13), 0.85 * min(s, 1.0));
		}
	}
	c = campfire_row(c, along, p.y, 1.0);
	for (int i = 0; i < 3; i++) { // somebody fires from there
		vec2 d = vec2(across(along - glows[i].x), p.y - glows[i].y);
		c += vec3(1.0, 0.62, 0.28) * exp(-dot(d, d) / max(glows[i].w * glows[i].w, 1.0)) * glows[i].z * (0.25 + 0.75 * night);
	}
	for (int i = 0; i < MAX_TRACERS; i++) {
		if (tracers[i].x == 0.0) { continue; }
		vec2 d = vec2(across(along - floor(tracers[i].x)), p.y - tracers[i].y);
		float back = -dot(d, tracers[i].zw);
		if (back >= 0.0 && back < 6.0 && abs(d.x * tracers[i].w - d.y * tracers[i].z) < 0.6) { c = mix(c, vec3(1.0, 0.66, 0.34), (1.0 - back / 8.0) * (0.45 + 0.45 * night)); }
	}
	c = buildings(c, low_row, p, fine.x, 0.20, 120.0, 0.36, lights, 0.45, false);
	c = buildings(c, near_row, p, fine.x, 0.26, 300.0, 0.25, lights, 0.15, false);
	if (sheets > 0.0) { // cloths hung out of windows on the near row
		vec2 q = vec2(floor(fine.x + camera.x * 0.26) + 300.0, p.y);
		vec2 cell = floor(q / vec2(64.0, 58.0)); float own = hash(vec2(mod(cell.x, 16.0), cell.y) + 31.0);
		vec2 in_it = q - cell * vec2(64.0, 58.0) - vec2(12.0 + floor(own * 30.0), 16.0);
		float wall = texelFetch(near_row, ivec2(int(mod(q.x, WIDE)), int(clamp(q.y, 0.0, 459.0))), 0).a;
		float long_ = 13.0 + floor(own * 90.0 - 0.3) / 12.0;
		if (own < 0.42 * sheets && wall > 0.5 && p.y > 120.0 && p.y < 330.0 && in_it.x >= 0.0 && in_it.x < 9.0 && in_it.y >= 0.0 && in_it.y < long_ + floor(sin(TIME * 0.8 + own * 40.0 + in_it.x * 0.5) + 0.5)) {
			vec3 cloth = (sky * 0.62 + 0.02) * (in_it.y < 1.0 ? 0.7 : 1.0) * (mod(in_it.x, 4.0) < 1.0 ? 0.9 : 1.0);
			bool mark = own < 0.2 && in_it.x > 1.0 && in_it.x < 7.0 && (abs(in_it.x - 4.0) + abs(in_it.y - 7.0) == 3.0 || in_it == vec2(4.0, 7.0));
			c = mark ? cloth * vec3(0.7, 0.22, 0.18) : cloth;
		}
	}
	for (int k = 0; k < 9; k++) { // crows, circling over the middle of the city
		float own = hash(vec2(float(k), 4.0));
		if (float(k) >= crows * 9.0 || night > 0.6) { break; }
		float turn = TIME * (0.16 + own * 0.10) + own * 40.0;
		vec2 at = vec2(floor(across(along - 330.0 - own * 300.0 - cos(turn) * (46.0 + own * 40.0))), p.y - floor(52.0 + own * 46.0 + sin(turn) * 12.0));
		float wings = floor(sin(TIME * 3.0 * (0.7 + own) + own * 9.0) * 1.4 + 0.5);
		if (abs(at.x) <= 3.0 && at.y == -floor(abs(at.x) * wings * 0.5 + 0.2)) { c = sky * 0.16; }
	}
	if (rain > 0.0) {
		for (int k = 0; k < 3; k++) {
			float size = 9.0 + float(k) * 5.0; float x = p.x + floor(p.y * 0.12) + floor(camera.x * (0.2 + 0.2 * float(k)));
			float lane = floor(x / size); float own = hash(vec2(lane, float(k) + 2.0));
			float y = mod(p.y - TIME * (230.0 + 60.0 * float(k)) - own * 400.0, 120.0);
			if (floor(x - lane * size) == floor(own * size) && y < 9.0 + float(k) * 4.0) { c = mix(c, sky * 1.1 + 0.05, 0.30 * rain); }
		}
	}
	if (blink_at.z > 0.0) { // somebody with a flashlight
		vec2 d = vec2(across(floor(fine.x + camera.x * 0.26) + 300.0 - blink_at.x), p.y - blink_at.y);
		if (d.x >= 0.0 && d.x < 3.0 && d.y >= 0.0 && d.y < 4.0) { c = mix(c, vec3(1.0, 0.98, 0.9), blink_at.z); }
		c += vec3(0.9, 0.9, 0.8) * exp(-dot(d - 1.5, d - 1.5) / 34.0) * 0.55 * blink_at.z;
	}
	// ash comes down once the air is full of it
	float falling = clamp((haze - 0.25) * 4.0, 0.0, 1.0);
	for (int k = 0; k < 2; k++) {
		vec2 q = vec2(p.x + floor(camera.x * (0.4 + float(k) * 0.3)) + floor(sin(TIME * 0.5 + p.y * 0.03) * 6.0), p.y - floor(TIME * (9.0 + float(k) * 7.0)));
		vec2 cell = floor(q / 23.0);
		vec2 speck = floor(vec2(hash(cell + float(k) * 3.0), hash(cell + 5.0)) * 23.0);
		if (all(equal(q - cell * 23.0, speck))) { c = mix(c, sky * 1.4 + 0.10, falling * 0.8); }
	}
	c += glass * step(mod(fine.x + camera.x * 0.5 + p.y * 0.55, 62.0), 9.0) * 0.045 * (sky + 0.1);
	COLOR = vec4(c, 1.0);
}
