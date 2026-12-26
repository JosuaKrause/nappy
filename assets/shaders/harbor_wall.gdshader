shader_type canvas_item;
render_mode blend_disabled;
// The water at the wall: how high it stands (red) and how fast it rises (green), a column for every 4 px of wall, and a row for
// every `back_step` seconds back from now. All of it is worked out from the waves, so nothing has to be remembered.
#include "harbor_waves.gdshaderinc"

uniform float around;
uniform float back_step;

void fragment() {
	vec2 at = FRAGCOORD.xy;
	float x = at.x * 4.0;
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
