// Everybody who stands on one line of the ground, drawn after all that is deep, and left out where what is
// deep is the higher. An item's origin is at its feet, so its ground row needs no data of its own.
shader_type canvas_item;
uniform sampler2D heights : filter_nearest, repeat_disable;
uniform float first_row;
varying flat float ground_row;

void vertex() {
	ground_row = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).y - first_row;
}

void fragment() {
	vec4 high = texture(heights, SCREEN_UV);
	float deep_row = floor(high.r * 255.0 + 0.5) * 8.0 + floor(high.g * 255.0 + 0.5) / 32.0;
	COLOR.a *= 1.0 - step(ground_row + 0.05, deep_row) * high.b;
}
