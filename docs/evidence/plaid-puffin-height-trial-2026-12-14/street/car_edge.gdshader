shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never, blend_mix;
uniform sampler2D page : filter_nearest, repeat_disable;
uniform sampler2D heights : filter_nearest, repeat_disable;
// How much the depth grows for one row of the ground toward the camera.
uniform float depth_of_a_row;
varying flat vec4 tint;

void vertex() {
	// The part of the page this card shows, its corner and its size, in the page's pixels: the engine
	// keeps these numbers in half floats, which hold a whole pixel exactly and a share of a page not.
	UV = (INSTANCE_CUSTOM.xy + UV * INSTANCE_CUSTOM.zw) / vec2(textureSize(page, 0));
	tint = COLOR;
}

void fragment() {
	vec4 seen = texture(page, UV) * tint;
	if (seen.a >= 0.9 || seen.a < 0.004) {
		discard;
	}
	ALBEDO = seen.rgb;
	ALPHA = seen.a;
	DEPTH = FRAGCOORD.z + texture(heights, UV).r * 255.0 / 16.0 * depth_of_a_row;
}
