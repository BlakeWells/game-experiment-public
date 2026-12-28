shader_type canvas_item;
render_mode unshaded, blend_disabled;
#include "res://shaders/smooth_noise.gdshaderinc"
// Works out how much light reaches every pixel. Alpha carries light hanging in the air.
const int MAX_LAMPS = 8;
const int MAX_BEAMS = 4;
const int MAX_GLOWS = 12;
const int MAX_WINDOWS = 6;
const int MAX_PANES = 12;
const int MAX_GAPS = 4;
uniform vec2 view_size;
uniform vec2 camera;
uniform sampler2D occluders : filter_nearest;
uniform sampler2D shadows : filter_nearest;
uniform sampler2D wall : filter_nearest, repeat_disable; // the wall behind the room, see-through where there is glass
uniform vec2 wall_at;
uniform vec2 wall_size = vec2(0.0);  // zero outside, where nothing stands in the way of the sun
uniform vec3 ambient;
uniform vec3 sun;
uniform float sun_slant;
uniform float night;
uniform float feet_y;
uniform float floor_top;
uniform float floor_bottom;
uniform float window_top;
uniform vec4 lamps[MAX_LAMPS];       // x, y, energy, reach
uniform vec3 lamp_colors[MAX_LAMPS];
uniform int lamp_count;
uniform vec4 glows[MAX_GLOWS];       // x, y, energy, softness
uniform vec3 glow_colors[MAX_GLOWS];
uniform float glow_halos[MAX_GLOWS];
uniform float glow_longs[MAX_GLOWS];
uniform int glow_count;
uniform vec2 windows[MAX_WINDOWS];   // from, to
uniform vec2 panes[MAX_PANES];       // from, to
uniform int pane_count;
uniform float window_fire[MAX_WINDOWS];
uniform int window_count;
uniform vec4 gaps[MAX_GAPS];         // centre x, y, energy, width
uniform vec3 gap_colors[MAX_GAPS];
uniform float gap_feet[MAX_GAPS];
uniform int gap_count;
uniform float lamp_spreads[MAX_LAMPS];
uniform vec2 lamp_sides[MAX_LAMPS]; // how bright they look to the left and to the right
uniform float lamp_tilts[MAX_LAMPS]; // work lamps shine to both sides, this far from straight down; 0 for lamps on the ceiling
uniform float window_open[MAX_WINDOWS]; // blinds; negative when they cut the light into stripes
uniform float pane_open[MAX_PANES];
uniform float survivor_x;
uniform vec2 survivor_at;
uniform float ceiling;
uniform float gloom;
uniform float goggles = 0.0; // goggles that need no light
uniform float haze;
uniform float lamp_gain;
uniform float lamp_bounce = 0.0;      // how much of the ceiling lamps' light comes back from floor and walls, only for the eye
const int MAX_WALLS = 4;
uniform vec4 walls[MAX_WALLS];       // left, right, top of the doorway, how open
uniform int wall_count;
uniform vec4 torch;                  // the flashlight: x, y, energy, reach
uniform vec2 torch_direction;
uniform vec4 beams[MAX_BEAMS];       // lights on guns: x, y, energy, reach
uniform vec2 beam_ways[MAX_BEAMS];
uniform vec3 beam_colors[MAX_BEAMS];
uniform float beam_halos[MAX_BEAMS]; // how much of it comes back from the walls
uniform int beam_count;
uniform float haunted_x = -99999.0;  // the mimic: light finds no edge on it, and little of the rest
uniform vec2 torn[6];                 // where light itself comes apart: x, and how badly
uniform int torn_count = 0;
uniform float haunted_how = 1.0;     // 0 while it still looks like a person

float slip(vec2 at) { return fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453); }

// How much light gets from a to b past the walls between rooms.
float through(vec2 a, vec2 b) {
	float v = 1.0;
	for (int i = 0; i < wall_count; i++) {
		float x = (walls[i].x + walls[i].y) * 0.5;
		if ((a.x - x) * (b.x - x) < 0.0) {
			float y = mix(a.y, b.y, (x - a.x) / (b.x - a.x));
			v *= clamp((y - walls[i].z) / 4.0, 0.0, 1.0) * walls[i].w;
		}
	}
	return v;
}

float solid(vec2 world) {
	vec2 uv = (world - camera) / view_size;
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) { return 0.0; }
	return step(0.5, textureLod(occluders, uv, 0.0).a);
}

// How much of a lamp is hidden from this pixel. `row` is the lamp's row in the shadow picture.
// Neighbouring directions are mixed, which gives soft edges.
float hidden(int row, float turn, float len, float softness) {
	float hit = 0.0;
	for (int i = -3; i <= 3; i++) {
		vec2 uv = vec2((turn + float(i) * softness) / 3.2 + 0.5, (float(row) + 0.5) / float(MAX_LAMPS + 1 + MAX_BEAMS));
		hit += step(textureLod(shadows, uv, 0.0).r + 2.0, len);
	}
	return hit / 7.0;
}

// Two sheets of slow smoke. The near one slides faster than the room when the camera moves, which gives depth.
float smoke(vec2 p) {
	vec2 far = p * vec2(0.012, 0.030) + vec2(TIME * 0.035, -TIME * 0.012);
	vec2 near = (p + vec2(camera.x * 0.35, 0.0)) * vec2(0.007, 0.021) + vec2(-TIME * 0.055, TIME * 0.010);
	float a = smooth_noise(far) * 0.65 + smooth_noise(far * 2.3 + 7.0) * 0.35;
	float b = smooth_noise(near + 31.0) * 0.65 + smooth_noise(near * 2.1 + 3.0) * 0.35;
	return smoothstep(0.38, 0.85, a) * 0.6 + smoothstep(0.42, 0.85, b) * 0.8;
}

// How much sun reaches a spot on the floor through the wall. The higher something is, the further away from the wall its light and its
// shadow lie, so the patch has the frame, the bars and the sill of just that window.
const float FALLS = 3.9;
float through_glass(vec2 spot) {
	if (wall_size.x < 1.0) { return 1.0; }
	vec2 from = vec2(spot.x, floor_top - (spot.y - floor_top) * FALLS) - wall_at;
	if (from.y < 0.0 || from.x < 0.0 || from.x > wall_size.x) { return 0.0; }
	return 1.0 - step(0.5, textureLod(wall, from / wall_size, 0.0).a);
}

float in_range(float v, float a, float b) { return step(a, v) * (1.0 - step(b, v)); }

void fragment() {
	vec2 p = floor(UV * view_size) + camera + 0.5;
	float body = solid(p);
	float edge_l = body * (1.0 - solid(p - vec2(1, 0)));
	float edge_r = body * (1.0 - solid(p + vec2(1, 0)));
	float edge_t = body * (1.0 - solid(p - vec2(0, 1)));
	float air = 0.0;
	float dull = body * (1.0 - smoothstep(34.0, 52.0, abs(p.x - haunted_x))) * haunted_how;
	edge_l *= 1.0 - dull;
	edge_r *= 1.0 - dull;
	edge_t *= 1.0 - dull;

	float open = 0.0;
	for (int i = 0; i < window_count; i++) {
		float d = (p.x - (windows[i].x + windows[i].y) * 0.5) / 150.0;
		open += exp(-d * d) * abs(window_open[i]) * through(vec2((windows[i].x + windows[i].y) * 0.5, 215.0), p);
	}
	vec3 light = ambient * (gloom + (1.05 - gloom) * min(open, 1.1));
	light += vec3(0.30, 0.42, 0.34) * goggles;
	// Eyes get used to the dark just enough to find the way.
	vec2 near_eyes = (p - survivor_at) / vec2(95.0, 80.0);
	light += vec3(0.040, 0.050, 0.070) * exp(-dot(near_eyes, near_eyes)) * through(survivor_at, p);
	// Above the ceiling and below the floor stays dim.
	float indoors = in_range(p.y, ceiling, floor_bottom + 2.0);

	// Sunlight: a patch that slides over the floor, and a beam above it.
	if (max(sun.r, sun.b) > 0.01) {
		float patch_x = p.x - sun_slant * (p.y - floor_top + 4.0) / 36.0;
		float beam_x = p.x - sun_slant * pow(clamp((p.y - window_top) / (floor_bottom - window_top), 0.0, 1.0), 1.4) * 1.3;
		float on_floor = 0.0; float beam = 0.0;
		for (int i = 0; i < pane_count; i++) {
			float stripes = pane_open[i] < 0.0 ? step(2.0, mod(p.y - floor_top, 5.0)) : 1.0;
			on_floor += in_range(patch_x, panes[i].x, panes[i].y) * abs(pane_open[i]) * stripes * through(vec2((panes[i].x + panes[i].y) * 0.5, 215.0), p);
		}
		for (int i = 0; i < window_count; i++) {
			vec2 w = windows[i];
			float b = clamp((beam_x - w.x + 2.0) / 8.0, 0.0, 1.0) * clamp((w.y + 2.0 - beam_x) / 8.0, 0.0, 1.0);
			b *= abs(window_open[i]) * through(vec2((w.x + w.y) * 0.5, 215.0), p);
			if (window_open[i] < 0.0) { b *= 0.55 + 0.45 * step(2.0, mod(p.y - (p.x - w.x) * 0.25, 6.0)); }
			beam += b;
			float mid = (w.x + w.y) * 0.5;
			float near = clamp(1.5 - abs(mid - p.x) / 190.0, 0.0, 1.0);
			light += (mid < p.x ? edge_l : edge_r) * sun * 0.68 * near * abs(window_open[i]) * through(vec2(mid, 215.0), p);
		}
		on_floor *= in_range(p.y, floor_top, floor_bottom) * through_glass(vec2(patch_x, p.y)) * (1.0 - body);
		vec2 s = vec2((p.x - survivor_x - sun_slant * 0.22) / 28.0, (p.y - feet_y) / 4.2);
		on_floor *= dot(s, s) < 1.0 ? 0.3 : 1.0;
		beam *= clamp((p.y - window_top) / 14.0, 0.0, 1.0) * clamp((floor_bottom - p.y) / 14.0, 0.0, 1.0);
		light += sun * (on_floor * 0.8 + body * beam * 0.5);
		air += beam * 0.075;
	}

	// Near a convert the cones of light are cut in strips that lie beside each other. They change at most 2.6 times a second, and
	// the room as a whole stays as bright.
	vec2 q = p;
	for (int i = 0; i < torn_count; i++) {
		float much = torn[i].y * smoothstep(330.0, 40.0, abs(p.x - torn[i].x));
		if (much > 0.0) {
			float tick = floor(TIME * 2.6);
			float strip = floor((p.y + slip(vec2(tick, 2.0)) * 17.0) / (3.0 + floor(slip(vec2(tick, 5.0)) * 9.0)));
			if (slip(vec2(strip, tick)) < 0.55 * much) {
				q.x += floor((slip(vec2(strip, tick + 9.0)) - 0.5) * 90.0 * much);
			}
		}
	}
	for (int i = 0; i < lamp_count; i++) {
		vec4 l = lamps[i];
		vec2 d = q - l.xy;
		float away = length(d);
		float angle = abs(atan(d.x, max(d.y, 0.01)));
		bool sides = lamp_tilts[i] > 0.0;
		if (sides) { angle = abs(abs(atan(d.x, d.y)) - lamp_tilts[i]); }
		float cone = clamp((lamp_spreads[i] - angle) / (sides ? 0.34 : 0.42), 0.0, 1.0) * pow(clamp(1.0 - away / l.w, 0.0, 1.0), sides ? 1.6 : 1.1) * (sides ? 1.0 : step(l.y, p.y)) * l.z;
		if (sides) { // by day the sun drowns them, and both together would leave no color
			float part = mix(lamp_sides[i].x, lamp_sides[i].y, smoothstep(-6.0, 6.0, d.x)) * mix(0.6, 0.85, night);
			cone *= part;
			l.z *= part;
		}
		vec3 c = lamp_colors[i] * lamp_gain * through(l.xy, p);
		if (sides) { cone += exp(-dot(d, d) / 260.0) * 0.8 * l.z; } // the lamp itself
		if (cone > 0.003 && body < 0.5) { cone *= 1.0 - 0.62 * hidden(i, atan(d.x, d.y), away, 0.011); }
		if (lamp_bounce > 0.0 && !sides) {
			// What the lit floor and wall throw back: wide and faint, strongest low down, and without shadows.
			vec2 lit = vec2(d.x / (l.w * 0.95), (p.y - floor_top + 15.0) / 165.0);
			light += exp(-dot(lit, lit)) * 0.1 * lamp_bounce * l.z * c * vec3(1.0, 0.96, 0.9);
		}
		light += cone * c;
		air += cone * (sides ? 0.07 : 0.03) * lamp_gain * min(c.g * 2.0, 1.0);
		light += (l.x > p.x ? edge_r : edge_l) * c * 1.15 * l.z * clamp(1.35 - abs(d.x) / 150.0, 0.0, 1.0);
		light += edge_t * c * 0.6 * l.z * clamp(1.2 - abs(d.x) / 110.0, 0.0, 1.0);
	}

	// Fires outside push a flickering warm glow into the room.
	for (int i = 0; i < window_count; i++) {
		float mid = (windows[i].x + windows[i].y) * 0.5;
		vec2 d = vec2(max(abs(p.x - mid) - (windows[i].y - windows[i].x) * 0.5, 0.0) / 34.0, (p.y - floor_top + 85.0) / 75.0);
		light += exp(-dot(d, d)) * vec3(0.42, 0.17, 0.05) * window_fire[i] * night * abs(window_open[i]) * through(vec2(mid, 215.0), p);
		float near = clamp(1.3 - abs(p.x - mid) / 130.0, 0.0, 1.0);
		light += (mid < p.x ? edge_l : edge_r) * vec3(1.35, 0.54, 0.18) * window_fire[i] * night * near * abs(window_open[i]) * through(vec2(mid, 215.0), p);
	}

	for (int i = 0; i < glow_count; i++) {
		vec2 nearest = vec2(clamp(p.x, glows[i].x - glow_longs[i] * 0.5, glows[i].x + glow_longs[i] * 0.5), glows[i].y);
		vec2 d = (p - nearest) / glows[i].w;
		float halo = exp(-length(p - nearest) / (glows[i].w + 16.0) * 1.7) * 0.24 * glow_halos[i];
		light += (exp(-dot(d, d) * 0.5) + halo) * glow_colors[i] * glows[i].z * mix(0.15, 1.0, lamp_gain) * through(nearest, p);
	}

	for (int i = 0; i < gap_count; i++) {
		vec4 g = gaps[i];
		float down = p.y - g.y;
		float side = abs(p.x - g.x);
		float spill = clamp(1.0 - down / 32.0, 0.0, 1.0) * step(0.0, down) * step(side, g.w * 0.5 + down * 0.5);
		float foot = in_range(side, 4.0, 14.0) * gap_feet[i];
		light += spill * (1.0 - body) * mix(1.0, 0.12, foot) * gap_colors[i] * g.z * lamp_gain;
	}
	if (torch.z > 0.0) {
		vec2 d = q - torch.xy;
		float len = max(length(d), 0.01);
		float off = acos(clamp(dot(d / len, torch_direction), -1.0, 1.0));
		float cone = smoothstep(0.40, 0.26, off) * 0.55 + smoothstep(0.24, 0.05, off) * 0.75;
		cone += smoothstep(1.0, 0.3, off) * 0.05;
		cone *= pow(clamp(1.0 - len / torch.w, 0.0, 1.0), 1.25) * clamp((len - 5.0) / 26.0, 0.0, 1.0) * torch.z * through(torch.xy, p);
		if (cone > 0.004) {
			float turn = atan(torch_direction.x * d.y - torch_direction.y * d.x, dot(torch_direction, d));
			cone *= 1.0 - 0.72 * hidden(MAX_LAMPS, turn, len - 16.0 * body, 0.006);
			vec3 c = vec3(1.0, 0.97, 0.88);
			light += cone * c * (1.0 + 1.1 * (d.x > 0.0 ? edge_l : edge_r) + 0.4 * edge_t);
			air += cone * 0.075;
		}
	}
	for (int i = 0; i < beam_count; i++) {
		vec2 d = q - beams[i].xy;
		float len = max(length(d), 0.01);
		vec2 way = beam_ways[i];
		if (beam_halos[i] > 0.0) {
			// What the lit wall throws back: a wide patch round the bright part, a little on whoever holds it, and the
			// weak rim that every flashlight has. No shadows, it comes from everywhere.
			vec2 lit = (d - way * beams[i].w * 0.36) / (beams[i].w * vec2(0.42, 0.27));
			vec2 mine = d / vec2(95.0, 105.0);
			float back = exp(-dot(lit, lit)) * 0.19 + exp(-dot(mine, mine)) * 0.12;
			back += smoothstep(1.1, 0.25, acos(clamp(dot(d / len, way), -1.0, 1.0))) * pow(clamp(1.0 - len / beams[i].w, 0.0, 1.0), 1.2) * clamp(len / 40.0, 0.0, 1.0) * 0.12;
			light += back * beam_halos[i] * beams[i].z * mix(0.55, 1.0, lamp_gain) * through(beams[i].xy, p) * beam_colors[i] * vec3(1.0, 0.96, 0.88);
		}
		if (len > beams[i].w) { continue; }
		float off = acos(clamp(dot(d / len, way), -1.0, 1.0));
		float cone = smoothstep(0.30, 0.20, off) * 0.4 + smoothstep(0.17, 0.03, off) * 0.9;
		cone *= pow(1.0 - len / beams[i].w, 1.2) * clamp((len + 2.0) / 22.0, 0.0, 1.0);
		cone += exp(-len * len / 14.0) * 1.6; // the glass itself
		cone *= beams[i].z * mix(0.55, 1.0, lamp_gain) * through(beams[i].xy, p);
		if (cone > 0.004) {
			cone *= 1.0 - 0.72 * hidden(MAX_LAMPS + 1 + i, atan(way.x * d.y - way.y * d.x, dot(way, d)), len - 16.0 * body, 0.006);
			light += cone * beam_colors[i] * (1.0 + 1.1 * (d.x > 0.0 ? edge_l : edge_r) + 0.4 * edge_t);
			air += cone * 0.09;
		}
	}
	light *= 1.0 - 0.72 * dull;
	air *= 1.0 - 0.6 * dull;
	if (haze > 0.0) {
		float low = smoothstep(floor_top - 130.0, floor_top + 10.0, p.y);
		air = air * (1.0 + haze * 0.5) + haze * smoke(p) * (0.35 + 0.65 * low) * min(dot(light, vec3(0.33)), 1.0) * 0.16;
	}
	COLOR = vec4(mix(ambient * max(gloom, 0.25), light, indoors), air * indoors);
}
