shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Paints the flat art with light, and adds the city, screens and dust.
uniform vec2 view_size;
uniform vec2 camera;
uniform sampler2D art : filter_nearest;
uniform sampler2D light : filter_nearest;
uniform sampler2D actor : filter_nearest;
uniform sampler2D screens : filter_nearest;
uniform sampler2D city : filter_nearest;
uniform float city_shift; // the city keeps still on screen while the room slides past it
uniform float city_width;
uniform vec3 sun;
uniform float night;
uniform float lamp_gain;
uniform float daylight = 1.0; // dirty glass in front of the city
uniform float dust = 1.0; // none out in the open

// Two lights on one spot do not add up to plain white: the brightest part is pressed together, colour and all.
vec3 soft(vec3 c) {
	float most = max(c.r, max(c.g, c.b));
	return most > 0.7 ? c * (0.7 + 0.24 * (1.0 - exp((0.7 - most) / 0.34))) / most : c;
}

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }

void fragment() {
	vec4 a = texture(art, UV);
	vec4 l = texture(light, UV);
	vec4 who = texture(actor, UV);
	float body = step(0.5, who.a) * step(distance(who.rgb, a.rgb), 0.02); // not where something in front hides them
	vec3 air = l.a * mix(sun, vec3(1.12, 1.12, 1.06), night);
	vec3 c = mix(texture(city, vec2((UV.x * view_size.x - city_shift) / city_width, UV.y)).rgb * mix(mix(1.0, daylight, 0.85), 1.0, night) + air * 0.35, soft(a.rgb * l.rgb + air), step(0.5, a.a));
	vec4 s = texture(screens, UV);
	// A small light on a wall, see PixelRenderer.SOLID: where the flat art shows something else, somebody stands before it.
	float covered = step(0.965, s.a) * step(s.a, 0.99) * step(0.08, distance(s.rgb, a.rgb));
	c += s.rgb * s.a * (1.0 - max(body, covered)) * mix(0.35, 0.85, lamp_gain);
	// Dust drifts everywhere but only shows where light hangs in the air.
	vec2 p = floor(UV * view_size) + camera;
	for (int k = 0; k < 2; k++) {
		vec2 drift = vec2(TIME * (3.0 + float(k) * 2.5), TIME * (2.0 + float(k) * 1.5));
		vec2 q = p - floor(drift) + float(k) * 11.0;
		vec2 cell = floor(q / 17.0);
		vec2 spot = floor(vec2(hash(cell + float(k)), hash(cell + 9.0)) * 17.0);
		if (all(equal(q - cell * 17.0, spot)) ) { c += dust * air * 3.4 * hash(cell + 3.0); }
	}
	COLOR = vec4(c, 1.0);
}
