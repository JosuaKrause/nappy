shader_type canvas_item;
render_mode blend_disabled;
// How dark the stone is that water or splash was drawn on, drying since, slower the drier it is. Each px is taken with the four beside
// it, or the wet part would have steps for an outline. The color is already times the darkness (`blend_premul_alpha`). It is drawn from the
// row `stone_row` of the water's picture down, before the mark is told of the water beside it, which lies over whatever stone it wets now.
#include "sea_wall_moment.gdshaderinc"
#include "harbor_waves.gdshaderinc"

uniform sampler2D mark : filter_nearest;
uniform sampler2D noise : filter_nearest, repeat_enable;
uniform float around;
uniform float elapsed;
uniform float stone_row;
// The columns the mark knows of; any other is stone nobody has seen lately.
uniform float known_from;
uniform float known_wide;

const float HOLDS = 0.8;
const float DRIES = 20.0;
const float DARK = 0.35;

void fragment() {
	ivec2 size = textureSize(mark, 0);
	ivec2 here = ivec2(FRAGCOORD.xy) - ivec2(0, int(stone_row));
	float wet = 0.0;
	for (int i = 0; i < 5; i++) {
		ivec2 at = here + ivec2(int(i == 2) - int(i == 1), int(i == 4) - int(i == 3));
		at = ivec2((at.x + size.x) % size.x, clamp(at.y, 0, size.y - 1));
		float ago;
		if (mod(float(at.x) + 0.5 - known_from, around) < known_wide) {
			vec4 kept = texelFetch(mark, at, 0);
			ago = kept.a > 0.0 ? elapsed - moment_kept(kept) : -1.0;
		} else {
			ago = wetted_unseen(UP - float(at.y), textureLod(noise, vec2(float(at.x) / 256.0, 0.3), 0.0).r);
		}
		if (ago >= 0.0) {
			float left = clamp((DRIES - ago) / (DRIES - HOLDS), 0.0, 1.0);
			wet += left * left * left * (i == 0 ? 2.0 : 1.0);
		}
	}
	float dark = DARK * wet / 6.0;
	COLOR = vec4(vec3(22.0, 30.0, 34.0) / 255.0 * dark, dark);
}
