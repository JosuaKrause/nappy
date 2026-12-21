// How the south water's pattern lies on the sea wall: which cells of it are water, how the wall squeezes it, and
// the swell that lifts and lowers it. Shared by the picture of the risen water (`sea_wall_water.gdshader`) and
// the record of its edge (`sea_wall_edge.gdshader`), so the two are of one water.

#include "res://assets/shaders/south_water_cells.gdshaderinc"

// Where the waterline is in the pattern, in its pixels.
uniform float foot;
// How far above the waterline a centroid may sit and its cell still be water, in pixels of the pattern.
uniform float rise;
// How many of the pattern's pixels one pixel of the wall holds at the waterline, at the top of the swell. Higher up
// it holds more, so that no edge passes `ceiling`, in pixels above the waterline.
uniform float squeeze;
uniform float ceiling;
// Two long waves run along the wall against each other: how far apart their crests are, in pixels, and
// how many seconds pass between them at one place. The picture repeats, so its width holds a whole number of each.
uniform vec2 swell_length;
uniform vec2 swell_period;
// The first wave's share of the swell, and how much of the full height is left in its troughs.
uniform float swell_share;
uniform float swell_low;
// The record of the edge holds a texel for every `column` pixels along the wall and a row for every `step_back`
// seconds back from now.
uniform float column;
uniform float step_back;

bool is_water(Cell cell) {
	return cell.centroid.y * cell_size > foot - rise;
}

// How much of its full height the water stands at, at `x` and `seconds` into the clock.
float swell(float x, float seconds) {
	vec2 wave = 0.5 + 0.5 * sin(TAU * (x / swell_length + vec2(-1.0, 1.0) * seconds / swell_period));
	return mix(swell_low, 1.0, mix(wave.y, wave.x, swell_share));
}

// Pixels of the pattern above the waterline that `height` pixels of the wall show, where the swell is `lift`.
float up_the_pattern(float height, float lift) {
	float share = min(height / lift / ceiling, 0.985);
	return squeeze * height / lift / sqrt(1.0 - share * share);
}

// The other way: where on the wall the pattern's `up` shows.
float up_the_wall(float up, float lift) {
	float height = up / squeeze;
	return lift * height / sqrt(1.0 + height * height / (ceiling * ceiling));
}
