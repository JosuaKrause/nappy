shader_type canvas_item;
render_mode blend_disabled;
// The foam the splash leaves on the water near the wall, a texel for 2 by 2 px: what came down at each of some moments back, gone out
// from the wall since, wider and thinner.
#include "waves.gdshaderinc"

uniform float around;
uniform float back_step;
uniform float now;
uniform sampler2D wall : filter_linear, repeat_enable;
uniform sampler2D noise : filter_linear, repeat_enable;

varying vec2 at;

void vertex() {
	at = VERTEX;
}

const int MOMENTS = 14;
const float APART = 0.25;
const float LIVES = 1.7;

void fragment() {
	float x = at.x * 2.0;
	float s = at.y * 2.0;
	float rows = float(textureSize(wall, 0).y);
	float much = 0.0;
	for (int i = 0; i < MOMENTS; i++) {
		// The moments are fixed ones that grow older, or the foam would go with the clock and not with the water.
		float age = (float(i) + fract(now / APART)) * APART;
		float rise = texture(wall, vec2(x / around, (age / back_step + 0.5) / rows)).g * RISES;
		float speed = thrown(rise, 1.0);
		float down = age - 2.0 * speed / FALL;
		if (speed > 9.0 && down > 0.0) {
			float out_there = 0.25 * speed * 2.0 * speed / FALL * 0.5 + 6.0 * down;
			float wide = 2.2 + 2.0 * down;
			float off = (s - out_there) / wide;
			much += (speed - 9.0) * exp(-down / LIVES - off * off) * smoothstep(0.0, 0.12, down) / sqrt(wide);
		}
	}
	COLOR = vec4(much * 0.022, 0.0, 0.0, 1.0);
}
