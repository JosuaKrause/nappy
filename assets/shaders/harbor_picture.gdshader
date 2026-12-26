shader_type canvas_item;
render_mode blend_disabled;
// The picture of the water, a texel a px: from `UP` px up the wall's face to as far south as the view reaches. Over the wall it is the
// risen water and the splash alone, its colors times their cover (`blend_premul_alpha` lays it).
#include "harbor_waves.gdshaderinc"

uniform float around;
uniform float back_step;
uniform float wall_row;
// The water's clock, taken round before it grows large (`HarborWater.NOW_ROUND`).
uniform float now;
// The water's surface in its first rows, the water at the wall from the row `wall_row` down.
uniform sampler2D waves : filter_linear, repeat_enable;
uniform sampler2D foam : filter_linear, repeat_enable;
uniform sampler2D noise : filter_linear, repeat_enable;

uniform vec3 deep : source_color;
uniform vec3 base : source_color;
uniform vec3 mid : source_color;
uniform vec3 sky : source_color;
uniform vec3 pale : source_color;
uniform vec3 white : source_color;

// All of the water comes round with the picture but how rough a burst is, whose noise is halfway round there: a step no eye finds.

// The bursts of a splash in the air at once, and the seconds between two.
const int BURSTS = 14;
const float APART = 0.1;
// The most the noise quickens a burst, the parts of one that are seen, and how torn it may be before even the noise's most, 3, leaves nothing.
const float ROUGHEST = 1.7;
const float LEAST_PART = -0.2;
const float MOST_PART = 1.15;
const float MOST_TORN = 3.3;

float past(float value, float line) {
	return clamp((value - line) / max(fwidth(value), 1e-4) + 0.5, 0.0, 1.0);
}

float noise_at(vec2 where, int which) {
	return (textureLod(noise, where / vec2(256.0, 128.0), 0.0)[which] - 0.5) * 6.0;
}

vec4 surface(float x, float s) {
	return textureLod(waves, vec2(x / around, (max(s, 0.0) * 0.5 + 0.5) / float(textureSize(waves, 0).y)), 0.0);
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
	float shown = textureLod(foam, vec2(x / around, s * 0.5 / float(textureSize(foam, 0).y)), 0.0).r;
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
	float rows = float(textureSize(waves, 0).y);
	vec2 most = vec2(0.0);
	float since = fract(now / APART) * APART;
	float first = floor(now / APART);
	for (int i = 0; i < BURSTS; i++) {
		float age = since + float(i) * APART;
		vec2 left = textureLod(waves, vec2(x / around, (wall_row + age / back_step + 0.5) / rows), 0.0).rg;
		float from = (left.r - 0.5) * HIGH + LEVEL;
		float risen = up - from + 0.5 * FALL * age * age;
		// What is seen of no burst, however rough the noise makes it here, is most of them, and is left out before the noise is read.
		float fastest = thrown(left.g * RISES, ROUGHEST);
		float least_gone = age * FALL / max(2.0 * fastest, 0.01);
		if (fastest == 0.0 || risen > MOST_PART * fastest * (age + 0.04) || risen < LEAST_PART * fastest * (age + 0.04)
				|| 1.1 * least_gone * least_gone - 0.9 > MOST_TORN) {
			continue;
		}
		float burst = first - float(i);
		float rough = 1.0 + 0.18 * noise_at(vec2(x * 0.3, burst * 5.0), 1) + 0.10 * noise_at(vec2(x, burst * 3.0 + 40.0), 1);
		float speed = thrown(left.g * RISES, clamp(rough, 0.4, ROUGHEST));
		// Which part of the burst is here now: 1 what left the wall fastest, under 0 what falls before the water.
		float part = risen / max(speed * (age + 0.04), 0.01);
		if (part > LEAST_PART && part < MOST_PART) {
			float gone = age * FALL / (2.0 * speed);
			float line = -0.9 + 2.0 * part * part + 1.1 * gone * gone + 0.28 * max(edge - up - 1.0, 0.0);
			if (line < MOST_TORN) {
				float torn = noise_at(vec2(x + burst * 37.0, part * speed * 0.42 + burst * 17.0), 1);
				most = max(most, clamp(vec2(torn - line, torn - line - 0.55) * 1.8 + 0.5, 0.0, 1.0));
			}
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
