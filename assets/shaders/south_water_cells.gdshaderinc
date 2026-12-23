// The south water's cells: where each centroid sits, how it breathes and how near a point is to it. The one
// statement of the pattern, which the water (`south_water.gdshader`) draws and the edge of the water risen up the sea
// wall (`sea_wall_now.gdshader`) is worked out from, so a change here changes both.
//
// One centroid sits in each square cell of `cell_size` pixels, jittered inside it, so a pixel
// only weighs the few cells around its own and its cost does not grow with the area drawn. A
// jitter of at most 0.8 of a cell and an intensity of at most 0.3 of one keep the true nearest
// and second-nearest centroids inside the nine cells round a pixel's own.

// Pixels between neighbouring centroids, on average. The water is drawn a texel a world pixel.
uniform float cell_size = 24.0;
// How far a centroid may sit from its cell's centre, as a share of the cell.
uniform float jitter = 0.8;
// The largest intensity a centroid swings to either side, in cells: the outline between two
// centroids moves by about half the difference of their intensities.
uniform float amplitude = 0.25;
// The width of an outline, in pixels.
uniform float line_width = 1.25;
// Each centroid oscillates with its own period, drawn between these two, in seconds.
uniform float min_period = 3.0;
uniform float max_period = 7.0;
// 0: the intensity is subtracted from the distance, and the outlines are curves. 1: from the
// squared distance (a power diagram), and the outlines stay straight.
uniform int metric = 0;
// Above 0, the centroids repeat every this many cells in both directions, so a square of that
// many cells is a seamless tile.
uniform int wrap_cells = 0;
// The water's clock, in seconds; the caller advances it, and holds it still to pause.
uniform float elapsed = 0.0;

// How fast the pattern comes in toward the wall, northward, in pixels a second, taken over a whole surge.
uniform float inflow = 0.0;
// The slide pushes in and eases off along a sine: its speed at `seconds` is
// `inflow * (1 - surge * cos(TAU * seconds / surge_period))`. At 0 it is even; at 1 it comes to a stop and pushes at
// twice `inflow`, never back; above 1 it draws back for a moment between two pushes.
uniform float surge = 0.0;
// The seconds from one push to the next.
uniform float surge_period = 5.0;

// How much of its surge has gone by `seconds` into the clock, from 0 to 1. It stays small however long the clock has
// run, so a sine is asked of it: a phone's GPU loses a large angle.
float through_surge(float seconds) {
	return mod(seconds, surge_period) / surge_period;
}

// How hard the water pushes `seconds` into the clock, along the sine of the slide's speed: from 0 where the slide is
// slowest to 1 where it is fastest. What else comes and goes with the push asks this (`sea_wall_now.gdshader`).
float pushing(float seconds) {
	return 0.5 - 0.5 * cos(TAU * through_surge(seconds));
}

// Where in the pattern the place `at` is `seconds` into the clock, in cells: the pattern slides north under it.
vec2 slid(vec2 at, float seconds) {
	// The distance slid is the even one less a sine, the speed's sum over the clock.
	float even = mod(inflow * seconds, cell_size * float(max(wrap_cells, 1)));
	float swayed = surge * inflow * surge_period / TAU * sin(TAU * through_surge(seconds));
	return at + vec2(0.0, (even - swayed) / cell_size);
}

// Four uniform values in [0, 1) from a cell's coordinates, without sin(), whose precision on a
// phone's GPU is too low for a hash (Dave Hoskins, "Hash without Sine").
vec4 hash42(vec2 p) {
	vec4 p4 = fract(p.xyxy * vec4(0.1031, 0.1030, 0.0973, 0.1099));
	p4 += dot(p4, p4.wzxy + 33.33);
	return fract((p4.xxyz + p4.yzzw) * p4.zywx);
}

// The cell of a lattice square: where its centroid sits and its intensity, in cells.
struct Cell {
	vec2 centroid;
	float intensity;
};

// The cell of the lattice square `here` as it is `seconds` into the water's clock.
Cell cell_in(vec2 here, float seconds) {
	vec2 key = here;
	if (wrap_cells > 0) {
		key = mod(here, float(wrap_cells));
	}
	vec4 roll = hash42(key + 0.5);
	float rate = TAU / mix(min_period, max_period, roll.z);
	return Cell(here + 0.5 + (roll.xy - 0.5) * jitter, amplitude * sin(rate * seconds + TAU * roll.w));
}

// How far the point `at` is from a cell, in cells: the point belongs to the cell that is least far. `slope` is how
// the answer grows as the point moves.
float reach_from(vec2 at, Cell cell, out vec2 slope) {
	vec2 away = at - cell.centroid;
	if (metric == 0) {
		float span = length(away);
		slope = away / max(span, 1e-4);
		return span - cell.intensity;
	}
	slope = 2.0 * away;
	return dot(away, away) - cell.intensity;
}
