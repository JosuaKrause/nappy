shader_type canvas_item;
// The south water risen up the foot of the sea wall's face: each Voronoi cell of the water that meets
// the wall goes on up it as one region, the water's blue inside the water's white outline, and
// drops back to the foot where the cell's own outlines meet the wall. The regions are read off the
// water's own tile, in the same world coordinates: along the first row of water below the foot,
// the nearest outlines to either side of a column are the edges of the cell the column stands in, so
// a region is always over its cell and swells, sinks and slides as the cell does. Only the strip's
// few rows run this shader; the water below it is still the tile's one draw.

// `SouthWaterTile`'s texture: the tile's lines drawn a texel a world pixel.
uniform sampler2D lines : filter_nearest, repeat_enable;
// Every value below is set by `SeaWallSplash` from the water's and the ground's own constants.
// The tile's side in texels, and where the wall's row starts and how tall it is, in world pixels.
uniform float tile_side;
uniform float row_top;
uniform float row_height;
// The highest a region climbs, in world pixels above the wall's foot, and how wide its cell is
// along the wall when it climbs that high; a narrower cell climbs proportionally less.
uniform float reach;
uniform float full_width;
// The width of a region's outline, in world pixels: the water's own.
uniform float line_width;
// The water's base, and its outline as it is drawn over the base, both opaque.
uniform vec4 base_color : source_color;
uniform vec4 crest_color : source_color;

// How far to either side of a column its cell is measured, in texels. A cell wider than this is
// wider than the width that climbs highest, so its height is right and only its rounding is flatter.
const int SEARCH = 32;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

// How open the texel whose centre is at `x` on the water's first row is, from 0 on an outline to 1
// inside a cell. An outline crosses a row at more than half its white in at least one texel,
// and counts as closed from there on, so none lets the search through.
float open_at(float x, float row) {
	float red = textureLod(lines, vec2(x, row) / tile_side, 0.0).r;
	float whiteness = (red - base_color.r) / (crest_color.r - base_color.r);
	return 1.0 - smoothstep(0.0, 0.6, whiteness);
}

// How far the cell reaches from `x` along the row, in world pixels, looking `way` (-1 west, 1 east).
// What lies past a texel counts by how open that texel is, so an outline that rises into the row
// from below parts a region over the frames it takes to whiten, and never from one to the next.
float reach_of_cell(float x, float row, float way) {
	float texel = floor(x) + 0.5;
	float through = open_at(texel, row);
	float span = through * (0.5 + (texel - x) * way);
	for (int i = 0; i < SEARCH && through > 0.01; i++) {
		texel += way;
		through *= open_at(texel, row);
		span += through;
	}
	return span;
}

void fragment() {
	// The wall's foot is the bottom of the row this pixel is in; the water's first row
	// starts there, and its centre is half a pixel on.
	float foot = (floor((world.y - row_top) / row_height) + 1.0) * row_height + row_top;
	float west = reach_of_cell(world.x, foot + 0.5, -1.0);
	float east = reach_of_cell(world.x, foot + 0.5, 1.0);
	float width = west + east;
	// A region is the upper half of an ellipse over its cell: `climb` high in the middle, steep at the
	// cell's edges, where it meets the outlines that run on into the water. The floor keeps a cell
	// that is only just arriving from dividing by nothing; it is far below a pixel.
	// The edge's soft outer half pixel is kept inside `reach`, where the strip ends.
	float climb = max(reach - 0.5, 0.0) * min(width / full_width, 1.0);
	vec2 radii = max(vec2(width * 0.5, climb), vec2(0.01));
	vec2 at = vec2((west - east) * 0.5, foot - world.y);
	// How far inside the ellipse's edge this pixel is, straight across the edge, to first order.
	float share = length(at / radii);
	float depth = share * (1.0 - share) / max(length(at / (radii * radii)), 1e-4);
	float covered = clamp(depth + 0.5, 0.0, 1.0);
	float inside = clamp(depth - line_width + 0.5, 0.0, 1.0);
	COLOR = vec4(mix(crest_color.rgb, base_color.rgb, inside), covered);
}
