shader_type canvas_item;
render_mode blend_disabled;
// When water or splash was last drawn on each px of the wall: written wherever the picture has any, and kept
// everywhere else, since this picture is never cleared. A column that was not drawn a moment ago, since she comes to it only now, is
// stone the waves have wetted all the while: it is written as wet as it mostly is, up to a ragged line, and drier the further up.
#include "sea_wall_moment.gdshaderinc"
#include "harbor_waves.gdshaderinc"

uniform sampler2D picture : filter_nearest, repeat_enable;
uniform sampler2D noise : filter_nearest, repeat_enable;
uniform float around;
uniform float elapsed;
// The columns drawn a moment ago.
uniform float known_from;
uniform float known_wide;

void fragment() {
	ivec2 at = ivec2(FRAGCOORD.xy);
	float ago = 0.0;
	if (texelFetch(picture, at, 0).a < 0.4) {
		float up = UP - float(at.y);
		float line = 6.0 + 10.0 * (texture(noise, vec2(float(at.x) / 256.0, 0.3)).r - 0.5);
		if (mod(FRAGCOORD.x - known_from, around) < known_wide || up > line) {
			discard;
		}
		ago = 4.0 + 8.0 * up / line;
	}
	COLOR = kept_moment(max(elapsed - ago, 0.0));
}
