shader_type canvas_item;
render_mode blend_disabled;
// When no white line lay at the risen water's edge last, a texel for every pixel along the wall, and how far a splash stood
// there then. While a line lies there its texel is left alone, since this picture is never cleared, and so says when that line
// came (`sea_wall_touch.gdshader`).

#include "res://assets/shaders/sea_wall_touch.gdshaderinc"

// A line is gone when the pixels are less white than this. It comes at a higher whiteness, so one that
// flickers between the two is one line.
const float GONE = 0.3;

void fragment() {
	float x = UV.x * float(textureSize(water, 0).x);
	if (line_under_edge(x) >= GONE) {
		discard;
	}
	COLOR = kept_moment(elapsed, texelFetch(now_record, ivec2(int(x / column), 0), 0).b);
}
