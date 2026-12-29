// The picture of the water, a texel a px: from `UP` px up the wall's face to as far south as the view reaches. Over the wall it is the
// risen water and the splash alone, its colors times their cover (`blend_premul_alpha` lays it).

const vec3 deep = vec3(27.0, 64.0, 88.0) / 255.0;
const vec3 base = vec3(36.0, 86.0, 114.0) / 255.0;
const vec3 mid = vec3(59.0, 112.0, 137.0) / 255.0;
const vec3 sky = vec3(127.0, 163.0, 176.0) / 255.0;
const vec3 pale = vec3(195.0, 211.0, 213.0) / 255.0;
const vec3 white = vec3(247.0, 247.0, 242.0) / 255.0;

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
	vec3 shade = mix(deep, base, past(light, -0.22));
	shade = mix(shade, mid, past(light, 0.24));
	shade = mix(shade, sky, past(light, 0.70));
	float crest = sharp + 0.16 * lace;
	shade = mix(shade, pale, past(crest, 0.54));
	shade = mix(shade, white, past(crest, 0.74));
	float shown = textureLod(foam, vec2(x / around, s * 0.5 / float(textureSize(foam, 0).y)), 0.0).r;
	shown = s < 60.0 ? shown * (1.0 + 0.55 * lace) : 0.0;
	shade = mix(shade, max(shade, sky), past(shown, 0.20));
	shade = mix(shade, pale, past(shown, 0.34));
	shade = mix(shade, white, past(shown, 0.55));
	return mix(shade, white, clamp(1.8 - s, 0.0, 1.0) * past(lace, -0.6));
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

void main() {
	vec2 at = gl_FragCoord.xy;
	float x = at.x;
	float y = at.y - UP;
	float edge = standing(surface(x, 0.0));
	// Under the wall's foot there is nothing but water, even in the deepest trough.
	float covered = y > 0.0 ? 1.0 : clamp(y + edge + 0.5, 0.0, 1.0);
	vec3 shade = water(x, y);
	float whole = covered;
	if (y < 8.0) {
		vec2 thrown_up = splash(x, -y, edge);
		shade = mix(shade, mix(pale, white, thrown_up.y), thrown_up.x);
		whole = max(covered, thrown_up.x);
	}
	color = vec4(shade * whole, whole);
}
