shader_type canvas_item;
render_mode blend_disabled;
// When water or splash was last drawn on each px of the wall: written wherever the picture drawn before this one has any, and kept
// everywhere else, since this picture is never cleared.
#include "res://assets/shaders/sea_wall_moment.gdshaderinc"

uniform sampler2D picture : filter_nearest, repeat_enable;
uniform float drawn_at;

void fragment() {
	if (drawn_at < 0.0 || texelFetch(picture, ivec2(FRAGCOORD.xy), 0).a < 0.4) {
		discard;
	}
	COLOR = kept_moment(drawn_at, 1.0);
}
