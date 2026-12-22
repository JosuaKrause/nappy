shader_type canvas_item;
render_mode blend_disabled;
// The wall's present moment, in one row: how high the risen water's edge stands now (red and green, as a record keeps it)
// and how far a splash over it has come, from 0 to 1 (blue). A splash
// is an outline between two cells that has come up to the edge lying along it: it begins there and then, on the
// stretch that has come, and stands for `splash_seconds`. An upright outline meets the edge at a
// point and makes none. When one came is read off the record of the edge (`sea_wall_edge.gdshader`).

#include "res://assets/shaders/sea_wall_edge.gdshaderinc"

uniform sampler2D edge_record : filter_nearest, repeat_enable;
uniform float splash_seconds;

// How far under the edge an outline is seen to come, in pixels of the wall.
const float COMING = 3.0;
// Where a cell leans out over a hollow the edge falls straight down, and that fall moves sideways as the cell breathes.
// A fall of more than `FALL` pixels of the wall inside one column is told from the edge at the column's two ends, and
// the column then stands at the mean of `ACROSS` places in it: at its middle alone it would jump the whole fall at once.
const float FALL = 1.0;
const int ACROSS = 8;
// The share of its life in which a splash rises.
const float RISING = 0.35;

varying vec2 picture;

void vertex() {
	picture = VERTEX;
}

// How far up a splash stands at `share` of its life: quickly up at first and slower toward its top, then back down
// over a longer time.
float standing(float share) {
	if (share <= 0.0 || share >= 1.0) {
		return 0.0;
	}
	float left = 1.0 - min(share / RISING, 1.0);
	return share < RISING ? 1.0 - left * left : 1.0 - smoothstep(RISING, 1.0, share);
}

// How steep the outline under the edge lies against it, `moment` rows back: on the side where it is still to come.
float lean_at(int texel, int moment) {
	float here = under_at(edge_record, texel, moment);
	return min(abs(under_at(edge_record, texel + 2, moment) - here), abs(under_at(edge_record, texel - 2, moment) - here))
			/ (2.0 * column);
}

float splashing(int texel) {
	float most = 0.0;
	for (int i = 0; i < moments - 2; i++) {
		float now = under_at(edge_record, texel, i);
		float before = under_at(edge_record, texel, i + 1);
		float earlier = under_at(edge_record, texel, i + 2);
		// It was near and coming nearer, and at the next tick what lies under the edge is the next one: it has come.
		if (before > COMING || now < before + 1.5 || earlier <= before) {
			continue;
		}
		// The tick after it came is the first that knows, so every splash waits one tick from its line's coming.
		float came = tick_at(i + 1) + clamp(before / (earlier - before), 0.0, 1.0) * step_back;
		most = max(most, standing((elapsed - came - step_back) / splash_seconds) * (1.0 - smoothstep(0.35, 0.8, lean_at(texel, i + 1))));
	}
	return most;
}

// How high the edge stands now over the column whose middle is `x`.
float height_in(float x) {
	float middle = height_over(x, elapsed);
	float west = height_over(x - column * 0.45, elapsed);
	float east = height_over(x + column * 0.45, elapsed);
	if (max(middle, max(west, east)) - min(middle, min(west, east)) < FALL) {
		return middle;
	}
	float all = 0.0;
	for (int i = 0; i < ACROSS; i++) {
		all += height_over(x + column * ((float(i) + 0.5) / float(ACROSS) - 0.5), elapsed);
	}
	return all / float(ACROSS);
}

void fragment() {
	int texel = int(floor(picture.x));
	float all = 0.0;
	for (int i = -4; i <= 4; i++) {
		all += splashing(texel + i) * (5.0 - abs(float(i)));
	}
	COLOR = packed(height_in(picture.x * column), ceiling);
	COLOR.b = all / 25.0;
}
