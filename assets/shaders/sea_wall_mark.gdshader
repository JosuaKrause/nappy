shader_type canvas_item;
render_mode blend_disabled;
// When water or splash was last drawn on each pixel of the wall's foot: wherever `SeaWallWater`'s picture last had any, the
// moment it was drawn is written here, and every other pixel keeps the one it has, since this picture is never cleared.
// So what is wet follows from what was drawn and from nothing else.

#include "res://assets/shaders/sea_wall_moment.gdshaderinc"

uniform sampler2D wall_water : filter_nearest;
// When that picture was drawn, in seconds on the water's clock.
uniform float drawn_at;

void fragment() {
	// Half covered is where the filter puts the water's outline, so the mark ends where the water did.
	if (texture(wall_water, UV).b < 0.5) {
		discard;
	}
	COLOR = kept_moment(drawn_at, 1.0);
}
