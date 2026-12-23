shader_type canvas_item;
render_mode blend_disabled;
// The wall's present moment, in one row: how high the risen water's edge stands now (red and green, as a record keeps
// it), worked out from the south water's pattern (`sea_wall_rise.gdshaderinc`), and how far a splash over it has come,
// from 0 to 1 of the tallest that could stand there (blue). A splash starts the moment a white line touches the edge
// (`sea_wall_touch.gdshader`), and the splashes come in surges with the water's slide: one started in the push stands
// tall and long, one started in the ease stays low and is soon gone.

#include "res://assets/shaders/sea_wall_rise.gdshaderinc"
#include "res://assets/shaders/sea_wall_moment.gdshaderinc"

// When a line last came to touch the edge, a texel for every pixel along the wall.
uniform sampler2D touch_record : filter_nearest, repeat_enable;
// How long a splash stands where the water slides evenly, and, as shares, what the surge makes of it: how long one
// stands that started at the slowest of the slide and at the fastest, and how tall one of the slowest is, beside one of
// the fastest, which is whole.
uniform float splash_seconds;
uniform float ease_stay;
uniform float push_stay;
uniform float ease_size;

// The farthest up the pattern an edge is looked for, in its pixels, in steps no wider than the thinnest cell.
const float HIGHEST = 48.0;
const int STEPS = 8;
const int HALVINGS = 4;
// Where a cell leans out over a hollow the edge falls straight down, and that fall moves sideways as the cell breathes.
// A fall of more than `FALL` pixels of the wall inside one column is told from the edge at the column's two ends, and
// the column then stands at the mean of `ACROSS` places in it: at its middle alone it would jump the whole fall at once.
const float FALL = 1.0;
const int ACROSS = 8;
// The share of its life in which a splash rises.
const float RISING = 0.35;
// How many pixels to either side of the place a line touched its splash leans down to nothing.
const int SHOULDER = 6;

varying vec2 picture;

void vertex() {
	picture = VERTEX;
}

// How far up a splash stands at `share` of its life, `from` where it began, on the way to `top`: quickly up at first and
// slower toward its top, then back down over a longer time.
float standing(float share, float from, float top) {
	float left = 1.0 - min(share / RISING, 1.0);
	return share < RISING ? top - (top - from) * left * left : top * (1.0 - smoothstep(RISING, 1.0, share));
}

// How far the splash around the pixel `along` the wall, where the edge stands at `height`, has come: the highest of those
// that began near it, each lower the farther it began.
float splashing(int along, float height) {
	int across = textureSize(touch_record, 0).x;
	// However small the ease makes a splash, it stands as high as one at the waterline, so every touch is seen.
	float least = splash_least / splash_over(height);
	float surging = min(surge, 1.0);
	float most = 0.0;
	for (int i = 1 - SHOULDER; i < SHOULDER; i++) {
		vec4 kept = texelFetch(touch_record, ivec2((along + i + across) % across, 0), 0);
		// The push as it was when the line touched, so a splash keeps its size and stay while the water goes on.
		float push = pushing(moment_kept(kept));
		float stay = splash_seconds * mix(1.0, mix(ease_stay, push_stay, push), surging);
		float share = (elapsed - moment_kept(kept)) / stay;
		if (kept.a > 0.0 && share < 1.0) {
			float off = float(i) / float(SHOULDER);
			float size = max(mix(1.0, mix(ease_size, 1.0, push), surging), least);
			most = max(most, standing(max(share, 0.0), share_kept(kept), size) * (1.0 - off * off));
		}
	}
	return most;
}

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
		if (halving) {
			if (halvings == 0) {
				break;
			}
			halvings -= 1;
		} else if (i < 0) {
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

// How high the edge stands now over the column whose middle is `x`: at its middle, or the mean across it where a fall
// lies between its two ends. One loop asks at the middle (-3), at either end (-2 and -1) and then across, because the
// driver writes the whole of `height_over()` out again at every place in the source that calls it, and the boot waits
// while it compiles that.
float height_in(float x) {
	float middle = 0.0;
	float lowest = 0.0;
	float highest = 0.0;
	float all = 0.0;
	for (int i = -3; i < ACROSS; i++) {
		if (i == 0 && highest - lowest < FALL) {
			return middle;
		}
		float share = (float(i) + 0.5) / float(ACROSS) - 0.5;
		if (i < 0) {
			share = i == -3 ? 0.0 : (i == -2 ? -0.45 : 0.45);
		}
		float height = height_over(x + column * share, elapsed);
		if (i == -3) {
			middle = height;
			lowest = height;
			highest = height;
		} else if (i < 0) {
			lowest = min(lowest, height);
			highest = max(highest, height);
		} else {
			all += height;
		}
	}
	return all / float(ACROSS);
}

void fragment() {
	float x = picture.x * column;
	float height = height_in(x);
	COLOR = packed(height, ceiling);
	COLOR.b = splashing(int(x), height);
}
