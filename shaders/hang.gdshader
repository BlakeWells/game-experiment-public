shader_type canvas_item;
// A sheet that hangs from its top edge: the wind moves it in whole pixels, the more the further down.
uniform float strength = 3.0;
uniform float speed = 0.8;

void fragment() {
	float wide = 1.0 / TEXTURE_PIXEL_SIZE.x;
	float wind = sin(TIME * speed - UV.y * 2.2) + 0.5 * sin(TIME * speed * 2.1 + 1.3 - UV.y * 3.0);
	float bend = round(wind * strength * UV.y * UV.y);
	vec2 uv = UV - vec2(bend / wide, 0.0);
	COLOR = (uv.x < 0.0 || uv.x > 1.0) ? vec4(0.0) : texture(TEXTURE, uv);
}
