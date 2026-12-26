shader_type canvas_item;
render_mode blend_disabled;
// The picture of the water, a texel a px: from `UP` px up the wall's face to as far south as the view reaches. Over the wall it is the
// risen water and the splash alone, its colors times their cover (`blend_premul_alpha` lays it).
#include "harbor_waves.gdshaderinc"

uniform float around;
uniform float back_step;
// The water's clock, taken round before it grows large (`HarborWater.NOW_ROUND`).
uniform float now;
uniform sampler2D wall : filter_linear, repeat_enable;
uniform sampler2D field : filter_linear, repeat_enable;
uniform sampler2D foam : filter_linear, repeat_enable;
uniform sampler2D noise : filter_linear, repeat_enable;

uniform vec3 deep : source_color;
uniform vec3 base : source_color;
uniform vec3 mid : source_color;
uniform vec3 sky : source_color;
uniform vec3 pale : source_color;
uniform vec3 white : source_color;

// The bursts of a splash in the air at once, and the seconds between two.
const int BURSTS = 14;
const float APART = 0.1;

float past(float value, float line) {
	return clamp((value - line) / max(fwidth(value), 1e-4) + 0.5, 0.0, 1.0);
}

float noise_at(vec2 where, int which) {
	return (textureLod(noise, where / vec2(256.0, 128.0), 0.0)[which] - 0.5) * 6.0;
}

vec4 surface(float x, float s) {
	vec2 size = vec2(textureSize(field, 0));
	return texture(field, vec2(x / around, (clamp(s, 0.0, size.y * 2.0 - 2.0) * 0.5 + 0.5) / size.y));
}

float standing(vec4 there) {
	return (there.r - 0.5) * HIGH + LEVEL;
}

vec3 water(float x, float y) {
	// The place on the water that is seen here: what stands higher, or is moved, is seen further up or down the picture.
	float s = y + LEVEL;
	vec4 there;
	for (int i = 0; i < 3; i++) {
		there = surface(x, s);
		s = max(y + standing(there) - (there.g - 0.5) * ASIDE, 0.0);
	}
	there = surface(x, s);
	float tilt = (there.b - 0.5) * 2.0;
	float sharp = (there.a - 0.5) * 3.0;
	float lace = 0.707 * (noise_at(vec2(x + 5.0 * now, s), 0) + noise_at(vec2(1.2 * x - 7.0 * now, 0.9 * s + 50.0), 0));
	float light = 2.6 * tilt + 0.55 * sharp + 0.05 * lace;
	vec3 color = mix(deep, base, past(light, -0.22));
	color = mix(color, mid, past(light, 0.24));
	color = mix(color, sky, past(light, 0.70));
	float crest = sharp + 0.16 * lace;
	color = mix(color, pale, past(crest, 0.54));
	color = mix(color, white, past(crest, 0.74));
	float shown = texture(foam, vec2(x / around, s * 0.5 / float(textureSize(foam, 0).y))).r;
	shown = s < 60.0 ? shown * (1.0 + 0.55 * lace) : 0.0;
	color = mix(color, max(color, sky), past(shown, 0.20));
	color = mix(color, pale, past(shown, 0.34));
	color = mix(color, white, past(shown, 0.55));
	return mix(color, white, clamp(1.8 - s, 0.0, 1.0) * past(lace, -0.6));
}

// How much of the px `up` the wall at `x` is covered by the splash (x), and how much of that is white and not only pale (y). Water leaves
// the wall in bursts, every place of it at its own speed; each is a sheet that is torn the more the farther up and the longer it flies.
// Under the water's own edge, which is at `edge`, only what falls out before the wall is seen, and soon nothing.
vec2 splash(float x, float up, float edge) {
	float rows = float(textureSize(wall, 0).y);
	vec2 most = vec2(0.0);
	float since = fract(now / APART) * APART;
	float first = floor(now / APART);
	for (int i = 0; i < BURSTS; i++) {
		float age = since + float(i) * APART;
		vec2 left = texture(wall, vec2(x / around, (age / back_step + 0.5) / rows)).rg;
		float burst = first - float(i);
		float rough = 1.0 + 0.18 * noise_at(vec2(x * 0.3, burst * 5.0), 1) + 0.10 * noise_at(vec2(x, burst * 3.0 + 40.0), 1);
		float speed = thrown(left.g * RISES, clamp(rough, 0.4, 1.7));
		float from = (left.r - 0.5) * HIGH + LEVEL;
		// Which part of the burst is here now: 1 what left the wall fastest, under 0 what falls before the water.
		float part = (up - from + 0.5 * FALL * age * age) / max(speed * (age + 0.04), 0.01);
		if (speed > 0.0 && part > -0.2 && part < 1.15) {
			float torn = noise_at(vec2(x + burst * 37.0, part * speed * 0.42 + burst * 17.0), 1);
			float gone = age * FALL / (2.0 * speed);
			float line = -0.9 + 2.0 * part * part + 1.1 * gone * gone + 0.28 * max(edge - up - 1.0, 0.0);
			most = max(most, clamp(vec2(torn - line, torn - line - 0.55) * 1.8 + 0.5, 0.0, 1.0));
		}
	}
	return most;
}

void fragment() {
	vec2 at = FRAGCOORD.xy;
	float x = at.x;
	float y = at.y - UP;
	float edge = standing(surface(x, 0.0));
	// Under the wall's foot there is nothing but water, even in the deepest trough.
	float covered = y > 0.0 ? 1.0 : clamp(y + edge + 0.5, 0.0, 1.0);
	vec3 color = water(x, y);
	float whole = covered;
	if (y < 8.0) {
		vec2 thrown_up = splash(x, -y, edge);
		color = mix(color, mix(pale, white, thrown_up.y), thrown_up.x);
		whole = max(covered, thrown_up.x);
	}
	COLOR = vec4(color * whole, whole);
}
