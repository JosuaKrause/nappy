shader_type canvas_item;
render_mode blend_disabled;
// How high the risen water's edge stands over each column of the wall, now and at earlier moments, drawn into
// `SeaWallWater`'s record: the first row is now, and each row after it `step_back` seconds earlier. Every row is
// worked out afresh from the water's clock, so nothing is kept from one frame to the next. The height over
// `ceiling` is in red, with the fraction eight bits cannot hold in green.

#include "res://assets/shaders/sea_wall_rise.gdshaderinc"

uniform float step_back;

// The farthest up the pattern an edge is looked for, in its pixels, in steps no wider than the thinnest cell.
const float HIGHEST = 48.0;
const int STEPS = 8;
const int HALVINGS = 4;

varying vec2 picture;

void vertex() {
	picture = VERTEX;
}

// How much nearer the water is than the stone, in cells, `up` the pattern over the column `x`.
float nearer_water(float x, float up, float seconds) {
	vec2 at = vec2(x, foot - up) / cell_size;
	vec2 square = floor(at);
	float water = 1e2;
	float stone = 1e2;
	for (int row = -1; row <= 2; row++) {
		for (int column = -1; column <= 1; column++) {
			Cell cell = cell_in(square + vec2(float(column), float(row)), seconds);
			vec2 unused;
			float reach = reach_from(at, cell, unused);
			if (is_water(cell)) {
				water = min(water, reach);
			} else {
				stone = min(stone, reach);
			}
		}
	}
	return stone - water;
}

void fragment() {
	float seconds = elapsed - floor(picture.y) * step_back;
	float above = HIGHEST;
	float below = 0.0;
	for (int i = STEPS - 1; i >= 0; i--) {
		float up = HIGHEST * float(i) / float(STEPS);
		if (nearer_water(picture.x, up, seconds) > 0.0) {
			below = up;
			break;
		}
		above = up;
	}
	if (above > 0.0) {
		for (int i = 0; i < HALVINGS; i++) {
			float middle = (above + below) * 0.5;
			if (nearer_water(picture.x, middle, seconds) > 0.0) {
				below = middle;
			} else {
				above = middle;
			}
		}
	}
	float height = up_the_wall((above + below) * 0.5, swell(picture.x, seconds)) / ceiling * 255.0;
	COLOR = vec4(floor(height) / 255.0, fract(height), 0.0, 1.0);
}
