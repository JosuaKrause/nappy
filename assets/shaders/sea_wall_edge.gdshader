shader_type canvas_item;
render_mode blend_disabled;
// How the risen water's edge stood along the wall at the last ticks of `SeaWallWater`'s clock, drawn into its
// record, a row a tick (`tick_at()`). Every row is worked out from the clock alone, so
// the record is the same whichever ticks were drawn before it.

#include "res://assets/shaders/sea_wall_edge.gdshaderinc"

varying vec2 picture;

void vertex() {
	picture = VERTEX;
}

void fragment() {
	COLOR = edge_over(picture.x * column, tick_at(int(picture.y)));
}
