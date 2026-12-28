shader_type canvas_item;
// Keeps pixel art clean while it is turned: before a pixel is picked, the picture counts as twice as large, with its
// diagonals filled in (Scale2x). After the idea of RotSprite; no colour is ever mixed, so no new ones appear.

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

vec4 at(sampler2D picture, ivec2 spot) {
	ivec2 size = textureSize(picture, 0);
	return any(lessThan(spot, ivec2(0))) || any(greaterThanEqual(spot, size)) ? vec4(0.0) : texelFetch(picture, spot, 0);
}

bool same(vec4 one, vec4 other) {
	return distance(one, other) < 0.01;
}

void fragment() {
	vec2 spot = UV / TEXTURE_PIXEL_SIZE;
	ivec2 cell = ivec2(floor(spot));
	ivec2 to = ivec2(fract(spot).x < 0.5 ? -1 : 1, fract(spot).y < 0.5 ? -1 : 1);
	vec4 here = at(TEXTURE, cell);
	vec4 beside = at(TEXTURE, cell + ivec2(to.x, 0));
	vec4 over = at(TEXTURE, cell + ivec2(0, to.y));
	if (same(beside, over) && !same(beside, at(TEXTURE, cell - ivec2(0, to.y))) && !same(over, at(TEXTURE, cell - ivec2(to.x, 0)))) {
		here = beside;
	}
	COLOR = here * tint;
}
