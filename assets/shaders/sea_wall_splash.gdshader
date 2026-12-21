shader_type canvas_item;
// The water's white splashed a little way up the sea wall's face. A strip over the wall's last
// `reach` pixels reads, for each column, the south water's own pixel on the first row of water
// below the wall's foot, from the same tile in the same world coordinates, and draws white up
// the wall as high as that pixel is white: full white reaches `reach` pixels, a dimmer value
// proportionally less. Only the strip's few rows run this shader; the water below it is still the
// tile's one draw.

// `SouthWaterTile`'s texture: the tile's lines drawn a texel a world pixel.
uniform sampler2D lines : filter_linear, repeat_enable;
// Every value below is set by `SeaWallSplash` from the water's and the ground's own constants.
// The tile's side in texels, and where the wall's row starts and how tall it is, in world pixels.
uniform float tile_side;
uniform float row_top;
uniform float row_height;
// The wall's face to splash, in world pixels above its foot, at full white.
uniform float reach;
// The red of the water's base and of its fullest line, which a texel's whiteness is read between.
uniform float base_red;
uniform float line_red;
// The splash's colour: the water's line colour.
uniform vec4 splash_color : source_color;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	// The wall's foot is the bottom of the row this pixel is in; the water's first row
	// starts there, and its centre is half a pixel on.
	float foot = (floor((world.y - row_top) / row_height) + 1.0) * row_height + row_top;
	float red = texture(lines, vec2(world.x, foot + 0.5) / tile_side).r;
	float whiteness = clamp((red - base_red) / max(line_red - base_red, 1e-4), 0.0, 1.0);
	// Pixels above the foot, at this pixel's centre; the splash covers a pixel by how much of it
	// lies below the height this column reaches.
	float height = foot - world.y;
	float coverage = clamp(whiteness * reach - height + 0.5, 0.0, 1.0);
	COLOR = vec4(splash_color.rgb, splash_color.a * coverage);
}
