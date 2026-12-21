shader_type canvas_item;
render_mode blend_disabled;
// What the wall's foot shows of the south water risen up it, drawn into `SeaWallWater`'s picture as four amounts, each
// from 0 to 1, which the wall's strips (`sea_wall_splash.gdshader`) turn into colors: how white it is (red), how much of
// the water's own drawing shows (green), how much of the stone is covered by water or splash (blue), and how dark
// the stone is that the water has lately stood on (alpha). Under its edge it is all water. Over the edge stands the white
// splash where an outline has just come up to it.

#include "res://assets/shaders/sea_wall_rise.gdshaderinc"

// The row of this picture the waterline lies at.
uniform float foot_row;
// The edge at the clock's last ticks (`sea_wall_edge.gdshader`), and now, with how far its splash has come
// (`sea_wall_now.gdshader`).
uniform sampler2D edge_record : filter_nearest, repeat_enable;
uniform sampler2D now_record : filter_nearest, repeat_enable;
// How high the splash stands over the edge at its tallest, in pixels of the wall: `splash_most` where the edge stands at
// `ceiling`, less the lower it stands, and nothing from `splash_from` down.
uniform float splash_most;
uniform float splash_from;
// How many seconds after the water's top the stone is dry again, how many of them pass before it starts to dry, while
// the water sinks away from it, and how dark it is till then.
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
	float share = clamp((height - splash_from) / (ceiling - splash_from), 0.0, 1.0);
	return splash_most * share * sqrt(share);
}

// How far the splash over the place `x` has come now, from 0 to 1, between the two texels beside it.
float splashed_at(float x) {
	float texel = x / column - 0.5;
	int west = int(floor(texel));
	int across = textureSize(now_record, 0).x;
	return mix(texelFetch(now_record, ivec2((west + across) % across, 0), 0).b,
			texelFetch(now_record, ivec2((west + 1 + across) % across, 0), 0).b, fract(texel));
}

// How wet the stone is at `height` over the place `x`, from 0 to 1: wet all through where the water stood when it last
// came to a top there, as one afterimage of it, and drying evenly since. Water that still rises has left none.
float wet_at(float x, float height) {
	float wet = 0.0;
	float newer = height_at(edge_record, x, 0, ceiling);
	float middle = height_at(edge_record, x, 1, ceiling);
	for (int i = 1; i < moments - 1; i++) {
		float older = height_at(edge_record, x, i + 1, ceiling);
		if (middle >= newer && middle > older) {
			float dried = clamp((elapsed - tick_at(i) - wet_hold) / (wet_seconds - wet_hold), 0.0, 1.0);
			wet = max(wet, clamp(middle - height + 0.5, 0.0, 1.0) * (1.0 - dried));
		}
		newer = middle;
		middle = older;
	}
	return wet;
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
		edge[i] = height_at(now_record, x, 0, ceiling);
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

	float dark = 0.0;
	if (drawn < 1.0 && height < ceiling + 0.5) {
		dark = wet_darkness * wet_at(picture.x, height) * (1.0 - drawn);
	}
	COLOR = vec4(white, covered, drawn, dark);
}
