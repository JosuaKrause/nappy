#version 300 es
// Every quad: `gl_VertexID` 0 to 3 are its corners, the upper two, then the lower two. A triangle is a quad whose last corner
// lies on the one before it.
precision highp float;
layout(location = 0) in vec4 upper;
layout(location = 1) in vec2 lower_left;
layout(location = 2) in vec4 part;
layout(location = 3) in vec4 dye;
layout(location = 4) in uvec4 how;
// The size of what is drawn on, in px; its height is negative where row 0 lies at the foot (the canvas).
uniform vec2 surface;
out vec2 at;
flat out vec4 within;
flat out vec4 tint;
flat out uvec4 way;

const uint TRIANGLE = 32u;
const uint CUT = 64u;

void main() {
	bool right = (gl_VertexID & 1) == 1;
	bool down = gl_VertexID >= 2;
	if (right && down && (how.y & TRIANGLE) != 0u) {
		right = false;
	}
	vec2 place = down ? lower_left : upper.xy;
	if (right) {
		place = down ? lower_left + (upper.zw - upper.xy) : upper.zw;
	}
	at = part.xy + part.zw * vec2(right, down);
	vec2 least = min(part.xy, part.xy + part.zw);
	vec2 most = max(part.xy, part.xy + part.zw);
	// Of a picture cut in the middle of a px the whole px is read; of a part that was named, nothing outside it.
	within = (how.y & CUT) != 0u ? vec4(floor(least) + 0.5, ceil(most) - 0.5) : vec4(least + 0.5, most - 0.5);
	tint = dye;
	way = how;
	// Not by `sign()`: ANGLE on Direct3D 11 (a browser under Windows) answers 1 for a negative height, and the picture lies
	// wholly below the canvas.
	float foot = surface.y < 0.0 ? -1.0 : 1.0;
	gl_Position = vec4(place / surface * 2.0 - vec2(1.0, foot), 0.0, 1.0);
}
