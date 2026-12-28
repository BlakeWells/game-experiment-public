shader_type canvas_item;
// A painted web that sways, lies around whoever is in it, and slips out of place now and then, like all that belongs to the Mimic.

uniform float time = 0.0;
uniform float caught = -9999.0; // pixels from its left edge
uniform float pushed = 1.0;     // whether they are still in there
uniform float whole = 1.0;      // how much of it is left
uniform float glitch = 1.0;
uniform float hz = 2.6;         // never more than three times a second

float dice(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 p = floor(UV * size);
	float low = p.y / size.y;
	float free = sin(low * 3.14159);
	float gap = p.x - caught;
	float off = sin(time * 0.7 + p.x * 0.05 + low * 2.0) * 1.8 * free;
	off += pushed * sign(gap) * 13.0 * exp(-gap * gap / 520.0) * smoothstep(0.35, 0.6, low);
	float tick = floor(time * hz);
	float row = floor(p.y / 11.0);
	if (dice(vec2(row, tick)) < 0.12 * glitch) {
		off += (dice(vec2(row + 7.0, tick)) - 0.5) * 18.0;
	}
	vec2 from = vec2(p.x - floor(off + 0.5) + 0.5, p.y + 0.5);
	vec4 ink = from.x < 0.0 || from.x > size.x ? vec4(0.0) : texture(TEXTURE, from / size);
	if (dice(floor(from / vec2(9.0, 22.0))) > whole * 1.05) {
		ink.a = 0.0;
	}
	COLOR = ink;
}
