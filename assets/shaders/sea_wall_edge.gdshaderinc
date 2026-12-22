// Where the risen water's edge stands at one place and moment, worked out from the south water's pattern
// (`sea_wall_rise.gdshaderinc`), and where the outline coming up to it is.

#include "res://assets/shaders/sea_wall_rise.gdshaderinc"

// The farthest up the pattern an edge is looked for, in its pixels, in steps no wider than the thinnest cell.
const float HIGHEST = 48.0;
const int STEPS = 8;
const int HALVINGS = 4;
// In how many steps the next outline under the edge is looked for.
const int UNDER_STEPS = 4;

// How much nearer the water is than the stone, in cells, `up` the pattern over the column `x`.
float nearer_water(float x, float up, float seconds) {
	vec2 at = vec2(x, foot - up) / cell_size;
	vec2 square = floor(at);
	float water = 1e2;
	float stone = 1e2;
	for (int row = -1; row <= 2; row++) {
		for (int along = -1; along <= 1; along++) {
			vec2 here = square + vec2(float(along), float(row));
			Cell cell = cell_in(here, seconds);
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

// The lattice square of the cell `up` pixels over the waterline at the column `x`, in the water that comes in.
vec2 cell_over(float x, float up, float seconds) {
	vec2 at = slid(vec2(x, foot - up) / cell_size, seconds);
	vec2 square = floor(at);
	vec2 own = square;
	float least = 1e2;
	for (int row = -1; row <= 1; row++) {
		for (int along = -1; along <= 1; along++) {
			vec2 here = square + vec2(float(along), float(row));
			vec2 unused;
			float reach = reach_from(at, cell_in(here, seconds), unused);
			if (reach < least) {
				least = reach;
				own = here;
			}
		}
	}
	return own;
}

// How high the edge stands on the wall over the place `x` at `seconds`. One loop steps down the pattern to the first
// place that is water and then halves the step it lies in: the driver writes the cells' whole walk out again at every
// place in the source that asks for it, so two loops take it longer to compile.
float height_over(float x, float seconds) {
	float above = HIGHEST;
	float below = 0.0;
	float past = 0.0;
	float within = 0.0;
	int halvings = HALVINGS;
	for (int i = STEPS; i >= -HALVINGS; i--) {
		bool halving = within > 0.0;
		if (halving ? halvings-- == 0 : i < 0) {
			break;
		}
		float up = halving ? (above + below) * 0.5 : HIGHEST * float(i) / float(STEPS);
		float nearer = nearer_water(x, up, seconds);
		if (nearer > 0.0) {
			below = up;
			within = nearer;
		} else {
			above = up;
			past = nearer;
		}
	}
	// Between the last two places the edge is where the two are equally near, so that it moves evenly.
	float up = within > 0.0 ? mix(below, above, within / max(within - past, 1e-5)) : 0.0;
	return up_the_wall(up, swell(x, seconds));
}

// The edge over the column `x` at `seconds` as a record keeps it: its height, and how far under it the next outline is.
vec4 edge_over(float x, float seconds) {
	float height = height_over(x, seconds);
	// Down from there, the next outline of the cells that come in, which the wall does not squeeze: the cell at the edge
	// itself first, then steps down to another one, then halves of that step, in one loop as in `height_over()`.
	vec2 top = vec2(0.0);
	float inside = 0.0;
	float outside = 0.0;
	int halvings = HALVINGS;
	for (int i = 0; i <= UNDER_STEPS + HALVINGS; i++) {
		bool halving = outside > 0.0;
		if (halving ? halvings-- == 0 : i > UNDER_STEPS) {
			break;
		}
		float tried = halving ? (inside + outside) * 0.5 : DEEPEST * float(i) / float(UNDER_STEPS);
		vec2 own = cell_over(x, height - tried, seconds);
		if (i == 0) {
			top = own;
		} else if (own == top) {
			inside = tried;
		} else {
			outside = tried;
		}
	}
	float deep = outside > 0.0 ? (inside + outside) * 0.5 : DEEPEST;
	vec4 kept = packed(height, ceiling);
	kept.b = clamp(deep / DEEPEST, 0.0, 1.0);
	return kept;
}
