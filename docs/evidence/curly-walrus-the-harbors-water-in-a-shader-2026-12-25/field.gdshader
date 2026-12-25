shader_type canvas_item;
render_mode blend_disabled;
// The water's surface, a texel for 2 by 2 px of it: how high it stands (red), how far it is moved away from the wall (green), how it
// tilts toward the viewer (blue) and how sharply its crests are drawn together (alpha). The first row is the wall's foot.
#include "waves.gdshaderinc"

uniform float around;

varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float x = at.x * 2.0;
	float s = floor(at.y) * 2.0;
	float thrown_back = BACK * exp(-s / BACK_DIES);
	float near = exp(-s / 5.0);
	float shut = 1.0 - near;
	float high = 0.0;
	float aside = 0.0;
	float tilt = 0.0;
	float sharp = 0.0;
	for (int i = 0; i < WAVES; i++) {
		vec4 w = wave[i];
		float a = w.x * x + phase[i];
		float b = w.y * s;
		float comes = a + b;
		float goes = a - b;
		float up = w.w * (cos(comes) + thrown_back * cos(goes));
		float lean = -w.w * (sin(comes) - thrown_back * sin(goes));
		high += up;
		tilt += w.y * lean;
		aside += w.y / w.z * lean;
		sharp += (w.x * w.x + w.y * w.y * shut) / w.z * up;
	}
	sharp -= aside * near / 5.0;
	COLOR = vec4(high / HIGH + 0.5, aside * shut / ASIDE + 0.5, tilt / 2.0 + 0.5, sharp / 3.0 + 0.5);
}
