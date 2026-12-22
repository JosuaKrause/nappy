shader_type canvas_item;
render_mode blend_disabled;
// What the wall's foot shows of the south water risen up it, drawn into `SeaWallWater`'s picture as four amounts, each
// from 0 to 1, which the wall's strips (`sea_wall_splash.gdshader`) turn into colors: how white it is (red), how much of
// the water's own drawing shows (green), how much of the stone is covered by water or splash (blue), and how dark
// the stone is that water or splash was lately drawn on (alpha). Under its edge it is all water. Over the edge stands the white
// splash where a line has just come to touch it.

#include "res://assets/shaders/sea_wall_rise.gdshaderinc"
#include "res://assets/shaders/sea_wall_moment.gdshaderinc"

// The row of this picture the waterline lies at.
uniform float foot_row;
// The edge now, with how far its splash has come (`sea_wall_now.gdshader`).
uniform sampler2D now_record : filter_nearest, repeat_enable;
// When water or splash was last drawn on each pixel of this picture (`sea_wall_mark.gdshader`).
uniform sampler2D wet_record : filter_nearest;
// How high the splash stands over the edge at its tallest, in pixels of the wall: `splash_most` where the edge stands at
// `ceiling`, less the lower it stands, and `splash_least` where it lies at the waterline.
uniform float splash_most;
uniform float splash_least;
// How many seconds after water or splash was last drawn on it the stone is dry again, how many of them pass before it
// starts to dry, and how dark it is till then.
uniform float wet_seconds;
uniform float wet_hold;
uniform float wet_darkness;

varying vec2 picture;

void vertex() {
	picture = VERTEX;
}

// The splash over an edge that stands at `height`: highest on the highest crest, and less to either side as the edge
// falls.
float splash_over(float height) {
	float share = clamp(height / ceiling, 0.0, 1.0);
	return mix(splash_least, splash_most, share * sqrt(share));
}

// How far the splash over the place `x` has come now, from 0 to 1, between the two texels beside it.
float splashed_at(float x) {
	float texel = x / column - 0.5;
	int west = int(floor(texel));
	int across = textureSize(now_record, 0).x;
	return mix(texelFetch(now_record, ivec2((west + across) % across, 0), 0).b,
			texelFetch(now_record, ivec2((west + 1 + across) % across, 0), 0).b, fract(texel));
}

// How wet the stone is under the pixel `at`, from 0 to 1: wet through when water or splash was last drawn on it, and drying
// since, slower the drier it is, so that a mark fades with no last moment to see. It is taken together with the four pixels beside
// it, since each is wet or not as a whole and the mark would have steps for an outline.
float wet_at(ivec2 at) {
	ivec2 size = textureSize(wet_record, 0);
	float wet = 0.0;
	for (int i = 0; i < 5; i++) {
		// The pixel itself, then those west, east, north and south of it.
		ivec2 here = at + ivec2(int(i == 2) - int(i == 1), int(i == 4) - int(i == 3));
		vec4 kept = texelFetch(wet_record, ivec2((here.x + size.x) % size.x, clamp(here.y, 0, size.y - 1)), 0);
		if (kept.a > 0.0) {
			float left = clamp((wet_seconds - elapsed + moment_kept(kept)) / (wet_seconds - wet_hold), 0.0, 1.0);
			wet += left * left * left * (i == 0 ? 2.0 : 1.0);
		}
	}
	return wet / 6.0;
}

// How far the pixel at `height` is under a line along the wall, straight across the line, that stands `here` over it,
// `west` a texel of the record before it and `east` one after.
float under(float height, float here, float west, float east) {
	float lean = (east - west) / (2.0 * column);
	return (here - height) / sqrt(1.0 + lean * lean);
}

void fragment() {
	float height = foot_row - picture.y;
	vec3 edge;
	vec3 splash;
	for (int i = 0; i < 3; i++) {
		float x = picture.x + float(i - 1) * column;
		edge[i] = height_at(now_record, x, ceiling);
		splash[i] = edge[i] + splash_over(edge[i]) * splashed_at(x);
	}
	float half_width = line_width * 0.5;
	float inside = under(height, edge[1], edge[0], edge[2]);
	float covered = smoothstep(-half_width - 0.5, -half_width + 0.5, inside);
	float white = 1.0 - smoothstep(half_width - 0.5, half_width + 0.5, inside);
	// The splash stands on the edge's own line, all white, and never in the water under it.
	float over = smoothstep(-half_width - 0.5, -half_width + 0.5, under(height, splash[1], splash[0], splash[2]));
	white = max(white, over * (1.0 - covered));
	float drawn = max(covered, over);

	float dark = wet_darkness * wet_at(ivec2(picture)) * (1.0 - drawn);
	COLOR = vec4(white, covered, drawn, dark);
}
