shader_type canvas_item;
render_mode blend_disabled;
// When a white line last came to touch the risen water's edge, a texel for every pixel along the wall: the start of the
// splash there, and how far an earlier one still stood, from which the new one goes on. Both are the last moment's without a
// line (`sea_wall_clear.gdshader`), so a line that lies at the edge for many frames starts one splash.

#include "res://assets/shaders/sea_wall_touch.gdshaderinc"

uniform sampler2D clear_record : filter_nearest;

// How white the three pixels are when a line has come.
const float COME = 0.6;

void fragment() {
	float x = UV.x * float(textureSize(water, 0).x);
	vec4 before = texture(clear_record, UV);
	// Of a line that was there from the first, nothing says when it came.
	if (before.a == 0.0 || line_under_edge(x) < COME) {
		discard;
	}
	COLOR = before;
}
