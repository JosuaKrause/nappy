shader_type canvas_item;
// Somebody coming out of a house through an open door (`Stroller.come_from_behind()`): what of the
// picture is over the wall round the opening is not drawn, so the wall hides them until they are in the
// doorway, though they are drawn over the house while their feet are still inside it. South of the
// wall's foot nothing hides them.

// The opening in the wall, in world px: left, top, right, and the wall's foot.
uniform vec4 opening = vec4(-1.0e6, -1.0e6, 1.0e6, 1.0e6);
varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	bool beside = world.x < opening.x || world.x > opening.z;
	if (world.y < opening.y || (world.y < opening.w && beside)) {
		COLOR.a = 0.0;
	}
}
