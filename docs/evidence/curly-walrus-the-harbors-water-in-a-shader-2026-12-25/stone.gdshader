shader_type canvas_item;
render_mode blend_disabled;
// How dark the stone is that water or splash was drawn on, drying since, slower the drier it is. Each px is taken with the four beside
// it, or the wet part would have steps for an outline. The color is already times the darkness (`blend_premul_alpha`).
#include "res://assets/shaders/sea_wall_moment.gdshaderinc"

uniform sampler2D mark : filter_nearest;
uniform float elapsed;

const float HOLDS = 0.8;
const float DRIES = 20.0;
const float DARK = 0.35;

void fragment() {
	ivec2 size = textureSize(mark, 0);
	ivec2 here = ivec2(FRAGCOORD.xy);
	float wet = 0.0;
	for (int i = 0; i < 5; i++) {
		ivec2 at = here + ivec2(int(i == 2) - int(i == 1), int(i == 4) - int(i == 3));
		vec4 kept = texelFetch(mark, ivec2((at.x + size.x) % size.x, clamp(at.y, 0, size.y - 1)), 0);
		if (kept.a > 0.0) {
			float left = clamp((DRIES - elapsed + moment_kept(kept)) / (DRIES - HOLDS), 0.0, 1.0);
			wet += left * left * left * (i == 0 ? 2.0 : 1.0);
		}
	}
	float dark = DARK * wet / 6.0;
	COLOR = vec4(vec3(22.0, 30.0, 34.0) / 255.0 * dark, dark);
}
