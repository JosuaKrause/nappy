shader_type canvas_item;
// The water risen up the foot of the sea wall's face, read from the one picture of it (`SeaWallWater`) in the world's
// own coordinates, as the water below reads its tile, so the two run on into each other.

uniform sampler2D wall_water : filter_linear, repeat_enable;
// The picture's size in world pixels, where the wall's foot is, and the row of the picture it lies at:
// `SeaWallSplash` sets them.
uniform vec2 picture_size;
uniform float foot;
uniform float foot_row;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	COLOR = texture(wall_water, vec2(world.x, world.y - foot + foot_row) / picture_size);
}
