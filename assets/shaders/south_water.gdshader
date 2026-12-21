shader_type canvas_item;
// The south water (amber-puffin): a blue base crossed by the white outlines of the Voronoi
// regions of randomly placed centroids, each centroid's intensity oscillating so the outlines
// drift "in a way water looks" (mossy-ferret #708). `SouthWaterTile` draws it into one square
// tile, which every south-water surface repeats; no other water draws it. The cells themselves are
// `south_water_cells.gdshaderinc`'s.

#include "res://assets/shaders/south_water_cells.gdshaderinc"

// The water's blue under the outlines and the outlines' colour, with their opacity in the alpha:
// `SouthWaterTile` sets both from `BASE_COLOR` and `LINE_COLOR`, which own them.
uniform vec4 base_color : source_color;
uniform vec4 line_color : source_color;

varying vec2 world;
// The draw's own colour, which the drawing is multiplied by: white for the tile, transparent for
// the boot's warmup draw, which compiles the shader without showing anything.
varying vec4 tint;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	tint = COLOR;
}

void fragment() {
	vec2 at = slid(world / cell_size, elapsed);
	vec2 cell = floor(at);
	float nearest = 1e9;
	float second = 1e9;
	vec2 nearest_slope = vec2(0.0);
	vec2 second_slope = vec2(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 slope;
			float reach = reach_from(at, cell_in(cell + vec2(float(x), float(y)), elapsed), slope);
			if (reach < nearest) {
				second = nearest;
				second_slope = nearest_slope;
				nearest = reach;
				nearest_slope = slope;
			} else if (reach < second) {
				second = reach;
				second_slope = slope;
			}
		}
	}
	// The outline is where the two smallest reaches are equal; their difference over the length
	// of its gradient is the distance to it, to first order, in cells.
	float gap = (second - nearest) / max(length(second_slope - nearest_slope), 1e-4) * cell_size;
	// One drawn pixel, in the drawing's own pixels, for an edge that is smooth at any scale.
	float pixel = max(length(fwidth(world)) * 0.7071, 1e-4);
	float half_width = line_width * 0.5;
	float coverage = 1.0 - smoothstep(half_width - pixel * 0.5, half_width + pixel * 0.5, gap);
	COLOR = vec4(mix(base_color.rgb, line_color.rgb, coverage * line_color.a), 1.0) * tint;
}
