shader_type canvas_item;
render_mode blend_disabled;
// The water at the wall: how high it stands (red) and how fast it rises (green), a column for every `4` px of wall, and a row for
// every `STEP` seconds back from now. All of it is worked out from the waves, so nothing has to be remembered.
#include "waves.gdshaderinc"

uniform float around;
uniform float back_step;

varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float x = UV.x * around;
	float back = floor(at.y) * back_step;
	float high = 0.0;
	float rise = 0.0;
	for (int i = 0; i < WAVES; i++) {
		float a = wave[i].x * x + phase[i] - turn[i] * back;
		high += wave[i].w * cos(a);
		rise -= wave[i].w * turn[i] * sin(a);
	}
	COLOR = vec4(high * (1.0 + BACK) / HIGH + 0.5, rise * (1.0 + BACK) / RISES, 0.0, 1.0);
}
