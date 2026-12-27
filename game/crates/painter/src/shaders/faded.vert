#version 300 es
// A triangle of a picture that fades: the three corners, the picture's px and the share of its strength at each. Three
// vertices are the triangle, the fourth is the third again. The quad's bytes are read otherwise than by `quad.vert`.
precision highp float;
layout(location = 0) in vec4 upper;
layout(location = 1) in vec2 lower_left;
// The sheet's px at the first corner and at the second.
layout(location = 2) in vec4 part;
// The sheet's px at the third corner, and the share at the first and second.
layout(location = 3) in vec4 dye;
// The share at the third corner is the last two bytes, in 65535ths; the second byte says whether the rim alone is drawn.
layout(location = 4) in uvec4 how;
uniform vec2 surface;
// The light over the world.
uniform vec4 numbers[1];
out vec2 at;
out float share;
flat out uint is_rim;
flat out vec3 light;

void main() {
	int corner = min(gl_VertexID, 2);
	vec2 place = corner == 0 ? upper.xy : corner == 1 ? upper.zw : lower_left;
	at = corner == 0 ? part.xy : corner == 1 ? part.zw : dye.xy;
	share = corner == 0 ? dye.z : corner == 1 ? dye.w : float(how.z + how.w * 256u) / 65535.0;
	is_rim = how.y == 3u ? 1u : 0u;
	light = numbers[0].rgb;
	float foot = surface.y < 0.0 ? -1.0 : 1.0;
	gl_Position = vec4(place / surface * 2.0 - vec2(1.0, foot), 0.0, 1.0);
}
