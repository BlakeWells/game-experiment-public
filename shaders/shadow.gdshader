shader_type canvas_item;
render_mode unshaded, blend_disabled;
// For every lamp (one row each), the flashlight and the lights on guns (last rows), how far light travels in each
// direction before something blocks it. The light step looks its shadows up here.
const int MAX_LAMPS = 8;
const int MAX_BEAMS = 4;
const int STEPS = 230;
uniform vec2 view_size;
uniform vec2 camera;
uniform sampler2D occluders : filter_nearest;
uniform vec4 lamps[MAX_LAMPS];
uniform int lamp_count;
uniform vec4 beams[MAX_BEAMS];
uniform vec2 beam_ways[MAX_BEAMS];
uniform int beam_count;
uniform vec4 torch;
uniform vec2 torch_direction;

void fragment() {
	int row = int(UV.y * float(MAX_LAMPS + 1 + MAX_BEAMS));
	float turn = (UV.x - 0.5) * 3.2;
	vec2 from;
	vec2 along;
	float reach;
	float start;
	if (row < MAX_LAMPS) {
		from = lamps[row].xy;
		along = vec2(sin(turn), cos(turn));
		reach = row < lamp_count ? lamps[row].w : 0.0;
		start = 50.0;
	} else if (row > MAX_LAMPS) {
		int beam = row - MAX_LAMPS - 1;
		from = beams[beam].xy;
		along = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * beam_ways[beam];
		reach = beam < beam_count ? beams[beam].w : 0.0;
		start = 8.0;
	} else {
		from = torch.xy;
		along = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * torch_direction;
		reach = torch.z > 0.0 ? torch.w : 0.0;
		start = 34.0; // past the survivor's own body
	}
	float far = 9999.0;
	for (int i = 0; i < STEPS; i++) {
		float d = start + float(i) * 2.0;
		if (d > reach) { break; }
		vec2 uv = (from + along * d - camera) / view_size;
		if (uv.x > 0.0 && uv.x < 1.0 && uv.y > 0.0 && uv.y < 1.0 && textureLod(occluders, uv, 0.0).a > 0.5) {
			far = d;
			break;
		}
	}
	COLOR = vec4(far, 0.0, 0.0, 1.0);
}
