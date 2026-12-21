shader_type canvas_item;
render_mode blend_disabled;
// The south water's pattern gone on up the sea wall's face, drawn into `SeaWallWater`'s picture: the same
// cells the water below draws (`south_water_cells.gdshaderinc`), worked out for the rows above the waterline as
// if the water went on north, and squeezed into the wall's foot, since the wall stands upright. The water
// is the cells whose centroids stand in it or little above the waterline; everything past their own
// upper outlines is stone, and clear here. So the top edge is outlines of the pattern and nothing else.

#include "res://assets/shaders/sea_wall_rise.gdshaderinc"

uniform vec4 base_color : source_color;
uniform vec4 line_color : source_color;
// The row of this picture the waterline lies at.
uniform float foot_row;
// The edge now and at earlier moments (`sea_wall_edge.gdshader`), a texel a column and a row a moment.
uniform sampler2D edge_record : filter_nearest, repeat_enable;
uniform float step_back;
uniform int moments;
// Set by hand: how thick the foam gets on the highest and fastest peak, in pixels of the wall, how many seconds
// it takes to thin away, how many the stone stays wet, and how dark wet stone is.
uniform float foam_thickness;
uniform float foam_seconds;
uniform float wet_seconds;
uniform float wet_darkness;

// The room a cell has round its centroid, in cells, when it is gone and when it is whole again.
const float CLOSED_AT = 0.03;
const float OPEN_AT = 0.2;
// The climb of a peak, in pixels of the wall, that makes the foam as thick as it gets when the peak tops the wall.
const float FULL_CLIMB = 0.6;

// A cell as one pixel sees it: how far it is, how that grows as the pixel moves, and its lattice square.
struct Seen {
	float reach;
	vec2 slope;
	vec2 square;
};

varying vec2 picture;

void vertex() {
	picture = VERTEX;
}

// How high the edge stood over the column `x`, `moment` rows back, in pixels of the wall.
float edge_at(float x, int moment) {
	ivec2 size = textureSize(edge_record, 0);
	vec4 kept = texelFetch(edge_record, ivec2(int(mod(floor(x), float(size.x))), moment), 0);
	return (kept.r * 255.0 + kept.g) / 255.0 * ceiling;
}

// The highest the edge stood near the column `x`, `moment` rows back: a peak that slides stays in reach.
float peak_near(float x, int moment) {
	float highest = 0.0;
	for (int i = -3; i <= 3; i++) {
		highest = max(highest, edge_at(x + float(i) * 6.0, moment));
	}
	return highest;
}

// How far a pixel is inside the outline between the cell `own` and the cell `other`, in pixels of the wall (less
// than nothing past it), and in `yz` the way that grows. Where the outline lies up the pattern says how much of
// it a pixel of the wall holds on the way there.
vec3 to_outline(Seen own, Seen other, float height, float up, float lift) {
	float gap = (other.reach - own.reach) * cell_size;
	vec2 slope = other.slope - own.slope;
	float lean = abs(slope.y) < 1e-3 ? 1e-3 : slope.y;
	float there = clamp(up + gap / lean, -16.0, 96.0);
	float travelled = up_the_wall(there, lift) - height;
	float held = abs(travelled) < 0.05 ? squeeze / lift * pow(1.0 + up * up / (squeeze * squeeze * ceiling * ceiling), 1.5)
			: (there - up) / travelled;
	vec2 grows = slope * vec2(1.0, held);
	float steep = max(length(grows), 1e-4);
	return vec3(gap / steep, grows / steep);
}

// How white an outline makes a pixel `away` from its middle.
float outline_at(float away) {
	return 1.0 - smoothstep(line_width * 0.5 - 0.5, line_width * 0.5 + 0.5, away);
}

// How much of the cell in `square` is closed, from 0 to 1. A neighbour that breathes in far enough takes the whole
// of a cell at once, down to its centroid, so a cell fades as the nearest neighbour nears that.
float closed(vec2 square) {
	Cell own = cell_in(square, elapsed);
	float room = 1e3;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			if (x != 0 || y != 0) {
				vec2 unused;
				room = min(room, reach_from(own.centroid, cell_in(square + vec2(float(x), float(y)), elapsed), unused));
			}
		}
	}
	return 1.0 - smoothstep(CLOSED_AT, OPEN_AT, room + own.intensity);
}

// Keeps `first`, `second` and `third` the three nearest cells seen so far, nearest first.
void keep_nearest(Seen seen, inout Seen first, inout Seen second, inout Seen third) {
	if (seen.reach < first.reach) {
		third = second;
		second = first;
		first = seen;
	} else if (seen.reach < second.reach) {
		third = second;
		second = seen;
	} else if (seen.reach < third.reach) {
		third = seen;
	}
}

void fragment() {
	float height = foot_row - picture.y;
	float lift = swell(picture.x, elapsed);
	float up = height > 0.0 ? up_the_pattern(height, lift) : height * squeeze / lift;
	vec2 at = vec2(picture.x, foot - up) / cell_size;
	vec2 square = floor(at);
	// The nearest cells of the water. A pixel near the edge may have cells of stone all round it, so the search
	// goes one row farther down than up.
	Seen none = Seen(1e2, vec2(0.0), vec2(0.0));
	Seen water[3] = { none, none, none };
	for (int y = -1; y <= 2; y++) {
		for (int x = -1; x <= 1; x++) {
			Seen seen;
			seen.square = square + vec2(float(x), float(y));
			Cell cell = cell_in(seen.square, elapsed);
			seen.reach = reach_from(at, cell, seen.slope);
			if (is_water(cell)) {
				keep_nearest(seen, water[0], water[1], water[2]);
			}
		}
	}
	// How far inside the water's edge the pixel is, straight across the edge, less than nothing past it.
	float now = edge_at(picture.x, 0);
	float lean = (edge_at(picture.x + 1.0, 0) - edge_at(picture.x - 1.0, 0)) * 0.5;
	float inside = (now - height) / sqrt(1.0 + lean * lean);
	float gone = closed(water[0].square);
	float white = 0.0;
	for (int i = 1; i < 3; i++) {
		vec3 between = to_outline(water[0], water[i], height, up, lift);
		// Where the swell is low the cells lie flat, and the outlines that lie flat with them fade.
		float flat_there = abs(between.z) * (1.0 - smoothstep(0.35, 0.7, lift));
		white = max(white, outline_at(between.x) * (1.0 - max(gone, closed(water[i].square))) * (1.0 - flat_there));
	}

	// The foam: as thick as the peak here has lately climbed, and none away from a peak. A climb counts less
	// the longer ago it began, so the foam thins once the peak has topped, and is gone when it falls.
	float peak = peak_near(picture.x, 0);
	float climbed = 0.0;
	float dark = 0.0;
	for (int i = 1; i < moments; i++) {
		float ago = float(i) * step_back;
		climbed = max(climbed, (peak - peak_near(picture.x, i)) * max(1.0 - ago / foam_seconds, 0.0));
		// The stone the water stood over then is wet still, and dries.
		dark = max(dark, clamp(edge_at(picture.x, i) - height + 0.5, 0.0, 1.0) * max(1.0 - ago / wet_seconds, 0.0));
	}
	float beside = 0.25 * (edge_at(picture.x - 20.0, 0) + edge_at(picture.x + 20.0, 0)
			+ edge_at(picture.x - 36.0, 0) + edge_at(picture.x + 36.0, 0));
	float at_peak = smoothstep(-0.4, 1.2, now - beside);
	float foam = foam_thickness * at_peak * clamp(climbed * peak / (ceiling * FULL_CLIMB), 0.0, 1.0);

	float half_width = line_width * 0.5;
	white = max(white, 1.0 - smoothstep(half_width + foam - 0.5, half_width + foam + 0.5, inside));
	float covered = smoothstep(-half_width - 0.5, -half_width + 0.5, inside);
	dark *= wet_darkness * (1.0 - covered);
	float shown = covered + dark;
	vec3 color = mix(base_color.rgb, line_color.rgb, white * line_color.a);
	COLOR = vec4(color * covered / max(shown, 1e-4), shown);
}
