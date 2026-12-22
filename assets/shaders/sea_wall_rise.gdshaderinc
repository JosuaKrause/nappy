// Where the risen water's edge stands on the sea wall: which cells of the south water's pattern hold it up, how the wall
// squeezes them, and the swell that lifts and lowers them; and the record of it (`sea_wall_edge.gdshader`) that
// the splash (`sea_wall_now.gdshader`) and the picture (`sea_wall_water.gdshader`) read.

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
// The record of the edge holds a texel for every `column` pixels along the wall and `moments` rows, which are the last
// ticks of a clock that ticks every `step_back` seconds, the newest first. The ticks are the water's own and
// not counted back from now, so that what is read off them, such as when a splash began, is the same on every
// frame, and the record is drawn again only when one passes. Which tick is the newest, `tick`, is `SeaWallWater`'s to
// say: worked out here from `elapsed`, whose rounding is coarser, it would now and then be another than the record's.
uniform float column;
uniform float step_back;
uniform int tick;
uniform int moments;

bool is_water(Cell cell) {
	return cell.centroid.y * cell_size > foot - rise;
}

// How much of its full height the water stands at, at `x` and `seconds` into the clock.
float swell(float x, float seconds) {
	vec2 wave = 0.5 + 0.5 * sin(TAU * (x / swell_length + vec2(-1.0, 1.0) * seconds / swell_period));
	return mix(swell_low, 1.0, mix(wave.y, wave.x, swell_share));
}

// How high on the wall the pattern's `up` pixels over the waterline stand, where the swell is `lift`.
float up_the_wall(float up, float lift) {
	float height = up / squeeze;
	return lift * height / sqrt(1.0 + height * height / (ceiling * ceiling));
}

// A height on the wall in the two channels of eight bits a record keeps it in, as a share of `most`, and back.
vec4 packed(float height, float most) {
	float steps = clamp(height / most, 0.0, 1.0) * 255.0;
	return vec4(floor(steps) / 255.0, fract(steps), 0.0, 1.0);
}

float unpacked(vec4 kept, float most) {
	return (kept.r * 255.0 + kept.g) / 255.0 * most;
}

// How high a record says the water stood in one of its texels, `moment` rows back.
float kept_at(sampler2D record, int texel, int moment, float most) {
	int across = textureSize(record, 0).x;
	return unpacked(texelFetch(record, ivec2((texel + across) % across, moment), 0), most);
}

// How high it stood over the place `x`, between the two texels beside it.
float height_at(sampler2D record, float x, int moment, float most) {
	float texel = x / column - 0.5;
	int west = int(floor(texel));
	return mix(kept_at(record, west, moment, most), kept_at(record, west + 1, moment, most), fract(texel));
}

// When row `moment` of the record is, in seconds on the water's clock.
float tick_at(int moment) {
	return float(tick - moment) * step_back;
}

// The most a record says of how far under the edge the next outline lies, in pixels of the wall.
const float DEEPEST = 8.0;

// How far under the edge the next outline lies, in one texel of the record.
float under_at(sampler2D record, int texel, int moment) {
	int across = textureSize(record, 0).x;
	return texelFetch(record, ivec2((texel + across) % across, moment), 0).b * DEEPEST;
}
