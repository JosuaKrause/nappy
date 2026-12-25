shader_type canvas_item;
// Draws a picture whose page holds one number a pixel in place of a color, with the color of that number: how a long
// loop of large pictures stays small in memory, a quarter of what it is with its colors (`AtlasLibrary.material_of()`,
// `docs/VISUALS.md`, "Colors by number"). The page is gray. Its last rows are the colors, one a column and one row each
// for red, green, blue and how clear it is; number 0 is quite clear.
//
// A number is no color, so nothing may mix two of them: the page is read by whole pixels, whatever filter the canvas
// has, and a half-clear edge is a color of its own. What the canvas item is dyed with (`modulate`) and the day's light
// lie over it as over any other picture.

// The row of the page the colors begin at.
uniform int colors_row;

varying vec4 dye;

void vertex() {
	dye = COLOR;
}

void fragment() {
	int number = int(round(texelFetch(TEXTURE, ivec2(floor(UV / TEXTURE_PIXEL_SIZE)), 0).r * 255.0));
	COLOR = dye * vec4(
			texelFetch(TEXTURE, ivec2(number, colors_row), 0).r,
			texelFetch(TEXTURE, ivec2(number, colors_row + 1), 0).r,
			texelFetch(TEXTURE, ivec2(number, colors_row + 2), 0).r,
			texelFetch(TEXTURE, ivec2(number, colors_row + 3), 0).r);
}
