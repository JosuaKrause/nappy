// Writes the ground row of what is deep, sixteen bits of it in red and green, its cover in blue.
// COLOR.r says how the height goes (0 stands, 1 the car's picture, 2 a level top), COLOR.g a wall's rows.
shader_type canvas_item;
render_mode blend_disabled, unshaded;
uniform float first_row;
uniform float foot_is_origin = 1.0;
varying flat float foot;
varying float row;
varying flat vec4 how;

void vertex() {
	foot = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).y;
	row = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).y;
	how = COLOR;
}

void fragment() {
	vec4 seen = texture(TEXTURE, UV);
	float cover = seen.a;
	if (cover < 0.02) {
		discard;
	}
	float at = foot;
	if (how.r > 0.75) {
		at = row + how.g * 255.0;
	} else if (how.r > 0.4) {
		at = row + seen.r * 255.0 / 16.0;
	} else if (how.g > 0.0) {
		at = min(foot, row + how.g * 255.0);
	}
	float steps = clamp(at - first_row, 0.0, 2047.0);
	COLOR = vec4(floor(steps / 8.0) / 255.0, floor(mod(steps, 8.0) * 32.0) / 255.0, cover, 1.0);
}
