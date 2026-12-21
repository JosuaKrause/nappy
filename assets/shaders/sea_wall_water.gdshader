shader_type canvas_item;
render_mode blend_disabled;
// The south water's pattern gone on up the sea wall's face, drawn into `SeaWallWater`'s picture: the same
// cells the water below draws (`south_water_cells.gdshaderinc`), worked out for the rows above the waterline as
// if the water went on north, and squeezed into the wall's foot, since the wall stands upright. The water
// is the cells whose centroids stand in it or little above the waterline, up to their own outlines with the
// cells past them, which `sea_wall_edge.gdshader` has worked out; the stone above is clear here. The foam and
// the wet stone are read off that edge as it moves: nothing else says where or when the water strikes.

#include "res://assets/shaders/sea_wall_rise.gdshaderinc"

uniform vec4 base_color : source_color;
uniform vec4 line_color : source_color;
// The row of this picture the waterline lies at.
uniform float foot_row;
// The edge now and at earlier moments (`sea_wall_edge.gdshader`).
uniform sampler2D edge_record : filter_nearest, repeat_enable;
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

// How high the edge stood in one texel of the record, `moment` rows back, in pixels of the wall.
float kept_at(int texel, int moment) {
	int across = textureSize(edge_record, 0).x;
	vec4 kept = texelFetch(edge_record, ivec2((texel + across) % across, moment), 0);
	return (kept.r * 255.0 + kept.g) / 255.0 * ceiling;
}

// How high it stood over the place `x`, between the two texels beside it.
float edge_at(float x, int moment) {
	float texel = x / column - 0.5;
	return mix(kept_at(int(floor(texel)), moment), kept_at(int(floor(texel)) + 1, moment), fract(texel));
}

// The highest the edge stood near the place `x`, `moment` rows back: a peak that slides stays in reach.
float peak_near(float x, int moment) {
	float highest = 0.0;
	for (int i = -3; i <= 3; i++) {
		highest = max(highest, kept_at(int(floor((x + float(i) * 6.0) / column)), moment));
	}
	return highest;
}

// How far a pixel is inside the outline between the cell `own` and the cell `other`, in pixels of the wall, and how
// flat the outline lies there, from 0 for an upright one to 1. Where the outline lies up the pattern says how much
// of it a pixel of the wall holds on the way there.
vec2 to_outline(Seen own, Seen other, float height, float up, float lift) {
	float gap = (other.reach - own.reach) * cell_size;
	vec2 slope = other.slope - own.slope;
	float lean = abs(slope.y) < 1e-3 ? 1e-3 : slope.y;
	float there = clamp(up + gap / lean, -16.0, 96.0);
	float travelled = up_the_wall(there, lift) - height;
	float held = abs(travelled) < 0.05 ? squeeze / lift * pow(1.0 + up * up / (squeeze * squeeze * ceiling * ceiling), 1.5)
			: (there - up) / travelled;
	vec2 grows = slope * vec2(1.0, held);
	float steep = max(length(grows), 1e-4);
	return vec2(gap, abs(grows.y)) / steep;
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

// How white the outlines between the water's own cells make the pixel at `height` over the place `x`.
float cells_at(float x, float height) {
	float lift = swell(x, elapsed);
	float up = height > 0.0 ? up_the_pattern(height, lift) : height * squeeze / lift;
	vec2 at = vec2(x, foot - up) / cell_size;
	vec2 square = floor(at);
	// A pixel near the edge may have cells of stone all round it, so the search goes one row farther down than up.
	Seen none = Seen(1e2, vec2(0.0), vec2(0.0));
	Seen water[3] = { none, none, none };
	for (int row = -1; row <= 2; row++) {
		for (int along = -1; along <= 1; along++) {
			Seen seen;
			seen.square = square + vec2(float(along), float(row));
			Cell cell = cell_in(seen.square, elapsed);
			seen.reach = reach_from(at, cell, seen.slope);
			if (is_water(cell)) {
				keep_nearest(seen, water[0], water[1], water[2]);
			}
		}
	}
	float white = 0.0;
	for (int i = 1; i < 3; i++) {
		vec2 between = to_outline(water[0], water[i], height, up, lift);
		// Where the swell is low the cells lie flat, and the outlines that lie flat with them fade.
		float flat_there = smoothstep(0.7, 1.0, between.y) * (1.0 - smoothstep(0.35, 0.7, lift));
		float shown = outline_at(between.x) * (1.0 - flat_there);
		if (shown > white) {
			white = max(white, shown * (1.0 - max(closed(water[0].square), closed(water[i].square))));
		}
	}
	return white;
}

// How thick the foam is on the edge over the place `x`: as thick as the peak there has lately climbed, and none away
// from a peak. A climb counts less the longer ago it began, so the foam thins once the peak has topped, and
// is gone when it falls. The climb is of the highest place near by, so a peak that slides keeps its foam.
float foam_at(float x) {
	float beside = 0.25 * (edge_at(x - 20.0, 0) + edge_at(x + 20.0, 0) + edge_at(x - 36.0, 0) + edge_at(x + 36.0, 0));
	float at_peak = smoothstep(-0.4, 1.2, edge_at(x, 0) - beside);
	if (at_peak == 0.0) {
		return 0.0;
	}
	float peak = peak_near(x, 0);
	float climbed = 0.0;
	for (int i = 1; i < moments; i++) {
		float counts = max(1.0 - float(i) * step_back / foam_seconds, 0.0);
		if (counts > 0.0) {
			climbed = max(climbed, (peak - peak_near(x, i)) * counts);
		}
	}
	return foam_thickness * at_peak * clamp(climbed * peak / (ceiling * FULL_CLIMB), 0.0, 1.0);
}

// How wet the stone is at `height` over the place `x`: wet where the water has lately stood, and drying since.
float wet_at(float x, float height) {
	float wet = 0.0;
	for (int i = 1; i < moments; i++) {
		float left = max(1.0 - float(i) * step_back / wet_seconds, 0.0);
		wet = max(wet, clamp(edge_at(x, i) - height + 0.5, 0.0, 1.0) * left);
	}
	return wet;
}

void fragment() {
	float height = foot_row - picture.y;
	// How far inside the water's edge the pixel is, straight across the edge, less than nothing past it.
	float lean = (edge_at(picture.x + column, 0) - edge_at(picture.x - column, 0)) / (2.0 * column);
	float inside = (edge_at(picture.x, 0) - height) / sqrt(1.0 + lean * lean);
	float half_width = line_width * 0.5;
	float covered = smoothstep(-half_width - 0.5, -half_width + 0.5, inside);
	float white = 0.0;
	if (covered > 0.0) {
		float foam = foam_at(picture.x);
		white = 1.0 - smoothstep(half_width + foam - 0.5, half_width + foam + 0.5, inside);
		if (white < 1.0) {
			white = max(white, cells_at(picture.x, height));
		}
	}
	float dark = covered < 1.0 ? wet_darkness * wet_at(picture.x, height) * (1.0 - covered) : 0.0;
	float shown = covered + dark;
	vec3 color = mix(base_color.rgb, line_color.rgb, white * line_color.a);
	COLOR = vec4(color * covered / max(shown, 1e-4), shown);
}
