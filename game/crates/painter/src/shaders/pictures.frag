// Everything that is laid on the canvas but the drain. What comes out has its colors times its cover, so that light that is
// added and a picture that is laid over come one after another in one call: light covers nothing.
//
// Four programs are made of it, by two words `lib.rs` writes before it: MANY for more than four sheets, and MIXED where any
// of them is read smooth. A machine that draws by software works out every line of every choice for each px.
precision highp float;
precision highp int;
in vec2 at;
flat in vec4 within;
flat in vec4 tint;
flat in uvec4 way;
uniform highp sampler2D read0, read1, read2, read3;
#ifdef MANY
uniform highp sampler2D read4, read5, read6, read7, read8, read9, read10, read11, read12, read13, read14, read15;
#endif
out vec4 color;

// The ways of `pen.rs`.
const uint BY_THE_PX = 0u, SMOOTH = 1u, BY_NUMBER = 2u, OUTLINE = 3u, FLAT = 4u, WATER = 5u, SMOOTH_OUTLINE = 6u, LETTER = 7u;
const uint LIGHT = 16u;
const uint CUT = 64u;

vec4 px(ivec2 there) {
#ifdef MANY
	if (way.x >= 8u) {
		if (way.x < 12u) {
			if (way.x < 10u) {
				return way.x == 8u ? texelFetch(read8, there, 0) : texelFetch(read9, there, 0);
			}
			return way.x == 10u ? texelFetch(read10, there, 0) : texelFetch(read11, there, 0);
		}
		if (way.x < 14u) {
			return way.x == 12u ? texelFetch(read12, there, 0) : texelFetch(read13, there, 0);
		}
		return way.x == 14u ? texelFetch(read14, there, 0) : texelFetch(read15, there, 0);
	}
	if (way.x >= 4u) {
		if (way.x < 6u) {
			return way.x == 4u ? texelFetch(read4, there, 0) : texelFetch(read5, there, 0);
		}
		return way.x == 6u ? texelFetch(read6, there, 0) : texelFetch(read7, there, 0);
	}
#endif
	if (way.x < 2u) {
		return way.x == 0u ? texelFetch(read0, there, 0) : texelFetch(read1, there, 0);
	}
	return way.x == 2u ? texelFetch(read2, there, 0) : texelFetch(read3, there, 0);
}

#ifdef MIXED
vec4 smoothly(vec2 there) {
	switch (int(way.x)) {
		case 1: return textureLod(read1, there / vec2(textureSize(read1, 0)), 0.0);
		case 2: return textureLod(read2, there / vec2(textureSize(read2, 0)), 0.0);
		case 3: return textureLod(read3, there / vec2(textureSize(read3, 0)), 0.0);
#ifdef MANY
		case 4: return textureLod(read4, there / vec2(textureSize(read4, 0)), 0.0);
		case 5: return textureLod(read5, there / vec2(textureSize(read5, 0)), 0.0);
		case 6: return textureLod(read6, there / vec2(textureSize(read6, 0)), 0.0);
		case 7: return textureLod(read7, there / vec2(textureSize(read7, 0)), 0.0);
		case 8: return textureLod(read8, there / vec2(textureSize(read8, 0)), 0.0);
		case 9: return textureLod(read9, there / vec2(textureSize(read9, 0)), 0.0);
		case 10: return textureLod(read10, there / vec2(textureSize(read10, 0)), 0.0);
		case 11: return textureLod(read11, there / vec2(textureSize(read11, 0)), 0.0);
		case 12: return textureLod(read12, there / vec2(textureSize(read12, 0)), 0.0);
		case 13: return textureLod(read13, there / vec2(textureSize(read13, 0)), 0.0);
		case 14: return textureLod(read14, there / vec2(textureSize(read14, 0)), 0.0);
		case 15: return textureLod(read15, there / vec2(textureSize(read15, 0)), 0.0);
#endif
	}
	return textureLod(read0, there / vec2(textureSize(read0, 0)), 0.0);
}
#endif

void main() {
	uint how = way.y & 15u;
	vec2 inside = clamp(at, within.xy, within.zw);
#ifdef MIXED
	if (how == WATER) {
		// Its colors come times their cover. Between two tiles it is read across the edge.
		vec4 there = smoothly((way.y & CUT) != 0u ? at : vec2(at.x, inside.y));
		color = clamp(there * vec4(tint.rgb * tint.a, tint.a), 0.0, 1.0);
		return;
	}
#endif
	vec4 seen = vec4(1.0);
	if (how == BY_THE_PX) {
		seen = px(ivec2(floor(inside)));
	} else if (how == OUTLINE) {
		seen.a = px(ivec2(floor(inside))).a;
#ifdef MIXED
	} else if (how == SMOOTH) {
		seen = smoothly(inside);
	} else if (how == SMOOTH_OUTLINE) {
		seen.a = smoothly(inside).a;
	} else if (how == LETTER) {
		// How many px of the canvas this one lies inside the edge that is asked for, and half of the one it lies on.
		seen.a = clamp((smoothly(inside).a - 0.5) * float(way.z) * 0.5 + float(way.w) / 16.0 + 0.5, 0.0, 1.0);
#endif
	} else if (how == BY_NUMBER) {
		int number = int(round(px(ivec2(floor(inside))).r * 255.0));
		int row = int(way.z) + int(way.w) * 256;
		seen = vec4(px(ivec2(number, row)).r, px(ivec2(number, row + 1)).r, px(ivec2(number, row + 2)).r, px(ivec2(number, row + 3)).r);
	}
	seen = clamp(seen * tint, 0.0, 1.0);
	color = vec4(seen.rgb * seen.a, (way.y & LIGHT) != 0u ? 0.0 : seen.a);
}
