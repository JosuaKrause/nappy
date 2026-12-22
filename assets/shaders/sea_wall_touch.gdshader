shader_type canvas_item;
render_mode blend_disabled;
// Which white lines of the south water touch the risen water's edge from below, read from the water's own drawn pixels
// *(2026-12-22: "the moment a white line hits the wall I get the splash", "with a three or so pixel window -- if all three
// would be white the splash starts")*. The edge itself is on the wall's picture alone, so any white there is a line's.
//
// It draws two records, a texel for every pixel along the wall. Neither is ever cleared, so a texel that is left alone
// keeps what it has:
// - without `coming`, when no line lay at the edge last, and how far a splash stood there then. It is left alone while a line
//   lies there, and so says when that line came;
// - with it, that moment for the last line that came, which is the start of its splash, and how far an earlier one still
//   stood, from which the new one goes on. So a line that lies at the edge for many frames starts one splash.
// The two are one shader because the boot waits for each one there is.

#include "res://assets/shaders/sea_wall_rise.gdshaderinc"
#include "res://assets/shaders/sea_wall_moment.gdshaderinc"

// The water's tile, a texel a world pixel, and its two colors.
uniform sampler2D water : filter_linear, repeat_enable;
uniform vec4 base_color : source_color;
uniform vec4 line_color : source_color;
// The edge now, with how far its splash has come (`sea_wall_now.gdshader`).
uniform sampler2D now_record : filter_nearest, repeat_enable;

// How white the least white of three neighboring pixels is, from 0 to 1, that lie side by side under the edge over the
// place `x`, as close as a line can be before the two run into one. An upright line is not three wide.
float line_under_edge(float x) {
	float side = float(textureSize(water, 0).x);
	float row = foot - height_at(now_record, x, ceiling) + line_width;
	float least = 1.0;
	for (int i = -1; i <= 1; i++) {
		float red = texture(water, vec2(x + float(i), row) / side).r;
		least = min(least, (red - base_color.r) / ((line_color.r - base_color.r) * line_color.a));
	}
	return least;
}

uniform bool coming;
// The first of the two records, which the second is handed and the first is not.
uniform sampler2D clear_record : filter_nearest, hint_default_transparent;

// How white the three pixels are when a line has come, and when it is gone: one that flickers between the two is one line.
const float COME = 0.6;
const float GONE = 0.5;

void fragment() {
	float x = UV.x * float(textureSize(water, 0).x);
	float white = line_under_edge(x);
	vec4 kept = texture(clear_record, UV);
	if (!coming) {
		kept = kept_moment(elapsed, texelFetch(now_record, ivec2(int(x / column), 0), 0).b);
	}
	// Of a line that was there from the first, nothing says when it came.
	if (coming ? white < COME || kept.a == 0.0 : white >= GONE) {
		discard;
	}
	COLOR = kept;
}
