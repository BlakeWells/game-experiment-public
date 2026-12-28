shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Bounced light, polished floor, glow, and a fine dither that keeps gradients looking like pixel art.
uniform vec2 view_size;
uniform vec2 camera;
uniform sampler2D lit : filter_nearest;
uniform sampler2D art : filter_nearest;
uniform sampler2D occluders : filter_nearest;
uniform sampler2D actor : filter_nearest; // the survivor alone
uniform sampler2D city : filter_nearest;
uniform float city_shift;
uniform float city_width;
uniform sampler2D bounce : filter_linear;
uniform sampler2D glow : filter_linear;
uniform float bounce_gain = 1.0;
uniform float feet_y;

uniform float floor_top;
uniform float floor_bottom;
uniform float reflection = 1.0;
const float BAYER[16] = {0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0};

vec3 room(vec2 uv) {
	vec4 a = texture(art, uv);
	return texture(lit, uv).rgb + a.rgb * a.a * texture(bounce, uv).rgb * bounce_gain;
}
vec3 smear(vec2 uv) {
	vec2 px = vec2(1.0 / view_size.x, 0.0);
	return (room(uv) + room(uv + px) + room(uv - px)) / 3.0;
}

void fragment() {
	vec2 pixel = floor(UV * view_size);
	vec2 p = pixel + camera;
	vec3 c = room(UV);
	// Alpha tells the last step what this pixel moves with: the room, the city or the survivor.
	float moves_with = 0.0;
	if (texture(art, UV).a < 0.5) {
		moves_with = 0.5;
		c -= texture(city, vec2((UV.x * view_size.x - city_shift) / city_width, UV.y)).rgb; // added back, smoothly, in the last step
	}
	vec4 who = texture(actor, UV);
	float on_survivor = step(0.5, who.a) * step(distance(who.rgb, texture(art, UV).rgb), 0.02); // not where something in front hides them
	float body = step(0.5, texture(occluders, UV).a);
	if (p.y >= floor_top && p.y < floor_bottom && body < 0.5) {
		float depth = (p.y - floor_top) / (floor_bottom - floor_top);
		vec2 wall_uv = vec2(UV.x, (2.0 * floor_top - 1.0 - p.y - camera.y + 0.5) / view_size.y);
		vec2 feet_uv = vec2(UV.x, (2.0 * feet_y - p.y - camera.y + 0.5) / view_size.y);
		float someone = step(feet_y, p.y) * step(0.5, texture(actor, feet_uv).a) * step(0.01, reflection);
		on_survivor = max(on_survivor, someone);
		float amount = mix(mix(0.36, 0.10, depth), mix(0.62, 0.30, depth), someone) * reflection;
		c = c * (1.0 - amount * 0.5) + smear(someone > 0.5 ? feet_uv : wall_uv) * amount;
	}
	c += texture(glow, UV).rgb * 0.55;
	c = c / (1.0 + max(c - 0.75, vec3(0.0)) * 0.5);
	ivec2 b = (ivec2(on_survivor > 0.5 ? pixel : p) + 4096) % 4; // tied to the wall, so it does not crawl while walking
	float d = BAYER[b.y * 4 + b.x] / 16.0 - 0.47;
	c = round(pow(clamp(c, 0.0, 1.0), vec3(0.92)) * 48.0 + d * 0.6) / 48.0;
	COLOR = vec4(c, on_survivor > 0.5 ? 1.0 : moves_with);
}
