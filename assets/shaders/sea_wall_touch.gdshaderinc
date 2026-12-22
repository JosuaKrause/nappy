// Whether a white line of the south water touches the risen water's edge from below, read from the water's own drawn pixels
// *(2026-12-21: "the moment a white line hits the wall I get the splash", "with a three or so pixel window -- if all three
// would be white the splash starts")*. The water has no other line there: its edge is drawn on the wall's picture alone.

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
