shader_type canvas_item;
render_mode unshaded;
#include "res://shaders/smooth_noise.gdshaderinc"
// Puts the low resolution picture on screen. The room slides by fractions of a pixel, so walking
// scrolls smoothly, while the survivor and the city are placed separately and stay steady.
uniform vec2 shown;          // how much of the picture is visible, in its own pixels
uniform float scale_by = 2.0;
uniform float room_shift;    // how far the room has slid since the picture was drawn
uniform float survivor_shift;
uniform sampler2D city : filter_linear;
uniform float look = 0.0;    // how much the survivor concentrates
uniform vec2 eyes;           // these two in pixels of the visible picture
uniform vec2 gaze;
uniform float gaze_radius = 64.0;
uniform vec2 murk_at;        // what is being hidden, in pixels of the visible picture
uniform float murk = 0.0;
const int MOST_WARPS = 8;
uniform vec4 warps[MOST_WARPS]; // what the eye cannot hold on to: x, y in pixels of the visible picture, how badly, how far it reaches
uniform int warp_count = 0;
uniform float brightness = 1.0; // chosen in the menu
uniform float darker = 0.0;
uniform float noise = 0.0;   // static over everything
uniform vec2 cry_at;         // a screech, in pixels of the visible picture
uniform float cry_time = 99.0; // seconds since it began
uniform float cry = 0.0;     // how strong it is
uniform float dazed = 0.0;   // what it does to somebody close
uniform float night = 0.0;   // through night goggles
uniform vec4 view = vec4(-9999.0, -9998.0, 9998.0, 9999.0); // where sight ends: gone, clear, clear, gone
const float MURK_HZ = 2.6;   // never more than 3 changes a second: flashing can cause seizures
const float NOISE_HZ = 6.0;  // only single pixels change, each a little and gradually: the picture as a whole stays as bright
const vec2 MURK_SIZE = vec2(92.0, 118.0);
const vec2 WARP_SIZE = vec2(84.0, 116.0);
const float RING_EVERY = 0.4; // seconds between two rings: fewer than 3 a second at any one place
const float RING_SPEED = 620.0;
const float RING_WIDTH = 20.0;
const float SWAYS = 15.0;    // about 2.4 times a second
const float BAYER[16] = {0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0};

vec4 at_pixel(sampler2D tex, vec2 at) { return texelFetch(tex, ivec2(at), 0); }

// Pixels keep hard edges, softened over one screen pixel only.
vec3 crisp(sampler2D tex, vec2 at, vec2 size) {
	vec2 seam = floor(at + 0.5);
	return texture(tex, (seam + clamp((at - seam) * scale_by, -0.5, 0.5)) / size).rgb;
}

float bright(sampler2D tex, vec2 at) { return dot(at_pixel(tex, at).rgb, vec3(0.3, 0.6, 0.1)); }

float dice(vec2 at) { return fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453); }

// How deep a pixel is in the murk, from 0 to 1. Its edge drifts slowly like smoke.
float in_murk(vec2 pixel) {
	vec2 off = (pixel - murk_at) / MURK_SIZE;
	float drift = smooth_noise(pixel / 26.0 + vec2(TIME * 0.22, TIME * 0.35)) + 0.5 * smooth_noise(pixel / 11.0 - vec2(TIME * 0.3, 0.0));
	return murk * smoothstep(1.0, 0.25, length(off) + (drift - 0.75) * 0.45);
}

// How badly the picture is torn at a pixel, from 0 to 1, and in yzw the face that it belongs to: its middle, and how badly it is pulled.
vec4 in_warp(vec2 pixel) {
	vec4 found = vec4(0.0);
	float sways = 0.18 * sin(pixel.y * 0.07 + TIME * 1.1);
	for (int i = 0; i < warp_count; i++) {
		vec2 off = (pixel - warps[i].xy) / WARP_SIZE / warps[i].w;
		if (abs(off.x) > 1.2 || abs(off.y) > 1.2) {
			continue;
		}
		if (warps[i].w > 0.6) {
			found.x = max(found.x, warps[i].z * smoothstep(1.0, 0.3, length(off) + sways));
			continue;
		}
		float much = warps[i].z * smoothstep(1.0, 0.35, length(off * vec2(1.0, 1.15)) + sways * 0.6);
		if (much > found.w) {
			found.yzw = vec3(warps[i].xy, much);
		}
	}
	found.x = max(found.x, found.w);
	return found;
}

// A face is pulled long: columns of it run up and down, rows are dragged aside, and now and then it leans over as a whole.
vec2 pulled(vec2 at, vec3 face) {
	float tick = floor(TIME * MURK_HZ);
	vec2 off = at - face.xy;
	float much = face.z;
	off.x += round(sin(TIME * 0.9) * off.y * 0.35 * much);
	float column = floor(at.x / (2.0 + floor(dice(vec2(tick, 14.0)) * 3.0)));
	float row = floor(at.y / (1.0 + floor(dice(vec2(tick, 15.0)) * 4.0)));
	if (abs(off.x) < 13.0 && dice(vec2(column, tick + 16.0)) < 0.5 * much) { // further out there is only wall
		off.y *= 0.12 + 0.35 * dice(vec2(column, tick + 17.0));
	} else if (abs(off.y) < 15.0 && dice(vec2(row, tick + 18.0)) < 0.5 * much) {
		off.x *= 0.12 + 0.35 * dice(vec2(row, tick + 19.0));
	}
	return face.xy + off;
}

// Where a pixel there is taken from: everything sways, whole strips hang to one side, and blocks sit in the wrong place. The
// strips and blocks change at most MURK_HZ times a second, and nothing gets brighter.
vec2 torn(vec2 at, float bent) {
	float tick = floor(TIME * MURK_HZ);
	float strip = floor((at.y + dice(vec2(tick, 2.0)) * 11.0) / (2.0 + floor(dice(vec2(tick, 4.0)) * 5.0)));
	at.x += round(sin(at.y * 0.10 + TIME * 1.9) * 4.0 * bent + sin(at.y * 0.31 - TIME * 1.3) * 2.0 * bent);
	if (dice(vec2(strip, tick)) < 0.38 * bent) {
		at.x += floor((dice(vec2(strip, tick + 9.0)) - 0.5) * 30.0 * bent);
	}
	vec2 block = floor(at / vec2(12.0, 7.0));
	if (dice(block + tick * 1.3) < 0.13 * bent) {
		at += floor((vec2(dice(block - tick), dice(block + tick)) - 0.5) * vec2(26.0, 18.0) * bent);
	}
	return at;
}

// Away from the gaze the colours drain and it gets dark, in steps of pixels. Under it, shapes get their
// outlines back: as if the survivor traced them with a pencil, from the middle outwards.
vec3 concentrate(sampler2D tex, vec3 c, vec2 at, vec2 in_room, float deep) {
	vec2 pixel = floor(at);
	float away = length((pixel - gaze) * vec2(1.0, 1.12));
	float spot = 1.0 - smoothstep(0.62, 1.0, away / gaze_radius);
	vec2 to = gaze - eyes;
	vec2 along = to / max(length(to), 1.0);
	vec2 from = pixel - eyes;
	float ahead = dot(from, along);
	float beside = abs(from.x * along.y - from.y * along.x);
	float cone = step(0.0, ahead) * step(ahead, length(to)) * (1.0 - smoothstep(0.5, 1.0, beside / (5.0 + gaze_radius * 0.8 * ahead / max(length(to), 1.0))));
	float self = 1.0 - smoothstep(16.0, 34.0, length((pixel - eyes) * vec2(1.0, 0.7) - vec2(0.0, 14.0)));
	float clear = max(spot, max(cone * 0.5, self * 0.4));
	ivec2 b = ivec2(pixel) % 4;
	clear = floor(clear * 5.0 + (BAYER[b.y * 4 + b.x] + 0.5) / 16.0) / 5.0;
	vec3 faded = dot(c, vec3(0.3, 0.6, 0.1)) * vec3(0.30, 0.36, 0.43);
	float here = bright(tex, in_room);
	float right = bright(tex, in_room + vec2(1.0, 0.0));
	float below = bright(tex, in_room + vec2(0.0, 1.0));
	float edge = max(abs(here - right) / (here + right + 0.16), abs(here - below) / (here + below + 0.16));
	float pencil = smoothstep(0.16, 0.34, edge) * spot * step(away, gaze_radius * look) * (1.0 - min(deep * 2.0, 1.0)); // nothing gets an outline in the murk
	vec3 seen = mix(faded, c + c * (1.0 - c) * (0.15 + 0.75 * spot), clear) + vec3(0.30, 0.29, 0.26) * pencil;
	return mix(c, seen, look);
}

// How far the picture is pushed aside at a pixel by the rings running away from the screech, and in z how much of a ring is there.
vec3 rings(vec2 pixel) {
	vec2 off = pixel - cry_at;
	float far = max(length(off), 1.0);
	float push = 0.0;
	float there = 0.0;
	for (int i = 0; i < 3; i++) {
		float at = (cry_time - float(i) * RING_EVERY) * RING_SPEED;
		if (at <= 0.0) {
			continue;
		}
		float across = (far - at) / RING_WIDTH;
		float weak = (1.0 - 0.25 * float(i)) * smoothstep(760.0, 120.0, at);
		there += exp(-across * across) * weak;
		push += across * exp(-across * across) * weak;
	}
	return vec3(off / far * push * 15.0, there) * cry;
}

// One pixel of the picture as it was drawn: the room, the city or the survivor.
vec3 drawn(sampler2D tex, vec2 size, vec2 at, vec2 uv, out bool is_survivor) {
	vec2 in_room = at + vec2(room_shift, 0.0);
	vec2 on_survivor = at + vec2(survivor_shift, 0.0);
	is_survivor = false;
	if (at_pixel(tex, on_survivor).a > 0.75) {
		is_survivor = true;
		return crisp(tex, on_survivor, size);
	}
	vec3 c;
	vec4 here = at_pixel(tex, in_room);
	if (here.a > 0.75) { // the survivor was drawn here but now stands a fraction to the side
		vec4 left = at_pixel(tex, in_room - vec2(2.0, 0.0));
		here = left.a < 0.75 ? left : at_pixel(tex, in_room + vec2(2.0, 0.0));
		c = here.rgb;
	} else {
		c = here.a > 0.25 ? here.rgb : crisp(tex, in_room, size);
	}
	if (here.a > 0.25 && here.a < 0.75) {
		c = pow(pow(c, vec3(1.0 / 0.92)) + texture(city, vec2(uv.x, (floor(at.y) + 0.5) / shown.y)).rgb, vec3(0.92));
	}
	return c;
}

void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 at = UV * shown;
	float column = floor(at.x);
	float seen = smoothstep(view.x, view.y, column) * (1.0 - smoothstep(view.z, view.w, column));
	float deep = murk > 0.0 ? in_murk(floor(at)) * seen : 0.0;
	bool is_survivor;
	if (deep > 0.0) { // the room itself slips there, a few rows at a time
		float row = floor(at.y / 4.0);
		float tick = floor(TIME * MURK_HZ);
		if (dice(vec2(row, tick)) < 0.16 * deep) {
			at.x += floor((dice(vec2(row, tick + 9.0)) - 0.5) * 13.0 * deep);
		}
	}
	vec4 warped = warp_count > 0 ? in_warp(floor(at)) * vec4(seen, 1.0, 1.0, seen) : vec4(0.0);
	float bent_by = warped.x;
	if (bent_by > 0.0) {
		if (warped.w > 0.0) {
			at = pulled(at, warped.yzw);
		}
		at = clamp(torn(at, bent_by), vec2(0.0), shown - 1.0);
	}
	float ring = 0.0;
	if (cry > 0.0) {
		vec3 bent = rings(floor(at));
		ring = bent.z;
		float fades = cry * exp(-cry_time * 2.6);
		at += round(bent.xy) + vec2(sin(cry_time * SWAYS), 0.6 * cos(cry_time * SWAYS * 0.8)) * 3.0 * fades;
		at = clamp(at, vec2(0.0), shown - 1.0);
	}
	vec2 in_room = at + vec2(room_shift, 0.0);
	vec3 c = drawn(TEXTURE, size, at, UV, is_survivor);
	if (dazed > 0.0 || ring > 0.01) { // the colours come apart, and somebody dazed sees everything twice
		float apart = round(5.0 * dazed * dazed + 3.0 * ring);
		bool same;
		vec3 left = drawn(TEXTURE, size, clamp(at - vec2(apart, 0.0), vec2(0.0), shown - 1.0), UV, same);
		vec3 right = drawn(TEXTURE, size, clamp(at + vec2(apart, 0.0), vec2(0.0), shown - 1.0), UV, same);
		c = mix(c, vec3(left.r, 0.5 * (left.g + right.g), right.b), min(0.75 * dazed + 0.6 * ring, 0.8) * (is_survivor ? 0.3 : 1.0)); // their own body stays plain
		c *= is_survivor ? 1.0 + 1.1 * dazed : 1.0;
		c += (c * 0.35 + vec3(0.030, 0.034, 0.036)) * ring; // faint, so that nothing flashes
	}
	if (bent_by > 0.02) { // the colours lie beside each other, and it is there twice
		float apart = round(1.0 + 5.0 * bent_by + 1.0 * sin(TIME * 1.4));
		bool same;
		vec3 left = drawn(TEXTURE, size, clamp(at - vec2(apart, 1.0), vec2(0.0), shown - 1.0), UV, same);
		vec3 right = drawn(TEXTURE, size, clamp(at + vec2(apart, 1.0), vec2(0.0), shown - 1.0), UV, same);
		vec3 double_seen = vec3(left.r, 0.5 * (left.g + right.g), right.b);
		double_seen = mix(vec3(dot(double_seen, vec3(0.3, 0.59, 0.11))), double_seen, 0.4); // pale, not like 3D glasses
		c = mix(c, double_seen, min(bent_by, 0.7)) * (1.0 - 0.2 * bent_by);
	}
	if (look > 0.0) {
		c = concentrate(TEXTURE, c, at, in_room, max(deep, bent_by));
	}
	if (deep > 0.0) {
		ivec2 b = ivec2(floor(at)) % 4;
		float thick = floor(deep * 6.0 + (BAYER[b.y * 4 + b.x] + 0.5) / 16.0) / 6.0;
		c = mix(c, dot(c, vec3(0.3, 0.6, 0.1)) * vec3(0.8, 0.9, 1.0), 0.6 * thick) * (1.0 - 0.46 * thick);
	}
	if (seen < 1.0 && !is_survivor) { // out of sight: only a dim memory of the room, in steps of pixels
		ivec2 b = ivec2(at) % 4;
		float clear = floor(seen * 6.0 + (BAYER[b.y * 4 + b.x] + 0.5) / 16.0) / 6.0;
		c = mix(dot(c, vec3(0.3, 0.6, 0.1)) * vec3(0.34, 0.39, 0.45), c, clear);
	}
	if (night > 0.0) { // one colour, fine lines, and dark towards the rims of the two lenses
		float grey = pow(dot(c, vec3(0.32, 0.52, 0.16)), 0.8) * 1.5;
		float rim = smoothstep(1.05, 0.55, length((UV - 0.5) * vec2(1.7, 1.9)));
		vec3 green = grey * vec3(0.42, 1.0, 0.52) * (0.93 + 0.07 * step(1.0, mod(floor(at.y), 3.0))) * mix(0.25, 1.0, rim);
		c = mix(c, green, night);
	}
	c *= 1.0 - darker;
	if (dazed > 0.0) { // it goes dark from the rims, slowly back to normal
		float rim = smoothstep(0.25, 0.8, length((UV - 0.5) * vec2(1.25, 1.1)));
		c = mix(c, vec3(dot(c, vec3(0.3, 0.6, 0.1))) * vec3(1.0, 0.93, 0.9), 0.4 * dazed) * (1.0 + 0.25 * dazed) * (1.0 - 0.6 * rim * dazed);
	}
	if (noise > 0.0) {
		vec2 grain = floor(at);
		float tick = floor(TIME * NOISE_HZ);
		float speck = mix(dice(grain + tick * 1.7), dice(grain + (tick + 1.0) * 1.7), fract(TIME * NOISE_HZ)) - 0.5;
		float line = smooth_noise(vec2(TIME * 0.5, grain.y / 5.0)) - 0.5; // broad faint lines that drift
		c = mix(c, vec3(dot(c, vec3(0.3, 0.6, 0.1))), 0.25 * noise);
		c += (speck * (0.05 + 0.22 * c) + line * 0.10 * c) * noise;
	}
	COLOR = vec4(pow(max(c, vec3(0.0)), vec3(1.0 / brightness)), 1.0);
}
